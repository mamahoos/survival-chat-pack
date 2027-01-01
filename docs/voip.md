# Voice and video (slice 2)

1:1 uses **coturn** (legacy Matrix VoIP). Group / in-room Element Call uses **LiveKit** + **lk-jwt-service** (MatrixRTC). Both are in this pack so a later VPS `compose up` is enough.

You cannot test a real call without a public IPv4 and UDP. The files are ready anyway.

## Images

```bash
docker pull livekit/livekit-server:v1.14.1
docker pull ghcr.io/element-hq/lk-jwt-service:0.11.0
docker pull coturn/coturn:4.6.2
```

Plus the slice-1 images (Synapse, Element, alpine). `./scripts/prepull.sh` pulls all of them via Compose.

## DNS

| Host | CDN? | Why |
|---|---|---|
| `chat.*` / `matrix.*` | yes | HTTP origin `:80` |
| `rtc.*` | WSS only | signalling; media is not HTTP |
| `turn.*` | **no** — A/AAAA to VPS | coturn UDP/TCP 3478 |

## Firewall on the VPS (origin)

| Port | Proto | Service |
|---|---|---|
| 3478 | UDP+TCP | coturn |
| 49152–49200 | UDP | coturn relay |
| 7881 | TCP | LiveKit ICE-TCP (when UDP is blocked) |
| 50100–50200 | UDP | LiveKit media |

Do not publish these through Arvan. CDN cannot carry UDP.

`.env` `PUBLIC_IP` is that VPS IPv4 (not a CDN anycast).

## Data flow

```
1:1:  Element --TURN--> coturn:3478 (origin UDP) ; signalling still via Synapse
Group: Element --WSS--> Traefik /livekit/sfu --> LiveKit
       media UDP --> VPS :50100-50200
       JWT via Synapse /_matrix/.../rtc/livekit  (AS) and /livekit/jwt (older clients)
```

## Sources

- [lk-jwt-service v0.11.0 deployment](https://github.com/element-hq/lk-jwt-service/blob/v0.11.0/docs/deployment.md)
- [Element Call self-hosting](https://github.com/element-hq/element-call/blob/livekit/docs/self_hosting.md)
- [Synapse matrix_rtc](https://element-hq.github.io/synapse/latest/usage/configuration/config_documentation.html#matrix_rtc)
