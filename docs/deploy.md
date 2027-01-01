# Deploy

## Prerequisites

- Clone with `--recurse-submodules` (or `git submodule update --init`)
- Docker Compose v2
- Running stack from `infra/traefik` (`infra_proxy_net`)
- Running stack from `infra/postgres` (`infra_db_net`, container name `infra-postgres`)
- DNS for `CHAT_HOST` and `MATRIX_HOST` (CDN OK) plus `RTC_HOST` (WSS) and `TURN_HOST` (**A record to origin**, not CDN)
- Origin HTTP `:80` (no HTTPS redirect on Traefik)
- Firewall UDP/TCP for TURN and LiveKit — [voip.md](voip.md)
- `.env` `PUBLIC_IP` = VPS IPv4

## First start

```bash
cp .env.example .env
# edit hosts, PUBLIC_BASEURL, SYNAPSE_DB_PASSWORD, PUBLIC_IP, RTC_HOST, TURN_HOST

./scripts/render-config.sh
./scripts/bootstrap-keys.sh
./scripts/bootstrap-db.sh
docker compose up -d
./scripts/validate-config.sh
./scripts/create-user.sh --admin <you>
# later, from the VPS: ./scripts/admin.sh  (password / sessions / stats — docs/admin.md)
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

Full procedure: [outage.md](outage.md).

```bash
./scripts/save-images.sh
./scripts/backup.sh
```

On the outage, do not `compose pull`. Load the tarball if needed, then `up -d`.

## Enable database dumps

In `infra/postgres` `.env`: `BACKUP_ENABLED=true`. Then `./scripts/backup.sh` calls that repo's `scripts/backup.sh synapse`.

## Traefik

Apps use `entrypoints=web`. If Traefik still redirects `:80` to HTTPS, origin behind a TLS-terminating CDN will loop. See `infra-traefik` static config.
