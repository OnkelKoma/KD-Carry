--[[
    KD-Carry · Koma Development
    Pairs players, validates requests and ends pairs. Clients can't start or
    end anything on someone else without going through here.
]]

local pairsOf  = {}   -- [src] = { partner, role, mode }
local pending  = {}   -- [target] = { from, mode, expires }
local lastReq  = {}   -- [src] = os.time()

local function notify(src, key, kind)
    TriggerClientEvent('kd_carry:notify', src, key, kind or 'error')
end

local function exists(id)
    return type(id) == 'number' and GetPlayerName(id) ~= nil
end

-- OneSync distance check. Without OneSync the ped is 0 and we trust the client.
local function closeEnough(a, b)
    local pa, pb = GetPlayerPed(a), GetPlayerPed(b)
    if pa == 0 or pb == 0 then return true end
    return #(GetEntityCoords(pa) - GetEntityCoords(pb)) <= Config.MaxDistance + 1.5
end

local function inVehicle(id)
    local ped = GetPlayerPed(id)
    return ped ~= 0 and GetVehiclePedIsIn(ped, false) ~= 0
end

local function busy(id)
    return pairsOf[id] ~= nil
end

local function startPair(carrier, carried, mode)
    pairsOf[carrier] = { partner = carried, role = 'carrier', mode = mode }
    pairsOf[carried] = { partner = carrier, role = 'carried', mode = mode }
    TriggerClientEvent('kd_carry:start', carrier, mode, 'carrier', carried)
    TriggerClientEvent('kd_carry:start', carried, mode, 'carried', carrier)
end

local function endPair(src, style)
    local p = pairsOf[src]
    if not p then return end
    pairsOf[src] = nil
    if pairsOf[p.partner] and pairsOf[p.partner].partner == src then
        pairsOf[p.partner] = nil
    end
    TriggerClientEvent('kd_carry:end', src, style)
    TriggerClientEvent('kd_carry:end', p.partner, style)
end

RegisterNetEvent('kd_carry:request', function(target, mode)
    local src = source
    local m = Config.Modes[mode]
    if not m or not exists(target) or target == src then return end

    local now = os.time()
    if lastReq[src] and now - lastReq[src] < Config.Cooldown then
        return notify(src, 'cooldown')
    end
    lastReq[src] = now

    if busy(src) then return notify(src, 'you_busy') end
    if busy(target) or pending[target] or inVehicle(target) then return notify(src, 'target_busy') end
    if not closeEnough(src, target) then return notify(src, 'too_far') end

    if mode == 'hostage' then
        local ped = GetPlayerPed(src)
        if ped ~= 0 and GetSelectedPedWeapon(ped) == `WEAPON_UNARMED` then
            return notify(src, 'need_weapon')
        end
    end

    if m.consent then
        pending[target] = { from = src, mode = mode, expires = now + Config.RequestTimeout }
        TriggerClientEvent('kd_carry:prompt', target, src, mode)
        notify(src, 'request_sent', 'inform')
    else
        startPair(src, target, mode)
    end
end)

RegisterNetEvent('kd_carry:answer', function(from, accept)
    local src = source
    local p = pending[src]
    if not p or p.from ~= from then return end
    pending[src] = nil

    if os.time() > p.expires + 1 then return end
    if not exists(from) then return end
    if not accept then return notify(from, 'request_denied') end

    if busy(from) or busy(src) then return notify(from, 'target_busy') end
    if not closeEnough(from, src) then
        notify(src, 'too_far')
        return notify(from, 'too_far')
    end
    startPair(from, src, p.mode)
end)

RegisterNetEvent('kd_carry:stop', function()
    local src = source
    local p = pairsOf[src]
    if not p then return end

    -- A hostage can only get out by dying (or the taker letting go)
    if p.role == 'carried' and not Config.Modes[p.mode].carriedStop then
        local ped = GetPlayerPed(src)
        if ped ~= 0 and GetEntityHealth(ped) > 100 then return end
    end
    endPair(src, 'stop')
end)

RegisterNetEvent('kd_carry:hostage', function(action)
    local src = source
    local p = pairsOf[src]
    if not p or p.mode ~= 'hostage' or p.role ~= 'carrier' then return end
    if action == 'kill' and Config.Hostage.AllowKill then
        endPair(src, 'kill')
    elseif action == 'release' then
        endPair(src, 'release')
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    pending[src] = nil
    lastReq[src] = nil
    for target, p in pairs(pending) do
        if p.from == src then pending[target] = nil end
    end
    local p = pairsOf[src]
    if p then
        pairsOf[src] = nil
        if pairsOf[p.partner] then
            pairsOf[p.partner] = nil
            TriggerClientEvent('kd_carry:end', p.partner, 'stop')
        end
    end
end)

-- Expire old prompts so a target is never stuck as "busy"
CreateThread(function()
    while true do
        Wait(5000)
        local now = os.time()
        for target, p in pairs(pending) do
            if now > p.expires + 2 then pending[target] = nil end
        end
    end
end)
