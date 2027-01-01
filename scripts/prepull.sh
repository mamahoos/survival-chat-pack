#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"
# shellcheck source=./image-list.sh
source "$SCRIPT_DIR/image-list.sh"

main() {
  local img
  mapfile -t images < <(image_list)
  for img in "${images[@]}"; do
    printf 'pull %s\n' "$img"
    docker pull "$img"
  done
  printf 'images pulled. During an outage, only compose up is needed.\n'
}

main "$@"
