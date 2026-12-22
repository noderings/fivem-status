fx_version 'cerulean'
game 'common'
lua54 'yes'

name 'noderings_status'
author 'NodeRings team'
description 'Live FiveM server status embeds, NodeRings status badges, and optional Free GeoDNS IP auto-sync'
version '1.0.0'
repository 'https://github.com/noderings/fivem-status'

server_only 'yes'

server_scripts {
    'config.lua',
    'server.lua',
}
