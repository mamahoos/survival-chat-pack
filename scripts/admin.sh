#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./admin-lib.sh
source "$SCRIPT_DIR/admin-lib.sh"

usage() {
  cat <<EOF
Usage: $SCRIPT_NAME [--yes] <command> [args]

Offline operator CLI. Talks to Synapse Admin API inside the container
(/_synapse/admin is not on Traefik). Needs a server-admin account.

Users
  users                         List local accounts
  user <name>                   Show one account
  create [--admin] <name>       Create (interactive; same as create-user.sh)
  password <name>               Reset password (logs out all devices)
  logout <name>                 Delete every device / session
  devices <name>                List devices
  whois <name>                  IPs and client sessions
  deactivate <name> [--erase]   Disable account (not a hard DB delete)
  suspend|unsuspend <name>      Block / unblock sending
  allow-crypto-reset <name>     Allow replacing cross-signing without extra auth

Server
  stats                         Version, user/room counts, media, rooms
  rooms                         List rooms (most local members first)
  version                       Synapse version

Auth (pick one)
  ADMIN_USER + ADMIN_PASSWORD in .env
  ADMIN_ACCESS_TOKEN in .env
  Cached token: synapse/runtime/admin.token (gitignored)

Flags
  --yes                  skip "type YES" on logout / deactivate / suspend
  --keep-sessions        password reset without logging devices out
  --password-from-stdin  read the new / admin password from stdin
  --erase                GDPR-erase profile on deactivate
  --admin                create as server admin

Stuck verification ("account looks lost")
  1. $SCRIPT_NAME devices <name>
  2. $SCRIPT_NAME logout <name> --yes
  3. $SCRIPT_NAME allow-crypto-reset <name>
  4. They log in again on the new device only. Old E2EE history stays
     unreadable without the recovery key — that is Matrix, not a bug.

Sources
  https://element-hq.github.io/synapse/v1.167/admin_api/user_admin_api.html
  https://element-hq.github.io/synapse/v1.167/admin_api/statistics.html
  https://element-hq.github.io/synapse/v1.167/admin_api/rooms.html
EOF
}

cmd_users() {
  admin_request GET "/_synapse/admin/v2/users?from=0&limit=100&guests=false"
}

cmd_user() {
  local mxid path
  mxid="$(admin_mxid "${1:-}")"
  path="/_synapse/admin/v2/users/$(admin_path_escape "$mxid")"
  admin_request GET "$path"
}

cmd_create() {
  if [[ "${ADMIN_DRY_RUN:-0}" == 1 ]]; then
    printf 'create-user.sh %s\n' "$*"
    return 0
  fi
  "$SCRIPT_DIR/create-user.sh" "$@"
}

cmd_password() {
  local mxid path body pw logout="true"
  mxid="$(admin_mxid "${1:-}")"
  if [[ "${ADMIN_KEEP_SESSIONS:-0}" == 1 ]]; then
    logout="false"
  fi
  pw="$(admin_read_password "new password for ${mxid}: ")"
  path="/_synapse/admin/v1/reset_password/$(admin_path_escape "$mxid")"
  body="$(admin_json_reset_password "$pw" "$logout")"
  admin_request POST "$path" "$body"
}

cmd_devices() {
  local mxid path
  mxid="$(admin_mxid "${1:-}")"
  path="/_synapse/admin/v2/users/$(admin_path_escape "$mxid")/devices"
  admin_request GET "$path"
}

cmd_logout() {
  local mxid path raw ids body
  mxid="$(admin_mxid "${1:-}")"
  admin_confirm_yes
  if [[ "${ADMIN_DRY_RUN:-0}" == 1 ]]; then
    printf 'POST /_synapse/admin/v2/users/%s/delete_devices\n' "$(admin_path_escape "$mxid")"
    return 0
  fi
  path="/_synapse/admin/v2/users/$(admin_path_escape "$mxid")/devices"
  raw="$(admin_request GET "$path")"
  ids="$(printf '%s' "$raw" | admin_device_ids)"
  if [[ -z "$ids" ]]; then
    printf 'no devices for %s\n' "$mxid"
    return 0
  fi
  # shellcheck disable=SC2086
  body="$(admin_json_delete_devices $ids)"
  path="/_synapse/admin/v2/users/$(admin_path_escape "$mxid")/delete_devices"
  admin_request POST "$path" "$body"
  printf 'logged out devices for %s\n' "$mxid"
}

cmd_whois() {
  local mxid path
  mxid="$(admin_mxid "${1:-}")"
  path="/_synapse/admin/v1/whois/$(admin_path_escape "$mxid")"
  admin_request GET "$path"
}

cmd_deactivate() {
  local mxid path body erase="false"
  mxid="$(admin_mxid "${1:-}")"
  if [[ "${ADMIN_ERASE:-0}" == 1 ]]; then
    erase="true"
  fi
  admin_confirm_yes
  path="/_synapse/admin/v1/deactivate/$(admin_path_escape "$mxid")"
  body="$(admin_json_deactivate "$erase")"
  admin_request POST "$path" "$body"
}

