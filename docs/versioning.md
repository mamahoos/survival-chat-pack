# Versioning, tags, CI, releases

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

Immutable SemVer: `vMAJOR.MINOR.PATCH`.

| Tag | Meaning |
|---|---|
| `v0.1.0` | First pack (Synapse + Element), no submodules in-tree |
| `v0.2.0` | Submodules + CI + GitHub Release |

Cut a release from a clean `main`:

```bash
git tag -a v0.2.0 -m "v0.2.0: submodules and CI"
git push origin main
git push origin v0.2.0
```

Pushing `v*` runs CI via `release.yml`, then creates a **GitHub Release** with `survival-chat-pack-<tag>.tar.gz` (source + submodule trees, no `.env`).

That tarball is the pack artifact. This repo has no container image, so it is not published to GHCR (the reusable `docker-build-push` workflow does not apply).

## CI

| Workflow | When | What |
|---|---|---|
| `ci.yml` | PR and push to `main` | shellcheck, `compose config`, ansible syntax, render |
| `release.yml` | tag `v*` | same validate, then GitHub Release + tarball |

Telegram notify is **not** enabled here: `mamahoos/github-workflows` is private and a caller workflow fails at graph-load if Actions access is not granted, even when the job is skipped. To enable it later, copy the caller from that repo’s README after Settings → Actions → Access on `github-workflows`.
