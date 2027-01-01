# Architecture

`survival-chat-pack` is a two-container Compose stack: Synapse (homeserver) and Element Web (client). Traefik and PostgreSQL are **pinned git submodules** (`infra/traefik`, `infra/postgres`). This pack does not own TLS, DNS, or the database engine.

## Data flow

```
Browser --HTTPS--> CDN --HTTP:80--> Traefik --HTTP--> Element | Synapse
                                         Synapse --infra_db_net--> infra-postgres
```

| Name | Role | Image |
|---|---|---|
| `chat.<domain>` | Element Web | `vectorim/element-web:v1.12.38` |
| `matrix.<domain>` | Synapse CS API | `matrixdotorg/synapse:v1.167.1` |
| `rtc.<domain>` | LiveKit WSS + lk-jwt | `livekit/livekit-server:v1.14.1`, `ghcr.io/element-hq/lk-jwt-service:0.11.0` |
| `turn.<domain>` | coturn (1:1 TURN) | `coturn/coturn:4.6.2` |

MXID: `@user:<SYNAPSE_SERVER_NAME>` — default `matrix.example.com` so the apex website is untouched.

## Networks

- `infra_proxy_net` (external) — Traefik discovery. Provider is pinned to this network.
- `infra_db_net` (external, internal bridge on the Postgres side) — Synapse → `infra-postgres`.

HTTP app ports stay unpublished. Coturn uses `network_mode: host` (3478 + relay). LiveKit publishes UDP `50100-50200` and TCP `7881` on the host. See [voip.md](voip.md).

## Reverse proxy

Traefik `web` (`:80`) only. No TLS in this stack.

| Router | Rule | Backend |
|---|---|---|
| element | `Host(CHAT_HOST)` | element:8080 |
| synapse | `Host(MATRIX_HOST)` and `/_matrix` or `/_synapse/client` | synapse:8008 |
| wellknown | `Host(CHAT_HOST\|MATRIX_HOST)` and `/.well-known/matrix` | element static files |
| livekit-sfu | `Host(RTC_HOST)` and `/livekit/sfu` | livekit:7880 |
| lk-jwt | `Host(RTC_HOST)` and `/livekit/jwt` | lk-jwt:8080 |

`/_synapse/admin` is not routed. Use `docker compose exec`.

`X-Forwarded-Proto: https` is forced (TLS terminates in front of origin HTTP). Official Synapse reverse-proxy docs require `x_forwarded: true` plus proto/for headers.

## Persistence

Named volume `survival_synapse_data` → `/data`: media, signing key, secret files. Rendered `homeserver.yaml` is bind-mounted read-only from `synapse/runtime/` (gitignored).

## Config split

| File | What you change |
|---|---|
| `.env` | hosts, image tags, DB password |
| `synapse/homeserver.yaml` | Synapse behaviour + full commented option catalog |
| `element/config.json` | Element behaviour |
| `element/config.guide.md` | Element keys JSON cannot comment |

`./scripts/render-config.sh` copies templates to `*/runtime/` and substitutes `__PLACEHOLDERS__`.

## Sources

- Synapse Docker: <https://github.com/element-hq/synapse/blob/v1.167.1/docker/README.md>
- Synapse Postgres: <https://element-hq.github.io/synapse/latest/postgres.html>
- Synapse reverse proxy: <https://element-hq.github.io/synapse/latest/reverse_proxy.html>
- Synapse config: <https://element-hq.github.io/synapse/latest/usage/configuration/config_documentation.html>
- Element Docker: <https://github.com/element-hq/element-web/blob/v1.12.38/docs/install.md>
- Element config: <https://web-docs.element.dev/config.html>
