fx_version 'cerulean'
games { 'gta5' }
lua54 'yes'

name 'jm_phone_segundamano'
author 'JM Scripts'
description 'App custom de venta de vehículos de segunda mano para qs-smartphone V3'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

files {
    'ui/build/index.html',
    'ui/build/assets/app.css',
    'ui/build/assets/app.js',
    'ui/build/icon.png',
    'ui/build/icon.webp'
}

dependencies {
    'qs-smartphone',
    'oxmysql'
}

escrow_ignore {
    'config.lua',
    'client/main.lua',
    'server/main.lua',
    'ui/build/index.html',
    'ui/build/assets/app.css',
    'ui/build/assets/app.js'
}
