# Operator admin CLI

**Command:** `./scripts/admin.sh`

Use this when someone is locked out, forgot a password, or you need counts. It talks to the Synapse Admin API **inside** the `synapse` container. `/_synapse/admin` is not on Traefik on purpose.

Needs a **server-admin** account (`./scripts/create-user.sh --admin <you>` on first boot). Set `ADMIN_USER` (localpart) and `ADMIN_PASSWORD` in `.env`, or `ADMIN_ACCESS_TOKEN`. A successful login writes `synapse/runtime/admin.token` (gitignored).

Synapse must already be running. This does not pull images.

Official API (v1.167.1): [user](https://element-hq.github.io/synapse/v1.167/admin_api/user_admin_api.html), [rooms](https://element-hq.github.io/synapse/v1.167/admin_api/rooms.html), [statistics](https://element-hq.github.io/synapse/v1.167/admin_api/statistics.html), [version](https://element-hq.github.io/synapse/v1.167/admin_api/version_api.html). Offline copy of the paths we call: [offline/synapse-admin-api.md](offline/synapse-admin-api.md).

## Everyday

```bash
./scripts/admin.sh users
./scripts/admin.sh user ali
./scripts/admin.sh devices ali
./scripts/admin.sh stats
./scripts/admin.sh rooms
```

## Password reset

Logs the person out of **every** device (Synapse default). They sign in with the new password.

```bash
./scripts/admin.sh password ali
# keep other phones logged in (rare):
./scripts/admin.sh password ali --keep-sessions
```

## Stuck verification (“account looks lost”)

Element asks to verify the new session against an old phone that is offline. They cannot approve, so they think the account is gone. The account is still there.

1. `./scripts/admin.sh devices ali`
2. `./scripts/admin.sh logout ali --yes`
3. `./scripts/admin.sh allow-crypto-reset ali`
4. They log in **only** on the new device.

Old encrypted history is unreadable without the recovery key. That is how Matrix E2EE works. New messages after this login are fine.

`logout` deletes devices via `POST /_synapse/admin/v2/users/<id>/delete_devices`. `allow-crypto-reset` is `POST /_synapse/admin/v1/users/<id>/_allow_cross_signing_replacement_without_uia` (Synapse ≥ 1.97).

## Create / remove

```bash
./scripts/admin.sh create --admin you
./scripts/admin.sh create cousin
./scripts/admin.sh deactivate cousin --yes
./scripts/admin.sh deactivate cousin --yes --erase   # also wipe display name / avatar
```

`deactivate` is not `DROP` from Postgres. Messages already in rooms stay. `--erase` is GDPR-erase of the profile (Synapse docs). There is no “undelete”.

`suspend` / `unsuspend` block sending without deleting the account.

## Flags

| Flag | Effect |
|---|---|
| `--yes` | skip typing `YES` on logout / deactivate / suspend |
| `--password-from-stdin` | read the password from stdin (scripts) |
| `--keep-sessions` | password reset without device logout |
| `--erase` | extra profile wipe on deactivate |
| `--admin` | create as server admin |

## Auth

| Variable | Role |
|---|---|
| `ADMIN_USER` | localpart of the server-admin MXID |
| `ADMIN_PASSWORD` | that account’s password |
| `ADMIN_ACCESS_TOKEN` | skip password login if you already have a token |

Do not put these in git. `.env` is gitignored.
