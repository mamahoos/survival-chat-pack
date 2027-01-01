#!/usr/bin/env bash
set -euo pipefail

readonly LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ROOT_DIR="$(cd "$LIB_DIR/.." && pwd)"

COMPOSE_FILE="$ROOT_DIR/compose.yaml"
DOCKER_COMPOSE_CMD=()

_lib_error() {
  printf '[%s] %s\n' "${SCRIPT_NAME:-lib.sh}" "$*" >&2
}

load_env() {
  if [[ -f "$ROOT_DIR/.env" ]]; then
    set -a
    # shellcheck disable=SC1091
    source "$ROOT_DIR/.env"
    set +a
  fi

  SYNAPSE_VERSION="${SYNAPSE_VERSION:-v1.167.1}"
  ELEMENT_VERSION="${ELEMENT_VERSION:-v1.12.38}"
  LIVEKIT_VERSION="${LIVEKIT_VERSION:-v1.14.1}"
  LK_JWT_VERSION="${LK_JWT_VERSION:-0.11.0}"
  COTURN_VERSION="${COTURN_VERSION:-4.6.2}"
  TZ="${TZ:-UTC}"
  CHAT_HOST="${CHAT_HOST:-chat.example.com}"
  MATRIX_HOST="${MATRIX_HOST:-matrix.example.com}"
  RTC_HOST="${RTC_HOST:-rtc.example.com}"
  TURN_HOST="${TURN_HOST:-turn.example.com}"
  PUBLIC_IP="${PUBLIC_IP:-}"
  SYNAPSE_SERVER_NAME="${SYNAPSE_SERVER_NAME:-matrix.example.com}"
  PUBLIC_BASEURL="${PUBLIC_BASEURL:-https://matrix.example.com/}"
  SYNAPSE_DB_HOST="${SYNAPSE_DB_HOST:-infra-postgres}"
  SYNAPSE_DB_NAME="${SYNAPSE_DB_NAME:-synapse}"
  SYNAPSE_DB_USER="${SYNAPSE_DB_USER:-synapse_user}"
  SYNAPSE_DB_PASSWORD="${SYNAPSE_DB_PASSWORD:-}"
  POSTGRES_ADMIN_USER="${POSTGRES_ADMIN_USER:-postgres}"
  BACKUP_RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-14}"
}

require_env_file() {
  if [[ ! -f "$ROOT_DIR/.env" ]]; then
    _lib_error "missing .env — copy .env.example and fill it in"
    exit 1
  fi
}

require_compose() {
  if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    DOCKER_COMPOSE_CMD=(docker compose)
  elif command -v docker-compose >/dev/null 2>&1; then
    DOCKER_COMPOSE_CMD=(docker-compose)
  else
    _lib_error "neither 'docker compose' nor 'docker-compose' is available"
    exit 1
  fi

  if [[ ! -f "$COMPOSE_FILE" ]]; then
    _lib_error "compose file not found at $COMPOSE_FILE"
    exit 1
  fi
}

compose() {
  "${DOCKER_COMPOSE_CMD[@]}" -f "$COMPOSE_FILE" "$@"
}

require_placeholder_filled() {
  local name="$1"
  local value="$2"
  if [[ -z "$value" || "$value" == change_me ]]; then
    _lib_error "set $name in .env"
    exit 1
  fi
}

validate_identifier() {
  local name="$1"
  local label="${2:-identifier}"
  if [[ ! "$name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
    _lib_error "invalid $label '$name' (use [a-zA-Z_][a-zA-Z0-9_]*)"
    exit 1
  fi
}

strip_trailing_slash() {
  local s="$1"
  s="${s%/}"
  printf '%s' "$s"
}

# Prefer the in-repo submodule; fall back to a sibling clone.
infra_postgres_root() {
  if [[ -x "$ROOT_DIR/infra/postgres/scripts/backup.sh" ]]; then
    printf '%s\n' "$ROOT_DIR/infra/postgres"
    return 0
  fi
  if [[ -x "$ROOT_DIR/../infra-postgres/scripts/backup.sh" ]]; then
    printf '%s\n' "$ROOT_DIR/../infra-postgres"
    return 0
  fi
  return 1
}
