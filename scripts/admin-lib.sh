#!/usr/bin/env bash
# Synapse Admin API helpers (v1.167.1).
# Sourced by admin.sh. Official:
# https://element-hq.github.io/synapse/v1.167/admin_api/user_admin_api.html
# Admin API is not on Traefik — curl runs inside the synapse container.

readonly ADMIN_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! declare -F _lib_error >/dev/null; then
  # shellcheck source=./lib.sh
  source "$ADMIN_LIB_DIR/lib.sh"
fi

ADMIN_TOKEN_FILE="${ADMIN_TOKEN_FILE:-$ROOT_DIR/synapse/runtime/admin.token}"
ADMIN_BASE_URL="http://localhost:8008"

_admin_python() {
  if ! command -v python3 >/dev/null 2>&1; then
    _lib_error "python3 is required"
    exit 1
  fi
}

admin_mxid() {
  local arg="${1:-}"
  local server="${SYNAPSE_SERVER_NAME:-}"
  if [[ -z "$arg" ]]; then
    _lib_error "missing username"
    return 1
  fi
  if [[ -z "$server" ]]; then
    _lib_error "SYNAPSE_SERVER_NAME is empty"
    return 1
  fi
  if [[ "$arg" == @* ]]; then
    if [[ "$arg" != *":${server}" ]]; then
      _lib_error "MXID '$arg' is not on this homeserver ($server)"
      return 1
    fi
    printf '%s\n' "$arg"
    return 0
  fi
  arg="${arg,,}"
  if [[ ! "$arg" =~ ^[a-z0-9._=/-]+$ ]]; then
    _lib_error "invalid localpart '$arg'"
    return 1
  fi
  printf '@%s:%s\n' "$arg" "$server"
}

admin_path_escape() {
  _admin_python
  python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$1"
}

admin_json_login() {
  local user="$1"
  local password="$2"
  _admin_python
  ADMIN_JSON_USER="$user" ADMIN_JSON_PASSWORD="$password" python3 -c '
import json, os
print(json.dumps({
    "type": "m.login.password",
    "identifier": {"type": "m.id.user", "user": os.environ["ADMIN_JSON_USER"]},
    "password": os.environ["ADMIN_JSON_PASSWORD"],
}, separators=(",", ":")))
'
}

admin_json_reset_password() {
  local password="$1"
  local logout="$2"
  _admin_python
  ADMIN_JSON_PASSWORD="$password" ADMIN_JSON_LOGOUT="$logout" python3 -c '
import json, os
print(json.dumps({
    "new_password": os.environ["ADMIN_JSON_PASSWORD"],
    "logout_devices": os.environ["ADMIN_JSON_LOGOUT"] == "true",
}, separators=(",", ":")))
'
}

admin_json_deactivate() {
  local erase="$1"
  _admin_python
  python3 -c 'import json,sys; print(json.dumps({"erase": sys.argv[1]=="true"}, separators=(",", ":")))' "$erase"
}

admin_json_delete_devices() {
  _admin_python
  python3 -c 'import json,sys; print(json.dumps({"devices": list(sys.argv[1:])}, separators=(",", ":")))' "$@"
}

admin_json_suspend() {
  local suspend="$1"
  _admin_python
  python3 -c 'import json,sys; print(json.dumps({"suspend": sys.argv[1]=="true"}, separators=(",", ":")))' "$suspend"
}

