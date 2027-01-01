#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

main() {
  local src="${1:-$ROOT_DIR/images/survival-chat-pack-images.tar}"
  if [[ ! -f "$src" ]]; then
    _lib_error "missing $src — run ./scripts/save-images.sh while registries are reachable"
    exit 1
  fi
  if [[ -f "${src}.sha256" ]]; then
    (cd "$(dirname "$src")" && sha256sum -c "$(basename "$src").sha256")
  fi
  docker load -i "$src"
  printf 'images loaded. Do not compose pull during an outage. Use docker compose up -d.\n'
}

main "$@"
