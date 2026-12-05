fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'kd_carry'
author 'Koma Development · komadev.dk'
description 'KD-Carry: carry, piggyback, take hostage and a smooth crawl. Standalone, 0.00 ms idle.'
version '1.0.0'

shared_scripts {
    'config.lua',
    'shared/locale.lua',
    'locales/*.lua',
}

client_scripts {
    'client/main.lua',
    'client/carry.lua',
    'client/crawl.lua',
}

server_scripts {
    'server/main.lua',
}
