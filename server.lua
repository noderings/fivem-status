local API_BASE_URL = 'https://api.noderings.com'
local SITE_BASE_URL = 'https://noderings.com'
local DEFAULT_FIVEM_PORT = 30120
local USER_AGENT = 'noderings-fivem-status/1.0.0'

local VALID_BADGE_STYLES = {
    ['flat'] = true,
    ['flat-square'] = true,
    ['pixel'] = true,
    ['neon'] = true,
    ['glass'] = true,
    ['banner'] = true,
    ['meter'] = true,
    ['terminal'] = true,
    ['arcade'] = true,
    ['pulse'] = true,
}

local state = {
    detectedIp = nil,
    resolvedZoneId = nil,
    lastSyncedIp = nil,
    discordMessageId = nil,
    bannerPrinted = false,
}

local function trim(value)
    if type(value) ~= 'string' then
        return ''
    end
    return (value:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function logInfo(msg)
    print(('[noderings_status] %s'):format(msg))
end

local function logWarn(msg)
    print(('[noderings_status] [WARN] %s'):format(msg))
end

local function stripColorCodes(text)
    if type(text) ~= 'string' then
        return ''
    end
    return trim((text:gsub('%^[0-9%*%_~%=]', '')))
end

local function isValidIPv4(ip)
    if type(ip) ~= 'string' then
        return false
    end
    local a, b, c, d = ip:match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$')
    if not a then
        return false
    end
    local octets = { tonumber(a), tonumber(b), tonumber(c), tonumber(d) }
    for _, octet in ipairs(octets) do
        if not octet or octet < 0 or octet > 255 then
            return false
        end
    end
    return true
end

local function urlEncode(value)
    return (tostring(value):gsub('([^%w%-%_%.%~])', function(ch)
        return ('%%%02X'):format(string.byte(ch))
    end))
end

local function getConvarOrConfig(convarName, configValue)
    local fromConvar = trim(GetConvar(convarName, ''))
    if fromConvar ~= '' then
        return fromConvar
    end
    return trim(configValue or '')
end

local function getServerPort()
    local port = tonumber(Config.Server and Config.Server.port) or DEFAULT_FIVEM_PORT
    if port < 1024 or port > 65535 then
        return DEFAULT_FIVEM_PORT
    end
    return math.floor(port)
end

local function getBadgeStyle()
    local style = trim(Config.Server and Config.Server.badge_style or 'banner'):lower()
    if VALID_BADGE_STYLES[style] then
        return style
    end
    return 'banner'
end

local function getServerDisplayName()
    local configured = trim(Config.Server and Config.Server.display_name or '')
    if configured ~= '' then
        return configured
    end
    local projectName = stripColorCodes(GetConvar('sv_projectName', ''))
    if projectName ~= '' then
        return projectName
    end
    local hostname = stripColorCodes(GetConvar('sv_hostname', ''))
    if hostname ~= '' then
        return hostname
    end
    return 'FiveM Server'
end

local function resolvePublicHost(detectedIp)
    local configured = trim(Config.Server and Config.Server.public_host or ''):lower()
    if configured ~= '' then
        return (configured:gsub('%.$', ''))
    end

    local recordName = trim(Config.GeoDNS and Config.GeoDNS.record_name or ''):lower():gsub('%.$', '')
    local zoneName = trim(Config.GeoDNS and Config.GeoDNS.zone_name or ''):lower():gsub('%.$', '')
    if recordName ~= '' then
        if recordName == '@' and zoneName ~= '' then
            return zoneName
        elseif recordName:find('%.', 1) then
            return recordName
        elseif zoneName ~= '' then
            return recordName .. '.' .. zoneName
        end
    end

    if detectedIp and isValidIPv4(detectedIp) then
        return detectedIp
    end

    return ''
end

local function buildStatusUrls(host, port, style)
    if host == '' then
        return nil
    end

    local encodedHost = urlEncode(host)
    local pageQuery = 'game=fivem&host=' .. encodedHost
    if port ~= DEFAULT_FIVEM_PORT then
        pageQuery = pageQuery .. '&port=' .. tostring(port)
    end
    local pageUrl = SITE_BASE_URL .. '/game-tools/fivem-server-status?' .. pageQuery

    local badgeParams = {}
    if port ~= DEFAULT_FIVEM_PORT then
        badgeParams[#badgeParams + 1] = 'port=' .. tostring(port)
    end
    if style ~= 'flat' then
        badgeParams[#badgeParams + 1] = 'style=' .. urlEncode(style)
    end
    local badgeQuery = #badgeParams > 0 and ('?' .. table.concat(badgeParams, '&')) or ''

    local svgUrl = SITE_BASE_URL .. '/api/game-badge/fivem/' .. encodedHost .. '.svg' .. badgeQuery
    local pngUrl = SITE_BASE_URL .. '/api/game-badge/fivem/' .. encodedHost .. '.png' .. badgeQuery

    return {
        page = pageUrl,
        svg = svgUrl,
        png = pngUrl,
    }
end

local function escapeHtml(value)
    return (tostring(value)
        :gsub('&', '&amp;')
        :gsub('<', '&lt;')
        :gsub('>', '&gt;')
        :gsub('"', '&quot;'))
end

local function printStartupBanner(host, port, style)
    if not (Config.Server and Config.Server.print_startup_banner) then
        return
    end
    local urls = buildStatusUrls(host, port, style)
    if not urls then
        logWarn('Could not build NodeRings status URLs yet. Set Config.Server.public_host or allow public IP detection.')
        return
    end

    local alt = getServerDisplayName() .. ' status'
    local markdown = ('[![%s](%s)](%s)'):format(alt, urls.svg, urls.page)
    local html = ('<a href="%s"><img src="%s" alt="%s"></a>'):format(
        escapeHtml(urls.page),
        escapeHtml(urls.svg),
        escapeHtml(alt)
    )

    print('========================================================================')
    print('[noderings_status] Live NodeRings FiveM status & embeddable badge')
    print('  Status page : ' .. urls.page)
    print('  PNG badge   : ' .. urls.png)
    print('  Markdown    : ' .. markdown)
    print('  HTML        : ' .. html)
    print('========================================================================')
end

local function fetchPublicIPv4(callback)
    local lookupUrl = trim(Config.GeoDNS and Config.GeoDNS.ip_lookup_url or 'https://api.ipify.org')
    if lookupUrl == '' then
        lookupUrl = 'https://api.ipify.org'
    end

    PerformHttpRequest(lookupUrl, function(statusCode, body)
        if statusCode == 200 and type(body) == 'string' then
            local ip = trim(body)
            if isValidIPv4(ip) then
                state.detectedIp = ip
                callback(ip)
                return
            end
        end
        logWarn(('Public IPv4 lookup failed (%s, HTTP %s)'):format(lookupUrl, tostring(statusCode)))
        callback(nil)
    end, 'GET', '', {
        ['Accept'] = 'text/plain',
        ['User-Agent'] = USER_AGENT,
    })
end

local function buildApiHeaders(token, orgId, hasBody)
    local headers = {
        ['Accept'] = 'application/json',
        ['Authorization'] = 'Bearer ' .. token,
        ['User-Agent'] = USER_AGENT,
    }
    if orgId ~= '' then
        headers['X-Organization-ID'] = orgId
    end
    if hasBody then
        headers['Content-Type'] = 'application/json'
    end
    return headers
end

local function resolveZoneId(token, orgId, callback)
    if state.resolvedZoneId and state.resolvedZoneId ~= '' then
        callback(state.resolvedZoneId)
        return
    end

    local configuredZoneId = trim(Config.GeoDNS and Config.GeoDNS.zone_id or '')
    if configuredZoneId ~= '' then
        state.resolvedZoneId = configuredZoneId
        callback(configuredZoneId)
        return
    end

    local zoneName = trim(Config.GeoDNS and Config.GeoDNS.zone_name or ''):lower():gsub('%.$', '')
    if zoneName == '' then
        logWarn('GeoDNS sync skipped: set Config.GeoDNS.zone_id or Config.GeoDNS.zone_name.')
        callback(nil)
        return
    end

    local url = API_BASE_URL .. '/v1/dns/zones?page=1&pageSize=100'
    PerformHttpRequest(url, function(statusCode, body)
        if statusCode < 200 or statusCode >= 300 then
            logWarn(('Failed to list NodeRings DNS zones (HTTP %s): %s'):format(tostring(statusCode), trim(body or '')))
            callback(nil)
            return
        end

        local ok, parsed = pcall(json.decode, body or '')
        if not ok or type(parsed) ~= 'table' or type(parsed.zones) ~= 'table' then
            logWarn('Failed to parse NodeRings DNS zones response.')
            callback(nil)
            return
        end

        for _, zone in ipairs(parsed.zones) do
            if type(zone) == 'table' and type(zone.name) == 'string' and type(zone.id) == 'string' then
                local candidate = trim(zone.name):lower():gsub('%.$', '')
                if candidate == zoneName then
                    state.resolvedZoneId = zone.id
                    logInfo(('Resolved NodeRings DNS zone %s -> %s'):format(zoneName, zone.id))
                    callback(zone.id)
                    return
                end
            end
        end

        logWarn(('NodeRings DNS zone "%s" was not found in your account.'):format(zoneName))
        callback(nil)
    end, 'GET', '', buildApiHeaders(token, orgId, false))
end

local function syncGeoDns(ip, force)
    local token = getConvarOrConfig('noderings_api_token', Config.GeoDNS and Config.GeoDNS.api_token)
    if token == '' then
        return
    end

    if not ip or not isValidIPv4(ip) then
        logWarn('GeoDNS sync skipped: public IPv4 is not available.')
        return
    end

    local recordName = trim(Config.GeoDNS and Config.GeoDNS.record_name or '')
    if recordName == '' then
        logWarn('GeoDNS sync skipped: Config.GeoDNS.record_name is empty.')
        return
    end

    if not force and state.lastSyncedIp == ip then
        return
    end

    local orgId = getConvarOrConfig('noderings_org_id', Config.GeoDNS and Config.GeoDNS.organization_id)
    local ttl = tonumber(Config.GeoDNS and Config.GeoDNS.ttl) or 300
    if ttl < 60 then
        ttl = 60
    end

    resolveZoneId(token, orgId, function(zoneId)
        if not zoneId then
            return
        end

        local url = API_BASE_URL .. '/v1/dns/zones/' .. urlEncode(zoneId) .. '/records'
        local payload = json.encode({
            record = {
                name = recordName,
                type = 'A',
                ttl = math.floor(ttl),
                rdata = { ip },
            },
        })

        PerformHttpRequest(url, function(statusCode, body)
            if statusCode >= 200 and statusCode < 300 then
                state.lastSyncedIp = ip
                logInfo(('Synced Free GeoDNS A record "%s" -> %s (TTL %ds)'):format(recordName, ip, math.floor(ttl)))
            else
                logWarn(('Failed to upsert GeoDNS record "%s" (HTTP %s): %s'):format(
                    recordName,
                    tostring(statusCode),
                    trim(body or '')
                ))
            end
        end, 'PUT', payload, buildApiHeaders(token, orgId, true))
    end)
end

local function buildDiscordPayload(host, port, style)
    local displayName = getServerDisplayName()
    local onlinePlayers = GetNumPlayerIndices()
    local maxPlayers = GetConvarInt('sv_maxclients', 32)
    local urls = buildStatusUrls(host, port, style)

    local connectDisplay = trim(Config.Server and Config.Server.connect_url or '')
    if connectDisplay == '' then
        if host ~= '' then
            connectDisplay = (port ~= DEFAULT_FIVEM_PORT) and (host .. ':' .. tostring(port)) or host
        else
            connectDisplay = 'Not configured'
        end
    end

    local fields = {
        { name = 'Status', value = 'Online', inline = true },
        { name = 'Players', value = ('%d / %d'):format(onlinePlayers, maxPlayers), inline = true },
        { name = 'Connect', value = ('`%s`'):format(connectDisplay), inline = true },
    }

    if urls then
        fields[#fields + 1] = {
            name = 'Live Status Page',
            value = ('[View live status on NodeRings](%s)'):format(urls.page),
            inline = false,
        }
    end

    local embed = {
        title = displayName,
        color = tonumber(Config.Discord and Config.Discord.embed_color) or 0x22C55E,
        fields = fields,
        footer = { text = 'Powered by NodeRings' },
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    }

    if urls then
        embed.url = urls.page
        if Config.Discord and Config.Discord.show_badge_image then
            local sep = urls.png:find('?', 1, true) and '&' or '?'
            embed.image = { url = urls.png .. sep .. 't=' .. tostring(os.time()) }
        end
    end

    local body = {
        embeds = { embed },
    }

    local username = trim(Config.Discord and Config.Discord.username or '')
    if username ~= '' then
        body.username = username
    end

    local avatarUrl = trim(Config.Discord and Config.Discord.avatar_url or '')
    if avatarUrl ~= '' then
        body.avatar_url = avatarUrl
    end

    return json.encode(body)
end

local function postOrEditDiscord(webhookUrl, payload, allowRetryOn404)
    local cleanWebhook = (webhookUrl:gsub('%?.*$', ''):gsub('/+$', ''))
    local messageId = state.discordMessageId

    local method = 'POST'
    local targetUrl = cleanWebhook .. '?wait=true'
    if messageId and messageId ~= '' then
        method = 'PATCH'
        targetUrl = cleanWebhook .. '/messages/' .. urlEncode(messageId)
    end

    PerformHttpRequest(targetUrl, function(statusCode, body)
        if statusCode >= 200 and statusCode < 300 then
            if method == 'POST' then
                local ok, parsed = pcall(json.decode, body or '')
                if ok and type(parsed) == 'table' and type(parsed.id) == 'string' and parsed.id ~= '' then
                    state.discordMessageId = parsed.id
                    logInfo(('Posted Discord status embed (message_id: %s). Save this in Config.Discord.message_id to edit it across restarts.'):format(parsed.id))
                else
                    logInfo('Posted Discord status embed.')
                end
            end
            return
        end

        if method == 'PATCH' and statusCode == 404 and allowRetryOn404 then
            logWarn('Configured Discord message_id was not found (HTTP 404); posting a fresh embed.')
            state.discordMessageId = nil
            postOrEditDiscord(webhookUrl, payload, false)
            return
        end

        logWarn(('Discord webhook %s failed (HTTP %s): %s'):format(method, tostring(statusCode), trim(body or '')))
    end, method, payload, {
        ['Content-Type'] = 'application/json',
        ['User-Agent'] = USER_AGENT,
    })
end

local function updateDiscordStatus()
    local webhookUrl = getConvarOrConfig('noderings_discord_webhook', Config.Discord and Config.Discord.webhook_url)
    if webhookUrl == '' then
        return
    end

    local host = resolvePublicHost(state.detectedIp)
    local port = getServerPort()
    local style = getBadgeStyle()
    local payload = buildDiscordPayload(host, port, style)
    postOrEditDiscord(webhookUrl, payload, true)
end

local function runInitialStartup()
    local configuredMsgId = trim(Config.Discord and Config.Discord.message_id or '')
    if configuredMsgId ~= '' then
        state.discordMessageId = configuredMsgId
    end

    local hasGeoDns = getConvarOrConfig('noderings_api_token', Config.GeoDNS and Config.GeoDNS.api_token) ~= ''
    local hasDiscord = getConvarOrConfig('noderings_discord_webhook', Config.Discord and Config.Discord.webhook_url) ~= ''
    local configuredHost = resolvePublicHost(nil)

    if not hasGeoDns then
        logInfo('GeoDNS auto-sync disabled (no API token configured).')
    end
    if not hasDiscord then
        logInfo('Discord webhook updates disabled (no webhook_url configured).')
    end

    local function afterIpLookup(ip)
        local host = resolvePublicHost(ip)
        local port = getServerPort()
        local style = getBadgeStyle()

        if not state.bannerPrinted then
            state.bannerPrinted = true
            printStartupBanner(host, port, style)
        end

        if hasGeoDns then
            syncGeoDns(ip, true)
        end

        if hasDiscord then
            updateDiscordStatus()
        end
    end

    if hasGeoDns or configuredHost == '' then
        fetchPublicIPv4(afterIpLookup)
    else
        afterIpLookup(nil)
    end
end

CreateThread(function()
    Wait(2500)
    runInitialStartup()
end)

CreateThread(function()
    local intervalMin = tonumber(Config.GeoDNS and Config.GeoDNS.sync_interval_minutes) or 5
    if intervalMin < 1 then
        intervalMin = 1
    end
    local intervalMs = math.floor(intervalMin * 60 * 1000)

    while true do
        Wait(intervalMs)
        local token = getConvarOrConfig('noderings_api_token', Config.GeoDNS and Config.GeoDNS.api_token)
        if token ~= '' then
            fetchPublicIPv4(function(ip)
                syncGeoDns(ip, false)
            end)
        end
    end
end)

CreateThread(function()
    local intervalMin = tonumber(Config.Discord and Config.Discord.update_interval_minutes) or 5
    if intervalMin < 1 then
        intervalMin = 1
    end
    local intervalMs = math.floor(intervalMin * 60 * 1000)

    while true do
        Wait(intervalMs)
        updateDiscordStatus()
    end
end)

RegisterCommand('noderings_status', function(source, args)
    if source ~= 0 then
        return
    end

    local sub = trim(args and args[1] or ''):lower()
    if sub == 'sync' then
        logInfo('Running manual sync...')
        fetchPublicIPv4(function(ip)
            syncGeoDns(ip, true)
            updateDiscordStatus()
        end)
        return
    end

    local host = resolvePublicHost(state.detectedIp)
    local port = getServerPort()
    local style = getBadgeStyle()
    local urls = buildStatusUrls(host, port, style)
    logInfo(('Players: %d / %d | Detected IP: %s | Last synced DNS IP: %s'):format(
        GetNumPlayerIndices(),
        GetConvarInt('sv_maxclients', 32),
        state.detectedIp or 'n/a',
        state.lastSyncedIp or 'n/a'
    ))
    if urls then
        logInfo('Status page: ' .. urls.page)
        logInfo('PNG badge  : ' .. urls.png)
    end
end, true)
