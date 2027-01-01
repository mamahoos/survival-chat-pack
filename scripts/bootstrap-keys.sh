#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

_rand_secret() {
  python3 -c 'import secrets; print(secrets.token_urlsafe(48))'
}

main() {
  require_env_file
  load_env
  require_compose

  # Ensure the named volume exists and generate the signing key via official `generate`.
  # We keep only the signing key; our rendered homeserver.yaml replaces the generated yaml.
  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT

  if ! docker volume inspect survival_synapse_data >/dev/null 2>&1; then
    docker volume create survival_synapse_data >/dev/null
  fi

  local key_name="${SYNAPSE_SERVER_NAME}.signing.key"
  if ! docker run --rm -v survival_synapse_data:/data alpine:3.21 test -f "/data/${key_name}"; then
    printf 'generating signing key with official synapse generate...\n'
    docker run --rm \
      -e SYNAPSE_SERVER_NAME="$SYNAPSE_SERVER_NAME" \
      -e SYNAPSE_REPORT_STATS=no \
      -v "$tmp":/data \
      "matrixdotorg/synapse:${SYNAPSE_VERSION}" generate
    docker run --rm \
      -v "$tmp":/src \
      -v survival_synapse_data:/data \
      alpine:3.21 \
      sh -c "cp /src/${key_name} /data/${key_name} && chown 991:991 /data/${key_name} && chmod 640 /data/${key_name}"
  fi

  for secret_file in registration_shared_secret macaroon_secret_key form_secret; do
    if ! docker run --rm -v survival_synapse_data:/data alpine:3.21 test -f "/data/${secret_file}"; then
      local value
      value="$(_rand_secret)"
      docker run --rm -v survival_synapse_data:/data alpine:3.21 \
        sh -c "printf '%s\n' '$value' > /data/${secret_file} && chown 991:991 /data/${secret_file} && chmod 600 /data/${secret_file}"
      printf 'wrote /data/%s in volume survival_synapse_data\n' "$secret_file"
    fi
  done

  printf 'signing key and secret files present in volume survival_synapse_data\n'
}

main "$@"
