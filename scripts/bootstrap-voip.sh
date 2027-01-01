#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

_rand_hex() {
  openssl rand -hex 32
}

_write_secret() {
  local path="$1"
  if [[ -f "$path" ]]; then
    return 0
  fi
  umask 077
  _rand_hex >"$path"
  chmod 600 "$path"
  printf 'wrote %s\n' "$path"
}

main() {
  mkdir -p "$ROOT_DIR/voip/runtime"
  _write_secret "$ROOT_DIR/voip/runtime/turn_shared_secret"
  _write_secret "$ROOT_DIR/voip/runtime/livekit_secret"
  _write_secret "$ROOT_DIR/voip/runtime/lk_as_token"
  _write_secret "$ROOT_DIR/voip/runtime/lk_hs_token"
  printf 'voip secrets present in voip/runtime/\n'
}

main "$@"
