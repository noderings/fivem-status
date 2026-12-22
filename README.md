# noderings_status

A lightweight, zero-dependency server-only FXServer Lua resource for FiveM (and RedM) servers by the NodeRings team.

- **Startup status & badge snippets:** Prints your live [NodeRings FiveM status page](https://noderings.com/game-tools/fivem-server-status) link and ready-to-paste Markdown, HTML, and PNG badge snippets to the FXServer console on boot.
- **Optional Discord webhook status embed:** Posts and updates a live Discord embed with your server name, player count, connect address, status page link, and live NodeRings PNG status badge — no separate Discord bot needed.
- **Optional Free GeoDNS auto-sync:** Automatically detects your server's public IPv4 address and updates your A record through the [NodeRings](https://noderings.com) Free GeoDNS API when your server boots or moves to a new VPS IP.

Every integration is optional: leave `api_token` or `webhook_url` empty and that module skips cleanly.

## Screenshots

### Live FiveM Widgets, All 10 SVG Badge Styles & JSON API

![Live NodeRings FiveM widgets, all 10 SVG badge styles, and JSON API response](docs/screenshots/status-widgets-badges.png)

### FXServer Console Output & Discord Webhook Embed

![FXServer console startup banner, commands, and live Discord webhook embed preview](docs/screenshots/console-and-discord.png)

---

## Installation

1. Download the latest `noderings_status-v1.0.0.zip` from [Releases](https://github.com/noderings/fivem-status/releases) and extract the `noderings_status` folder into your server's `resources/` directory — or clone directly:

   ```bash
   git clone https://github.com/noderings/fivem-status.git resources/noderings_status
   ```

2. Open `resources/noderings_status/config.lua` and set your `public_host` (plus optional Discord webhook and NodeRings Free GeoDNS settings).
3. Add the resource to your `server.cfg`:

   ```cfg
   ensure noderings_status
   ```

### Keeping secrets out of `config.lua`

You can store sensitive values as convars in `server.cfg` instead of editing `config.lua`:

```cfg
set noderings_api_token "your_noderings_api_token"
set noderings_org_id "optional_org_id"
set noderings_discord_webhook "https://discord.com/api/webhooks/..."
ensure noderings_status
```

Convars take precedence over values in `config.lua`.

---

## Configuration

### 1. Live Status Badge & Startup Banner

Set `Config.Server.public_host` to your server's public domain or IP (for example `play.yourserver.com`) and pick a `badge_style`:

- `flat`, `flat-square`, `pixel`, `neon`, `glass`, `banner`, `meter`, `terminal`, `arcade`, `pulse`

On startup, `noderings_status` logs your live status page and embed snippets:

- **Status page:** `https://noderings.com/game-tools/fivem-server-status?game=fivem&host=play.yourserver.com`
- **SVG badge:** `https://noderings.com/api/game-badge/fivem/play.yourserver.com.svg?style=banner`
- **PNG badge (Discord / forums):** `https://noderings.com/api/game-badge/fivem/play.yourserver.com.png?style=banner`

### 2. Discord Webhook Embed (Optional)

Set `Config.Discord.webhook_url` (or `set noderings_discord_webhook` in `server.cfg`).

On boot, the resource posts a status embed and edits that same message every `update_interval_minutes`. The console logs the created `message_id` so you can optionally save it in `Config.Discord.message_id` to keep updating the same message across server restarts.

### 3. NodeRings Free GeoDNS Auto-Sync (Optional)

If you use [NodeRings Free GeoDNS](https://noderings.com) for your connect hostname (e.g. `play.yourserver.com`):

1. Create a free account on [noderings.com](https://noderings.com) and generate an API token.
2. Set `Config.GeoDNS.api_token` (or `set noderings_api_token` in `server.cfg`).
3. Set `Config.GeoDNS.zone_id` (or `Config.GeoDNS.zone_name`, e.g. `yourserver.com`) and `Config.GeoDNS.record_name` (e.g. `play`).

When your server starts or its public IPv4 changes, the resource calls `PUT https://api.noderings.com/v1/dns/zones/{zone_id}/records` to update your A record automatically.

---

## Server Console Commands

- `noderings_status` — Print live player count, detected IP, last synced DNS IP, and status/badge URLs.
- `noderings_status sync` — Trigger an immediate GeoDNS sync and Discord embed refresh.

---

## About NodeRings

[NodeRings](https://noderings.com) is a marketplace for VPS providers, founded in 2025, alongside free tools for game-server admins including Free GeoDNS and live status checkers/badges.

## License

MIT — see [LICENSE](LICENSE).
