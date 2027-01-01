#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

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

  export SYNAPSE_SERVER_NAME MATRIX_HOST CHAT_HOST
  export SYNAPSE_DB_USER SYNAPSE_DB_PASSWORD SYNAPSE_DB_NAME SYNAPSE_DB_HOST
  PUBLIC_BASEURL_STRIPPED="$(strip_trailing_slash "$PUBLIC_BASEURL")"
  export PUBLIC_BASEURL PUBLIC_BASEURL_STRIPPED

  mkdir -p "$ROOT_DIR/synapse/runtime" "$ROOT_DIR/element/runtime"

  cp "$ROOT_DIR/synapse/homeserver.yaml" "$ROOT_DIR/synapse/runtime/homeserver.yaml"
  cp "$ROOT_DIR/element/config.json" "$ROOT_DIR/element/runtime/config.json"
  cp "$ROOT_DIR/element/well-known/client.json" "$ROOT_DIR/element/runtime/client.json"
  cp "$ROOT_DIR/element/well-known/server.json" "$ROOT_DIR/element/runtime/server.json"

  _replace "$ROOT_DIR/synapse/runtime/homeserver.yaml"
  _replace "$ROOT_DIR/element/runtime/config.json"
  _replace "$ROOT_DIR/element/runtime/client.json"
  _replace "$ROOT_DIR/element/runtime/server.json"

  chmod 600 "$ROOT_DIR/synapse/runtime/homeserver.yaml"
  printf 'rendered: synapse/runtime/homeserver.yaml element/runtime/{config,client,server}.json\n'
}

main "$@"
