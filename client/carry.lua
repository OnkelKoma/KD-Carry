--[[
    KD-Carry · Koma Development
    Carry, piggyback and take hostage. The server pairs the two players;
    the carried player attaches their own ped, so it syncs to everyone.
]]

local CARRIER_BLOCK = { 22, 23, 24, 25, 36, 37, 44, 140, 141, 142, 143, 257, 263, 264 }
local HOSTAGE_BLOCK = { 14, 15, 16, 17, 99, 100, 115, 116 }  -- weapon switching
local CARRIED_BLOCK = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 36, 37, 44, 140, 141, 142, 143, 257, 263, 264 }

local function hasHostageWeapon(ped)
    local weapon = GetSelectedPedWeapon(ped)
    if weapon == `WEAPON_UNARMED` then return false end
    if Config.Hostage.Weapons[weapon] then return true end
    return Config.Hostage.WeaponGroups[GetWeapontypeGroup(weapon)] == true
end

local function playAnim(ped, a, blend)
    if KD.LoadDict(a.dict) then
        TaskPlayAnim(ped, a.dict, a.anim, blend or 8.0, -8.0, -1, a.flag, 0.0, false, false, false)
    end
end

local function attach(ped, partnerPed, m)
    local o = m.attach
    AttachEntityToEntity(ped, partnerPed, o.bone, o.x, o.y, o.z, o.rx, o.ry, o.rz, false, false, false, false, 2, false)
end

-- ---------------------------------------------------------------------------
-- Requests
-- ---------------------------------------------------------------------------

function KD.RequestStop()
    if not KD.active then return end
    TriggerServerEvent('kd_carry:stop')
end

local function request(mode)
    local a = KD.active
    if a then
        -- Same command again = stop (if this role is allowed to)
        if a.mode == mode and (a.role == 'carrier' or Config.Modes[mode].carriedStop) then
            KD.RequestStop()
        else
            KD.Notify(L('you_busy'), 'error')
        end
        return
    end

    local ped = PlayerPedId()
    if KD.crawling or not KD.CanAct(ped) then
        KD.Notify(L('cant_now'), 'error')
        return
    end

    if mode == 'hostage' and not hasHostageWeapon(ped) then
        KD.Notify(L('need_weapon'), 'error')
        return
    end

    local target = KD.ClosestPlayer(Config.MaxDistance)
    if not target then
        KD.Notify(L('no_one_near'), 'error')
        return
    end

    TriggerServerEvent('kd_carry:request', target, mode)
end

for mode, names in pairs(Config.Commands) do
    if mode ~= 'crawl' then
        for _, name in ipairs(names) do
            RegisterCommand(name, function() request(mode) end, false)
        end
    end
end

RegisterCommand('kd_carry_stop', function()
    local a = KD.active
    if not a then return end
    if a.role == 'carrier' and a.mode == 'hostage' then
        TriggerServerEvent('kd_carry:hostage', 'release')
    elseif a.role == 'carrier' or Config.Modes[a.mode].carriedStop then
        KD.RequestStop()
    end
end, false)

RegisterCommand('kd_hostage_release', function()
    local a = KD.active
    if a and a.mode == 'hostage' and a.role == 'carrier' then
        TriggerServerEvent('kd_carry:hostage', 'release')
    end
end, false)

RegisterCommand('kd_hostage_kill', function()
    local a = KD.active
    if not (a and a.mode == 'hostage' and a.role == 'carrier' and Config.Hostage.AllowKill) then return end
    local ped = PlayerPedId()
    local weapon = GetSelectedPedWeapon(ped)
    if GetAmmoInPedWeapon(ped, weapon) <= 0 then
        KD.Notify(L('no_ammo'), 'error')
        return
    end
    TriggerServerEvent('kd_carry:hostage', 'kill')
end, false)

RegisterKeyMapping('kd_carry_stop', L('key_stop'), 'keyboard', Config.Keys.stop)
RegisterKeyMapping('kd_hostage_release', L('key_release'), 'keyboard', Config.Keys.release)
RegisterKeyMapping('kd_hostage_kill', L('key_kill'), 'keyboard', Config.Keys.kill)

-- ---------------------------------------------------------------------------
-- Active loop (only runs while carrying / carried)
-- ---------------------------------------------------------------------------

