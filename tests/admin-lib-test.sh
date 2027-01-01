#!/usr/bin/env bash
# Unit tests for scripts/admin-lib.sh — no Synapse, no Docker.
set -euo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../scripts/lib.sh
source "$SCRIPT_DIR/../scripts/lib.sh"
# shellcheck source=../scripts/admin-lib.sh
source "$SCRIPT_DIR/../scripts/admin-lib.sh"

SYNAPSE_SERVER_NAME="matrix.example.com"
SCRIPT_NAME="admin-lib-test.sh"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  local got="$1"
  local want="$2"
  local label="$3"
  if [[ "$got" != "$want" ]]; then
    fail "$label: got [$got] want [$want]"
  fi
}

got="$(admin_mxid alice)"
assert_eq "$got" "@alice:matrix.example.com" "localpart"

got="$(admin_mxid Alice)"
assert_eq "$got" "@alice:matrix.example.com" "localpart folded"

got="$(admin_mxid '@alice:matrix.example.com')"
assert_eq "$got" "@alice:matrix.example.com" "full mxid"

if admin_mxid '@alice:other.example' 2>/dev/null; then
  fail "foreign MXID must be rejected"
fi

if admin_mxid 'bad name' 2>/dev/null; then
  fail "space in localpart must be rejected"
fi

got="$(admin_path_escape '@alice:matrix.example.com')"
assert_eq "$got" "%40alice%3Amatrix.example.com" "path escape"

got="$(admin_json_login alice 'p@ss"word')"
assert_eq "$got" '{"type":"m.login.password","identifier":{"type":"m.id.user","user":"alice"},"password":"p@ss\"word"}' "login json"

got="$(admin_json_reset_password 'new pw' true)"
assert_eq "$got" '{"new_password":"new pw","logout_devices":true}' "reset json logout"

got="$(admin_json_reset_password 'new pw' false)"
assert_eq "$got" '{"new_password":"new pw","logout_devices":false}' "reset json keep"

got="$(admin_json_deactivate true)"
assert_eq "$got" '{"erase":true}' "deactivate erase"

got="$(admin_json_deactivate false)"
assert_eq "$got" '{"erase":false}' "deactivate keep profile"

got="$(admin_json_delete_devices QBUAZIFURK AUIECTSRND)"
assert_eq "$got" '{"devices":["QBUAZIFURK","AUIECTSRND"]}' "delete_devices json"

got="$(admin_json_suspend true)"
assert_eq "$got" '{"suspend":true}' "suspend json"

got="$(admin_device_ids '{"devices":[{"device_id":"AAA"},{"device_id":"BBB"}],"total":2}')"
assert_eq "$got" $'AAA\nBBB' "device ids"

# Dry-run routing (no docker)
export ADMIN_DRY_RUN=1
export SYNAPSE_SERVER_NAME
dry_out="$("$SCRIPT_DIR/../scripts/admin.sh" users)"
assert_eq "$dry_out" "GET /_synapse/admin/v2/users?from=0&limit=100&guests=false" "dry users"

dry_out="$("$SCRIPT_DIR/../scripts/admin.sh" version)"
assert_eq "$dry_out" "GET /_synapse/admin/v1/server_version" "dry version"

dry_out="$("$SCRIPT_DIR/../scripts/admin.sh" rooms)"
assert_eq "$dry_out" "GET /_synapse/admin/v1/rooms?from=0&limit=100&order_by=joined_members&dir=b" "dry rooms"

dry_out="$("$SCRIPT_DIR/../scripts/admin.sh" user alice)"
assert_eq "$dry_out" "GET /_synapse/admin/v2/users/%40alice%3Amatrix.example.com" "dry user"

printf 'OK %s\n' "$SCRIPT_NAME"
