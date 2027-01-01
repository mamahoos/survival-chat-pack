#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

_read_secret_file() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    _lib_error "missing $path — run ./scripts/bootstrap-voip.sh"
    exit 1
  fi
  # trim trailing newlines; secrets are one line
  tr -d '\n' <"$path"
}

_replace() {
  local file="$1"
  RENDER_TARGET="$file" python3 <<'PY'
import os
from pathlib import Path

path = Path(os.environ["RENDER_TARGET"])
text = path.read_text()
repls = {
    "__SYNAPSE_SERVER_NAME__": os.environ["SYNAPSE_SERVER_NAME"],
    "__PUBLIC_BASEURL__": os.environ["PUBLIC_BASEURL"],
    "__PUBLIC_BASEURL_STRIPPED__": os.environ["PUBLIC_BASEURL_STRIPPED"],
    "__SYNAPSE_DB_USER__": os.environ["SYNAPSE_DB_USER"],
    "__SYNAPSE_DB_PASSWORD__": os.environ["SYNAPSE_DB_PASSWORD"],
    "__SYNAPSE_DB_NAME__": os.environ["SYNAPSE_DB_NAME"],
    "__SYNAPSE_DB_HOST__": os.environ["SYNAPSE_DB_HOST"],
    "__MATRIX_HOST__": os.environ["MATRIX_HOST"],
    "__CHAT_HOST__": os.environ["CHAT_HOST"],
    "__RTC_HOST__": os.environ["RTC_HOST"],
    "__TURN_HOST__": os.environ["TURN_HOST"],
    "__PUBLIC_IP__": os.environ["PUBLIC_IP"],
    "__LIVEKIT_WSS_URL__": os.environ["LIVEKIT_WSS_URL"],
    "__LIVEKIT_JWT_URL__": os.environ["LIVEKIT_JWT_URL"],
    "__LIVEKIT_SECRET__": os.environ["LIVEKIT_SECRET"],
    "__TURN_SECRET__": os.environ["TURN_SECRET"],
    "__LK_AS_TOKEN__": os.environ["LK_AS_TOKEN"],
    "__LK_HS_TOKEN__": os.environ["LK_HS_TOKEN"],
}
for k, v in repls.items():
    text = text.replace(k, v)
leftover = [k for k in repls if k in text]
if leftover:
    raise SystemExit(f"unreplaced placeholders in {path}: {leftover}")
path.write_text(text)
PY
}

main() {
  require_env_file
  load_env
  require_placeholder_filled SYNAPSE_DB_PASSWORD "$SYNAPSE_DB_PASSWORD"
  require_placeholder_filled SYNAPSE_SERVER_NAME "$SYNAPSE_SERVER_NAME"
  require_placeholder_filled PUBLIC_IP "$PUBLIC_IP"

  "$SCRIPT_DIR/bootstrap-voip.sh"

  export SYNAPSE_SERVER_NAME MATRIX_HOST CHAT_HOST RTC_HOST TURN_HOST PUBLIC_IP
  export SYNAPSE_DB_USER SYNAPSE_DB_PASSWORD SYNAPSE_DB_NAME SYNAPSE_DB_HOST
  PUBLIC_BASEURL_STRIPPED="$(strip_trailing_slash "$PUBLIC_BASEURL")"
  export PUBLIC_BASEURL PUBLIC_BASEURL_STRIPPED
  LIVEKIT_WSS_URL="wss://${RTC_HOST}/livekit/sfu"
  LIVEKIT_JWT_URL="https://${RTC_HOST}/livekit/jwt"
  export LIVEKIT_WSS_URL LIVEKIT_JWT_URL
  LIVEKIT_SECRET="$(_read_secret_file "$ROOT_DIR/voip/runtime/livekit_secret")"
  TURN_SECRET="$(_read_secret_file "$ROOT_DIR/voip/runtime/turn_shared_secret")"
  LK_AS_TOKEN="$(_read_secret_file "$ROOT_DIR/voip/runtime/lk_as_token")"
  LK_HS_TOKEN="$(_read_secret_file "$ROOT_DIR/voip/runtime/lk_hs_token")"
  export LIVEKIT_SECRET TURN_SECRET LK_AS_TOKEN LK_HS_TOKEN

  mkdir -p "$ROOT_DIR/synapse/runtime" "$ROOT_DIR/element/runtime" "$ROOT_DIR/voip/runtime"

  cp "$ROOT_DIR/synapse/homeserver.yaml" "$ROOT_DIR/synapse/runtime/homeserver.yaml"
  cp "$ROOT_DIR/element/config.json" "$ROOT_DIR/element/runtime/config.json"
  cp "$ROOT_DIR/element/well-known/client.json" "$ROOT_DIR/element/runtime/client.json"
  cp "$ROOT_DIR/element/well-known/server.json" "$ROOT_DIR/element/runtime/server.json"
  cp "$ROOT_DIR/voip/livekit.yaml.tmpl" "$ROOT_DIR/voip/runtime/livekit.yaml"
  cp "$ROOT_DIR/voip/turnserver.conf.tmpl" "$ROOT_DIR/voip/runtime/turnserver.conf"
  cp "$ROOT_DIR/voip/lk-jwt-service-registration.yaml.tmpl" "$ROOT_DIR/voip/runtime/lk-jwt-service-registration.yaml"

  _replace "$ROOT_DIR/synapse/runtime/homeserver.yaml"
  _replace "$ROOT_DIR/element/runtime/config.json"
  _replace "$ROOT_DIR/element/runtime/client.json"
  _replace "$ROOT_DIR/element/runtime/server.json"
  _replace "$ROOT_DIR/voip/runtime/livekit.yaml"
  _replace "$ROOT_DIR/voip/runtime/turnserver.conf"
  _replace "$ROOT_DIR/voip/runtime/lk-jwt-service-registration.yaml"

  chmod 600 "$ROOT_DIR/synapse/runtime/homeserver.yaml"
  chmod 600 "$ROOT_DIR/voip/runtime/livekit.yaml" \
    "$ROOT_DIR/voip/runtime/turnserver.conf" \
    "$ROOT_DIR/voip/runtime/lk-jwt-service-registration.yaml"
  printf 'rendered: synapse, element, voip runtime configs\n'
}

main "$@"
