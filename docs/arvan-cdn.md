# ArvanCloud CDN — operator cookbook

Panel language is Persian. English name → typical panel label is in parentheses.

Time: about 25 minutes if `mamahoos.ir` is already in Arvan CDN. Longer if NS is not on Arvan yet (`.ir` NS change can take hours).

## What must be true

```
Browser --HTTPS--> Arvan edge --HTTP:80--> VPS Traefik --HTTP--> containers
```

| Hop | Protocol | Who terminates TLS |
|---|---|---|
| User → Arvan | HTTPS :443 | Arvan (Let's Encrypt / Arvan cert) |
| Arvan → origin | **HTTP :80** | nobody — Traefik `web` only |
| User → `turn.*` and UDP media | **not Arvan** | direct to VPS public IPv4 |

This pack already sends `X-Forwarded-Proto: https` to Synapse/Element/LiveKit. If origin redirected 80→443, Arvan would loop (`ERR_TOO_MANY_REDIRECTS`). Traefik must **not** redirect HTTP to HTTPS.

## Hosts

Replace `ORIGIN_IP` with the VPS public IPv4 (same value as `.env` `PUBLIC_IP`).

| Name | Type | Value | Cloud (ابر) | Why |
|---|---|---|---|---|
| `chat` | A | `ORIGIN_IP` | **ON** (proxied) | Element Web |
| `matrix` | A | `ORIGIN_IP` | **ON** | Synapse `/_matrix` |
| `rtc` | A | `ORIGIN_IP` | **ON** | LiveKit WSS + lk-jwt HTTP |
| `turn` | A | `ORIGIN_IP` | **OFF** (DNS only) | coturn UDP/TCP 3478 |

Cloud ON = orange/blue cloud: traffic hits Arvan, then origin :80.  
Cloud OFF = grey cloud: DNS answers `ORIGIN_IP`; packets never go through the CDN. UDP cannot ride a CDN.

Do **not** put `turn` behind the cloud. Do **not** try to CDN-proxy ports 3478, 7881, 49152–49200, 50100–50200.

## 1. Domain in Arvan CDN

1. Panel → **CDN** (شبکه توزیع محتوا) → domain `mamahoos.ir`
2. If NS are not Arvan yet: copy Arvan nameservers to the registrar, wait until the domain shows **Active**
3. **DNS records** (رکوردهای DNS) → create the four A records in the table above
4. Toggle the cloud icon: ON for `chat` / `matrix` / `rtc`, OFF for `turn`

Wait until `dig +short chat.mamahoos.ir` returns Arvan anycast (not only `ORIGIN_IP`). `dig +short turn.mamahoos.ir` must return **only** `ORIGIN_IP`.

## 2. Origin protocol (Arvan → VPS)

1. **Origin / server connection** (ارتباط با سرور اصلی / Load balancer / origin settings — label varies by plan)
2. Protocol to origin: **HTTP**
3. Origin port: **80**
4. Do **not** set origin HTTPS unless Traefik later listens on 443 with a real cert (this pack does not)

Firewall on the VPS: `:80/tcp` must accept Arvan edge IPs (or temporarily the world, then lock down). `:443` on origin is unused.

Optional later: restrict `:80` to [ArvanCloud IP lists](https://www.arvancloud.ir/en/help) so scanners cannot hit Traefik directly. Do not guess the ranges; copy from current Arvan docs.

## 3. HTTPS at the edge (user → Arvan)

1. **HTTPS settings** (تنظیمات HTTPS)
2. Issue **Arvan / Let's Encrypt** cert covering `chat`, `matrix`, `rtc` (and apex if you want). `turn` does not need a cert for STUN/TURN over UDP 3478
3. Enable **HTTPS default / HTTP→HTTPS redirect at the CDN** (پیش‌فرض شدن HTTPS)
4. Leave that redirect **off** on Traefik (already true in `infra-traefik`)

If both Arvan and Traefik redirect, the browser loops.

## 4. Cache — turn it off for APIs

Matrix and LiveKit are live APIs. A cached `sync` or JWT is a broken login.

**Caching** (تنظیمات Caching): for this domain set cache **off**, or add **Page rules** (قواعد صفحات):

| URL pattern | Cache |
|---|---|
| `https://chat.mamahoos.ir/*` | off (Element `config.json` must not stick) |
| `https://matrix.mamahoos.ir/*` | off |
| `https://rtc.mamahoos.ir/*` | off |

Do not cache `/_matrix/*`, `/_synapse/client/*`, `/.well-known/matrix/*`, `/livekit/*`.

## 5. WebSocket (required for LiveKit)

Arvan CDN supports WebSocket. For `rtc.mamahoos.ir`:

1. Enable **WebSocket** if the domain has a separate toggle
2. Do not apply HTML minify / image optimize / “acceleration” that rewrites bodies
3. Raise origin idle timeout if the panel has it (LiveKit signalling stays open). If calls drop after ~1 minute, this is the first knob

Signalling path: `wss://rtc.mamahoos.ir/livekit/sfu` → Arvan HTTPS → origin `:80` `/livekit/sfu` → Traefik → LiveKit `:7880`.

Media still uses UDP to `PUBLIC_IP:50100-50200` (and TCP 7881). That traffic never hits Arvan.

## 6. WAF / firewall / bot fight

If Arvan **WAF** or rate-limit is on, Matrix clients look like scanners (`/_matrix/client/v3/sync`).

1. Disable WAF for `matrix.*` and `rtc.*`, or whitelist those hosts
2. Do not challenge (captcha) XMLHttpRequest to `/_matrix`
3. Keep WAF on the apex website if you want — this pack does not serve the apex

## 7. VPS firewall (not Arvan)

| Port | Source | Why |
|---|---|---|
| 80/tcp | Arvan edges (or 0.0.0.0/0 until you have the IP list) | CDN origin |
| 22/tcp | your IP | SSH |
| 3478/udp+tcp | 0.0.0.0/0 | coturn |
| 49152–49200/udp | 0.0.0.0/0 | coturn relay |
| 7881/tcp | 0.0.0.0/0 | LiveKit ICE-TCP |
| 50100–50200/udp | 0.0.0.0/0 | LiveKit media |

Do not expose Postgres or Synapse `:8008` on the public IP. Those stay on Docker networks.

## 8. Pack `.env` (after DNS exists)

```
CHAT_HOST=chat.mamahoos.ir
MATRIX_HOST=matrix.mamahoos.ir
SYNAPSE_SERVER_NAME=matrix.mamahoos.ir
PUBLIC_BASEURL=https://matrix.mamahoos.ir/
RTC_HOST=rtc.mamahoos.ir
TURN_HOST=turn.mamahoos.ir
PUBLIC_IP=<ORIGIN_IP>
```

`PUBLIC_BASEURL` is **https** (what the browser sees). Origin is still HTTP.

## 9. Verify (when the VPS is up)

About 5 minutes:

```bash
# CDN names should not be the VPS IP (anycast). turn MUST be the VPS IP.
dig +short chat.mamahoos.ir
dig +short matrix.mamahoos.ir
dig +short rtc.mamahoos.ir
dig +short turn.mamahoos.ir

curl -sI https://chat.mamahoos.ir | head
curl -sI https://matrix.mamahoos.ir/_matrix/client/versions | head
curl -sI https://rtc.mamahoos.ir/livekit/jwt/healthz | head
```

Expect: `curl` to https hosts returns from Arvan (often `server: ArvanCloud` or similar). `turn` has no HTTP site; `nc -u` / a test call is the check.

If Element loads but login fails: cache or WAF on `/_matrix`.  
If login works but video does not: `turn` cloud ON by mistake, UDP filtered, or `PUBLIC_IP` is a CDN address.

## Do not

- HTTP→HTTPS redirect on Traefik
- Origin protocol HTTPS while Traefik is HTTP-only
- Cloud ON for `turn`
- Cache `/_matrix` or `/livekit`
- Point `PUBLIC_IP` at Arvan anycast
- Put LiveKit media UDP “through” the CDN

## When this is done

1. Images: `./scripts/save-images.sh` or `./scripts/prepull.sh`
2. This Arvan list
3. VPS: clone pack, `.env`, `./scripts/deploy.sh`
