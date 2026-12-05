--[[
    KD-Carry · Koma Development
    Crawl: lie down, crawl forward / back, turn, roll over.

    Each stroke is one play of the GTA crawl animation with "hold last frame",
    so the animation's own root motion moves the ped (no teleporting, works on
    slopes and syncs like any other animation). The loop only exists while
    lying down.
]]

local DICT  = 'move_crawl'
local GETUP = { dict = 'get_up@directional@transition@prone_to_knees@crawl', anim = 'front' }
local DIVE  = { dict = 'move_jump', anim = 'dive_start_run' }

-- 30/31 stop GTA's own walking from fighting the crawl; we read W/A/S/D as disabled controls
local BLOCK = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 36, 37, 44, 140, 141, 142, 143, 257, 263, 264 }

local side      = 'onfront'   -- 'onfront' | 'onback'
local stepUntil = 0
local busy      = false       -- lying down / getting up transitions

-- Hold the last frame of a stroke at the ped's current spot = the resting pose
local function restPose(ped, blend)
    local c = GetEntityCoords(ped)
    TaskPlayAnimAdvanced(ped, DICT, side .. '_fwd', c.x, c.y, c.z, 0.0, 0.0, GetEntityHeading(ped),
        blend or 2.0, 2.0, -1, 2, 1.0, false, false)
end

local function stroke(ped, dir)
    TaskPlayAnim(ped, DICT, side .. '_' .. dir, 8.0, -8.0, -1, 2, 0.0, false, false, false)
    stepUntil = GetGameTimer() + Config.Crawl.StepMs[side][dir]
end

local function roll(ped)
    side = side == 'onfront' and 'onback' or 'onfront'
    restPose(ped, 1.5)
    stepUntil = GetGameTimer() + 600
end

local function crawlLoop()
    local nextCheck = 0
    local turnSpeed = Config.Crawl.TurnSpeed

    while KD.crawling do
        local ped = PlayerPedId()
        local now = GetGameTimer()

        for i = 1, #BLOCK do DisableControlAction(0, BLOCK[i], true) end

        if not busy then
            if now >= stepUntil then
                if IsDisabledControlPressed(0, 32) then
                    stroke(ped, 'fwd')
                elseif IsDisabledControlPressed(0, 33) then
                    stroke(ped, 'bwd')
                elseif IsDisabledControlJustPressed(0, 22) then
                    roll(ped)
                end
            end

            local turn = (IsDisabledControlPressed(0, 34) and 1 or 0) - (IsDisabledControlPressed(0, 35) and 1 or 0)
            if turn ~= 0 then
                SetEntityHeading(ped, GetEntityHeading(ped) + turn * turnSpeed * GetFrameTime())
            end
        end

        if now >= nextCheck then
            nextCheck = now + 250
            if IsPedDeadOrDying(ped, true) or IsPedInAnyVehicle(ped, false) or IsPedSwimming(ped)
                or IsPedRagdoll(ped) or IsPedFalling(ped) or KD.active then
                KD.StopCrawl(true)
            elseif not busy and now >= stepUntil
                and not IsEntityPlayingAnim(ped, DICT, side .. '_fwd', 3)
                and not IsEntityPlayingAnim(ped, DICT, side .. '_bwd', 3) then
                restPose(ped)   -- something cleared our animation, lie back down
            end
        end

        Wait(0)
    end
end

function KD.StartCrawl()
    if KD.crawling or busy or not Config.Crawl.Enabled then return end
    local ped = PlayerPedId()
    if KD.active or KD.prompt or not KD.CanAct(ped) then
        KD.Notify(L('cant_now'), 'error')
        return
    end
    if not KD.LoadDict(DICT) then return end

    KD.crawling, busy, side, stepUntil = true, true, 'onfront', 0
    LocalPlayer.state:set('crawling', true, true)
    CreateThread(crawlLoop)

    if Config.Crawl.Dive and GetEntitySpeed(ped) >= Config.Crawl.DiveSpeed and KD.LoadDict(DIVE.dict) then
        TaskPlayAnim(ped, DIVE.dict, DIVE.anim, 8.0, -8.0, -1, 0, 0.0, false, false, false)
        Wait(math.floor(GetAnimDuration(DIVE.dict, DIVE.anim) * 1000 * 0.75))
        if not KD.crawling then busy = false return end
        restPose(ped, 4.0)
    else
        restPose(ped, 1.5)   -- slow blend = lowering yourself to the ground
        Wait(500)
    end
    busy = false
end

function KD.StopCrawl(instant)
    if not KD.crawling then return end
    KD.crawling = false
    LocalPlayer.state:set('crawling', false, true)

    local ped = PlayerPedId()
    local lastSide = side
    if instant or IsPedDeadOrDying(ped, true) then
        busy = false
        StopAnimTask(ped, DICT, lastSide .. '_fwd', 4.0)
        StopAnimTask(ped, DICT, lastSide .. '_bwd', 4.0)
        return
    end

    busy = true
    CreateThread(function()
        local dur = 0
        if lastSide == 'onfront' and KD.LoadDict(GETUP.dict) then
            dur = GetAnimDuration(GETUP.dict, GETUP.anim)
        end
        if dur > 0 then
            TaskPlayAnim(ped, GETUP.dict, GETUP.anim, 4.0, -4.0, -1, 0, 0.0, false, false, false)
            Wait(math.floor(dur * 1000))
        else
            StopAnimTask(ped, DICT, lastSide .. '_fwd', 1.5)
            StopAnimTask(ped, DICT, lastSide .. '_bwd', 1.5)
            Wait(500)
        end
        ClearPedTasks(ped)
        busy = false
    end)
end

local function toggle()
    if KD.crawling then KD.StopCrawl() else KD.StartCrawl() end
end

for _, name in ipairs(Config.Commands.crawl or {}) do
    RegisterCommand(name, toggle, false)
end
RegisterCommand('kd_crawl', toggle, false)
RegisterKeyMapping('kd_crawl', L('key_crawl'), 'keyboard', Config.Keys.crawl)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and KD.crawling then
        ClearPedTasks(PlayerPedId())
    end
end)
