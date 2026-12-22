Config = {}

-- General server settings used for status links, badges, and Discord embeds.
Config.Server = {
    -- Leave empty to read sv_projectName / sv_hostname automatically.
    display_name = '',

    -- Public connect hostname or IP (e.g. 'play.yourserver.com').
    -- If left empty, uses the GeoDNS record hostname when configured,
    -- or falls back to the auto-detected public IPv4 address.
    public_host = '',

    -- Game server port (FiveM default is 30120).
    port = 30120,

    -- Optional connect link or address shown in Discord embeds
    -- (e.g. 'play.yourserver.com' or 'https://cfx.re/join/xxxxxx').
    -- Leave empty to use public_host (with :port if not 30120).
    connect_url = '',

    -- NodeRings badge style:
    -- 'flat', 'flat-square', 'pixel', 'neon', 'glass',
    -- 'banner', 'meter', 'terminal', 'arcade', 'pulse'
    badge_style = 'banner',

    -- Print the ready-to-paste NodeRings status link and badge snippets on startup.
    print_startup_banner = true,
}

-- Optional NodeRings Free GeoDNS auto-sync.
-- Skips cleanly when api_token is empty.
-- You can also set convars in server.cfg instead of putting secrets here:
--   set noderings_api_token "your_token"
--   set noderings_org_id "your_org_id"
Config.GeoDNS = {
    -- NodeRings API token from https://noderings.com (leave empty to disable).
    api_token = '',

    -- Optional organization ID sent as X-Organization-ID.
    organization_id = '',

    -- NodeRings DNS zone ID. If left empty, zone_name is looked up automatically.
    zone_id = '',

    -- Root domain in your NodeRings DNS account (e.g. 'yourserver.com').
    -- Used to resolve zone_id when zone_id is empty, and to build the FQDN.
    zone_name = '',

    -- A-record name to keep synced (e.g. 'play' or 'play.yourserver.com').
    record_name = '',

    -- DNS record TTL in seconds.
    ttl = 300,

    -- How often to check for a public IPv4 change (in minutes, minimum 1).
    sync_interval_minutes = 5,

    -- Plain-text IPv4 lookup endpoint.
    ip_lookup_url = 'https://api.ipify.org',
}

-- Optional Discord webhook status embed.
-- Skips cleanly when webhook_url is empty.
-- You can also set a convar in server.cfg:
--   set noderings_discord_webhook "https://discord.com/api/webhooks/..."
Config.Discord = {
    -- Discord webhook URL (leave empty to disable).
    webhook_url = '',

    -- Optional existing webhook message ID to edit in place across restarts.
    -- When empty, the resource posts once on boot and edits that message on
    -- subsequent updates, logging the ID so you can save it here if you want.
    message_id = '',

    -- How often to refresh the Discord embed (in minutes, minimum 1).
    update_interval_minutes = 5,

    -- Embed accent color (hex integer, default green).
    embed_color = 0x22C55E,

    -- Webhook display name and optional avatar URL.
    username = 'NodeRings Server Status',
    avatar_url = '',

    -- Attach the live NodeRings PNG status badge image to the embed.
    show_badge_image = true,
}
