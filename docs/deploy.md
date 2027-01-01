# Deploy

## Prerequisites

- Docker Compose v2
- Running `infra-traefik` (`infra_proxy_net`)
- Running `infra-postgres` (`infra_db_net`, container name `infra-postgres`)
- DNS for `CHAT_HOST` and `MATRIX_HOST` pointing at this origin
- Origin HTTP `:80` (no HTTPS redirect on Traefik)

## First start

```bash
cp .env.example .env
# edit hosts, PUBLIC_BASEURL, SYNAPSE_DB_PASSWORD

./scripts/render-config.sh
./scripts/bootstrap-keys.sh
./scripts/bootstrap-db.sh
docker compose up -d
./scripts/validate-config.sh
./scripts/create-user.sh --admin <you>
```

Or: `ansible-playbook -i ansible/inventory.ini ansible/deploy.yml` after copying `ansible/inventory.ini.example`.

`SYNAPSE_SERVER_NAME` cannot be changed after the first start.

## Update (when registries are reachable)

```bash
./scripts/prepull.sh
docker compose up -d
```

Compose never deletes volumes.

## Before an outage

```bash
./scripts/prepull.sh
./scripts/backup.sh
```

On the outage, do not `compose pull`. Only `up -d` if needed.

## Enable database dumps

In `infra-postgres` `.env`: `BACKUP_ENABLED=true`. Then this repo's `./scripts/backup.sh` calls `infra-postgres/scripts/backup.sh synapse`.

## Traefik

Apps use `entrypoints=web`. If Traefik still redirects `:80` to HTTPS, origin behind a TLS-terminating CDN will loop. See `infra-traefik` static config.
