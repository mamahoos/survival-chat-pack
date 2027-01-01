# Outage kit — open this first

If the internet is cut and there is no AI: this file is the procedure. Everything else is linked from here.

**Honest limit:** this pack is ready as software, docs, and images. It does **not** run for the family until a VPS exists, Traefik+Postgres are up, DNS/Arvan is set, and `.env` is filled. Without that host, images on a laptop only help you `docker load` later.

Slice in this tree: **2** (text + 1:1 TURN + group LiveKit). Pack version **v0.5.0**.

## While the internet still works (do this now)

About 20–40 minutes, mostly image download.

1. Stay in this clone (`git clone --recurse-submodules` if you are not already).
2. `./scripts/save-images.sh`  
   Writes `images/survival-chat-pack-images.tar` (gitignored). Copy that file to a disk you will take to the VPS.
3. Read [arvan-cdn.md](arvan-cdn.md) so the panel clicks are not only in chat history.
4. Keep a copy of this whole directory (or the GitHub Release tarball) offline.

Do **not** `docker compose pull` after registries die. Use the tarball.

## When you have a VPS (still online)

1. Install Docker Compose v2.
2. Clone/copy **infra-traefik**, **infra-postgres**, then this pack as siblings (see architecture). `/home/mamahoos/src/` is the usual layout.
3. `./scripts/load-images.sh` if the machine has no registry access; otherwise `./scripts/prepull.sh`.
4. Bring up Traefik and Postgres first (`infra_proxy_net`, `infra_db_net`).
5. DNS + Arvan: [arvan-cdn.md](arvan-cdn.md). `turn.*` cloud **off**.
6. `cp .env.example .env` and fill hosts, `PUBLIC_IP`, `SYNAPSE_DB_PASSWORD`.
7. `./scripts/deploy.sh`
8. `./scripts/create-user.sh --admin <you>` then one user per family member.
9. `./scripts/validate-config.sh`

`SYNAPSE_SERVER_NAME` cannot change after first start.

## When the internet is already cut

On the VPS (images must already be loaded):

```bash
cd /path/to/survival-chat-pack
docker compose up -d
./scripts/validate-config.sh
./scripts/logs.sh
```

Do **not** pull, upgrade, or change `SYNAPSE_SERVER_NAME`.

Clients on national-net: `https://chat.mamahoos.ir` only works if Arvan/DNS still resolve inside Iran. If CDN is gone, use the origin IP in `/etc/hosts` for `chat` / `matrix` / `rtc` **and** open Element at `http://ORIGIN_IP` only if you add a Traefik Host rule for that — this pack is Host-based. Practical fallback: split-horizon DNS or `/etc/hosts` pointing `chat.mamahoos.ir` at the VPS, and talk HTTP to origin if TLS at Arvan is dead.

If Arvan is down, HTTPS names die. Origin HTTP `:80` still serves if people use the VPS IP **or** a local DNS. That is an emergency, not the default.

## Commands you will need

| Job | Command |
|---|---|
| Deploy | `./scripts/deploy.sh` |
| Users / password / sessions | `./scripts/admin.sh` (read [admin.md](admin.md)) |
| Backup | `./scripts/backup.sh` |
| Restore | `./scripts/restore.sh` (read [backup.md](backup.md) first) |
| Logs | `./scripts/logs.sh` |
| Save images | `./scripts/save-images.sh` |
| Load images | `./scripts/load-images.sh` |

## Docs map

| File | Use |
|---|---|
| [admin.md](admin.md) | Password, sessions, stats (offline) |
| [deploy.md](deploy.md) | First boot |
| [arvan-cdn.md](arvan-cdn.md) | CDN / DNS / TLS |
| [voip.md](voip.md) | UDP ports, TURN vs LiveKit |
| [backup.md](backup.md) | Media + Postgres dumps |
| [architecture.md](architecture.md) | How pieces connect |
| `synapse/homeserver.yaml` | Offline option catalog |
| [offline/synapse-config-documentation.md](offline/synapse-config-documentation.md) | Synapse prose |

## Images (`images.txt`)

- `matrixdotorg/synapse:v1.167.1`
- `vectorim/element-web:v1.12.38`
- `alpine:3.21`
- `livekit/livekit-server:v1.14.1`
- `ghcr.io/element-hq/lk-jwt-service:0.11.0`
- `coturn/coturn:4.6.2`
- `traefik:v3.3`
- `postgres:17-alpine`
