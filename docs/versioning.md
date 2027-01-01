# Versioning, tags, CI, releases

## Release vs Packages

| GitHub thing | This repo |
|---|---|
| **Release** | The pack. Tag `vX.Y.Z` → tarball + `SHA256SUMS`. Download this. |
| **Packages** (GHCR / npm) | Unused. No image is built here; Synapse and Element stay upstream images. |

A GitHub Release is a versioned snapshot. GitHub Packages is a registry for containers and language libraries. This pack is the former.

## Clone

```bash
git clone --recurse-submodules git@github.com:mamahoos/survival-chat-pack.git
# existing clone:
git submodule update --init --recursive
```

`infra/traefik` and `infra/postgres` are **git submodules** pinned to a commit. Updating them is a deliberate commit in this repo, not `latest`.

```bash
git -C infra/traefik fetch && git -C infra/traefik checkout <commit>
git add infra/traefik
git commit -m "chore: bump infra/traefik"
```

## Tags

Immutable SemVer: `vMAJOR.MINOR.PATCH`. Changelog: `CHANGELOG.md`.

| Tag | Meaning |
|---|---|
| `v0.1.0` | First pack (Synapse + Element), no submodules in-tree |
| `v0.2.0` | Submodules + CI |
| `v0.2.1` | Drop broken Telegram notify caller |
| `v0.2.2` | Pack script, checksums, changelog-driven Release notes |
| `v0.3.0` | coturn + LiveKit MatrixRTC |
| `v0.4.0` | Outage runbook, Arvan cookbook, image save/load |
| `v0.5.0` | Offline admin CLI (password, sessions, stats) |

Cut a release from a clean `main` after `CHANGELOG.md` has a `## [X.Y.Z]` section:

```bash
git tag -a v0.2.2 -m "v0.2.2: checksummed pack artifact"
git push origin v0.2.2
```

Pushing `v*` runs CI via `release.yml`, then creates a **GitHub Release** with:

- `survival-chat-pack-<tag>.tar.gz` — source + submodule trees, no `.env`
- `SHA256SUMS`
- notes copied from `CHANGELOG.md`

Build the same tarball locally:

```bash
./scripts/pack.sh v0.2.2
```

Telegram notify is **not** enabled: `mamahoos/github-workflows` is private and a caller workflow fails at graph-load if Actions access is not granted, even when the job is skipped.

## CI

| Workflow | When | What |
|---|---|---|
| `ci.yml` | PR and push to `main` | actionlint, shellcheck, `compose config`, ansible syntax, render, pack dry-run |
| `release.yml` | tag `v*` | same validate, then GitHub Release |

Branch protection is unavailable on a private repo without GitHub Pro. CI still runs; merge is not auto-blocked.

Dependabot opens weekly PRs for GitHub Actions and submodule pins. Image tags live in `.env.example` / `compose.yaml`; Dependabot's docker ecosystem needs a Dockerfile and does not apply.
