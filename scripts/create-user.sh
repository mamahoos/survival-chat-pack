#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

# Official: docker exec synapse register_new_matrix_user
# https://github.com/element-hq/synapse/blob/v1.167.1/docker/README.md

_usage() {
  cat <<EOF >&2
Usage: $SCRIPT_NAME [--admin] <username>
Creates a local account via registration_shared_secret (enable_registration stays false).
EOF
}

main() {
  local admin=()
  local username=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
    --admin)
      admin=(--admin)
      shift
      ;;
    -h | --help)
      _usage
      exit 0
      ;;
    *)
      username="$1"
      shift
      ;;
    esac
  done

  if [[ -z "$username" ]]; then
    _usage
    exit 1
  fi

  require_compose
  load_env

  local tty=(exec -T)
  if [[ -t 0 ]]; then
    tty=(exec -it)
  fi
  compose "${tty[@]}" synapse register_new_matrix_user \
    http://localhost:8008 \
    -c /data/homeserver.yaml \
    "${admin[@]}" \
    -u "$username"
}

main "$@"
