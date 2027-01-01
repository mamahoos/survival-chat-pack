# Changelog

All notable changes to this pack are documented here.

The downloadable artifact is a **GitHub Release** tarball (`survival-chat-pack-vX.Y.Z.tar.gz` + `SHA256SUMS`). GitHub Packages / GHCR is unused: this repo has no container image of its own.

## [Unreleased]

## [0.5.0] - 2027-01-02

### Added

- Offline operator CLI `./scripts/admin.sh`: password reset, logout-all devices, create/deactivate, stats/rooms, stuck-verification helpers.
- `docs/admin.md` plus an offline Admin API path sheet.

## [0.4.0] - 2027-01-01

### Added

- Outage runbook (`docs/outage.md`) and ArvanCloud CDN cookbook (`docs/arvan-cdn.md`).
- `images.txt` plus `prepull` / `save-images` / `load-images` for an air-gapped Docker load.

## [0.3.0] - 2027-01-01

### Added

- Voice/video: coturn (legacy 1:1 TURN) and LiveKit + lk-jwt-service (Element Call / MatrixRTC).
- Hosts `rtc.*` (WSS) and `turn.*` (UDP to origin). Secrets via `scripts/bootstrap-voip.sh`.

### Fixed

- Dropped Dependabot `docker` updates. That ecosystem requires a Dockerfile; this pack has none.

## [0.2.2] - 2027-01-01

### Added

- `scripts/pack.sh` builds a reproducible tarball with submodule trees and `SHA256SUMS`.
- CI dry-runs the pack on every PR and `main` push.
- Release notes on `v*` tags come from this file, not a raw commit dump.
- `actionlint` on workflow YAML.
- Dependabot for GitHub Actions, Compose images, and git submodules.

### Fixed

- Documented that GitHub Packages is not the distribution channel for this pack.

## [0.2.1] - 2027-01-01

### Removed

- Telegram notify caller. Private reusable workflows fail at graph-load even when the job is skipped.

## [0.2.0] - 2027-01-01

### Added

- Git submodules `infra/traefik` and `infra/postgres`.
- CI: shellcheck, `compose config`, Ansible syntax, render from `.env.example`.
- GitHub Release tarball on `v*` tags.

## [0.1.0] - 2027-01-01

### Added

- Synapse + Element Web compose pack, scripts, Ansible, and offline Synapse option catalog.
