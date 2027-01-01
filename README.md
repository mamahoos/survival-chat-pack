# survival-chat-pack

**If the internet is cut, open [docs/outage.md](docs/outage.md) first.**

Self-hosted Matrix pack: **Synapse** + **Element Web** + **coturn** + **LiveKit**, meant to sit next to existing Traefik and PostgreSQL stacks.

TLS terminates in front of the origin (ArvanCloud CDN). This pack speaks HTTP to Traefik on port 80 and must not redirect 80 to 443.

## What this repo is

- Compose stack: `synapse` + `element` + `livekit` + `lk-jwt` + `coturn`
- `.env` for hosts, versions, database password
- `synapse/homeserver.yaml` — live settings plus a **commented catalog of every Synapse option** from official v1.167.1 docs (readable without the internet)
- Element config + an offline hint sheet (`element/config.guide.md`)
- Scripts: render, bootstrap DB/keys, create user, backup/restore, pre-pull, validate
- Thin Ansible: `deploy.yml`, `prepull.yml`
- Git submodules: `infra/traefik`, `infra/postgres`
- CI on `main` / PRs; the **pack** is a GitHub Release tarball on `v*` tags (not GHCR)

## What this repo is not

- Not a fork of Traefik or PostgreSQL — those stay independent; this repo **pins** them
- Not federation (closed homeserver)
- VoIP media is UDP on the origin; it does not go through the CDN — [docs/voip.md](docs/voip.md)
- Not an account-request portal (create users with `./scripts/create-user.sh`)

## Layout

```
compose.yaml
.env.example
infra/traefik/     # submodule mamahoos/infra-traefik
infra/postgres/    # submodule mamahoos/infra-postgres
element/
synapse/
voip/
scripts/
ansible/
docs/
```

## Quick start

```bash
git clone --recurse-submodules git@github.com:mamahoos/survival-chat-pack.git
cd survival-chat-pack
cp .env.example .env   # hosts + SYNAPSE_DB_PASSWORD
```

Then [docs/deploy.md](docs/deploy.md). Tags, CI, Release vs Packages: [docs/versioning.md](docs/versioning.md). Changelog: [CHANGELOG.md](CHANGELOG.md).

## Documentation

- [Outage kit](docs/outage.md) — start here if you are alone
- [Admin CLI](docs/admin.md) — password reset, logout-all, stats (offline)
- [Architecture](docs/architecture.md)
- [Deploy](docs/deploy.md)
- [ArvanCloud CDN](docs/arvan-cdn.md)
- [Voice/video](docs/voip.md)
- [Backup](docs/backup.md)
- [Versioning / CI / releases](docs/versioning.md)
- Synapse option prose (offline): [docs/offline/synapse-config-documentation.md](docs/offline/synapse-config-documentation.md)
- Synapse option examples (in-file): `synapse/homeserver.yaml` (commented catalog at the bottom)

## Sources

Pinned images: `matrixdotorg/synapse:v1.167.1`, `vectorim/element-web:v1.12.38`, `livekit/livekit-server:v1.14.1`, `ghcr.io/element-hq/lk-jwt-service:0.11.0`, `coturn/coturn:4.6.2`.

Config keys are taken from official Synapse and Element documentation for those versions — see `docs/architecture.md`.
