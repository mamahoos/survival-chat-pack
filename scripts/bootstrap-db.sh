#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

# Official: createdb --encoding=UTF8 --locale=C --template=template0 --owner=...
# https://element-hq.github.io/synapse/latest/postgres.html

main() {
  require_env_file
  load_env
  require_placeholder_filled SYNAPSE_DB_PASSWORD "$SYNAPSE_DB_PASSWORD"
  validate_identifier "$SYNAPSE_DB_USER" "SYNAPSE_DB_USER"
  validate_identifier "$SYNAPSE_DB_NAME" "SYNAPSE_DB_NAME"
  validate_identifier "$POSTGRES_ADMIN_USER" "POSTGRES_ADMIN_USER"

  if ! docker exec infra-postgres pg_isready -U "$POSTGRES_ADMIN_USER" >/dev/null 2>&1; then
    _lib_error "infra-postgres is not ready (container infra-postgres, user $POSTGRES_ADMIN_USER)"
    exit 1
  fi

  role_exists="$(docker exec -i infra-postgres psql -U "$POSTGRES_ADMIN_USER" -d postgres -tAc \
    "SELECT 1 FROM pg_roles WHERE rolname = '${SYNAPSE_DB_USER}'")"

  if [[ "$role_exists" != "1" ]]; then
    SYNAPSE_DB_USER="$SYNAPSE_DB_USER" SYNAPSE_DB_PASSWORD="$SYNAPSE_DB_PASSWORD" python3 - <<'PY' \
      | docker exec -i infra-postgres psql -U "$POSTGRES_ADMIN_USER" -d postgres -v ON_ERROR_STOP=1
import os
user = os.environ["SYNAPSE_DB_USER"]
password = os.environ["SYNAPSE_DB_PASSWORD"]
tag = "PW"
while tag in password:
    tag += "X"
print("CREATE ROLE %s WITH LOGIN PASSWORD $%s$%s$%s$;" % (user, tag, password, tag))
PY
  fi

  db_exists="$(docker exec -i infra-postgres psql -U "$POSTGRES_ADMIN_USER" -d postgres -tAc \
    "SELECT 1 FROM pg_database WHERE datname = '${SYNAPSE_DB_NAME}'")"

  if [[ "$db_exists" != "1" ]]; then
    docker exec -i infra-postgres psql -U "$POSTGRES_ADMIN_USER" -d postgres -v ON_ERROR_STOP=1 <<EOSQL
CREATE DATABASE ${SYNAPSE_DB_NAME}
  WITH OWNER ${SYNAPSE_DB_USER}
  ENCODING 'UTF8'
  LC_COLLATE 'C'
  LC_CTYPE 'C'
  TEMPLATE template0;
EOSQL
  fi

  docker exec -i infra-postgres psql -U "$POSTGRES_ADMIN_USER" -d "$SYNAPSE_DB_NAME" -v ON_ERROR_STOP=1 <<EOSQL
ALTER DATABASE ${SYNAPSE_DB_NAME} OWNER TO ${SYNAPSE_DB_USER};
ALTER DATABASE ${SYNAPSE_DB_NAME} SET statement_timeout = 0;
ALTER DATABASE ${SYNAPSE_DB_NAME} SET idle_in_transaction_session_timeout = 0;
GRANT ALL ON DATABASE ${SYNAPSE_DB_NAME} TO ${SYNAPSE_DB_USER};
EOSQL

  printf "database '%s' owner '%s' ready (UTF8/C)\n" "$SYNAPSE_DB_NAME" "$SYNAPSE_DB_USER"
}

main "$@"