local function activeLoop(a)
    local m = Config.Modes[a.mode]
    local own = a.role == 'carrier' and m.carrier or m.carried
    local block = a.role == 'carrier' and CARRIER_BLOCK or CARRIED_BLOCK
    local nextCheck, missingSince = 0, nil

    local help
    if Config.ShowHelp then
        if a.mode == 'hostage' and a.role == 'carrier' then
            help = Config.Hostage.AllowKill
                and L('help_hostage', KD.KeyHint('kd_hostage_release'), KD.KeyHint('kd_hostage_kill'))
                or L('help_hostage_nokill', KD.KeyHint('kd_hostage_release'))
        elseif a.role == 'carrier' then
            help = L('help_carrier', KD.KeyHint('kd_carry_stop'))
        elseif m.carriedStop then
            help = L('help_carried', KD.KeyHint('kd_carry_stop'))
        end
    end

    while KD.active == a do
        local ped = PlayerPedId()

        for i = 1, #block do DisableControlAction(0, block[i], true) end
        if a.role == 'carrier' then
            if not m.sprint then DisableControlAction(0, 21, true) end
            if a.mode == 'hostage' then
                for i = 1, #HOSTAGE_BLOCK do DisableControlAction(0, HOSTAGE_BLOCK[i], true) end
            end
        end
        if help then KD.Help(help) end

        local now = GetGameTimer()
        if now >= nextCheck then
            nextCheck = now + 250

            if not IsEntityPlayingAnim(ped, own.dict, own.anim, 3) and not IsPedDeadOrDying(ped, true) then
                playAnim(ped, own, 4.0)
            end

            if a.role == 'carrier' then
                if not KD.CanAct(ped) or (a.mode == 'hostage' and not hasHostageWeapon(ped)) then
                    if a.mode == 'hostage' then
                        TriggerServerEvent('kd_carry:hostage', 'release')
                    else
                        KD.RequestStop()
                    end
                    nextCheck = now + 2000
                end
            else
                local partnerPed = KD.PedOf(a.partner)
                if IsPedDeadOrDying(ped, true) then
                    KD.RequestStop()
                    nextCheck = now + 2000
                elseif partnerPed == 0 then
                    missingSince = missingSince or now
                    if now - missingSince > 3000 then KD.RequestStop() end
                else
                    missingSince = nil
                    if not IsEntityAttachedToEntity(ped, partnerPed) then attach(ped, partnerPed, m) end
                end
            end
        end

        Wait(0)
    end
end

-- ---------------------------------------------------------------------------
-- Start / end (sent by the server to both players)
-- ---------------------------------------------------------------------------

RegisterNetEvent('kd_carry:start', function(mode, role, partner)
    local m = Config.Modes[mode]
    if not m then return end
    if KD.crawling then KD.StopCrawl(true) end
    KD.prompt = nil

    local a = { mode = mode, role = role, partner = partner }
    KD.active = a
    LocalPlayer.state:set('kd_carry', mode .. ':' .. role, true)

    local ped = PlayerPedId()
    if role == 'carrier' then
        playAnim(ped, m.carrier)
    else
        local partnerPed, limit = 0, GetGameTimer() + 2000
        while partnerPed == 0 and GetGameTimer() < limit do
            partnerPed = KD.PedOf(partner)
            if partnerPed == 0 then Wait(50) end
        end
        if partnerPed == 0 then
            KD.active = nil
            LocalPlayer.state:set('kd_carry', false, true)
            TriggerServerEvent('kd_carry:stop')
            return
        end
        ClearPedTasksImmediately(ped)
        attach(ped, partnerPed, m)
        playAnim(ped, m.carried)
    end

    CreateThread(function() activeLoop(a) end)
end)

RegisterNetEvent('kd_carry:end', function(style)
    local a = KD.active
    if not a then return end
    KD.active = nil
    LocalPlayer.state:set('kd_carry', false, true)

    local m = Config.Modes[a.mode]
    local ped = PlayerPedId()
    local partnerPed = KD.PedOf(a.partner)
    local own = a.role == 'carrier' and m.carrier or m.carried

    if a.role == 'carried' then
        DetachEntity(ped, true, false)
        if a.mode ~= 'hostage' and partnerPed ~= 0 and not IsPedDeadOrDying(ped, true) then
            local side = GetOffsetFromEntityInWorldCoords(partnerPed, 0.7, 0.3, 0.0)
            SetEntityCoords(ped, side.x, side.y, side.z, false, false, false, false)
            SetEntityHeading(ped, GetEntityHeading(partnerPed))
        end
    end
    StopAnimTask(ped, own.dict, own.anim, 2.0)

    if a.mode ~= 'hostage' then return end

    if style == 'release' then
        if KD.LoadDict('reaction@shove') then
            if a.role == 'carrier' then
                TaskPlayAnim(ped, 'reaction@shove', 'shove_var_a', 8.0, -8.0, -1, 120, 0.0, false, false, false)
            else
                TaskPlayAnim(ped, 'reaction@shove', 'shoved_back', 8.0, -8.0, -1, 0, 0.0, false, false, false)
            end
        end
    elseif style == 'kill' then
        if a.role == 'carrier' then
            TaskPlayAnim(ped, m.carrier.dict, 'perp_fail', 8.0, -8.0, -1, 168, 0.0, false, false, false)
            SetTimeout(150, function()
                if partnerPed ~= 0 and DoesEntityExist(partnerPed) then
                    local head = GetPedBoneCoords(partnerPed, 31086, 0.0, 0.0, 0.0)
                    SetPedShootsAtCoord(ped, head.x, head.y, head.z, true)
                end
            end)
        else
            TaskPlayAnim(ped, m.carried.dict, 'victim_fail', 8.0, -8.0, -1, 0, 0.0, false, false, false)
            SetTimeout(700, function()
                local p = PlayerPedId()
                if not IsPedDeadOrDying(p, true) then SetEntityHealth(p, 0) end
            end)
        end
    end
end)

-- Clean up if the resource restarts while someone is attached
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() or not KD.active then return end
    local ped = PlayerPedId()
    if KD.active.role == 'carried' then DetachEntity(ped, true, false) end
    ClearPedTasks(ped)
end)
