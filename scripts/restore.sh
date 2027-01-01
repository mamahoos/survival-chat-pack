#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

_usage() {
  cat <<EOF >&2
Usage: $SCRIPT_NAME <postgres.dump> [media.tgz]

Destructive for the target database (pg_restore --clean --if-exists).
Database restore is delegated to infra-postgres/scripts/restore.sh
EOF
}

main() {
  local dump="${1:-}"
  local media="${2:-}"

  if [[ -z "$dump" ]]; then
    _usage
    exit 1
  fi

  require_env_file
  load_env
  require_compose

  if [[ ! -x "$ROOT_DIR/../infra-postgres/scripts/restore.sh" ]]; then
    _lib_error "infra-postgres/scripts/restore.sh not found"
    exit 1
  fi

  printf 'WARNING: restore replaces objects in database %s\n' "$SYNAPSE_DB_NAME"
  (cd "$ROOT_DIR/../infra-postgres" && ./scripts/restore.sh "$dump" "$SYNAPSE_DB_NAME")

  if [[ -n "$media" ]]; then
    local media_path="$media"
    [[ "$media" == /* ]] || media_path="$ROOT_DIR/backups/$media"
    if [[ ! -f "$media_path" ]]; then
      _lib_error "media archive not found: $media_path"
      exit 1
    fi
    compose stop synapse || true
    docker run --rm \
      -v survival_synapse_data:/data \
      -v "$(dirname "$media_path")":/backup:ro \
      alpine:3.21 \
      tar -xzf "/backup/$(basename "$media_path")" -C /data
    compose start synapse
  fi

  printf 'restore completed\n'
}

main "$@"
