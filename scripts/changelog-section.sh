#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

usage() {
  printf 'usage: %s <version>\n' "$SCRIPT_NAME" >&2
  printf '  version: 0.2.2 (no leading v). Prints the matching CHANGELOG.md section.\n' >&2
}

main() {
  if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    return 0
  fi
  local version="${1:-}"
  if [[ -z "$version" ]]; then
    usage
    exit 1
  fi
  if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    _lib_error "version must be MAJOR.MINOR.PATCH (got '$version')"
    exit 1
  fi

  local changelog="$ROOT_DIR/CHANGELOG.md"
  if [[ ! -f "$changelog" ]]; then
    _lib_error "missing $changelog"
    exit 1
  fi

  awk -v ver="$version" '
    $0 ~ "^## \\[" ver "\\]" {
      found = 1
      print
      next
    }
    found && $0 ~ /^## / { exit }
    found { print }
    END {
      if (!found) {
        printf "changelog-section.sh: no CHANGELOG.md section for %s\n", ver > "/dev/stderr"
        exit 1
      }
    }
  ' "$changelog"
}

main "$@"
