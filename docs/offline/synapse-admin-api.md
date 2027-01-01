# Synapse Admin API paths used by this pack

Pinned to **v1.167.1**. Full prose: https://element-hq.github.io/synapse/v1.167/admin_api/user_admin_api.html

All of these require an access token of a **server admin**. This pack does **not** publish `/_synapse/admin` on Traefik. `scripts/admin.sh` runs `curl` inside the synapse container at `http://localhost:8008`.

User IDs in the path must be percent-encoded (`@` → `%40`, `:` → `%3A`).

## Auth (Client-Server, not Admin)

```
POST /_matrix/client/v3/login
{"type":"m.login.password","identifier":{"type":"m.id.user","user":"<localpart>"},"password":"<secret>"}
```

## Users

```
GET  /_synapse/admin/v2/users?from=0&limit=100&guests=false
GET  /_synapse/admin/v2/users/<user_id>
POST /_synapse/admin/v1/reset_password/<user_id>
     {"new_password":"<secret>","logout_devices":true}
POST /_synapse/admin/v1/deactivate/<user_id>
     {"erase":false}
PUT  /_synapse/admin/v1/suspend/<user_id>
     {"suspend":true}
GET  /_synapse/admin/v1/whois/<user_id>
GET  /_synapse/admin/v1/users/<user_id>/joined_rooms
POST /_synapse/admin/v1/users/<user_id>/_allow_cross_signing_replacement_without_uia
     {}
```

Create of a new local user in this pack uses `register_new_matrix_user` (shared secret), not the Admin PUT, so the password is prompted inside the container.

## Devices / sessions

```
GET  /_synapse/admin/v2/users/<user_id>/devices
POST /_synapse/admin/v2/users/<user_id>/delete_devices
     {"devices":["DEVICEID1","DEVICEID2"]}
DELETE /_synapse/admin/v2/users/<user_id>/devices/<device_id>
```

## Rooms / stats

```
GET /_synapse/admin/v1/rooms?from=0&limit=100&order_by=joined_members&dir=b
GET /_synapse/admin/v1/statistics/users/media?from=0&limit=100&order_by=media_length&dir=b
GET /_synapse/admin/v1/server_version
```

## Not exposed on purpose

- Room purge / shutdown APIs (easy to destroy family history)
- Media quarantine
- Federation destinations (federation is off)
- `POST /_synapse/admin/v1/users/<id>/login` impersonation (too easy to abuse; not wired)
