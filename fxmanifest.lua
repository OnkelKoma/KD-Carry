fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'kd_carry'
author 'Koma Development · komadev.dk'
description 'KD-Carry: carry, piggyback, take hostage and a smooth crawl. Standalone, 0.00 ms idle.'
version '1.0.1'
distribution 'free' -- free (MIT, GitHub) | paid (Tebex) | koma-club (Koma Club only, never on GitHub)

shared_scripts {
    'config.lua',
    'shared/locale.lua',
    'locales/*.lua',
}

client_scripts {
    'client/main.lua',
    'client/carry.lua',
    'client/crawl.lua',
    'client/version.lua',
}

server_scripts {
    'server/main.lua',
    'server/version.lua',
}
