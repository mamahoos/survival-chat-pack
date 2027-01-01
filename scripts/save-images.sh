#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"
# shellcheck source=./image-list.sh
source "$SCRIPT_DIR/image-list.sh"

main() {
  local dest="${1:-$ROOT_DIR/images/survival-chat-pack-images.tar}"
  mkdir -p "$(dirname "$dest")"

  local images=()
  mapfile -t images < <(image_list)
  if [[ ${#images[@]} -eq 0 ]]; then
    _lib_error "no images in images.txt"
    exit 1
  fi

  local img
  for img in "${images[@]}"; do
    printf 'pull %s\n' "$img"
    docker pull "$img"
  done

  printf 'saving %s\n' "$dest"
  docker save -o "$dest" "${images[@]}"
  sha256sum "$dest" | tee "${dest}.sha256"
  ls -lh "$dest"
  printf 'copy this file to the VPS, then: ./scripts/load-images.sh %s\n' "$dest"
}

main "$@"
