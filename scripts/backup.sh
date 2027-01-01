#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

main() {
  require_env_file
  load_env
  require_compose

  local ts dest media_tar
  ts="$(date +%Y%m%d_%H%M%S)"
  dest="$ROOT_DIR/backups"
  mkdir -p "$dest"

  if [[ -x "$ROOT_DIR/../infra-postgres/scripts/backup.sh" ]]; then
    printf 'database dump via infra-postgres...\n'
    (cd "$ROOT_DIR/../infra-postgres" && ./scripts/backup.sh "$SYNAPSE_DB_NAME")
  else
    _lib_error "infra-postgres/scripts/backup.sh not found at ../infra-postgres"
    _lib_error "run it from that repo: ./scripts/backup.sh $SYNAPSE_DB_NAME"
  fi

  media_tar="$dest/media_${ts}.tgz"
  printf 'archiving data volume to %s\n' "$media_tar"
  docker run --rm \
    -v survival_synapse_data:/data:ro \
    -v "$dest":/backup \
    alpine:3.21 \
    tar -czf "/backup/media_${ts}.tgz" -C /data .

  find "$dest" -name 'media_*.tgz' -mtime "+${BACKUP_RETENTION_DAYS}" -delete 2>/dev/null || true
  printf 'backup done: %s and infra-postgres backups/daily/\n' "$media_tar"
}

main "$@"
