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
  compose pull
  docker pull "alpine:3.21"
  printf 'images pulled. During an outage, only compose up is needed.\n'
}

main "$@"
