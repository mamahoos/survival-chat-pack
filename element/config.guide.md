# Element Web config — offline hint sheet

Live file after render: `element/runtime/config.json` (from `element/config.json`).

Official reference: <https://web-docs.element.dev/config.html>
Official sample (v1.12.38): `apps/web/config.sample.json` in element-web.

JSON has no comments. This sheet is the hint layer.

## Keys we set (slice 1)

| Key | Why |
|---|---|
| `default_server_config.m.homeserver.base_url` | Public HTTPS URL of Synapse (`PUBLIC_BASEURL` without trailing slash issues — renderer strips) |
| `default_server_config.m.homeserver.server_name` | Same as `SYNAPSE_SERVER_NAME` |
| `disable_custom_urls` | Family kit: no server picker |
| `disable_guests` | No guest accounts |
| `disable_3pid_login` | No email/phone identity server |
| `default_federate` | New rooms stay local |
| `enable_client_well_known_lookups` | `false` so Element does not fetch extra well-known at runtime |
| `element_call.disable` | `false` — MatrixRTC / Element Call (LiveKit) |

No identity server, no Scalar integrations, no Jitsi, no MapTiler — those need the public internet.

## Keys you may add later (from official docs)

Copy from the official page into `element/config.json`, then re-render is not needed for Element if you edit `element/config.json` and run `./scripts/render-config.sh`.

- `jitsi.preferred_domain` — not used; LiveKit replaces Jitsi
- `element_call.use_exclusively` — `true` hides legacy 1:1 (coturn still in compose)
- `integrations_*` — widget store; needs outbound HTTPS
- `map_style_url` — maps; needs outbound HTTPS
- `default_theme`, `brand`, `features`, `show_labs_settings`
- `permalink_prefix`
- `setting_defaults`

Do not re-enable `default_federate` unless federation is actually on in Synapse.
