--[[
    KD-Carry · Koma Development
    https://komadev.dk · discord.gg/komadev
]]

Config = {}

Config.Locale = 'da'        -- 'da' or 'en' (see locales/)
Config.Notify = 'auto'      -- 'auto' (ox_lib if it is started, else GTA feed) | 'ox' | 'native'
Config.ShowHelp = true      -- show key hints (top left) while carrying / holding a hostage

-- Chat commands. Typing the same command again stops it.
Config.Commands = {
    carry     = { 'carry', 'baer' },
    piggyback = { 'piggyback', 'nakke' },
    hostage   = { 'hostage', 'gidsel' },
    crawl     = { 'crawl', 'kravl' },
}

-- Default keys. Players can change them in ESC → Settings → Key Bindings → FiveM.
-- FiveM remembers keys per player, so changing these only affects players who never had them bound.
Config.Keys = {
    crawl   = 'Z',   -- lie down / get up
    stop    = 'X',   -- put down / get off
    accept  = 'Y',   -- accept a request
    deny    = 'U',   -- decline a request
    release = 'G',   -- let the hostage go
    kill    = 'H',   -- shoot the hostage
}

Config.MaxDistance    = 2.0   -- metres to the closest player
Config.RequestTimeout = 10    -- seconds before a request expires
Config.Cooldown       = 3     -- seconds between requests per player

-- ---------------------------------------------------------------------------
-- Modes. Animations and attach offsets can be tuned here.
--   consent      = the other player must accept with Y
--   carriedStop  = the carried player can get off by themselves (X)
--   sprint       = the carrier can sprint
-- ---------------------------------------------------------------------------
Config.Modes = {
    carry = {
        consent = true, carriedStop = true, sprint = false,
        carrier = { dict = 'missfinale_c2mcs_1', anim = 'fin_c2_mcs_1_camman', flag = 49 },
        carried = { dict = 'nm', anim = 'firemans_carry', flag = 33 },
        attach  = { bone = 0, x = 0.27, y = 0.15, z = 0.63, rx = 0.5, ry = 0.5, rz = 180.0 },
    },
    piggyback = {
        consent = true, carriedStop = true, sprint = false,
        carrier = { dict = 'anim@arena@celeb@flat@paired@no_props@', anim = 'piggyback_c_player_a', flag = 49 },
        carried = { dict = 'anim@arena@celeb@flat@paired@no_props@', anim = 'piggyback_c_player_b', flag = 33 },
        attach  = { bone = 0, x = 0.0, y = -0.07, z = 0.45, rx = 0.5, ry = 0.5, rz = 0.0 },
    },
    hostage = {
        consent = false, carriedStop = false, sprint = false,
        carrier = { dict = 'anim@gangops@hostage@', anim = 'perp_idle', flag = 49 },
        carried = { dict = 'anim@gangops@hostage@', anim = 'victim_idle', flag = 49 },
        attach  = { bone = 0, x = -0.24, y = 0.11, z = 0.0, rx = 0.5, ry = 0.5, rz = 0.0 },
    },
}

Config.Hostage = {
    AllowKill = true,                              -- H shoots the hostage
    WeaponGroups = { [`GROUP_PISTOL`] = true },    -- weapon groups that can be used
    Weapons = {},                                  -- extra single weapons, e.g. [`WEAPON_MICROSMG`] = true
}

-- ---------------------------------------------------------------------------
-- Crawl
-- W / S crawl forward / back, A / D turn, SPACE roll onto your back / front.
-- ---------------------------------------------------------------------------
Config.Crawl = {
    Enabled   = true,
    TurnSpeed = 75.0,     -- degrees per second when turning with A / D
    Dive      = true,     -- dive forward into the crawl when you are running
    DiveSpeed = 4.5,      -- m/s needed to dive (running ~ 5, walking ~ 1.5)
    -- Length of one crawl stroke in ms. Lower = faster, but the stroke gets cut off.
    StepMs    = { onfront = { fwd = 820, bwd = 990 }, onback = { fwd = 1200, bwd = 1200 } },
}