cmd_suspend() {
  local want="$1"
  local mxid path body
  mxid="$(admin_mxid "${2:-}")"
  admin_confirm_yes
  path="/_synapse/admin/v1/suspend/$(admin_path_escape "$mxid")"
  body="$(admin_json_suspend "$want")"
  admin_request PUT "$path" "$body"
}

cmd_allow_crypto_reset() {
  local mxid path
  mxid="$(admin_mxid "${1:-}")"
  path="/_synapse/admin/v1/users/$(admin_path_escape "$mxid")/_allow_cross_signing_replacement_without_uia"
  admin_request POST "$path" "{}"
}

cmd_rooms() {
  admin_request GET "/_synapse/admin/v1/rooms?from=0&limit=100&order_by=joined_members&dir=b"
}

cmd_version() {
  admin_request GET "/_synapse/admin/v1/server_version"
}

cmd_stats() {
  if [[ "${ADMIN_DRY_RUN:-0}" == 1 ]]; then
    printf 'GET /_synapse/admin/v1/server_version\n'
    printf 'GET /_synapse/admin/v2/users?from=0&limit=1&guests=false\n'
    printf 'GET /_synapse/admin/v1/rooms?from=0&limit=100&order_by=joined_members&dir=b\n'
    printf 'GET /_synapse/admin/v1/statistics/users/media?from=0&limit=100&order_by=media_length&dir=b\n'
    return 0
  fi
  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  admin_request GET "/_synapse/admin/v2/users?from=0&limit=1&guests=false" >"$tmp/users.json"
  admin_request GET "/_synapse/admin/v1/rooms?from=0&limit=100&order_by=joined_members&dir=b" >"$tmp/rooms.json"
  admin_request GET "/_synapse/admin/v1/statistics/users/media?from=0&limit=100&order_by=media_length&dir=b" >"$tmp/media.json"
  admin_request GET "/_synapse/admin/v1/server_version" >"$tmp/version.json"
  admin_stats_print "$tmp/users.json" "$tmp/rooms.json" "$tmp/media.json" "$tmp/version.json"
}

main() {
  local create_admin=()
  local positional=()

  ADMIN_YES=0
  ADMIN_KEEP_SESSIONS=0
  ADMIN_PASSWORD_FROM_STDIN=0
  ADMIN_ERASE=0

  while [[ $# -gt 0 ]]; do
    case "$1" in
    -h | --help | help)
      usage
      exit 0
      ;;
    --yes | -y)
      ADMIN_YES=1
      shift
      ;;
    --keep-sessions)
      ADMIN_KEEP_SESSIONS=1
      shift
      ;;
    --password-from-stdin)
      ADMIN_PASSWORD_FROM_STDIN=1
      shift
      ;;
    --erase)
      ADMIN_ERASE=1
      shift
      ;;
    --admin)
      create_admin=(--admin)
      shift
      ;;
    --)
      shift
      positional+=("$@")
      break
      ;;
    -*)
      _lib_error "unknown flag $1"
      usage
      exit 1
      ;;
    *)
      positional+=("$1")
      shift
      ;;
    esac
  done

  if [[ "${ADMIN_DRY_RUN:-0}" != 1 ]]; then
    load_env
  else
    SYNAPSE_SERVER_NAME="${SYNAPSE_SERVER_NAME:-matrix.example.com}"
  fi

  if [[ ${#positional[@]} -eq 0 ]]; then
    usage
    exit 1
  fi

  local cmd="${positional[0]}"
  local args=("${positional[@]:1}")

  case "$cmd" in
  users | list)
    cmd_users
    ;;
  user | show)
    cmd_user "${args[0]:-}"
    ;;
  create | add)
    cmd_create "${create_admin[@]}" "${args[@]}"
    ;;
  password | passwd | reset-password)
    cmd_password "${args[0]:-}"
    ;;
  logout | logout-all | kick-sessions)
    cmd_logout "${args[0]:-}"
    ;;
  devices)
    cmd_devices "${args[0]:-}"
    ;;
  whois | sessions)
    cmd_whois "${args[0]:-}"
    ;;
  deactivate | delete)
    cmd_deactivate "${args[0]:-}"
    ;;
  suspend)
    cmd_suspend true "${args[0]:-}"
    ;;
  unsuspend)
    cmd_suspend false "${args[0]:-}"
    ;;
  allow-crypto-reset | crypto-reset)
    cmd_allow_crypto_reset "${args[0]:-}"
    ;;
  rooms)
    cmd_rooms
    ;;
  version)
    cmd_version
    ;;
  stats | status)
    cmd_stats
    ;;
  *)
    _lib_error "unknown command '$cmd'"
    usage
    exit 1
    ;;
  esac
}

main "$@"
