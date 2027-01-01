#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

_ok() { printf 'OK: %s\n' "$*"; }
_skip() { printf 'SKIP: %s\n' "$*"; }

main() {
  load_env
  require_compose

  printf 'Checking compose file...\n'
  compose config >/dev/null
  _ok 'compose config'

  if [[ -f "$ROOT_DIR/.env" ]]; then
    require_placeholder_filled SYNAPSE_DB_PASSWORD "$SYNAPSE_DB_PASSWORD"
    "$SCRIPT_DIR/render-config.sh"
    _ok 'render-config'
    if grep -q '__SYNAPSE_SERVER_NAME__' "$ROOT_DIR/synapse/runtime/homeserver.yaml"; then
      _lib_error 'placeholder left in rendered homeserver.yaml'
      exit 1
    fi
    _ok 'no leftover placeholders'
    if [[ ! -s "$ROOT_DIR/voip/runtime/livekit.yaml" ]]; then
      _lib_error 'missing voip/runtime/livekit.yaml — run ./scripts/render-config.sh'
      exit 1
    fi
    _ok 'voip runtime configs'
  else
    _skip '.env missing (copy .env.example)'
  fi

  if command -v ansible-playbook >/dev/null 2>&1; then
    ansible-playbook --syntax-check -i "$ROOT_DIR/ansible/inventory.ini.example" "$ROOT_DIR/ansible/deploy.yml"
    ansible-playbook --syntax-check -i "$ROOT_DIR/ansible/inventory.ini.example" "$ROOT_DIR/ansible/prepull.yml"
    _ok 'ansible syntax'
  else
    _skip 'ansible-playbook not installed'
  fi

  if compose ps --status running --services 2>/dev/null | grep -qx synapse; then
    compose exec -T synapse curl -fSs http://localhost:8008/health >/dev/null
    _ok 'synapse /health'
  else
    _skip 'synapse not running'
  fi

  printf 'All checks passed.\n'
}

main "$@"
