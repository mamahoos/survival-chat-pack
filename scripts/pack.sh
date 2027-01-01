#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

usage() {
  printf 'usage: %s <version>\n' "$SCRIPT_NAME" >&2
  printf '  version: tag (v0.2.2) or a CI label (ci). Becomes the tarball suffix.\n' >&2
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
  if [[ ! "$version" =~ ^[A-Za-z0-9._+-]+$ ]]; then
    _lib_error "invalid version '$version'"
    exit 1
  fi

  if [[ ! -f "$ROOT_DIR/infra/traefik/compose.yaml" ]]; then
    _lib_error "missing infra/traefik (git submodule update --init --recursive)"
    exit 1
  fi
  if [[ ! -f "$ROOT_DIR/infra/postgres/compose.yaml" ]]; then
    _lib_error "missing infra/postgres (git submodule update --init --recursive)"
    exit 1
  fi

  local dist="$ROOT_DIR/dist"
  local name="survival-chat-pack-${version}"
  local tarball="$dist/${name}.tar.gz"
  mkdir -p "$dist"
  rm -f "$tarball" "$dist/SHA256SUMS"

  local tar_opts=(
    --sort=name
    --owner=0
    --group=0
    --numeric-owner
    --exclude-vcs
    --exclude='./dist'
    --exclude='./graphify-out'
    --exclude='./backups/*.tgz'
    --exclude='./backups/*.tar'
    --exclude='./backups/*.dump'
    --exclude='./.env'
    --exclude='./synapse/runtime/homeserver.yaml'
    --exclude='./element/runtime/*.json'
    --exclude='./voip/runtime/*'
  )
  local epoch=""
  if epoch="$(git -C "$ROOT_DIR" log -1 --format=%ct 2>/dev/null)" && [[ -n "$epoch" ]]; then
    tar_opts+=(--mtime="@${epoch}")
  fi

  tar "${tar_opts[@]}" -C "$ROOT_DIR" -czf "$tarball" .
  printf 'wrote %s\n' "$tarball"

  local listing
  listing="$(tar -tzf "$tarball")"
  _require_member "$listing" './infra/traefik/compose.yaml'
  _require_member "$listing" './infra/postgres/compose.yaml'
  _require_member "$listing" './compose.yaml'
  _require_member "$listing" './.env.example'
  _require_member "$listing" './voip/livekit.yaml.tmpl'
  _require_member "$listing" './images.txt'
  _require_member "$listing" './docs/outage.md'
  _require_member "$listing" './docs/admin.md'
  _require_member "$listing" './scripts/admin.sh'
  _forbid_member "$listing" './.env'
  _forbid_member "$listing" './synapse/runtime/homeserver.yaml'
  _forbid_member "$listing" './voip/runtime/turn_shared_secret'
  _forbid_member "$listing" './voip/runtime/livekit_secret'

  (
    cd "$dist"
    sha256sum "${name}.tar.gz" > SHA256SUMS
    sha256sum -c SHA256SUMS
  )
  printf 'wrote %s\n' "$dist/SHA256SUMS"
}

_require_member() {
  local listing="$1"
  local path="$2"
  if ! printf '%s\n' "$listing" | grep -qxF "$path"; then
    _lib_error "tarball missing $path"
    exit 1
  fi
}

_forbid_member() {
  local listing="$1"
  local path="$2"
  if printf '%s\n' "$listing" | grep -qxF "$path"; then
    _lib_error "tarball must not contain $path"
    exit 1
  fi
}

main "$@"
