#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

main() {
  local tail_lines="${1:-100}"
  require_compose
  load_env
  compose logs --tail="$tail_lines" -f
}

main "$@"