admin_device_ids() {
  _admin_python
  if [[ $# -ge 1 ]]; then
    python3 -c '
import json, sys
data = json.loads(sys.argv[1])
for d in data.get("devices") or []:
    did = d.get("device_id")
    if did:
        print(did)
' "$1"
  else
    python3 -c '
import json, sys
data = json.load(sys.stdin)
for d in data.get("devices") or []:
    did = d.get("device_id")
    if did:
        print(did)
'
  fi
}

admin_pretty() {
  _admin_python
  python3 -m json.tool
}

admin_confirm_yes() {
  if [[ "${ADMIN_DRY_RUN:-0}" == 1 || "${ADMIN_YES:-0}" == 1 ]]; then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    _lib_error "refusing destructive action without --yes (stdin is not a TTY)"
    return 1
  fi
  local ans=""
  printf 'type YES to continue: ' >&2
  read -r ans
  if [[ "$ans" != "YES" ]]; then
    _lib_error "aborted"
    return 1
  fi
}

admin_read_password() {
  local prompt="$1"
  local a="" b=""
  if [[ "${ADMIN_PASSWORD_FROM_STDIN:-0}" == 1 ]]; then
    IFS= read -r a || true
    if [[ -z "$a" ]]; then
      _lib_error "empty password on stdin"
      return 1
    fi
    printf '%s' "$a"
    return 0
  fi
  if [[ ! -t 0 ]]; then
    _lib_error "no TTY — pass the password on stdin with --password-from-stdin"
    return 1
  fi
  printf '%s' "$prompt" >&2
  read -r -s a
  printf '\n' >&2
  printf 'again: ' >&2
  read -r -s b
  printf '\n' >&2
  if [[ -z "$a" ]]; then
    _lib_error "empty password"
    return 1
  fi
  if [[ "$a" != "$b" ]]; then
    _lib_error "passwords do not match"
    return 1
  fi
  printf '%s' "$a"
}

# Prints "METHOD path" and optional body. Used by dry-run and live curl.
admin_format_request() {
  local method="$1"
  local path="$2"
  local body="${3:-}"
  printf '%s %s' "$method" "$path"
  if [[ -n "$body" ]]; then
    printf '\n%s' "$body"
  fi
  printf '\n'
}

admin_http() {
  local method="$1"
  local path="$2"
  local body="${3:-}"
  local token="${4:-}"

  if [[ "${ADMIN_DRY_RUN:-0}" == 1 ]]; then
    admin_format_request "$method" "$path" "$body"
    return 0
  fi

  require_compose
  local curl_args=(
    exec -T -i synapse curl -sS -g
    -X "$method"
    -H "Accept: application/json"
    -w $'\n%{http_code}'
    "${ADMIN_BASE_URL}${path}"
  )
  if [[ -n "$token" ]]; then
    curl_args+=(-H "Authorization: Bearer ${token}")
  fi
  if [[ -n "$body" ]]; then
    curl_args+=(-H "Content-Type: application/json" --data-binary @-)
    printf '%s' "$body" | compose "${curl_args[@]}"
  else
    compose "${curl_args[@]}"
  fi
}

# Split "body\nHTTPCODE" from curl -w. Prints body on stdout, code on fd 3 via global.
ADMIN_HTTP_CODE=""
admin_split_curl() {
  local raw="$1"
  ADMIN_HTTP_CODE="${raw##*$'\n'}"
  local body="${raw%$'\n'*}"
  if [[ "$body" == "$raw" ]]; then
    ADMIN_HTTP_CODE=""
    printf '%s' "$raw"
    return
  fi
  printf '%s' "$body"
}

admin_load_cached_token() {
  if [[ -n "${ADMIN_ACCESS_TOKEN:-}" && "${ADMIN_ACCESS_TOKEN}" != change_me ]]; then
    printf '%s' "$ADMIN_ACCESS_TOKEN"
    return 0
  fi
  if [[ -f "$ADMIN_TOKEN_FILE" ]]; then
    tr -d '[:space:]' <"$ADMIN_TOKEN_FILE"
    return 0
  fi
  return 1
}

admin_store_token() {
  local token="$1"
  mkdir -p "$(dirname "$ADMIN_TOKEN_FILE")"
  umask 077
  printf '%s\n' "$token" >"$ADMIN_TOKEN_FILE"
  chmod 600 "$ADMIN_TOKEN_FILE"
}

admin_login() {
  local user="${ADMIN_USER:-}"
  local password="${ADMIN_PASSWORD:-}"
  if [[ -z "$user" || "$user" == change_me ]]; then
    _lib_error "set ADMIN_USER in .env (the localpart created with ./scripts/create-user.sh --admin)"
    return 1
  fi
  if [[ -z "$password" || "$password" == change_me ]]; then
    password="$(admin_read_password "ADMIN_PASSWORD for ${user}: ")" || return 1
  fi
  local body raw http body_only token
  body="$(admin_json_login "$user" "$password")"
  raw="$(admin_http POST /_matrix/client/v3/login "$body" "")" || return 1
  body_only="$(admin_split_curl "$raw")"
  http="${ADMIN_HTTP_CODE}"
  if [[ "$http" != "200" ]]; then
    _lib_error "login failed HTTP ${http:-?} — is ADMIN_USER a server admin?"
    printf '%s\n' "$body_only" >&2
    return 1
  fi
  token="$(ADMIN_JSON="$body_only" python3 -c 'import json,os; print(json.loads(os.environ["ADMIN_JSON"])["access_token"])')"
  if [[ -z "$token" ]]; then
    _lib_error "login response had no access_token"
    return 1
  fi
  admin_store_token "$token"
  printf '%s' "$token"
}

admin_ensure_token() {
  if [[ "${ADMIN_DRY_RUN:-0}" == 1 ]]; then
    printf ''
    return 0
  fi
  local token=""
  token="$(admin_load_cached_token || true)"
  if [[ -n "$token" ]]; then
    printf '%s' "$token"
    return 0
  fi
  admin_login
}

admin_request() {
  local method="$1"
  local path="$2"
  local body="${3:-}"
  local token=""
  token="$(admin_ensure_token)" || return 1
  local raw body_only http
  raw="$(admin_http "$method" "$path" "$body" "$token")" || return 1
  if [[ "${ADMIN_DRY_RUN:-0}" == 1 ]]; then
    printf '%s' "$raw"
    return 0
  fi
  body_only="$(admin_split_curl "$raw")"
  http="${ADMIN_HTTP_CODE}"
  if [[ "$http" == "401" ]]; then
    token="$(admin_login)" || return 1
    raw="$(admin_http "$method" "$path" "$body" "$token")" || return 1
    body_only="$(admin_split_curl "$raw")"
    http="${ADMIN_HTTP_CODE}"
  fi
  if [[ ! "$http" =~ ^2 ]]; then
    _lib_error "HTTP ${http:-?} ${method} ${path}"
    printf '%s\n' "$body_only" | admin_pretty >&2 || printf '%s\n' "$body_only" >&2
    return 1
  fi
  if [[ -n "$body_only" ]]; then
    printf '%s\n' "$body_only" | admin_pretty
  fi
}

admin_stats_print() {
  _admin_python
  python3 -c '
import json, sys

def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)

users = load(sys.argv[1])
rooms = load(sys.argv[2])
media = load(sys.argv[3])
ver = load(sys.argv[4])
print("server_version:", ver.get("server_version", "?"))
print("users:", users.get("total", len(users.get("users") or [])))
print("rooms:", rooms.get("total_rooms", len(rooms.get("rooms") or [])))
print("media_users:", media.get("total", len(media.get("users") or [])))
print("top_media:")
rows = sorted(media.get("users") or [], key=lambda u: u.get("media_length") or 0, reverse=True)[:8]
if not rows:
    print("  (none)")
for u in rows:
    length = int(u.get("media_length") or 0)
    print("  %s  files=%s  bytes=%s" % (u.get("user_id"), u.get("media_count"), length))
print("rooms_by_size:")
for r in (rooms.get("rooms") or [])[:8]:
    enc = "e2ee" if r.get("encryption") else "plain"
    print("  %s  local=%s  %s" % (r.get("name") or r.get("room_id"), r.get("joined_local_members"), enc))
' "$1" "$2" "$3" "$4"
}
