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
  "$SCRIPT_DIR/render-config.sh"
  "$SCRIPT_DIR/bootstrap-keys.sh"
  "$SCRIPT_DIR/bootstrap-db.sh"
  compose up -d
  "$SCRIPT_DIR/validate-config.sh"
}

main "$@"
