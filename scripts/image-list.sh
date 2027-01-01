#!/usr/bin/env bash
# Source after lib.sh, or run as a CLI to print images.txt.
set -euo pipefail

image_list() {
  local root="${ROOT_DIR:-}"
  if [[ -z "$root" ]]; then
    root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  fi
  local file="$root/images.txt"
  if [[ ! -f "$file" ]]; then
    printf 'image-list.sh: missing %s\n' "$file" >&2
    return 1
  fi
  grep -E -v '^[[:space:]]*(#|$)' "$file"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  image_list
fi
