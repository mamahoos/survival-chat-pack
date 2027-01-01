# survival-chat-pack

Self-hosted Matrix pack: **Synapse** + **Element Web**, meant to sit next to existing Traefik and PostgreSQL stacks.

TLS is expected to terminate in front of the origin. This pack speaks HTTP to Traefik on port 80.

## What this repo is

- Compose stack: `synapse` + `element`
- `.env` for hosts, versions, database password
- `synapse/homeserver.yaml` — live settings plus a **commented catalog of every Synapse option** from official v1.167.1 docs (readable without the internet)
- Element config + an offline hint sheet (`element/config.guide.md`)
- Scripts: render, bootstrap DB/keys, create user, backup/restore, pre-pull, validate
- Thin Ansible: `deploy.yml`, `prepull.yml`

## What this repo is not

- Not a Traefik or PostgreSQL replacement (`infra-traefik`, `infra-postgres`)
- Not federation, not VoIP (TURN is documented in the Synapse catalog for later)
- Not an account-request portal (create users with `./scripts/create-user.sh`)

## Layout

```
compose.yaml
.env.example
element/           # config.json + well-known templates + config.guide.md
synapse/           # homeserver.yaml (live + catalog), log.config
scripts/
ansible/
docs/
```

## Quick start

1. `cp .env.example .env` and set hosts + `SYNAPSE_DB_PASSWORD`
2. Follow [docs/deploy.md](docs/deploy.md)
3. Open `https://<CHAT_HOST>/`

## Documentation

- [Architecture](docs/architecture.md)
- [Deploy](docs/deploy.md)
- [Backup](docs/backup.md)
- Synapse option prose (offline): [docs/offline/synapse-config-documentation.md](docs/offline/synapse-config-documentation.md)
- Synapse option examples (in-file): `synapse/homeserver.yaml` (commented catalog at the bottom)

## Sources

Pinned images: `matrixdotorg/synapse:v1.167.1`, `vectorim/element-web:v1.12.38`.

Config keys are taken from official Synapse and Element documentation for those versions — see `docs/architecture.md`.
