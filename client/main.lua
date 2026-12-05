--[[
    KD-Carry · Koma Development
    Shared client helpers, key bindings and the accept/decline prompt.
]]

KD = {
    active   = nil,     -- { mode, role = 'carrier' | 'carried', partner = serverId }
    crawling = false,
    prompt   = nil,     -- { from, mode, expires }
}

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

function KD.LoadDict(dict, timeout)
    if HasAnimDictLoaded(dict) then return true end
    if not DoesAnimDictExist(dict) then return false end
    RequestAnimDict(dict)
    local limit = GetGameTimer() + (timeout or 3000)
    while not HasAnimDictLoaded(dict) do
        if GetGameTimer() > limit then return false end
        Wait(0)
    end
    return true
end

function KD.Notify(msg, kind)
    local useOx = Config.Notify == 'ox' or (Config.Notify == 'auto' and GetResourceState('ox_lib') == 'started')
    if useOx then
        TriggerEvent('ox_lib:notify', { description = msg, type = kind or 'inform' })
        return
    end
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

function KD.Help(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

-- "~INPUT_xxx~" shows the player's own bound key for a key mapping
function KD.KeyHint(command)
    return ('~INPUT_%X~'):format((GetHashKey(command) | 0x80000000) & 0xFFFFFFFF)
end

function KD.PedOf(serverId)
    local pid = GetPlayerFromServerId(serverId)
    if pid == -1 then return 0 end
    return GetPlayerPed(pid)
end

-- Closest other player on foot within maxDist
function KD.ClosestPlayer(maxDist)
    local me, ped = PlayerId(), PlayerPedId()
    local pos = GetEntityCoords(ped)
    local best, bestDist
    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= me then
            local other = GetPlayerPed(pid)
            if other ~= 0 and not IsPedInAnyVehicle(other, false) then
                local d = #(GetEntityCoords(other) - pos)
                if d <= maxDist and (not bestDist or d < bestDist) then
                    best, bestDist = pid, d
                end
            end
        end
    end
    return best and GetPlayerServerId(best) or nil
end

-- Can the local ped start something right now?
function KD.CanAct(ped)
    return not IsPedInAnyVehicle(ped, false)
        and not IsPedDeadOrDying(ped, true)
        and not IsPedSwimming(ped)
        and not IsPedFalling(ped)
        and not IsPedRagdoll(ped)
        and not IsPedCuffed(ped)
end

function KD.IsBusy()
    return KD.active ~= nil or KD.crawling
end

RegisterNetEvent('kd_carry:notify', function(key, kind)
    KD.Notify(L(key), kind)
end)

-- ---------------------------------------------------------------------------
-- Prompt (Y / U)
-- ---------------------------------------------------------------------------

local function answer(accept)
    local p = KD.prompt
    if not p then return end
    KD.prompt = nil
    TriggerServerEvent('kd_carry:answer', p.from, accept)
end

RegisterNetEvent('kd_carry:prompt', function(from, mode)
    if KD.prompt then answer(false) end
    KD.prompt = { from = from, mode = mode, expires = GetGameTimer() + Config.RequestTimeout * 1000 }
    local text = L('prompt', L('mode_' .. mode), KD.KeyHint('kd_carry_accept'), KD.KeyHint('kd_carry_deny'))

    CreateThread(function()
        local mine = KD.prompt
        while KD.prompt == mine do
            if GetGameTimer() > mine.expires then
                KD.prompt = nil
                KD.Notify(L('request_expired'), 'error')
                break
            end
            KD.Help(text)
            Wait(0)
        end
    end)
end)

RegisterCommand('kd_carry_accept', function() answer(true) end, false)
RegisterCommand('kd_carry_deny', function() answer(false) end, false)
RegisterKeyMapping('kd_carry_accept', L('key_accept'), 'keyboard', Config.Keys.accept)
RegisterKeyMapping('kd_carry_deny', L('key_deny'), 'keyboard', Config.Keys.deny)

-- ---------------------------------------------------------------------------
-- Exports for other resources
-- ---------------------------------------------------------------------------

exports('IsCrawling', function() return KD.crawling end)
exports('IsBusy', KD.IsBusy)
exports('GetState', function()
    if not KD.active then return nil end
    return { mode = KD.active.mode, role = KD.active.role, partner = KD.active.partner }
end)
exports('StopAll', function()
    if KD.active then KD.RequestStop() end
    if KD.crawling then KD.StopCrawl(true) end
end)
