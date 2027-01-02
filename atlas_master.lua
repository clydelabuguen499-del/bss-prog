--====================================================================
-- atlas_master.lua v8.0.25 | 1537690962 | Low-memory mode, bounded boot and recovery
-- FPS values are requested caps. The 45-FPS nudge briefly steps sideways and jumps.

--====================================================================
local M = {}
M.CFG = {
    PLACE_ID             = 1537690962,
    ATLAS_URL            = "https://github.com/chris12089/atlasbss/releases/latest/download/script.lua",
    CACHE_FILE           = "atlas_cache_v6.lua",
    EARLY_2D             = true,   -- Start before client sync. Manual 3D remains available.
    COSMETICS_2D         = true, -- Scoped reference cleanup; see COS counts.
    EARLY_PARTICLES      = true, -- First ready pass independent of RAM.
    EARLY_TEXTURES       = true,   -- No RAM threshold for 2D avatar textures.
    TRIM_BEE_FACES       = true,   -- Exact Face decals under Bees only.
    TRIM_ACCESSORY_TEXTURES = true, -- Other players only, 2D only.
    RAM_TRIM_MB          = 1000,   -- Soft target only, never a restart threshold.
    BOOT_FPS             = 30,
    STEADY_FPS           = 15,      -- Steady requested cap
    NUDGE_FPS            = 20,
    DISABLE_3D_ON_SETTLE = true,    -- Manual 3D available from the HUD
    BOOT_TIMEOUT         = 75,
    BOOT_HARD_CAP_SEC    = 180,
    MAX_LOAD_ATTEMPTS    = 5,
    SIDEBAR_WAIT_SEC     = 45,
    SETTLE_AFTER_LOAD    = 8,
    -- RAM Hysteresis & OOM Guard (MB)
    RAM_SOFT_2D_MB       = 1950,
    RAM_CLEAR_2D_MB      = 1700,
    RAM_OOM_MB           = 2350,
    RAM_OOM_STRIKES      = 3,
    RAM_CRITICAL_MB      = 2500,
    -- Telemetry & Stall Detection (15-min rolling window)
    FAST_TICK            = 1.5,
    SLOW_TICK            = 30,
    RING_SLOTS           = 31,
    STALL_RATE_MIN       = 100,
    STALL_AMBER_SEC      = 600,     -- 10 min -> Amber
    STALL_REJOIN_SEC     = 1800,
    STALL_RED_SEC        = 1200,    -- 20 min -> Red
    -- Convert-Aware Anti-Stuck & Dead-Desync Recovery (100% legit walking / respawn)
    STUCK_XZ_DIST        = 5.0,
    NUDGE_AT_SEC         = 45,
    CORNER_AT_SEC        = 12, -- grounded empty-bag walk only
    RESET_AT_SEC         = 105,
    LOOP_WINDOW_SEC      = 720,     -- 3 resets within 12 min trips loop-breaker
    CONVERT_HOLD_SEC     = 6,
    DEAD_RESCUE_SEC      = 12,      -- Try 60 FPS Dead-state sync if stuck dead >12s
    DEAD_REJOIN_SEC      = 30,      -- Clean rejoin if character never respawns after 30s
    -- Reconnect & Session-Lock Backoff
    NORMAL_REJOIN_SEC    = 18,
    LOCK_BACKOFF         = { 180, 300, 600 },
    TP_COOLDOWN_SEC      = 35,
    FLUSH_BASE_SEC       = 10800,   -- 3 hours (+ per-UID stagger)
    -- Silent-Atlas-Freeze Watchdog, Static Map Strip, Discord Webhook & 21-Day Bench Log
    FREEZE_REJOIN_SEC    = 1080,    -- 18 min zero-activity rejoin (catches silent Atlas freezes)
    DISCORD_WEBHOOK      = "<REDACTED_WEBHOOK_URL>",
    DISCORD_DIGEST_ENABLED = true,  -- Send staggered 6h fleet progress digest with CSV log
    WEBHOOK_COOLDOWN_SEC = 180,     -- Per-alert cooldown (Milestones & Digests bypass)
    WEBHOOK_JITTER_MAX   = 12,      -- 1..12s random jitter to prevent 8-clone Discord 429 storms
    BENCH_LOG_SEC        = 21600,   -- Append 1 CSV benchmark row every 6h (0 = off)
    -- Pine Tree Forest Fallback Bounds (overridden dynamically from FlowerZones)
    PT_MIN_X             = -375,
    PT_MAX_X             = -280,
    PT_MIN_Z             = -240,
    PT_MAX_Z             = -135,
}
M.PROTECTED = {
    Collectibles = true, FlowerZones = true, Flowers = true,
    HivePlatforms = true, Honeycombs = true, Toys = true,
    NPCs = true, Monsters = true, Gates = true,
}
-- Early Boot Gate: breaks immediately if kicked during blue loading screen
if game.PlaceId ~= 0 and game.PlaceId ~= M.CFG.PLACE_ID then return end
function M.service(name)
    local ok, obj = pcall(function() return game:GetService(name) end)
    if ok then return obj end
end
local GuiService = M.service("GuiService")
local loadDeadline = os.clock() + 20
local env = (type(getgenv) == "function" and getgenv()) or _G
if env.__ATLAS_MASTER_ACTIVE then return end
if type(env.ATLAS_OVERRIDES) == "table" then
    for k, v in pairs(env.ATLAS_OVERRIDES) do
        if k ~= "PLACE_ID" and M.CFG[k] ~= nil and type(v) == type(M.CFG[k]) then
            if k=="LOCK_BACKOFF" then
                local checked={}
                for i=1,math.min(10,#v) do
                    local delay=v[i]
                    if type(delay)~="number" or not (delay>=1 and delay<=3600) then break end
                    checked[i]=delay
                end
                if #checked>0 and #checked==#v then M.CFG[k]=checked end
            elseif type(v)~="number" or (v==v and math.abs(v)<math.huge) then
                M.CFG[k] = v
            end
        end
    end
    local function bounded(n, fallback, low, high)
        if n ~= n or math.abs(n) == math.huge then n = fallback end
        return math.max(low,math.min(high,math.floor(n)))
    end
    M.CFG.CORNER_AT_SEC = bounded(M.CFG.CORNER_AT_SEC,12,10,40)
    M.CFG.TP_COOLDOWN_SEC = bounded(M.CFG.TP_COOLDOWN_SEC,35,5,600)
    M.CFG.RAM_TRIM_MB = bounded(M.CFG.RAM_TRIM_MB,1000,800,4096)
    M.CFG.RAM_OOM_MB = bounded(M.CFG.RAM_OOM_MB,2350,512,4096)
    M.CFG.RAM_OOM_STRIKES = bounded(M.CFG.RAM_OOM_STRIKES,3,1,20)
    M.CFG.RING_SLOTS = bounded(M.CFG.RING_SLOTS,31,5,720)
    M.CFG.MAX_LOAD_ATTEMPTS = bounded(M.CFG.MAX_LOAD_ATTEMPTS,3,1,10)
    M.CFG.BOOT_HARD_CAP_SEC = bounded(M.CFG.BOOT_HARD_CAP_SEC,180,60,600)
    M.CFG.RAM_CRITICAL_MB = bounded(M.CFG.RAM_CRITICAL_MB,2500,bounded(M.CFG.RAM_OOM_MB,2350,2350,4096),4096)
    M.CFG.STALL_REJOIN_SEC = bounded(M.CFG.STALL_REJOIN_SEC,1800,bounded(M.CFG.STALL_RED_SEC,1200,1200,86400),86400)
    M.CFG.STEADY_FPS           = math.max(15, math.floor(tonumber(M.CFG.STEADY_FPS) or 15))
    M.CFG.NUDGE_FPS            = math.max(15, math.floor(tonumber(M.CFG.NUDGE_FPS) or 20))
    M.CFG.BOOT_FPS             = math.max(15, math.floor(tonumber(M.CFG.BOOT_FPS) or 30))
    M.CFG.FAST_TICK            = math.max(0.5, tonumber(M.CFG.FAST_TICK) or 1.5)
    M.CFG.SLOW_TICK            = math.max(5, tonumber(M.CFG.SLOW_TICK) or 30)
    M.CFG.WEBHOOK_COOLDOWN_SEC = math.max(0, tonumber(M.CFG.WEBHOOK_COOLDOWN_SEC) or 180)
    M.CFG.WEBHOOK_JITTER_MAX   = math.max(0, math.floor(tonumber(M.CFG.WEBHOOK_JITTER_MAX) or 12))
    M.CFG.BENCH_LOG_SEC        = math.max(0, tonumber(M.CFG.BENCH_LOG_SEC) or 21600)
end
if game.PlaceId == M.CFG.PLACE_ID and type(setfpscap) == "function" then
    pcall(setfpscap, M.CFG.BOOT_FPS)
end
-- Apply the existing low-detail preferences before the loading wait as well.
if game.PlaceId==M.CFG.PLACE_ID and M.CFG.EARLY_2D and M.CFG.DISABLE_3D_ON_SETTLE then
    pcall(function() settings().Rendering.QualityLevel=Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel=Enum.MeshPartDetailLevel.Level01 end)
end
while not game:IsLoaded() and os.clock() < loadDeadline do
    local ok, kicked = pcall(function()
        local msg = GuiService:GetErrorMessage()
        if msg and msg ~= "" then return true end
        local gui = M.service("CoreGui"):FindFirstChild("RobloxPromptGui")
        return gui and gui:FindFirstChild("ErrorPrompt", true)
    end)
    if ok and kicked then break end
    task.wait(0.5)
end
if game.PlaceId ~= 0 and game.PlaceId ~= M.CFG.PLACE_ID then return end
if env.__ATLAS_MASTER_ACTIVE then return end
-- Shared Zero-Override Coordination Bus (preserve fields if CUSTOM_PROG loaded first)
if type(env.BSS_BUS) ~= "table" then env.BSS_BUS = {} end
local BUS = env.BSS_BUS
if BUS.isReconnecting then return end
BUS.atlasReady = false
BUS.isConverting = false
BUS.honeyPerHr = 0
if BUS.isReconnecting == nil then BUS.isReconnecting = false end
if BUS.hiveBurstActive == nil then BUS.hiveBurstActive = false end
if BUS.progSummary == nil then BUS.progSummary = "" end
if type(BUS.milestoneMsg) ~= "string" then BUS.milestoneMsg = nil end
-- Services
M.S = {
    Players      = M.service("Players"),
    RunService   = M.service("RunService"),
    Lighting     = M.service("Lighting"),
    StarterGui   = M.service("StarterGui"),
    SoundService = M.service("SoundService"),
    GuiService   = GuiService,
    Teleport     = M.service("TeleportService"),
    VirtualUser  = M.service("VirtualUser"),
    Stats        = M.service("Stats"),
    HttpService  = M.service("HttpService"),
    CoreGui      = M.service("CoreGui"),
}
if not M.S.Players or not M.S.Teleport then return end
env.__ATLAS_MASTER_ACTIVE = true
loadDeadline = os.clock() + M.CFG.BOOT_TIMEOUT
while not M.S.Players.LocalPlayer and os.clock() < loadDeadline do task.wait(0.2) end
local LP = M.S.Players.LocalPlayer
if not LP or (game.PlaceId ~= 0 and game.PlaceId ~= M.CFG.PLACE_ID) then
    env.__ATLAS_MASTER_ACTIVE = nil
    warn("Atlas boot stopped before player or place verification")
    return
end
local UID = tonumber(LP.UserId) or 0
local SLOT = UID % 8
math.randomseed(os.time() + (UID % 100000))
-- Runtime State
M.ST = {
    uid              = UID,
    slot             = SLOT,
    rejoinFile       = "atlas_rejoin_" .. tostring(UID) .. ".txt",
    lockFile         = "atlas_lock_" .. tostring(UID) .. ".txt",
    benchFile        = "atlas_bench_" .. tostring(UID) .. ".csv",
    benchInitDone    = false,
    lastBenchClock   = os.clock(),
    lastActClock     = os.clock(),
    lastActPos       = nil,
    lastActHoney     = nil,
    lastActPollen    = nil,
    stallAlerted     = false,
    currentFps = 0,
    render3D         = true,
    auto2DActive     = false,
    manual3DOverride = false,
    manual2DLocked   = false,
    rcConfirmed      = false,
    oomStrikes       = 0,
    lastFlushClock   = os.clock(),
    flushInterval    = M.CFG.FLUSH_BASE_SEC + (SLOT * 180),
    healthyCleared   = false,
    bootClock        = os.clock(),
    readyAt          = os.clock(),
    -- Cumulative Earned Honey Ring Buffer (immune to Honey spending drops!)
    ringH            = table.create(M.CFG.RING_SLOTS, 0),
    ringT            = table.create(M.CFG.RING_SLOTS, 0),
    ringHead         = 0,
    ringCount        = 0,
    prevRawHoney     = nil,
    earnedTotal      = 0,
    stallSec         = 0,
    pineCrowd        = 0,
    ptBounds         = nil,
    lastRamMb        = 0,
    -- Anti-Stuck & Convert State
    lastPollen       = -1,
    lastConvertClock = -math.huge,
    lastPos          = nil,
    stuckHoney       = nil,
    stuckPollen      = nil,
    stuckSec         = 0,
    idleTicks        = 0,
    nudgeDone        = false,
    isNudging        = false,
    deadSec          = 0,
    resetTimes       = { 0, 0, 0 },
    resetIdx         = 1,
    loopTripped      = false,
    loopTripHoney    = 0,
    -- Deferred VFX Queue & Late-Folder Flags
    vfxQueue         = {},
    queued           = {},
    vfxDropped       = 0,
    longGaps         = 0,
    longestGap       = 0,
    ramPeak          = 0,
    ramSamples       = {},
    ramIndex         = 0,
    vfxPrev          = {},
    vfxSize          = 0,
    vfxBootDrops     = 0,
    vfxDropTime      = {},
    vfxDropCount     = {},
    hooks = {},
    alertCooldowns   = {},
    -- Reconnect Teleport Status
    tpFailed         = false,
    lastTpResult     = nil,
}

--====================================================================
-- 1. UTILITIES & PER-USERID FILE ISOLATION

--====================================================================
M.U = {}

function M.U.syncCap(force)
    local st, cfg = M.ST, M.CFG
    local boost = BUS.isReconnecting or not BUS.atlasReady or st.deadAt or st.resetAt
    local fps = boost and cfg.BOOT_FPS or (st.isNudging and cfg.NUDGE_FPS or cfg.STEADY_FPS)
    if BUS.isReconnecting then fps = cfg.STEADY_FPS end
    fps = math.max(15, math.floor(fps))
    if not force and st.currentFps == fps then return end
    local ok, result = false, nil
    if type(setfpscap) == "function" then ok, result = pcall(setfpscap, fps) end
    st.currentFps = ok and result ~= false and fps or 0
end

function M.U.set3D(enabled)
    if not M.S.RunService then return false end
    local ok, result = pcall(function()
        return M.S.RunService:Set3dRenderingEnabled(enabled)
    end)
    if not ok or result == false then return false end
    if M.DAILY and M.ST.render3D~=enabled then
        M.DAILY.frames,M.DAILY.was3D,M.DAILY.fps=0,false,nil
    end
    M.ST.render3D = enabled
    if not enabled then
        M.ST.previewAt,M.ST.renderRetryAt,M.ST.renderPaused,M.ST.renderFails=nil,nil,false,0
    end
    if enabled then
        M.ST.trimPass=nil
        if M.COS then pcall(M.COS.restore,true) end
        if M.VFX and M.VFX.restoreFaces then pcall(M.VFX.restoreFaces,nil) end
        if M.VFX and M.VFX.restoreTextures then pcall(M.VFX.restoreTextures,true) end
    end
    if M.DAILY and M.DAILY.syncFrames then pcall(M.DAILY.syncFrames) end
    if not enabled and M.VFX then pcall(M.VFX.sleep) end
    if M.UI then pcall(M.UI.update3DBtn) end
    return true
end

function M.U.connect(signal, fn)
    if not signal then return end
    local ok, conn = pcall(function()
        return signal:Connect(function(...) pcall(fn, ...) end)
    end)
    if ok then return conn end
end

function M.U.disconnect(c)
    if c then pcall(function() c:Disconnect() end) end
end

function M.U.guiRoot()
    if type(gethui) == "function" then
        local ok, root = pcall(gethui)
        if ok and typeof(root) == "Instance" then return root end
    end
    return M.S.CoreGui
end

function M.U.readStr(path)
    if type(isfile) == "function" and type(readfile) == "function" then
        local okE, exists = pcall(isfile, path)
        if okE and exists then
            local okR, data = pcall(readfile, path)
            if okR and type(data) == "string" then return data end
        end
    end
    return nil
end

function M.U.writeStr(path, content)
    if type(writefile) == "function" then
        local ok, r = pcall(writefile, path, tostring(content))
        return ok and r ~= false
    end
end

function M.U.delFile(path)
    if type(isfile) == "function" and type(delfile) == "function" then
        local okE, exists = pcall(isfile, path)
        if okE and exists then pcall(delfile, path) end
    end
end

function M.U.getCoreStat(name)
    local ok, value = pcall(function()
        local cs = LP:FindFirstChild("CoreStats")
        local obj = cs and cs:FindFirstChild(name)
        return obj and obj.Value
    end)
    if ok and type(value) == "number" and value >= 0 and value < math.huge then return value end
    return nil
end

function M.U.getRamMb()
    if not M.S.Stats then return nil end
    local ok, mb = pcall(function() return M.S.Stats:GetTotalMemoryUsageMb() end)
    if ok and type(mb) == "number" and mb > 0 and mb < math.huge then return mb end
    return nil
end

function M.U.fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e15 then return string.format("%.1fQ", n / 1e15)
    elseif n >= 1e12 then return string.format("%.1fT", n / 1e12)
    elseif n >= 1e9 then return string.format("%.1fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.0fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.0fK", n / 1e3)
    end
    return tostring(math.floor(n))
end

function M.U.fmtRam(mb)
    if not mb or mb <= 0 then return "?M" end
    return string.format("%dM", math.floor(mb))
end

function M.U.hideCoreGui()
    pcall(function() M.S.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end)
    pcall(function() M.S.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false) end)
    pcall(function() M.S.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
    pcall(function() M.S.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
end

function M.U.httpGetTimeout(url, timeoutSec)
    local done, ok, res = false, false, "timeout"
    local worker = task.spawn(function()
        ok, res = pcall(function() return game:HttpGet(url) end)
        done = true
    end)
    local deadline = os.clock() + (timeoutSec or 15)
    while not done and os.clock() < deadline do
        if BUS.isReconnecting then break end
        task.wait(0.25)
    end
    if not done and type(task.cancel) == "function" then pcall(task.cancel, worker) end
    return done and ok and not BUS.isReconnecting, done and res or "timeout"
end

function M.U.compileLua(source)
    if type(source) ~= "string" or #source < 40 then return nil end
    local first = source:match("%S")
    if not first or first == "<" then return nil end
    if type(loadstring) ~= "function" then return nil end
    local ok, fn = pcall(loadstring, source)
    return ok and type(fn) == "function" and fn or nil
end

-- Honor Discord 429s per instance. Never replay an ambiguous timeout.
function M.U.postAlert(req, packet)
    for attempt = 1, 2 do
        local resumeAt = M.ST.alertResumeAt or 0
        if resumeAt > os.clock() then
            if resumeAt - os.clock() > 120 then return end
            task.wait(resumeAt - os.clock() + SLOT * 0.25)
            if os.clock() < (M.ST.alertResumeAt or 0) then return end
        end
        local response = req(packet)
        if type(response) ~= "table" or tonumber(response.StatusCode or response.Status) ~= 429 then return end
        local headers = response.Headers
        local seconds = type(headers) == "table" and tonumber(headers["Retry-After"] or headers["retry-after"]) or 0
        if type(response.Body) == "string" then
            local ok, decoded = pcall(function() return M.S.HttpService:JSONDecode(response.Body) end)
            if ok and type(decoded) == "table" then
                seconds = math.max(seconds, tonumber(decoded.retry_after) or 0)
            end
        end
        if seconds ~= seconds or seconds <= 0 or seconds == math.huge then seconds = 5 end
        M.ST.alertResumeAt = math.max(M.ST.alertResumeAt or 0, os.clock() + math.max(1,seconds))
    end
end

function M.U.sendWebhook(title, detail, opts)
    local url = M.CFG.DISCORD_WEBHOOK
    if type(url) ~= "string" or url:sub(1,8) ~= "https://" or #url < 20 then return end
    local req = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(http) == "table" and type(http.request) == "function" and http.request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
    if not req or not M.S.HttpService then return end
    local tKey = tostring(title or "Alert")
    local bypass = (tKey == "Milestone") or (type(opts) == "table" and opts.bypassCooldown == true)
    local now = os.clock()
    if not bypass then
        local lastAt = M.ST.alertCooldowns[tKey]
        if lastAt and (now - lastAt) < M.CFG.WEBHOOK_COOLDOWN_SEC then return end
        M.ST.alertCooldowns[tKey] = now
    end
    local urgent = type(opts) == "table" and opts.urgent == true
    local extraDelay = (type(opts) == "table" and tonumber(opts.extraDelay)) or 0
    local maxJit = math.max(0, math.floor(tonumber(M.CFG.WEBHOOK_JITTER_MAX) or 12))
    local jitSec = (maxJit > 0) and math.random(1, maxJit) or 0
    local delaySec = urgent and 0 or (jitSec + math.max(0, extraDelay))
    local body = string.format(
        "**[%s | UID %d]** %s\n%s | RAM: %s | Rate: %s/h | PT:%d",
        tostring(LP.Name), UID, tKey, tostring(detail or ""),
        M.U.fmtRam(M.ST.lastRamMb), M.U.fmtNum(BUS.honeyPerHr), M.ST.pineCrowd
    )
    task.spawn(function()
        if delaySec > 0 then task.wait(delaySec) end
        pcall(function()
            local payload = M.S.HttpService:JSONEncode({ content = body, allowed_mentions = { parse = {} } })
            M.U.postAlert(req, {
                Url = url,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = payload,
            })
        end)
    end)
end

function M.U.appendBenchLog(now)
    if M.CFG.BENCH_LOG_SEC <= 0 or type(writefile) ~= "function" then return end
    local path = M.ST.benchFile
    local header = "UnixTime,UptimeHrs,Honey,HoneyPerHr,RamMB,ProgSummary\n"
    local uptimeHrs = string.format("%.2f", (now - M.ST.bootClock) / 3600)
    local honey = M.U.getCoreStat("Honey") or 0
    local cleanProg = tostring(BUS.progSummary or ""):gsub("[,\r\n]", " ")
    local row = string.format(
        "%d,%s,%.0f,%d,%d,%s\n",
        os.time(), uptimeHrs, honey, tonumber(BUS.honeyPerHr) or 0, math.floor(M.ST.lastRamMb), cleanProg
    )
    if type(appendfile) == "function" and type(isfile) == "function" then
        local ok, exists = pcall(isfile, path)
        if ok and exists then
            local wrote, result = pcall(appendfile, path, row)
            return wrote and result ~= false
        end
    end
    local existing = M.U.readStr(path)
    if not existing then
        if type(isfile) ~= "function" then return false end
        local ok, exists = pcall(isfile, path)
        if not ok or exists then return false end
        existing = header
    end
    return M.U.writeStr(path, existing .. row)
end

--====================================================================
-- 2. TARGETED VFX CULLING & ANDROID GPU/AUDIO SUPPRESSION

--====================================================================
M.VFX = {}

function M.VFX.isProtected(inst)
    local cur = inst
    local myChar = LP.Character
    while cur and cur ~= workspace do
        if cur == myChar then return true end
        if cur.Parent == workspace and M.PROTECTED[cur.Name] then return true end
        cur = cur.Parent
    end
    return false
end

-- Only classes handled by stripObject enter the queue. BasePart includes
-- MeshPart, unions and other subclasses. Do not discard disabled emitters
-- during construction, since their properties may change before the drain.
M.VFX.kinds = {
    ParticleEmitter=1, Trail=1, Beam=1, Fire=1, Smoke=1, Sparkles=1,
    PointLight=1, SpotLight=1, SurfaceLight=1, Highlight=1, BillboardGui=1,
    Explosion=2, Sound=3, Decal=4, Texture=4,
    Part=5, MeshPart=5, UnionOperation=5,
}
function M.VFX.kind(inst)
    return M.VFX.kinds[inst.ClassName] or (inst:IsA("BasePart") and 5 or nil)
end

-- Timestamped second buckets. A stale bucket expires even after a long pause.
function M.VFX.drop()
    local st=M.ST
    st.vfxDropped=st.vfxDropped+1
    if not BUS.atlasReady then
        st.vfxBootDrops=st.vfxBootDrops+1
        return
    end
    local sec=os.time()
    local i=sec%60+1
    if st.vfxDropTime[i]~=sec then
        st.vfxDropTime[i],st.vfxDropCount[i]=sec,0
    end
    st.vfxDropCount[i]=st.vfxDropCount[i]+1
end

function M.VFX.recentDrops()
    local st,now,total=M.ST,os.time(),0
    for i,t in pairs(st.vfxDropTime) do
        if t<=now and t>now-60 then total=total+st.vfxDropCount[i] end
    end
    return total
end

-- Intrusive FIFO via side tables. No array shifting, per-entry tables or
-- tombstones. Removal frees capacity immediately, including mid-queue.
function M.VFX.remove(inst,hook)
    local st=M.ST
    if not inst or not st.queued[inst] or (hook and st.queued[inst]~=hook) then return end
    local prev,nxt=st.vfxPrev[inst],st.vfxQueue[inst]
    if prev then st.vfxQueue[prev]=nxt else st.vfxHead=nxt end
    if nxt then st.vfxPrev[nxt]=prev else st.vfxTail=prev end
    st.queued[inst],st.vfxQueue[inst],st.vfxPrev[inst]=nil,nil,nil
    st.vfxSize=st.vfxSize-1
end

function M.VFX.enqueue(inst,hook)
    local st=M.ST
    if BUS.isReconnecting or not inst or not inst.Parent then return end
    local old=st.queued[inst]
    if old then
        if not hook or old==hook then return end
        M.VFX.remove(inst)
    end
    if not M.VFX.kind(inst) then return end
    if st.vfxSize>=600 then M.VFX.drop() return end
    local tail=st.vfxTail
    st.queued[inst]=hook or true
    if tail then st.vfxQueue[tail]=inst else st.vfxHead=inst end
    st.vfxPrev[inst]=tail
    st.vfxTail=inst
    st.vfxSize=st.vfxSize+1
end

function M.VFX.stripObject(inst,hideParts)
    if not inst or not inst.Parent then return end
    local kind=M.VFX.kind(inst)
    if not kind or M.VFX.isProtected(inst) then return end
    if kind==1 then
        if not hideParts and (inst.ClassName=="BillboardGui" or inst.ClassName=="Highlight") then return end
        if inst.Enabled then inst.Enabled=false end
    elseif kind==2 then
        if inst.Visible then inst.Visible=false end
    elseif kind==3 then
        return -- master volume already muted; do not stop game playback
    elseif kind==4 then
        if hideParts and inst.Transparency~=1 then inst.Transparency=1 end
    elseif kind==5 then
        if inst.CastShadow then inst.CastShadow=false end
        if hideParts and inst.LocalTransparencyModifier~=1 then inst.LocalTransparencyModifier=1 end
    end
end

-- Both initial discovery and deferred writes are protected by their callers.
function M.VFX.apply(obj,hook)
    if not obj or not obj.Parent then return end
    if hook and hook~=true then
        if M.ST.hooks[hook.key]~=hook or not hook.root.Parent
            or not obj:IsDescendantOf(hook.root) then return end
    end
    M.VFX.stripObject(obj,type(hook)=="table" and hook.key=="Particles")
end

function M.VFX.drainQueue(budget)
    local st=M.ST
    if st.vfxSize==0 or BUS.isReconnecting then return end
    local deadline=os.clock()+(budget<=12 and 0.001 or (st.vfxSize<=10 and 0.0015 or 0.003))
    for _=1,math.min(40,budget,st.vfxSize) do
        local obj=st.vfxHead
        if not obj or os.clock()>=deadline then break end
        local hook=st.queued[obj]
        M.VFX.remove(obj)
        pcall(M.VFX.apply,obj,hook)
    end
end

function M.VFX.walk(root, visit, owner, visualEpoch)
    local stack, deadline = {root}, os.clock() + 0.002
    while #stack > 0 do
        if BUS.isReconnecting then return end
        if visualEpoch and (M.ST.render3D==false or visualEpoch~=M.ST.visualEpoch) then return end
        if owner and M.ST.hooks[owner.key]~=owner then return end
        local obj = table.remove(stack)
        if obj == root or (obj.Parent and obj:IsDescendantOf(root) and not M.VFX.isProtected(obj)) then
            if obj ~= root then pcall(visit, obj) end
            if obj == root or obj.Parent then
                local children = obj:GetChildren()
                for i = #children, 1, -1 do
                    stack[#stack+1] = children[i]
                    if i%128==0 and os.clock()>=deadline then
                        task.wait()
                        if BUS.isReconnecting or (owner and M.ST.hooks[owner.key]~=owner)
                            or (visualEpoch and visualEpoch~=M.ST.visualEpoch) then return end
                        deadline=os.clock()+0.002
                    end
                end
            end
        end
        if os.clock() >= deadline then
            task.wait()
            deadline = os.clock() + 0.002
        end
    end
    return true
end

function M.VFX.unbind(key)
    local st=M.ST
    local old=st.hooks[key]
    if not old then return end
    st.hooks[key]=nil
    M.U.disconnect(old.conn)
    M.U.disconnect(old.removing)
    -- Rare root swap. Only scan live entries, at most 600.
    local obj=st.vfxHead
    while obj do
        local nxt=st.vfxQueue[obj]
        M.VFX.remove(obj,old)
        obj=nxt
    end
end

function M.VFX.bind(key,root)
    -- A yielded initial scan or camera change must not re-arm these in 2D.
    if M.ST.render3D==false or M.ST.renderPaused then
        if M.ST.hooks[key] then M.VFX.unbind(key) end
        return
    end
    local hooks=M.ST.hooks
    local old=hooks[key]
    if old and old.root==root and old.conn.Connected then return end
    if old then M.VFX.unbind(key) end
    if not root or root==workspace or BUS.isReconnecting then return end
    local hook={key=key,root=root}
    hook.conn=M.U.connect(root.DescendantAdded,function(obj)
        if hooks[key]==hook then M.VFX.enqueue(obj,hook) end
    end)
    if not hook.conn then return end
    hooks[key]=hook
    hook.removing=M.U.connect(root.DescendantRemoving,function(obj)
        if hooks[key]==hook and M.ST.queued[obj] then M.VFX.remove(obj,hook) end
    end)
    -- Initial discovery is frame-sliced and does not compete for queue slots.
    M.VFX.walk(root,function(obj)
        if hooks[key]==hook and not M.ST.queued[obj] then
            M.VFX.stripObject(obj,key=="Particles")
        end
    end,hook)
end

M.VFX.playerHooks={}
function M.VFX.unhookPlayer(plr)
    local pair=M.VFX.playerHooks[plr]
    if pair then
        M.VFX.playerHooks[plr]=nil
        M.U.disconnect(pair.added)
        M.U.disconnect(pair.removing)
    end
    M.VFX.bind(plr,nil)
end

function M.VFX.hookOtherPlayer(plr)
    if M.ST.waitForVisuals or M.ST.renderPaused or M.ST.render3D==false or BUS.isReconnecting or not plr or plr == LP or not plr.Parent or M.VFX.playerHooks[plr] then return end
    local pair={}
    M.VFX.playerHooks[plr]=pair
    pair.added=M.U.connect(plr.CharacterAdded,function(char)
        if M.VFX.playerHooks[plr]==pair and plr.Character==char then M.VFX.bind(plr,char) end
    end)
    pair.removing=M.U.connect(plr.CharacterRemoving, function(char)
        if M.VFX.playerHooks[plr]~=pair then return end
        local h = M.ST.hooks[plr]
        if h and h.root == char then M.VFX.bind(plr, nil) end
    end)
    M.VFX.bind(plr, plr.Character)
end

-- Release all visual references in one pass. Never touch gameplay connections.
function M.VFX.sleep()
    M.ST.visualEpoch=(M.ST.visualEpoch or 0)+1
    local st=M.ST
    for _=1,math.min(st.vfxSize,600) do
        if not st.vfxHead then break end
        M.VFX.remove(st.vfxHead)
    end
    for plr in pairs(M.VFX.playerHooks) do M.VFX.unhookPlayer(plr) end
    for key in pairs(st.hooks) do M.VFX.unbind(key) end
    -- Release old FIFO table capacity too, including after busy 3D sessions.
    st.vfxHead,st.vfxTail,st.vfxSize=nil,nil,0
    st.vfxQueue,st.vfxPrev,st.queued={},{},{}
end

-- Query only one class per tick. Never query the entire workspace.
-- The engine may allocate the full match list. Copy a rotating bounded
-- sample into a weak queue, then release the list before the next tick.
function M.VFX.pickEffects(pass,kind)
    local st=M.ST
    local found=pass.root:QueryDescendants(kind)
    local count=#found
    if count==0 then return end
    local start=(st[kind] or 0)%count
    local take=math.min(300,count)
    for i=1,take do
        pass.stack[i]=found[(start+i-1)%count+1]
    end
    st[kind]=(start+take)%count
    pass.size=take
end

function M.VFX.finishTrim(st,pass,now)
    st.trimPass=nil
    if pass.changed==0 then
        st.emptyPasses=math.min(3,(st.emptyPasses or 0)+1)
        st.nextTrim=now+300*(1+st.emptyPasses)+SLOT*3
    else
        st.emptyPasses=0
    end
end

-- One short, interruptible cleanup on a high reading. No 2D listeners.
-- Only touch visual trails / particles below the dedicated Particles folder.
-- Weak references let short-lived game objects expire between guard ticks.
function M.VFX.trimTick(now)
    local st=M.ST
    if st.render3D~=false or not BUS.atlasReady or BUS.isReconnecting
        or (not M.CFG.EARLY_PARTICLES and (st.lastRamMb or 0)<=M.CFG.RAM_TRIM_MB) then
        st.trimPass=nil
        return
    end
    if BUS.isConverting or BUS.hiveBurstActive or st.isNudging or st.deadAt or st.resetAt
        or now<(st.lightUntil or 0) then
        st.nextTrim=math.max(st.nextTrim or 0,now+6)
        st.trimPass=nil
        return
    end
    local pass=st.trimPass
    if not pass then
        if now<(st.nextTrim or 0) then return end
        st.nextTrim=now+300+SLOT*3
        local root=workspace:FindFirstChild("Particles")
        if not root or not root:IsA("Folder") or M.VFX.isProtected(root) then return end
        pass={root=root,stack=setmetatable({},{__mode="v"}),size=0,left=600,untilAt=now+45,
            changed=0,query=not st.legacyTrim,phase=1}
        if not pass.query then pass.size=1 pass.stack[1]=root end
        st.trimPass=pass
    end
    local root=pass.root
    if now>=pass.untilAt or root.Parent~=workspace or root.Name~="Particles" then
        st.trimPass=nil
        return
    end
    if pass.query and pass.size==0 then
        local kind=pass.phase==1 and "ParticleEmitter" or "Trail"
        local start=os.clock()
        if not pcall(M.VFX.pickEffects,pass,kind) then
            st.legacyTrim=true
            pass.query=false
            pass.size=1
            pass.stack[1]=root
        else
            pass.phase=pass.phase+1
            if pass.phase>2 and pass.size==0 then M.VFX.finishTrim(st,pass,now) end
            if os.clock()-start>0.004 then
                st.trimPass=nil
                st.nextTrim=now+1200+SLOT*3
            end
            return
        end
    end
    local stop=os.clock()+0.001
    for i=1,40 do
        if pass.size==0 or pass.left<=0 then break end
        local obj=pass.stack[pass.size]
        pass.stack[pass.size]=nil
        pass.size,pass.left=pass.size-1,pass.left-1
        if obj and (obj==root or obj:IsDescendantOf(root)) and not M.VFX.isProtected(obj) then
            local kind=obj.ClassName
            if kind=="ParticleEmitter" or kind=="Trail" then
                if obj.Enabled then
                    obj.Enabled=false
                    pass.changed=pass.changed+1
                    pcall(function() obj:Clear() end)
                end
            elseif not pass.query and (obj==root or kind=="Folder" or kind=="Model" or kind=="Attachment" or obj:IsA("BasePart")) then
                local children=obj:GetChildren()
                local take=math.min(#children,pass.left-pass.size,600-pass.size)
                local offset=0
                if #children>take and take>0 then
                    offset=(st.trimOffset or 0)%#children
                    st.trimOffset=(offset+take)%#children
                end
                for j=1,take do
                    pass.size=pass.size+1
                    pass.stack[pass.size]=children[(offset+j-1)%#children+1]
                end
            end
        end
        if os.clock()>=stop then break end
    end
    if pass.left<=0 or (pass.size==0 and (not pass.query or pass.phase>2)) then
        M.VFX.finishTrim(st,pass,now)
    end
end

-- Store short content IDs only. Keep at most 64 handles until 3D or
-- the next ownership check. Never touch the local rig or BSS map objects.
function M.VFX.restoreTextures(all)
    local st=M.ST
    local held=st.accessoryIds
    if not held then return end
    local keep=0
    for mesh,id in pairs(held) do
        local ok,retain=pcall(function()
            local prop=M.VFX.clothingProps[mesh.ClassName] or (mesh.ClassName=="MeshPart" and "TextureID" or "TextureId")
            if mesh[prop]~="" then return false end -- respect a newer game edit
            if all or not mesh.Parent then mesh[prop]=id return false end
            local accessory=M.VFX.clothingProps[mesh.ClassName] and mesh or mesh:FindFirstAncestorOfClass("Accessory")
            local char=accessory and accessory.Parent
            local owner=char and M.S.Players:GetPlayerFromCharacter(char)
            if not all and owner and owner~=LP and char~=LP.Character
                and char.Parent and not M.VFX.isProtected(mesh) then return true end
            mesh[prop]=id
            return false
        end)
        if ok and retain then keep=keep+1 else held[mesh]=nil end
    end
    st.accessoryCount=keep
    if keep==0 then st.accessoryIds=nil end
end

M.VFX.clothingProps={Shirt="ShirtTemplate",Pants="PantsTemplate",ShirtGraphic="Graphic"}
function M.VFX.trimAccessories(now)
    local st=M.ST
    local enabled=M.CFG.TRIM_ACCESSORY_TEXTURES and st.render3D==false and BUS.atlasReady and not BUS.isReconnecting
    M.VFX.restoreTextures(not enabled)
    if now<(st.quickUntil or 0) or not enabled or (not M.CFG.EARLY_TEXTURES and (st.lastRamMb or 0)<=M.CFG.RAM_TRIM_MB) or now<(st.nextAccessory or 0)
        or BUS.hiveBurstActive or BUS.isConverting or st.isNudging or now<(st.lightUntil or 0) then return end
    st.nextAccessory=now+((st.lastRamMb or 0)>=1200 and 120 or 45)+SLOT
    local players=M.S.Players
    local list=players:GetPlayers()
    if #list<=1 or (st.accessoryCount or 0)>=64 then return end
    local start=os.clock()
    for _=1,#list do
        st.accessoryCursor=(st.accessoryCursor or SLOT)%#list+1
        local plr=list[st.accessoryCursor]
        local char=plr and plr.Character
        if plr~=LP and char and char~=LP.Character and char.Parent and not M.VFX.isProtected(char)
            and players:GetPlayerFromCharacter(char)==plr then
            local changed=0
            for _,a in ipairs(char:GetChildren()) do
                if (a.ClassName=="Accessory" or M.VFX.clothingProps[a.ClassName]) and a.Parent==char then
                    pcall(function()
                        local mesh,prop=a,M.VFX.clothingProps[a.ClassName]
                        if not prop then
                            local handle=a:FindFirstChild("Handle")
                            if not handle then return end
                            local part=handle.ClassName=="MeshPart"
                            mesh=part and handle or handle:FindFirstChildOfClass("SpecialMesh")
                            prop=part and "TextureID" or "TextureId"
                        end
                        if not mesh or M.VFX.isProtected(mesh) then return end
                        local id=mesh[prop]
                        if type(id)~="string" or #id>128 or not (id:match("^rbxassetid://%d+$")
                            or id:match("^https?://www%.roblox%.com/asset/%?id=%d+$")) then return end
                        mesh[prop]=""
                        if mesh[prop]=="" then
                            st.accessoryIds=st.accessoryIds or {}
                            st.accessoryIds[mesh]=id
                            st.accessoryCount=(st.accessoryCount or 0)+1
                            changed=changed+1
                        end
                    end)
                end
                if changed>=12 or (st.accessoryCount or 0)>=64 or os.clock()-start>=0.001 then break end
            end
            break -- one other avatar per slow cycle
        end
    end
end

-- Only temporary cosmetic references. Never traverse hive cells.
function M.VFX.restoreFaces(root)
    local st=M.ST
    st.faceBatch=nil
    local n=0
    for d,id in pairs(st.faceIds or {}) do
        local ok,keep=pcall(function()
            if d.Texture~="" then return false end
            if root and d:IsDescendantOf(root) and d.Name:lower()=="face" and not M.VFX.isProtected(d) then return true end
            d.Texture=id
            return false
        end)
        if ok and keep then n=n+1 else st.faceIds[d]=nil end
    end
    st.faceCount=n
    if n==0 then st.faceIds=nil end
    if not root then st.nextFaces=nil end
end

function M.VFX.faceTick(now)
    local st=M.ST
    if not M.CFG.TRIM_BEE_FACES or st.render3D~=false or BUS.isReconnecting or BUS.isConverting
        or BUS.hiveBurstActive or st.isNudging or now<(st.lightUntil or 0) then return end
    local batch=st.faceBatch
    if not batch and now<(st.nextFaces or 0) then return end
    local root=workspace:FindFirstChild("Bees")
    if not root or root.Parent~=workspace or M.VFX.isProtected(root) then
        st.faceBatch=nil
        if st.faceIds then M.VFX.restoreFaces(nil) end
        st.nextFaces=now+10
        return
    end
    if not batch or batch.root~=root or now>=batch.deadline then
        st.nextFaces=now+(st.facesInterval or 90)+SLOT
        M.VFX.restoreFaces(root)
        local list=root:GetChildren()
        if #list==0 or #list>512 then st.nextFaces=now+20 return end
        batch={root=root,list=list,i=1,deadline=now+50}
        st.faceBatch=batch
    end
    local stop=os.clock()+0.001
    for _=1,20 do
        local bee=batch.list[batch.i]
        if not bee or st.faceCount>=320 then st.faceBatch=nil break end
        batch.list[batch.i]=nil
        batch.i=batch.i+1
        if bee.Parent==root and (bee:IsA("Model") or bee:IsA("BasePart")) then
            local d=bee:FindFirstChild("Face",true) or bee:FindFirstChild("face",true)
            if d and d.ClassName=="Decal" and not M.VFX.isProtected(d) then
                pcall(function()
                    local id=d.Texture
                    if type(id)~="string" or #id>128 or not (id:match("^rbxassetid://%d+$")
                        or id:match("^https?://www%.roblox%.com/asset/%?id=%d+$")) then return end
                    d.Texture=""
                    if d.Texture=="" then
                        st.faceIds=st.faceIds or {}
                        st.faceIds[d]=id
                        st.faceCount=st.faceCount+1
                    end
                end)
            end
        end
        if os.clock()>=stop then break end
    end
end

do
-- Bounded cosmetic passes. No new workers or events. Only explicit graphics
-- and idle ambience are eligible. Counts are references, never MB saved.
M.COS={keys={"A","H","B","M","N","G","X"},
    limits={A=16,H=90,B=140,M=70,N=32,G=20,X=40},
    roots={A={"Music","Ambience","Ambient","BackgroundMusic","AmbienceSounds"},
        H={"Honeycombs"},B={"Bees"},M={"Decorations","Buildings","Scenery","MapDecorations"},
        N={"NPCs"},G={"Decorations","Buildings","Scenery","MapDecorations"}},
    decor={decoration=true,ornament=true,decor=true,pattern=true,background=true,
        wallpaper=true,trim=true,shadow=true,shine=true,border=true,sparkle=true},
    banned={cells=true,celltype=true,gifted=true,owner=true,quests=true,quest=true,
        dialogue=true,dialog=true,interaction=true,prompt=true,collectibles=true,
        tokens=true,flowerzones=true,flowers=true,shops=true,toys=true,gates=true,
        monsters=true,buttons=true,stats=true,indicators=true}}
local C=M.COS
function C.otherHive(h)
    local ref=LP:FindFirstChild("Honeycomb")
    local owner=h:FindFirstChild("Owner")
    if not ref or not ref:IsA("ObjectValue") or not ref.Value or ref.Value==h
        or not owner or not owner:IsA("ObjectValue") then return false end
    local p=owner.Value
    return p and p~=LP and p:IsA("Player") and p.Parent==M.S.Players and p.UserId~=LP.UserId
end
function C.safe(x,root,k)
    if not x.Parent or not root.Parent then return false end
    if k=="X" then
        local char=root.Parent
        if not char or not char.Parent then return false end
        local p=M.S.Players:GetPlayerFromCharacter(char)
        return char and char.Parent and char~=LP.Character and p and p~=LP
            and root.ClassName=="Accessory" and x:IsDescendantOf(root) and not M.VFX.isProtected(x)
    end
    if root.Parent~=workspace and not (k=="A" and root.Parent==M.S.SoundService) then return false end
    local allowed=false
    for _,name in ipairs(C.roots[k]) do if root.Name==name then allowed=true break end end
    if not allowed then return false end
    local cur=x
    for _=1,10 do
        if not cur or cur==LP.Character or C.banned[cur.Name:lower()] or cur:IsA("GuiButton")
            or cur.Name:lower():find("gifted",1,true) or cur.Name:lower():find("quest",1,true)
            or cur.Name:lower():find("prompt",1,true) or cur.Name:lower():find("dialog",1,true)
            or cur:IsA("LuaSourceContainer") or cur:IsA("ValueBase") then return false end
        if cur==root then return k~="H" or x==root end
        if cur.Parent==root and k=="H" then return C.otherHive(cur) end
        cur=cur.Parent
    end
    return false
end
function C.property(x,k)
    local cl,n=x.ClassName,x.Name:lower()
    if k=="A" then
        if cl=="Sound" and not x.Playing and not x.PlayOnRemove and (x.TimePosition or 0)==0
            and (x.Looped or n=="music" or n=="ambience" or n=="ambient") then return "SoundId" end
        return
    end
    if k=="X" then
        if cl=="SpecialMesh" and x.Parent.Name=="Handle" and x.Parent.Parent.ClassName=="Accessory" then return "MeshId" end
        return
    end
    if k=="G" then
        if cl=="ImageLabel" and (C.decor[n] or n=="sparkleanimation" or n=="decorativesprite") and not x.Active and not x.Visible then return "Image" end
        return
    end
    if k=="B" then
        if n~="body" and n~="wings" and n~="wing" and n~="stripes" and n~="pattern"
            and not (cl=="SpecialMesh" and x.Parent.Name:lower()=="body") then return end
    elseif not C.decor[n] and not (k=="N" and (n=="hat" or n=="fur" or n=="scarf"))
        and not (k=="M" and (n=="roof" or n=="wall" or n=="brick" or n=="wood")) then return end
    if cl=="Decal" or cl=="Texture" then return "Texture" end
    if k~="H" and cl=="MeshPart" then return "TextureID" end
    if k~="H" and cl=="SpecialMesh" then return "TextureId" end
end
function C.apply(x,root,k)
    local st=M.ST
    if (x==root and k=="H") or st.cosHeld[x] or (st.cosCounts[k] or 0)>=C.limits[k] then return end
    local prop=C.property(x,k)
    if not prop then return end
    local id=x[prop]
    if type(id)~="string" or #id>128 or not (id:match("^rbxassetid://%d+$")
        or id:match("^https?://www%.roblox%.com/asset/%?id=%d+$")) then return end
    x[prop]=""
    if x[prop]=="" then
        st.cosHeld[x]={root=root,k=k,prop=prop,id=id}
        st.cosCounts[k]=(st.cosCounts[k] or 0)+1
    end
end
function C.restore(all,kind)
    local st=M.ST
    if all then st.cosPass=nil st.cosNext=nil end
    if not st.cosHeld then return end
    for x,r in pairs(st.cosHeld) do
        if all or r.k==kind then
            local ok,keep=pcall(function()
                if x[r.prop]~="" then return false end
                if not all and C.safe(x,r.root,r.k) and C.property(x,r.k)==r.prop then return true end
                x[r.prop]=r.id
                return false
            end)
            if not ok or not keep then
                st.cosHeld[x]=nil
                st.cosCounts[r.k]=math.max(0,(st.cosCounts[r.k] or 1)-1)
            end
        end
    end
end
-- Reuse only empty stacks. Pending references are never pooled.
function C.recycle(st,pass)
    if pass and #pass.q==0 and #pass.roots==0 then
        st.cosQ,st.cosRoots=pass.q,pass.roots
    end
    st.cosPass=nil
end
function C.begin(k,now)
    local st=M.ST
    st.cosHeld=st.cosHeld or {}
    st.cosCounts=st.cosCounts or {}
    C.restore(false,k)
    local q,roots=st.cosQ or {},st.cosRoots or {}
    st.cosQ,st.cosRoots=nil,nil
    if k=="X" then
        for _,p in ipairs(M.S.Players:GetPlayers()) do
            local char=p.Character
            if p~=LP and char and char~=LP.Character then
                for _,a in ipairs(char:GetChildren()) do
                    if a.ClassName=="Accessory" and #q<64 then
                        local h=a:FindFirstChild("Handle")
                        local mesh=h and h:FindFirstChildOfClass("SpecialMesh")
                        if mesh then q[#q+1],roots[#roots+1]=mesh,a end
                    end
                end
            end
        end
    else
        for _,name in ipairs(C.roots[k]) do
            local root=workspace:FindFirstChild(name)
            if root then q[#q+1],roots[#roots+1]=root,root end
            if k=="A" and M.S.SoundService then
                local sound=M.S.SoundService:FindFirstChild(name)
                if sound then q[#q+1],roots[#roots+1]=sound,sound end
            end
        end
    end
    return {q=q,roots=roots,k=k,left=480,untilAt=now+65}
end
function C.visit(pass,x,root)
    local k=pass.k
    if not C.safe(x,root,k) then return end
    pcall(C.apply,x,root,k)
    if k=="X" or not (x==root or x:IsA("Model") or x:IsA("Folder") or x:IsA("BasePart")
        or (k=="G" and (x:IsA("LayerCollector") or x:IsA("Frame")))) then return end
    local children=x:GetChildren()
    local take=math.min(#children,pass.left-#pass.q,160-#pass.q)
    if take<=0 then return end
    local offset=((M.ST.cosRound or 0)*71)%#children
    for i=1,take do
        pass.q[#pass.q+1],pass.roots[#pass.roots+1]=children[(offset+i-1)%#children+1],root
    end
end
function C.tick(now)
    local st=M.ST
    if not M.CFG.COSMETICS_2D or st.render3D~=false or BUS.isReconnecting then
        if st.cosPass or (st.cosHeld and next(st.cosHeld)) then C.restore(true) end
        return
    end
    -- Recheck eligibility even during idle intervals and ownership changes.
    if st.cosHeld and next(st.cosHeld) and now>=(st.cosAudit or 0) then
        st.cosAudit=now+(st.auditInterval or 1)
        st.cosAuditIndex=(st.cosAuditIndex or 0)%#C.keys+1
        C.restore(false,C.keys[st.cosAuditIndex])
    end
    if st.cosPass and now>=st.cosPass.untilAt then st.cosPass=nil st.cosNext=now+3 end
    if now<(st.growthUntil or 0) then return end
    if BUS.hiveBurstActive or BUS.isConverting or st.isNudging or st.deadAt or st.resetAt
        or now<(st.lightUntil or 0) or now<(st.cosNext or 0) then return end
    if st.trimPass or st.faceBatch or (not st.cosPass and st.nextTrim and now>=st.nextTrim and M.CFG.EARLY_PARTICLES) then return end
    local pass=st.cosPass
    if not pass then
        local i=(st.cosIndex or 0)%#C.keys+1
        st.cosIndex=i
        st.cosNext=now+1
        pass=C.begin(C.keys[i],now)
        st.cosPass=pass
    end
    local stop=os.clock()+0.001
    for _=1,24 do
        if #pass.q==0 or pass.left<=0 or now>=pass.untilAt then
            C.recycle(st,pass)
            if st.cosIndex==#C.keys then
                st.cosRound=((st.cosRound or 0)+1)%8192
                st.cosNext=now+(st.cosInterval or 120)+SLOT*3
            end
            break
        end
        pass.left=pass.left-1
        pcall(C.visit,pass,table.remove(pass.q),table.remove(pass.roots))
        if os.clock()>=stop then break end
    end
end
end

function M.VFX.ensureFolderHooks()
    if M.ST.renderPaused or M.ST.render3D==false or BUS.isReconnecting then return end
    local hooks=M.ST.hooks
    for plr,pair in pairs(M.VFX.playerHooks) do
        if not plr.Parent or not pair.added or not pair.added.Connected
            or not pair.removing or not pair.removing.Connected then
            M.VFX.unhookPlayer(plr)
        end
    end
    for key,h in pairs(hooks) do
        if type(key)~="string" and (not M.VFX.playerHooks[key] or key.Character~=h.root
            or not h.root.Parent or not h.conn.Connected) then M.VFX.unbind(key) end
    end
    M.VFX.bind("camera", workspace.CurrentCamera)
    for _, name in ipairs({"Particles", "Bees"}) do
        M.VFX.bind(name, workspace:FindFirstChild(name))
    end
    local players=M.S and M.S.Players
    if not players then return end
    for _,plr in ipairs(players:GetPlayers()) do
        if M.ST.render3D==false or BUS.isReconnecting then return end
        if plr and plr~=LP and plr.Parent then
            if not M.VFX.playerHooks[plr] then pcall(M.VFX.hookOtherPlayer,plr)
            elseif not hooks[plr] and plr.Character and plr.Character.Parent then
                pcall(M.VFX.bind,plr,plr.Character)
            end
        end
    end
end

function M.VFX.initOnce()
    M.U.hideCoreGui()
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
    pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)
    local L = M.S.Lighting
    if not L then return end
    pcall(function()
        L.GlobalShadows = false
        L.FogEnd = 9e9
        L.EnvironmentDiffuseScale = 0
        L.EnvironmentSpecularScale = 0
        L.ShadowSoftness = 0
    end)
    if type(sethiddenproperty) == "function" then
        pcall(sethiddenproperty, L, "Technology", Enum.Technology.Compatibility)
    end
    for _, child in ipairs(L:GetChildren()) do
        if child:IsA("PostEffect") then
            pcall(function() child.Enabled = false end)
        elseif child:IsA("Atmosphere") then
            pcall(function() child.Density = 0 end)
        elseif child:IsA("Clouds") then
            pcall(function() child.Enabled = false end)
        end
    end
    M.U.connect(L.ChildAdded, function(child)
        if child:IsA("PostEffect") or child:IsA("Clouds") then
            pcall(function() child.Enabled = false end)
        elseif child:IsA("Atmosphere") then
            pcall(function() child.Density = 0 end)
        end
    end)
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        pcall(function()
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 0
        end)
        if type(sethiddenproperty) == "function" then
            pcall(sethiddenproperty, terrain, "Decoration", false)
        end
    end
    pcall(function()
        M.S.SoundService.AmbientReverb = Enum.ReverbType.NoReverb
        M.S.SoundService.RespectFilteringEnabled = true
    end)
    M.U.connect(M.S.Players.PlayerAdded, M.VFX.hookOtherPlayer)
    M.U.connect(M.S.Players.PlayerRemoving, M.VFX.unhookPlayer)
    M.U.connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        if not M.ST.waitForVisuals then M.VFX.bind("camera", workspace.CurrentCamera) end
    end)
    -- Defer the initial roster to the boot-only scan after client sync.
end

--====================================================================
-- 3. UI PILL ("AtlasV6Status" @ Top-Right Y=114) & RECONNECT OVERLAY

--====================================================================
M.UI = {}

-- Non-authoritative telemetry. No gameplay decisions read these estimates.
M.DAILY = { path = "atlas_fleet_" .. UID .. ".json", frames = 0, rows = {} }

function M.DAILY.day(wall)
    return os.date("!%Y-%m-%d",wall + 8*3600)
end

function M.DAILY.newRow(wall)
    return { day=M.DAILY.day(wall), first=wall, updated=wall, earned=0, farm=0, convert=0,
        idle=0, down=0, gap=0, cycles=0, cycleSec=0, resets=0, rejoins=0, milestones=0,
        frameCount=0, frameSec=0, lowSec=0, peakRam=0, notes={} }
end

function M.DAILY.roll(wall)
    local d = M.DAILY
    local key = d.day(wall)
    if d.row and d.row.day == key then return end
    d.row = nil
    for _,row in ipairs(d.rows) do
        if row.day == key then d.row = row; break end
    end
    if not d.row then
        d.row = d.newRow(wall)
        table.insert(d.rows,d.row)
        if #d.rows > 22 then table.remove(d.rows,1) end
    end
    d.midnight = (math.floor((wall + 28800)/86400)+1)*86400 - 28800
    d.lastPoll, d.cycleStart, d.armed, d.prevPollen = nil,nil,false,nil
    d.force = true
end

function M.DAILY.prefix(text,limit)
    if #text<=limit then return text end
    local i=limit+1
    while i>1 and text:byte(i)>=128 and text:byte(i)<192 do i=i-1 end
    return text:sub(1,i-1)
end

-- Optional first/last observed bee counts. Old schema-1 rows remain readable.
function M.DAILY.beePoint(row,n,wall)
    if type(n)~="number" or n%1~=0 or n<1 or n>50 or type(wall)~="number"
        or not (wall>0 and wall<100000000000) or M.DAILY.day(math.floor(wall))~=row.day then return end
    if row.beeAt and (wall<row.beeAt or n<row.bees) then return end
    if not row.beeStart then row.beeStart,row.beeSince=n,wall end
    row.bees,row.beeAt=n,wall
end

function M.DAILY.load(path)
    local raw = M.U.readStr(path)
    if not raw or #raw > 131072 or not M.S.HttpService then return end
    local ok, doc = pcall(function() return M.S.HttpService:JSONDecode(raw) end)
    if not ok or type(doc) ~= "table" or doc.schema ~= 1 or doc.uid ~= tostring(UID)
        or type(doc.days) ~= "table" or #doc.days < 1 or #doc.days > 22 then return end
    local rows,seen = {},{}
    for _,src in ipairs(doc.days) do
        if type(src) == "table" and type(src.day) == "string" and src.day:match("^%d%d%d%d%-%d%d%-%d%d$") then
            if seen[src.day] or type(src.updated)~="number" or not (src.updated>0 and src.updated<100000000000)
                or M.DAILY.day(math.floor(src.updated))~=src.day then return nil end
            seen[src.day]=true
            local r = M.DAILY.newRow(os.time())
            r.day = src.day
            for k,v in pairs(r) do
                if type(v)=="number" then
                    if type(src[k])~="number" or not (src[k]>=0 and src[k]<math.huge) then return nil end
                    r[k]=src[k]
                end
            end
            if r.first>r.updated or r.lowSec>r.frameSec then return nil end
            if type(src.notes) == "table" then
                for _,msg in ipairs(src.notes) do
                    if type(msg) == "string" and #r.notes < 8 then table.insert(r.notes,M.DAILY.prefix(msg,160)) end
                end
            end
            if type(src.summary) == "string" then r.summary=M.DAILY.prefix(src.summary,480) end
            if type(src.beeAt)=="number" and src.beeAt<=r.updated+5 then
                if type(src.beeSince)=="number" and src.beeSince<=src.beeAt then
                    M.DAILY.beePoint(r,src.beeStart,src.beeSince)
                end
                M.DAILY.beePoint(r,src.bees,src.beeAt)
            end
            rows[#rows+1]=r
        else
            return nil
        end
    end
    return rows
end

function M.DAILY.start()
    local d = M.DAILY
    if d.started then return end
    d.started = true
    local wall = os.time()
    local ok,primary=pcall(d.load,d.path)
    local okB,backup=pcall(d.load,d.path..".bak")
    if not ok then primary=nil end
    if not okB then backup=nil end
    if backup and (not primary or backup[#backup].updated>primary[#primary].updated) then primary=backup end
    d.rows = primary or {}
    d.roll(wall)
    d.row.gap = d.row.gap + math.min(86400,math.max(0,wall-d.row.updated))
    d.row.updated = wall
    d.row.first=math.min(wall,d.row.first)
    d.prevEarn = M.ST.earnedTotal
    d.lastWall = wall
    d.syncFrames()
end

function M.DAILY.syncFrames()
    local d=M.DAILY
    if not M.ST.render3D or BUS.isReconnecting or d.closed or not d.started then
        M.U.disconnect(d.conn)
        d.conn=nil
    elseif M.S.RunService and (not d.conn or not d.conn.Connected) then
        d.conn = M.U.connect(M.S.RunService.RenderStepped,function() d.frames=d.frames+1 end)
    end
end

function M.DAILY.rotate(wall)
    local d=M.DAILY
    if not d.row or (wall>=d.midnight-86400 and wall<d.midnight) then return end
    local boundary=d.midnight
    if wall>=boundary and d.lastWall then
        local missing=boundary-d.lastWall
        if missing>0 then
            d.row.gap=d.row.gap+math.min(86400,missing)
            d.row.updated=boundary-1
        end
    end
    d.roll(wall)
    if wall>=boundary then d.row.gap=d.row.gap+math.max(0,wall-(d.midnight-86400)) end
    d.lastWall=wall
end

function M.DAILY.sample(now,pol,char,alive)
    local d,st = M.DAILY,M.ST
    if not d.row then return end
    local wall = os.time()
    d.rotate(wall)
    local r = d.row
    local dt = d.lastPoll and now-d.lastPoll or 0
    local ticks, prev = d.frames, d.prevPollen
    local wallDt = wall - (d.lastWall or wall)
    local changed = d.character ~= char
    d.frames,d.lastPoll,d.lastWall,d.prevPollen,d.character=0,now,wall,pol,char
    r.updated=wall
    r.first=math.min(r.first,wall)
    r.earned=r.earned+math.max(0,st.earnedTotal-(d.prevEarn or st.earnedTotal))
    d.prevEarn=st.earnedTotal
    local was3D=d.was3D
    d.was3D=st.render3D
    if dt<=0 or dt>4*M.CFG.FAST_TICK or wallDt>4*M.CFG.FAST_TICK+1 or wallDt<0 then
        if dt>0 then r.gap=r.gap+math.min(86400,math.max(dt,wallDt)) end
        d.armed,d.cycleStart,d.fps,d.prevPollen=false,nil,nil,nil
        return
    end
    if st.render3D and was3D and d.conn and ticks>0 then
        d.fps=ticks/dt
        r.frameCount,r.frameSec=r.frameCount+ticks,r.frameSec+dt
        if d.fps < 14.5 then r.lowSec=r.lowSec+dt end
    else d.fps=nil end
    if not alive or changed or not pol or not prev then
        if not alive then r.down=r.down+dt else r.gap=r.gap+dt end
        d.armed,d.cycleStart=false,nil
        if not alive then d.prevPollen=nil end
        return
    end
    if pol>prev then
        r.farm=r.farm+dt
        d.cycleStart=d.cycleStart or now-dt
        if not d.armed then
            local cap=M.U.getCoreStat("Capacity")
            if cap and cap>1 and pol>=math.max(50,cap*0.75) then d.armed=true end
        end
    elseif pol<prev then
        r.convert=r.convert+dt
        if pol<=1 then
            if d.armed and d.cycleStart then
                r.cycles,r.cycleSec=r.cycles+1,r.cycleSec+(now-d.cycleStart)
            end
            d.armed,d.cycleStart=false,nil
        end
    else r.idle=r.idle+dt end
end

function M.DAILY.note(msg)
    M.DAILY.rotate(os.time())
    local r = M.DAILY.row
    if not r then return end
    r.milestones=r.milestones+1
    if #r.notes>=8 then table.remove(r.notes,1) end
    table.insert(r.notes,os.date("!%H.%M",os.time()+28800).." "..M.DAILY.prefix(msg,150))
    M.DAILY.force=true
end

-- The existing summary carries the observation time, independently of the save timer.
function M.DAILY.capture(row,text,wall)
    local stamp=tonumber(text:match(" | Seen=(%d+) | ETA "))
    if stamp and (stamp>wall+2 or wall-stamp>120 or M.DAILY.day(stamp)~=row.day) then
        return "Waiting for fresh progress"
    end
    local n=text:match("^(%d+)/%d+B ") or text:match("^(%d+)B ")
    if BUS.atlasReady and not BUS.isReconnecting then
        M.DAILY.beePoint(row,tonumber(n),stamp or wall)
    end
    return (text:gsub(" | Seen=%d+ | ETA "," | ETA "))
end

function M.DAILY.save(now,closing)
    local d,st=M.DAILY,M.ST
    if not d.row or not M.S.HttpService then return end
    if d.writing then
        if closing then d.closePending=true end
        return
    end
    d.rotate(os.time())
    local r=d.row
    r.peakRam=math.max(r.peakRam,st.lastRamMb or 0)
    local text=d.capture(r,tostring(BUS.progSummary or ""),os.time())
    if not closing and not d.force and now<(d.nextSave or 0) then return end
    -- Bound routine save deferral. First save, retries, milestones and close bypass it.
    if not closing and not d.force and d.savedOnce and not d.failed
        and now<math.max(st.lightUntil or 0,st.growthUntil or 0)
        and now<(d.nextSave or 0)+90 then return end
    if text~="" then
        local eta=text:match(" | ETA [^|]+$")
        if eta and #text>480 and #eta<160 then text=d.prefix(text,480-#eta)..eta end
        r.summary=d.prefix(text,480)
    end
    if closing then
        r.earned=r.earned+math.max(0,st.earnedTotal-(d.prevEarn or st.earnedTotal))
        d.prevEarn=st.earnedTotal
    end
    local live={rate=BUS.honeyPerHr,ram=st.lastRamMb or 0,cap=st.currentFps,
        stagePeakSec=st.costs,gaps=st.longGaps,lastLateSec=st.gapLate,
        fps=st.render3D and d.fps or nil,render=st.render3D,closing=closing==true}
    d.writing=true
    d.force=false
    local ok,saved=pcall(function()
        local raw=M.S.HttpService:JSONEncode({schema=1,uid=tostring(UID),days=d.rows,live=live,updated=os.time()})
        if #raw>131072 then return false end
        local primary=M.U.writeStr(d.path,raw)
        if primary and type(readfile)=="function" and type(isfile)=="function" then
            primary=M.U.readStr(d.path)==raw
        end
        if not primary then
            M.U.writeStr(d.path..".bak",raw)
            return false
        end
        if not d.backupAt or now>=d.backupAt then
            if M.U.writeStr(d.path..".bak",raw) then d.backupAt=now+1800 end
        end
        return true
    end)
    d.writing=false
    d.failed=not (ok and saved)
    d.nextSave=now+(d.failed and 60 or (not d.savedOnce and 30 or 300))
    d.savedOnce=not d.failed or d.savedOnce
    if d.closePending and not closing then
        d.closePending=nil
        d.save(os.clock(),true)
    end
end

function M.DAILY.stop()
    local d = M.DAILY
    M.U.disconnect(d.conn)
    d.conn=nil
    if d.row and not d.closed then
        d.closed=true
        d.rotate(os.time())
        d.row.rejoins=d.row.rejoins+1
        M.DAILY.save(os.clock(),true)
    end
end

function M.DAILY.label(page)
    local d,r=M.DAILY,M.DAILY.row
    if not r then return "Measuring..." end
    if page==2 then
        local total=math.max(1,r.farm+r.convert+r.idle)
        return string.format("Farm %.0f%%   Conv %.0f%%   Idle %.0f%%",100*r.farm/total,100*r.convert/total,100*r.idle/total)
    elseif page==3 then
        local perMin=r.farm>0 and M.U.fmtNum(60*r.earned/r.farm) or "--"
        local avg=r.cycles>0 and math.floor(r.cycleSec/r.cycles).."s" or "--"
        return string.format("%s/min %dx %s",perMin,r.cycles,avg)
    end
    local fps=M.ST.render3D and d.fps and string.format("%.1f",d.fps) or "N/A"
    local low=r.frameSec>0 and string.format("%.0f%%",100*r.lowSec/r.frameSec) or "--"
    return "FPS "..fps.." Low "..low..(d.failed and " LOG!" or "")..("   N:"..(M.ST.cornerCount or 0))
end


function M.UI.setStatusText(txt)
    pcall(function()
        local ui=M.UI
        local text=tostring(txt or "")
        if M.ST.bootStart and not BUS.atlasReady then
            text=string.format("8.0.25 %ds %s",math.floor(os.clock()-M.ST.bootStart),text)
        end
        if ui.lbl and ui.lbl.Parent and ui.message~=text then
            ui.lbl.Text=text
            ui.message=text
        end
    end)
end

function M.UI.build()
    pcall(function()
    local root = M.U.guiRoot()
    if not root then return end
    for _, name in ipairs({ "AtlasV6Status", "AtlasReconnectOverlay" }) do
        local old = root:FindFirstChild(name)
        if old then old:Destroy() end
    end
    local sg = Instance.new("ScreenGui")
    sg.Name = "AtlasV6Status"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 100
    sg.Parent = root
    local bar = Instance.new("Frame")
    bar.Name = "Pill"
    bar.AnchorPoint = Vector2.new(1,0)
    bar.Position = UDim2.new(1,-8,0,114)
    bar.Size = UDim2.new(1,-16,0,22)
    bar.BackgroundColor3 = Color3.fromRGB(15,23,36)
    bar.BorderSizePixel = 0
    bar.Parent = sg
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize = Vector2.new(326,22)
    limit.Parent = bar
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0,7)
    corner.Parent = bar

    local lbl = Instance.new("TextButton")
    lbl.Name = "Telemetry"
    lbl.BackgroundTransparency = 1
    lbl.AutoButtonColor = false
    lbl.Size = UDim2.new(1,-42,1,0)
    lbl.Font = Enum.Font.SourceSansSemibold
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.TextColor3 = Color3.fromRGB(240,245,255)
    lbl.Text = "Starting..."
    lbl.Parent = bar
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0,63)
    pad.Parent = lbl

    local badge = Instance.new("TextLabel")
    badge.Name = "Page"
    badge.Active = false
    badge.Position = UDim2.new(0,3,0,3)
    badge.Size = UDim2.new(0,53,0,16)
    badge.BackgroundColor3 = Color3.fromRGB(92,229,197)
    badge.BorderSizePixel = 0
    badge.TextColor3 = Color3.fromRGB(15,23,36)
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 10
    badge.Text = "BOOT"
    badge.Parent = bar
    local tagCorner = Instance.new("UICorner")
    tagCorner.CornerRadius = UDim.new(0,4)
    tagCorner.Parent = badge

    local btn = Instance.new("TextButton")
    btn.Name = "Toggle3D"
    btn.AnchorPoint = Vector2.new(1,0.5)
    btn.Position = UDim2.new(1,-3,0.5,0)
    btn.Size = UDim2.new(0,36,0,16)
    btn.BackgroundColor3 = Color3.fromRGB(40,55,77)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextColor3 = Color3.fromRGB(92,229,197)
    btn.Text = "[3D]"
    btn.AutoButtonColor = false
    btn.Parent = bar
    local bCorner = Instance.new("UICorner")
    bCorner.CornerRadius = UDim.new(0,4)
    bCorner.Parent = btn
    M.U.connect(lbl.Activated, function()
        if not BUS.atlasReady or BUS.isReconnecting or not lbl.Parent then return end
        -- Put both history pages immediately after LIVE. Keep metric IDs stable.
        local page=M.ST.reportPage or 0
        M.ST.reportPage = page==0 and 13 or page==13 and 14 or page==14 and 1 or (page+1)%13
        M.ST.showTrend = M.ST.reportPage == 1
        pcall(M.UI.refreshPill)
    end)
    M.U.connect(btn.Activated, function()
        if BUS.isReconnecting or not BUS.atlasReady then return end
        local next3D = not M.ST.render3D
        if M.U.set3D(next3D) then
            M.ST.manual2DLocked = not next3D
            M.ST.manual3DOverride = next3D
            M.ST.previewAt=next3D and os.clock() or nil
            M.ST.previewGaps=M.ST.longGaps or 0
            M.ST.renderRetryAt=nil
            M.ST.renderFails=0
            M.ST.renderPaused=false
            M.ST.auto2DActive = false
            M.UI.update3DBtn()
            if next3D then
                pcall(M.VFX.ensureFolderHooks)
            end
        end
    end)
    M.UI.sg = sg
    M.UI.bar = bar
    M.UI.badge = badge
    M.UI.mode,M.UI.tone,M.UI.tag,M.UI.message=nil,nil,nil,nil
    M.UI.lbl = lbl
    M.UI.btn = btn
    M.UI.update3DBtn()
    end)
end

-- Local per-user history. No webhook, player names, inventory, or message text.
M.HIST={rows={},status="WAIT",path="atlas_ram_v25_"..tostring(UID)..".csv",
    header="unix,time_PH,event,samples,sum_mb,peak_mb,observed_s,gaps,last_mb,avg_mb,vm_mb,objects,texture_mb,lua_mb,instances_mb,fx_mb,audio_mb,honey_hr,earned_session,render,session_s,ram_5m,vm_5m,objects_5m,reason,quick_mode",
    count=0,sum=0,peak=0,lastGap=0,seconds=0}
do
    local H=M.HIST
    local function num(x)
        if type(x)=="number" and x==x and math.abs(x)<1e18 then return tostring(math.floor(x+0.5)) end
        return ""
    end
    local function add(line)
        if #H.rows>=360 then table.remove(H.rows,1) end
        H.rows[#H.rows+1]=line
    end
    local function load()
        if UID<=0 or type(isfile)~="function" or type(readfile)~="function" or type(writefile)~="function" then return false end
        local exists=isfile(H.path)
        if exists==false then return true end
        if not exists then return false end
        local data=readfile(H.path)
        if type(data)~="string" or #data>180000 or data:sub(1,#H.header+1)~=H.header.."\n" then return false end
        for row in data:gmatch("([^\n]+)\n") do
            if #row<440 and row:match("^%d+,[%d :%-]+,[A-Z0-9]+,%d+,%d+,%d+,%d+,%d+,") then add(row) end
        end
        return true
    end
    local function report(wall)
        local count,sum,peak,secs,gaps,recover,errors=0,0,0,0,0,0,0
        for _,row in ipairs(H.rows) do
            local t,event,n,total,p,s,g=row:match("^(%d+),[^,]+,([A-Z0-9]+),(%d+),(%d+),(%d+),(%d+),(%d+),")
            if t and wall>=tonumber(t) and wall-tonumber(t)<43200 then
                count,sum=count+tonumber(n),sum+tonumber(total)
                peak=math.max(peak,tonumber(p))
                secs,gaps=secs+tonumber(s),gaps+tonumber(g)
                if event=="E279" or event=="REJOIN" then recover=recover+1 end
                if event=="E279" or event=="LATE279" then errors=errors+1 end
            end
        end
        H.summary=string.format("A%s P%s G%d R%d E%d",count>0 and num(sum/count) or "-",count>0 and peak or "-",gaps,recover,errors)
        H.seen=math.min(720,math.floor(secs/60))
    end
    local function save(event)
        local wall=os.time()
        if not H.loaded then
            H.loaded=true
            local ok,result=pcall(load)
            H.disk=ok and result
        end
        local st=M.ST
        local gaps=st.longGaps or 0
        local valid=H.count>0
        local row=table.concat({tostring(wall),os.date("!%Y-%m-%d %H:%M:%S",wall+28800),event,
            H.count,H.sum,H.peak,H.seconds,math.max(0,gaps-H.lastGap),
            num(H.lastMb),valid and num(H.sum/H.count) or "",num(st.vmMb),num(st.objCount),
            num(st.textureMb),num(st.luaMb),num(st.objectMb),num(st.fxMb),num(st.soundMb),
            num(BUS.honeyPerHr),num(st.earnedTotal),st.render3D and "3D" or "2D",
            H.start and math.max(0,wall-H.start) or 0,num(st.ramDelta),num(st.vmDelta),num(st.objDelta),
            event=="REJOIN" and (M.RECON.cause or "") or "",
            os.clock()<(st.quickUntil or 0) and 1 or 0},",")
        add(row)
        H.lastGap,H.count,H.sum,H.peak,H.seconds,H.lastMb=gaps,0,0,0,0,nil
        H.due=wall+300
        H.status="RAM"
        if H.disk then
            local data=H.header.."\n"..table.concat(H.rows,"\n").."\n"
            if M.U.writeStr(H.path,data) and M.U.readStr(H.path)==data then H.status="CSV" end
        end
        report(wall)
    end
    function H.flush(event)
        if H.busy then H.pending=event return end
        H.busy=true
        local ok=pcall(save,event)
        H.busy=false
        if not ok then H.status="RAM" H.due=os.time()+300 end
        if H.pending then
            local pending=H.pending
            H.pending=nil
            H.flush(pending)
        end
    end
    function H.sample(mb)
        local wall=os.time()
        if H.prev then
            local dt=wall-H.prev
            if dt>0 and dt<=2*M.CFG.SLOW_TICK+1 then H.seconds=H.seconds+dt end
        end
        H.prev=wall
        H.lastMb=nil
        if mb and mb>0 and mb<100000 then
            H.lastMb=math.floor(mb+0.5)
            H.count,H.sum=H.count+1,H.sum+H.lastMb
            H.peak=math.max(H.peak,H.lastMb)
        end
        if mb and mb>0 and mb<100000 and H.start and wall-H.start>=900 then
            if not H.baseTime then H.baseTime,H.baseMb=wall,mb end
            if wall-H.baseTime>=1800 then
                H.slope=string.format("%+.0fM/h",(mb-H.baseMb)*3600/(wall-H.baseTime))
            end
        end
        if not H.start then
            H.start=wall
            H.due=wall+300
            H.flush("START")
        elseif wall>=H.due or wall<H.due-300 then H.flush("SAMPLE") end
    end
    function H.recovery()
        if M.RECON.joinFailed and not H.saw279 then
            H.saw279=true
            H.flush(H.recovering and "LATE279" or "E279")
        elseif not H.recovering then H.flush("REJOIN") end
        H.recovering=true
    end
end

M.UI.pages={"LIVE","TREND","TIME","CYCLE","FPS","RAM","VFX","GAPS","PERF","MEM","COS","HEAP","DELTA","12H","RUN"}
-- At most 600 intervals over 3s fit in 30 minutes. Scan only on demand.
function M.UI.gaps(st,now)
    local a,b=0,0
    for _,t in ipairs(st.gapTimes or {}) do
        local age=now-t
        if age>=0 and age<1800 then
            b=b+1
            if age<300 then a=a+1 end
        end
    end
    return string.format("5m%d 30m%d W%.1f L%.1f",a,b,st.gapWork or 0,st.gapLate or 0)
end
function M.UI.update3DBtn()
    local ui,st=M.UI,M.ST
    local mode=st.render3D and "[3D]" or (st.auto2DActive and "[2A]" or "[2D]")
    if ui.mode==mode or not ui.btn or not ui.btn.Parent then return end
    ui.btn.Text=mode
    ui.btn.TextColor3=st.render3D and Color3.fromRGB(92,229,197)
        or (st.auto2DActive and Color3.fromRGB(255,199,83) or Color3.fromRGB(155,199,255))
    ui.mode=mode
end

function M.UI.refreshPill()
    local ui,st=M.UI,M.ST
    if not (ui.lbl and ui.lbl.Parent and ui.bar and ui.bar.Parent and ui.badge and ui.badge.Parent) then return end
    local page=st.reportPage or 0
    local text
    if page==14 then
        text=string.format("12h %dm | %s | %dm",M.HIST.seen or 0,M.HIST.slope or "--M/h",math.floor(math.max(0,os.time()-(M.HIST.start or os.time()))/60))
    elseif page==13 then
        text=M.HIST.status.." "..(M.HIST.summary or "Waiting")
    elseif page==12 then
        text=string.format("P%s 5m RAM%s VM%s Obj%s",st.ramTier or "-",st.ramDelta or "-",st.vmDelta or "-",st.objDelta or "-")
    elseif page==10 then
        local a=st.cosCounts or {}
        text=string.format("A%d H%d B%d M%d N%d G%d X%d F%d",a.A or 0,a.H or 0,a.B or 0,a.M or 0,a.N or 0,a.G or 0,a.X or 0,st.faceCount or 0)
    elseif page==11 then
        pcall(M.TELEM.sampleMemory,os.clock())
        text=string.format("VM %sM Obj %s Audio %sM",st.vmMb or "-",st.objCount or "-",st.soundMb or "-")
    elseif page==9 then
        pcall(M.TELEM.sampleMemory,os.clock())
        text=string.format("%s T%s L%s I%s FX%s",M.U.fmtRam(st.lastRamMb),
            st.textureMb or "-",st.luaMb or "-",st.objectMb or "-",st.fxMb or "-")
    elseif page==8 then
        local now=os.clock()
        local mode=now<(st.growthUntil or 0) and "RAM+" or (now<(st.lightUntil or 0) and "ECO" or "RUN")
        text=string.format("%s %s %dms L%.1f",mode,st.peakLabel or "--",
            math.floor((st.peakCost or 0)*1000+0.5),st.gapLate or 0)
    elseif page==7 then
        text=M.UI.gaps(st,os.clock())
    elseif page==6 then
        text=string.format("Q%d/600 D%s/m B%s",st.vfxSize,
            M.U.fmtNum(M.VFX.recentDrops()),M.U.fmtNum(st.vfxBootDrops))
    elseif page==5 then
        local delta=st.ramDelta and string.format("%+dM",st.ramDelta) or "--"
        text=string.format("%s P%s 5m%s G%d/%ds D%d",M.U.fmtRam(st.lastRamMb),
            M.U.fmtRam(st.ramPeak),delta,st.longGaps,math.floor(st.longestGap),st.vfxDropped)
    elseif page>=2 then
        text=M.DAILY.label(page)
    elseif st.showTrend then
        local delta=st.rateChange and string.format("%+d%%",st.rateChange) or "--"
        text=string.format("#%04d   5m  %s/h   %s",UID%10000,st.fastRate and M.U.fmtNum(st.fastRate) or "--",delta)
    else
        text=string.format("%s   %s   %s/h   PT:%d%s",st.currentFps>0 and ("C"..st.currentFps) or "C?",
            M.U.fmtRam(st.lastRamMb),M.U.fmtNum(BUS.honeyPerHr),st.pineCrowd,st.rcConfirmed and "   RC+" or "")
    end
    if page==0 and st.bagHold and not st.routeTag then
        text=(st.convertRequest and "HIVE? " or "KEEP ")..M.U.fmtNum(st.bagHold).." | "..text
    elseif page==0 and st.routeTag then text=st.routeTag.." | "..text end
    local tone=(st.loopTripped or st.stallSec>=M.CFG.STALL_RED_SEC) and 2
        or ((st.stallSec>=M.CFG.STALL_AMBER_SEC or st.auto2DActive or st.slowRate) and 1 or 0)
    local tag=ui.pages[page+1]
    if tone>0 then tag="! "..tag end
    if ui.tag~=tag then ui.badge.Text=tag; ui.tag=tag end
    if ui.message~=text then ui.lbl.Text=text; ui.message=text end
    if tone~=ui.tone then
        ui.badge.BackgroundColor3=tone==2 and Color3.fromRGB(255,132,124)
            or (tone==1 and Color3.fromRGB(255,199,83) or Color3.fromRGB(92,229,197))
        ui.bar.BackgroundColor3=tone==2 and Color3.fromRGB(58,22,35)
            or (tone==1 and Color3.fromRGB(47,34,22) or Color3.fromRGB(15,23,36))
        ui.tone=tone
    end
    ui.update3DBtn()
end

function M.UI.showReconnectOverlay(reason, secondsLeft)
    pcall(function()
    local root = M.U.guiRoot()
    if not root then return end
    local ov = root:FindFirstChild("AtlasReconnectOverlay")
    if not ov then
        ov = Instance.new("ScreenGui")
        ov.Name = "AtlasReconnectOverlay"
        ov.ResetOnSpawn = false
        ov.IgnoreGuiInset = true
        ov.DisplayOrder = 999999
        ov.Parent = root
        local box = Instance.new("Frame")
        box.Name = "Box"
        box.AnchorPoint = Vector2.new(0.5, 0)
        box.Position = UDim2.new(0.5, 0, 0, 18)
        box.Size = UDim2.new(0, 320, 0, 48)
        box.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
        box.BorderSizePixel = 0
        box.Parent = ov
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 8)
        c.Parent = box
        local s = Instance.new("UIStroke")
        s.Color = Color3.fromRGB(245, 165, 45)
        s.Thickness = 1.6
        s.Parent = box
        local t = Instance.new("TextLabel")
        t.Name = "Msg"
        t.BackgroundTransparency = 1
        t.Size = UDim2.new(1, -12, 1, 0)
        t.Position = UDim2.new(0, 6, 0, 0)
        t.Font = Enum.Font.Code
        t.TextSize = 13
        t.TextColor3 = Color3.fromRGB(255, 235, 195)
        t.TextWrapped = true
        t.Parent = box
    end
    if secondsLeft==nil then
        ov.Box.Msg.Text=string.format("[UID %d] %s",UID,reason)
        return
    end
    ov.Box.Msg.Text = string.format("[UID %d] %s | Rejoin in %ds", UID, reason, math.max(0, math.ceil(secondsLeft)))
    end)
end

--====================================================================
-- 4. SESSION-LOCK RECONNECT MANAGER & ANTI-AFK (Event-Driven)

--====================================================================
M.RECON = { active = false }

function M.RECON.isSessionLockText(lowerMsg)
    return lowerMsg:find("still saving", 1, true) ~= nil
        or lowerMsg:find("previous server", 1, true) ~= nil
        or lowerMsg:find("this file", 1, true) ~= nil
        or lowerMsg:find("saving on", 1, true) ~= nil
        or lowerMsg:find("session lock", 1, true) ~= nil
        or lowerMsg:find("player file", 1, true) ~= nil
        or lowerMsg:find("few minutes", 1, true) ~= nil
        or lowerMsg:find("rejoin in", 1, true) ~= nil
end

-- Only count a retry at dispatch. A reload during a countdown keeps
-- its original deadline. Legacy records stored a strike and timestamp.
function M.RECON.loadLock()
    local raw=M.U.readStr(M.ST.lockFile)
    if type(raw)~="string" then return end
    local n,t,d=raw:match("^v2|(%d+)|(%d+)|(%d+)$")
    if not n then n,t=raw:match("^(%d+)|(%d+)$") end
    n,t,d=tonumber(n),tonumber(t),tonumber(d) or 0
    local now=os.time()
    if not n or not t or t>now or now-t>=1800 or n>3 or d>t+3616 then return end
    return n,d
end

function M.RECON.storeLock(n,due)
    local raw=string.format("v2|%d|%d|%d",n,os.time(),due)
    M.U.writeStr(M.ST.lockFile,raw)
    M.RECON.localOnly=M.U.readStr(M.ST.lockFile)~=raw
end

function M.RECON.nextBackoff(mode)
    if mode=="lock" then
        local prior,due=M.RECON.loadLock()
        local sent=math.max(M.RECON.lockCount or 0,prior or 0)
        M.RECON.lockCount=sent
        if sent>=3 then return nil,sent end
        local nextTry=sent+1
        local delay=M.CFG.LOCK_BACKOFF[math.min(nextTry,#M.CFG.LOCK_BACKOFF)]+UID%17
        if prior==sent and due and due>0 then
            delay=math.max(0,due-os.time())
        else
            M.RECON.storeLock(sent,os.time()+delay)
        end
        return delay,nextTry
    elseif mode == "273" then
        return 45 + (UID % 10), 1
    else
        return M.CFG.NORMAL_REJOIN_SEC + (UID % 8), 1
    end
end

function M.RECON.readPromptText()
    local text = ""
    local ok, gui = pcall(function() return M.S.CoreGui:FindFirstChild("RobloxPromptGui") end)
    if ok and gui then
        local overlay = gui:FindFirstChild("promptOverlay")
        local ep = overlay and overlay:FindFirstChild("ErrorPrompt", true)
        if ep and (not gui:IsA("ScreenGui") or gui.Enabled)
            and (not overlay:IsA("GuiObject") or overlay.Visible)
            and (not ep:IsA("GuiObject") or ep.Visible) then
            for _, d in ipairs(ep:GetDescendants()) do
                if d:IsA("TextLabel") and type(d.Text) == "string" and #d.Text > 0 then
                    text = text .. " " .. d.Text
                end
            end
        end
    end
    return text
end

-- During a pending reconnect, a delayed save warning takes precedence.
-- Only the single reconnect worker advances the counter. Duplicate signals
-- cannot postpone the deadline or launch another worker.
function M.RECON.noteSave(msg)
    if type(msg)~="string" then return false end
    local text=msg:lower():gsub("%s+"," ")
    if text:find("still saving",1,true) or text:find("saving on the previous server",1,true)
        or text:find("session lock",1,true) or (text:find("previous server",1,true)
        and text:find("rejoin",1,true)) then
        M.RECON.savePending=true
        return true
    end
    return false
end

function M.RECON.checkSave()
    if M.RECON.savePending then return true end
    local ok,msg=pcall(function() return M.S.GuiService:GetErrorMessage() end)
    if ok and M.RECON.noteSave(msg) then return true end
    local visible,prompt=pcall(M.RECON.readPromptText)
    return visible and M.RECON.noteSave(prompt)
end

-- Only a recent failed dispatch can carry its backoff across sessions.
function M.RECON.joinFile()
    return "atlas_rejoin_279_"..tostring(UID)..".txt"
end

function M.RECON.recent279()
    local raw=M.U.readStr(M.RECON.joinFile())
    if type(raw)~="string" or #raw>32 then return 0 end
    local stamp,count=raw:match("^(%d+):([123])$")
    if not stamp then return 0 end
    local age=os.time()-tonumber(stamp)
    if age<0 or age>=600 then return 0 end
    return tonumber(count)
end

function M.RECON.is279(msg)
    if type(msg)~="string" then return false end
    local t=msg:lower():gsub("%s+"," ")
    return t:find("error code%s*:?%s*279%f[%D]")~=nil
        or t:find("no response from server",1,true)~=nil
        or t:find("no response from the server",1,true)~=nil
end

function M.RECON.note279(msg)
    if M.RECON.savePending or not M.RECON.is279(msg) then return end
    M.RECON.joinFailed=true
    if M.RECON.active then M.ST.tpFailed=true end
end

function M.RECON.trigger(reason, mode)
    if mode=="lock" then M.RECON.savePending=true end
    if M.RECON.active then return end
    local optional=reason=="Zero Honey 30m" or reason=="Atlas Freeze 18m"
    local was3D=M.ST.render3D
    M.RECON.active = true
    M.RECON.cancellable = optional
    if M.ST.convertRequest then pcall(M.GUARD.checkRequest,M.ST,os.clock(),nil) end
    BUS.isReconnecting = true
    BUS.atlasReady = false
    BUS.isConverting = false
    -- Preserve 2D during memory recovery. Show 3D if the first dispatch stalls.
    M.RECON.cause=tostring(reason or "Unknown"):gsub("[^%w #.-]"," "):sub(1,56)
    local keep2D=was3D==false and (M.RECON.cause:match("^OOM ") or M.RECON.cause:match("^Critical OOM "))
    if not keep2D then M.U.set3D(true) end
    M.U.syncCap(true)
    task.spawn(function()
        local function finishSession()
            -- A one-shot final flush never holds the reconnect countdown.
            M.U.disconnect(M.ST.honeyConn)
            M.ST.honeyConn=nil
            if M.DAILY.row then
                if type(task.defer)=="function" then
                    pcall(task.defer,function() pcall(M.DAILY.stop) end)
                else
                    pcall(M.DAILY.stop)
                end
            end
        end
        if not optional then
            finishSession()
            if M.HIST then pcall(M.HIST.recovery) end
        end
        local function cancelIfLoaded(previousStamp)
            if M.RECON.joinFailed or M.RECON.savePending or not optional or M.U.getCoreStat("Pollen")==0 then return false end
            if previousStamp then M.U.writeStr(M.ST.rejoinFile,tostring(previousStamp)) end
            M.ST.lastActClock=os.clock()
            -- A cancelled voluntary recovery must earn a fresh stall interval.
            M.ST.stallAt,M.ST.stallSec,M.ST.stallAlerted=nil,0,false
            M.ST.lastGuardAt,M.ST.guardWall=nil,nil
            M.GUARD.clearMotion(M.ST)
            M.RECON.cancellable=false
            M.RECON.active,BUS.isReconnecting,BUS.atlasReady=false,false,true
            pcall(function()
                local root=M.U.guiRoot()
                local ov=root and root:FindFirstChild("AtlasReconnectOverlay")
                if ov and ov.Parent then ov:Destroy() end
            end)
            if was3D==false then M.U.set3D(false) end
            M.U.syncCap()
            return true
        end
        local locked,paused=false,false
        local function pauseRetries()
            paused=true
            M.RECON.paused=true
            M.RECON.cancellable=false
            M.UI.showReconnectOverlay("Save lock: 3 tries used. Auto-rejoin paused.",nil)
            warn("Atlas: save lock retry limit. Check previous session before manual rejoin.")
        end
        local retryAt,floods,attempts=0,0,0
        local counted=false
        local function waitForSave()
            if not locked then
                locked=true
                if optional then
                    optional=false
                    M.RECON.cancellable=false
                    finishSession()
                end
            end
            local seconds,count=M.RECON.nextBackoff("lock")
            if not seconds then pauseRetries() return end
            retryAt=math.max(retryAt,os.clock()+seconds)
            M.RECON.lockLabel="Save wait "..tostring(count).."/3"..(M.RECON.localOnly and " (local)" or "")
        end
        -- A fresh client may receive a generic boot error before the save
        -- warning becomes visible. Never let that bypass a recorded hold.
        if M.ST.bootStart and M.RECON.loadLock()~=nil then M.RECON.savePending=true end
        if M.RECON.checkSave() then
            waitForSave()
        else
            local delay=M.RECON.nextBackoff(mode or "normal")
            retryAt=os.clock()+(mode=="dead" and 1.5 or delay)
        end
        local label=reason
        local joinTries=0
        local function scheduleJoin(base)
            local delay=({30,60,120,180})[math.min(4,joinTries+1)]
            retryAt=math.max(retryAt,base+delay+UID%17)
            label="Error 279 | Retry "..tostring(joinTries+1)
        end
        while not paused do
            if M.RECON.joinFailed and not locked and not M.RECON.savePending and mode~="279" and mode~="273" then
                if optional then
                    optional=false
                    M.RECON.cancellable=false
                    finishSession()
                end
                if M.HIST then pcall(M.HIST.recovery) end
                mode="279"
                joinTries=M.RECON.recent279()
                scheduleJoin(os.clock())
            end
            if not locked and M.RECON.savePending then waitForSave() end
            if paused then return end
            if cancelIfLoaded() then return end
            local remaining=retryAt-os.clock()
            if remaining>0 then
                M.UI.showReconnectOverlay(locked and M.RECON.lockLabel or label,remaining)
                task.wait(math.min(1,remaining))
            else
                -- Only read the cross-launch timestamp at a dispatch boundary.
                local lastTp=tonumber(M.U.readStr(M.ST.rejoinFile) or "0") or 0
                local elapsed=os.time()-lastTp
                if not locked and M.RECON.checkSave() then
                    waitForSave()
                elseif elapsed>=0 and elapsed<M.CFG.TP_COOLDOWN_SEC then
                    retryAt=os.clock()+M.CFG.TP_COOLDOWN_SEC-elapsed
                    label="TP Guard"
                else
                    M.ST.tpFailed = false
                    M.ST.lastTpResult = nil
                    M.UI.showReconnectOverlay("Teleporting...", 0)
                    retryAt = os.clock() + M.CFG.TP_COOLDOWN_SEC
                    if cancelIfLoaded() then return end
                    -- Keep the cross-launch cooldown, but restore the previous timestamp
                    -- if pollen changes during a yielding filesystem operation.
                    M.U.writeStr(M.ST.rejoinFile, tostring(os.time()))
                    if cancelIfLoaded(lastTp) then return end
                    if not locked and M.RECON.checkSave() then
                        waitForSave()
                    else
                        local allowSend=true
                        if locked then
                            local count=M.RECON.lockCount or 0
                            local prior=M.RECON.loadLock()
                            if count>=3 or (prior and prior>count) then
                                allowSend=false
                                if prior and prior<3 and count<3 then
                                    waitForSave()
                                else
                                    pauseRetries()
                                end
                            else
                                M.RECON.lockCount=count+1
                                M.RECON.storeLock(count+1,0)
                            end
                        end
                        if paused then return end
                        if allowSend then
                            local sentAt=os.clock()
                            if mode=="279" and not locked then
                                joinTries=joinTries+1
                                M.U.writeStr(M.RECON.joinFile(),tostring(os.time())..":"..math.min(3,joinTries))
                                if M.RECON.checkSave() then
                                    waitForSave()
                                    allowSend=false
                                end
                            end
                            if allowSend then
                                attempts=math.min(4,attempts+1)
                                local ok = pcall(function() M.S.Teleport:Teleport(M.CFG.PLACE_ID, LP) end)
                                if not ok then M.ST.tpFailed = true end
                                if M.HIST and not M.HIST.recovering then pcall(M.HIST.recovery) end
                                -- Keep telemetry intact if a voluntary retry is cancelled.
                                if optional and ok and M.DAILY.row then
                                    if not counted then
                                        M.DAILY.row.rejoins=(M.DAILY.row.rejoins or 0)+1
                                        counted=true
                                    end
                                    pcall(M.DAILY.save,os.clock(),true)
                                end
                                for cd = M.CFG.TP_COOLDOWN_SEC, 1, -1 do
                                    M.UI.showReconnectOverlay("Awaiting TP", cd)
                                    task.wait(1)
                                    if M.ST.tpFailed or (not locked and M.RECON.savePending) then break end
                                end
                                if keep2D then M.U.set3D(true) keep2D=false end
                                if M.ST.lastTpResult == Enum.TeleportResult.Flooded then
                                    floods = math.min(4, floods + 1)
                                    retryAt = math.max(retryAt, os.clock()) + 25 * 2^(floods-1) + SLOT
                                else
                                    floods = 0
                                end
                                -- A dispatch can time out without TeleportInitFailed.
                                -- Keep the first retry, then widen intervals for live DC recovery.
                                if mode=="normal" and not optional and not locked and attempts>=2 then
                                    local interval=math.min(180,M.CFG.TP_COOLDOWN_SEC*2^(attempts-1))
                                    retryAt=math.max(retryAt,sentAt+interval+UID%17)
                                end
                                label="TP Guard"
                                if locked or M.RECON.checkSave() then waitForSave()
                                elseif mode=="279" then
                                    scheduleJoin(sentAt)
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
end

function M.RECON.handleErrorSignal(rawMsg)
    if M.RECON.noteSave(rawMsg) then
        M.RECON.trigger("Session Lock","lock")
        return
    end
    M.RECON.note279(rawMsg)
    if M.RECON.active then
        if not M.RECON.savePending and not M.RECON.checkSave() and not M.RECON.joinFailed then
            pcall(function() M.RECON.note279(M.S.GuiService:GetErrorMessage()) end)
            pcall(function() M.RECON.note279(M.RECON.readPromptText()) end)
        end
        return
    end
    if M.RECON.active or M.RECON.pending then return end
    M.RECON.pending = true
    task.spawn(function()
        task.wait(0.8)
        M.RECON.pending = false
        if M.RECON.checkSave() then
            M.RECON.trigger("Session Lock","lock")
            return
        end
        if M.RECON.active then return end
        local codeVal, codeStr = 0, ""
        pcall(function()
            local c = M.S.GuiService:GetErrorCode()
            codeVal = c.Value
            codeStr = tostring(c):lower()
        end)
        local liveGuiMsg = ""
        pcall(function() liveGuiMsg = M.S.GuiService:GetErrorMessage() or "" end)
        local ok, prompt = pcall(M.RECON.readPromptText)
        local fullMsg = (tostring(rawMsg or "") .. " " .. liveGuiMsg .. " " .. (ok and prompt or "")):lower()
        if #fullMsg <= 2 and codeVal == 0 and not M.RECON.joinFailed then return end
        if M.RECON.isSessionLockText(fullMsg) then
            M.RECON.trigger("Session Lock", "lock")
            return
        end
        if codeVal==273 or fullMsg:find("same account",1,true) or fullMsg:find("273",1,true) then
            M.RECON.trigger("Same Account #273","273")
            return
        end
        if codeVal==279 or M.RECON.joinFailed or M.RECON.is279(fullMsg) then
            M.RECON.joinFailed=true
            M.RECON.trigger("Error 279","normal")
            return
        end
        -- Ignore transient Teleport codes 769-775
        if (codeVal >= 769 and codeVal <= 775)
            or codeStr:find("teleport", 1, true)
            or codeStr:find("placelaunch", 1, true) then
            return
        end
        if fullMsg:find("teleport", 1, true) or fullMsg:find("server is full", 1, true) or fullMsg:find("game is full", 1, true) then
            return
        end
        M.RECON.trigger("DC #" .. tostring(codeVal), "normal")
    end)
end

-- Catch a visible prompt even if ErrorMessageChanged was missed.
function M.RECON.checkVisible279()
    if M.RECON.active or M.RECON.pending or BUS.isReconnecting then return end
    local text=M.RECON.readPromptText()
    if M.RECON.is279(text) then M.RECON.handleErrorSignal(text) end
end

function M.RECON.hook()
    -- Anti-AFK (prevents 20-min Error 278 idle kicks)
    M.U.connect(LP.Idled, function()
        pcall(function()
            M.S.VirtualUser:CaptureController()
            M.S.VirtualUser:ClickButton2(Vector2.new())
        end)
    end)
    -- Teleport failure feedback
    M.U.connect(M.S.Teleport.TeleportInitFailed, function(player, result, message)
        if player ~= LP then return end
        M.ST.lastTpResult = result
        if M.RECON.active then
            if not M.RECON.noteSave(message) then M.RECON.note279(message) end
            M.ST.tpFailed = true
        end
    end)
    -- Hook 1: GuiService (live + already-present loading screen error)
    pcall(function()
        M.U.connect(M.S.GuiService.ErrorMessageChanged, function(msg)
            if type(msg) == "string" and #msg > 0 then
                M.RECON.handleErrorSignal(msg)
            end
        end)
        local existing = M.S.GuiService:GetErrorMessage()
        if type(existing) == "string" and #existing > 0 then
            M.RECON.handleErrorSignal(existing)
        end
    end)
    -- Hook 2: RobloxPromptGui.promptOverlay.ErrorPrompt (with visibility verification)
    local gui,layer,guiConn,layerConn
    local function clearLayer()
        M.U.disconnect(layerConn)
        layer,layerConn=nil,nil
    end
    local function watchOverlay(rpg, overlay)
        if rpg~=gui or overlay.Parent~=rpg then return end
        if layer==overlay and layerConn and layerConn.Connected then return end
        clearLayer()
        layer=overlay
        local function onChild(child)
            local ep = (child.Name == "ErrorPrompt") and child or child:FindFirstChild("ErrorPrompt", true)
            if not ep then return end
            task.defer(function()
                task.wait(0.4)
                if not ep.Parent or gui~=rpg or layer~=overlay or rpg.Parent~=M.S.CoreGui
                    or overlay.Parent~=rpg or not ep:IsDescendantOf(overlay) then return end
                local vis = true
                pcall(function()
                    if rpg:IsA("ScreenGui") and not rpg.Enabled then vis = false end
                    if overlay:IsA("GuiObject") and not overlay.Visible then vis = false end
                    if ep:IsA("GuiObject") and not ep.Visible then vis = false end
                end)
                if vis then M.RECON.handleErrorSignal("") end
            end)
        end
        layerConn=M.U.connect(overlay.DescendantAdded, function(child)
            if child.Name == "ErrorPrompt" then onChild(child) end
        end)
        local curEp = overlay:FindFirstChild("ErrorPrompt", true)
        if curEp then onChild(curEp) end
    end
    local function watchGui(rpg)
        if not rpg or rpg.Name ~= "RobloxPromptGui" then return end
        if rpg.Parent~=M.S.CoreGui then return end
        if gui~=rpg then
            M.U.disconnect(guiConn)
            clearLayer()
            gui,guiConn=rpg,nil
        end
        if not guiConn or not guiConn.Connected then
            guiConn=M.U.connect(rpg.ChildAdded, function(c)
                if c.Name == "promptOverlay" then watchOverlay(rpg, c) end
            end)
        end
        local ov = rpg:FindFirstChild("promptOverlay")
        if ov then watchOverlay(rpg, ov) end
    end
    if M.S.CoreGui then
        M.U.connect(M.S.CoreGui.ChildAdded, watchGui)
        watchGui(M.S.CoreGui:FindFirstChild("RobloxPromptGui"))
    end
end

--====================================================================
-- 5. JOIN CONFIG (one Red Cannon pass, two bounded progression rechecks)

--====================================================================
M.RC = {}
local TOGGLE_FIELDS = { "Value", "value", "State", "state", "Enabled", "enabled", "CurrentValue", "Toggled", "Checked" }
local TOGGLE_SETTERS = { "SetValue", "setValue", "Set", "set", "SetState" }

function M.RC.normKey(k)
    return (string.lower(tostring(k or "")):gsub("[^%w]", ""))
end

function M.RC.isRedCannonKey(nk)
    return nk == "useredcannon" or nk == "redcannon" or nk == "autoredcannon"
end

function M.RC.isDisableKey(nk)
    return nk == "prog" or nk == "progblender" or nk == "autorejoin"
end

function M.RC.profile(t)
    return type(t)=="table" and type(rawget(t,"autofarm"))=="table"
        and type(rawget(t,"autoquest"))=="table" and type(rawget(t,"combat"))=="table"
        and type(rawget(t,"toys"))=="table" and type(rawget(t,"vars"))=="table"
        and type(rawget(t.toys,"progblender"))=="boolean" and type(rawget(t.autofarm,"field1"))=="string"
end

-- Require both markers before touching a generic UI root.
function M.RC.toggleRoot(t)
    local blender,rejoin=false,false
    for k in pairs(t) do
        if type(k)=="string" then
            local key=M.RC.normKey(k)
            if key=="progblender" then blender=true end
            if key=="autorejoin" then rejoin=true end
            if blender and rejoin then return true end
        end
    end
    return false
end

function M.RC.patchTable(tbl, depth, visited, live, progressionOnly)
    if type(tbl) ~= "table" or depth > 4 or visited[tbl] then return false, false end
    visited[tbl] = true
    local changed, confirmed = false, false
    if live and not progressionOnly and M.RC.profile(tbl) and type(rawget(tbl.vars,"cannon"))=="boolean" then
        if not tbl.vars.cannon and pcall(function() tbl.vars.cannon=true end) then changed=tbl.vars.cannon==true end
        confirmed=tbl.vars.cannon==true
    end
    for k, v in pairs(tbl) do
        local key = M.RC.normKey(k)
        local rc = M.RC.isRedCannonKey(key)
        if progressionOnly and (rc or key=="autorejoin") then
            -- Leave unrelated live choices alone after initial setup.
        elseif rc or M.RC.isDisableKey(key) then
            if type(v) == "boolean" then
                if v ~= rc and pcall(function() tbl[k] = rc end) then changed = true end
                if rc and rawget(tbl,k) == true then confirmed = true end
            elseif type(v) == "table" then
                local toggle=false
                for _, field in ipairs(TOGGLE_FIELDS) do
                    local value = rawget(v,field)
                    if type(value) == "boolean" then
                        toggle=true
                        if value ~= rc then
                            local setter
                            if live then
                                for _, method in ipairs(TOGGLE_SETTERS) do
                                    local ok, fn = pcall(function() return v[method] end)
                                    if ok and type(fn) == "function" then setter = fn break end
                                end
                            end
                            if setter then
                                pcall(setter, v, rc)
                            elseif pcall(function() v[field] = rc end) and live then
                                local cb = rawget(v,"Callback") or rawget(v,"callback")
                                if type(cb) == "function" then pcall(cb,rc) end
                            end
                            if rawget(v,field) == rc then changed = true end
                        end
                        if rc and rawget(v,field) == true then confirmed = true end
                        break
                    end
                end
                if key=="prog" and not toggle then
                    local c,f=M.RC.patchTable(v,depth+1,visited,live,progressionOnly)
                    changed,confirmed=changed or c,confirmed or f
                end
            end
        elseif type(v) == "table" then
            local c, f = M.RC.patchTable(v,depth+1,visited,live,progressionOnly)
            changed, confirmed = changed or c, confirmed or f
        end
    end
    return changed, confirmed
end

function M.RC.patchJsonPreBoot()
    if type(listfiles) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then
        return
    end
    local seen = {}
    local function scan(dir, depth)
        if depth > 2 or seen[dir] then return end
        seen[dir] = true
        local okL, entries = pcall(listfiles, dir)
        if not okL or type(entries) ~= "table" then return end
        for _, p in ipairs(entries) do
            if type(p) == "string" then
                local pl = p:lower()
                local okF, isF = false, false
                if type(isfolder) == "function" then okF, isF = pcall(isfolder, p) end
                if okF and isF then
                    if depth < 1 or pl:find("atlas", 1, true) or pl:find("config", 1, true) then
                        scan(p, depth + 1)
                    end
                elseif (pl:sub(-5) == ".json" or pl:sub(-4) == ".txt" or pl:sub(-6) == ".atlas")
                    and pl:find("atlas", 1, true) and not seen[pl]
                    and not pl:find("atlas_cache", 1, true)
                    and not pl:find("atlas_rejoin", 1, true)
                    and not pl:find("atlas_lock", 1, true)
                    and not pl:find("atlas_master", 1, true) then
                    seen[pl] = true
                    local raw = M.U.readStr(p)
                    if raw and #raw >= 2 and #raw <= 300000 and raw:match("^%s*{") then
                        local rl = raw:lower()
                        if rl:find('"prog[%s_%-]*blender"%s*:') or (rl:find("red",1,true) and rl:find("cannon",1,true)) then
                            local okD, data = pcall(M.S.HttpService.JSONDecode, M.S.HttpService, raw)
                            if okD and type(data) == "table" then
                                local changed = M.RC.patchTable(data, 1, {}, false)
                                if changed then
                                    local okE, encoded = pcall(M.S.HttpService.JSONEncode, M.S.HttpService, data)
                                    if okE and type(encoded) == "string" then M.U.writeStr(p, encoded) end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    pcall(scan, "", 0)
    pcall(scan, ".", 0)
end

function M.RC.postBootOneShot(progressionOnly)
    local visited = {}
    local roots = { "AtlasConfig", "AtlasSettings", "Atlas", "atlas", "Toggles", "Flags", "Options" }
    for _, container in ipairs({ env, _G }) do
        if type(container) == "table" then
            for _, key in ipairs(roots) do
                local sub = rawget(container, key)
                local scoped = key:lower():find("atlas",1,true)
                if type(sub) == "table" and (scoped or M.RC.toggleRoot(sub)) then
                    local _, found = M.RC.patchTable(sub, 1, visited, true, progressionOnly)
                    if found then M.ST.rcConfirmed = true end
                end
            end
        end
    end
end

--====================================================================
function M.RC.recheck(now)
    local st=M.ST
    if not st.progCheckAt or now<st.progCheckAt or BUS.isReconnecting then return end
    st.progChecks=(st.progChecks or 0)+1
    st.progCheckAt=st.progChecks<2 and now+10 or nil
    M.RC.postBootOneShot(true)
end

-- 6. THREAD 1 (1.5s): CONVERT TRACKER, VFX DRAIN & XZ ANTI-STUCK

--====================================================================
M.GUARD = {}
-- Keep route diagnostics local. The progression script already reports count and sample time.
function M.GUARD.routeCount(wall)
    local s=BUS.progSummary
    if type(s)~="string" then return end
    local n=tonumber(s:match("^(%d+)/%d+B") or s:match("^(%d+)B%s*|"))
    local seen=tonumber(s:match("| Seen=(%d+)"))
    if n and n>=1 and n<=50 and seen and wall>=seen and wall-seen<=65 then return n end
end

function M.GUARD.routeStatus(st,tag)
    if st.routeTag==tag then return end
    st.routeTag=tag
    if M.UI then pcall(M.UI.refreshPill) end
end

-- Never choose among multiple profiles. Only use an unambiguous, published Atlas settings table.
function M.GUARD.routeConfig()
    local found
    for _,root in ipairs({env,_G}) do
        if type(root)=="table" then
            for _,name in ipairs({"AtlasConfig","AtlasSettings","Atlas","atlas"}) do
                local a=rawget(root,name)
                if type(a)=="table" then
                    for _,key in ipairs({"self","Config","Settings","config","settings"}) do
                        local t=key=="self" and a or rawget(a,key)
                        if type(t)=="table" and M.RC.profile(t) and t.autofarm.enabled==true then
                            if found and found~=t then return nil end
                            found=t
                        end
                    end
                end
            end
        end
    end
    return found
end

function M.GUARD.restoreRoute(st)
    local saved=st.routeSaved
    if not saved then return true end
    local clean=true
    for i=#saved,1,-1 do
        local v=saved[i]
        -- Preserve any later edit made through the Atlas UI.
        if rawget(v.tbl,v.key)==v.temp then
            local ok=pcall(function() v.tbl[v.key]=v.old end)
            if not ok or rawget(v.tbl,v.key)~=v.old then clean=false end
        end
    end
    if clean then st.routeSaved=nil end
    return clean
end

function M.GUARD.fallback(st,now)
    local cfg=M.GUARD.routeConfig()
    if not cfg then M.GUARD.routeStatus(st,"NO CFG"); return end
    local farm=cfg.autofarm
    if (farm.field1~="Pine Tree Forest" and farm.field1~="Bamboo Field") or farm.field2~="None" or farm.field3~="None" then
        M.GUARD.routeStatus(st,"CHECK FIELD")
        return
    end
    local target=farm.field1=="Bamboo Field" and "Blue Flower Field" or "Bamboo Field"
    local saved={}
    local function update(tbl,key,value)
        if type(tbl)~="table" then return end
        local old=rawget(tbl,key)
        if type(old)~=type(value) or old==value then return end
        saved[#saved+1]={tbl=tbl,key=key,old=old,temp=value}
        tbl[key]=value
        if rawget(tbl,key)~=value then error("profile did not accept change") end
    end
    st.routeSaved=saved
    local ok=pcall(function()
        update(cfg.autoquest,"enabled",false)
        update(cfg.combat,"killvicious",false)
        update(cfg.combat,"killAphid",false)
        update(cfg.toys,"interrupt",false)
        update(farm,"farmclouds",false)
        update(farm,"farmmeteorshowers",false)
        update(farm,"farmshowers",false)
        update(farm,"field1",target)
        if rawget(farm,"field1")~=target then error("no field change") end
    end)
    if not ok then
        M.GUARD.restoreRoute(st)
        M.GUARD.routeStatus(st,"CFG LOCK")
        return
    end
    st.routeSince,st.routeTarget,st.routeFarm=now,target,farm
    st.routeLabel=target=="Bamboo Field" and "BAMBOO" or "BLUE"
    M.GUARD.routeStatus(st,st.routeLabel.."?")
end

function M.GUARD.inField(pos,name)
    if not workspace then return nil end
    local zones=workspace:FindFirstChild("FlowerZones")
    local zone=zones and zones:FindFirstChild(name)
    if not zone or not zone.Parent or not zone:IsA("BasePart") then return nil end
    local p,size=zone.Position,zone.Size
    return math.abs(pos.X-p.X)<=size.X/2 and math.abs(pos.Z-p.Z)<=size.Z/2 and math.abs(pos.Y-p.Y)<18
end

function M.GUARD.routeTick(st,now,wall,pos,pollen,moving)
    local count=M.GUARD.routeCount(wall)
    if st.routeSaved then
        -- Missing progression data never proves that the gate is unlocked.
        if count and count>=35 then
            st.path=nil
            if M.GUARD.restoreRoute(st) then
                st.routeSince,st.routeTarget,st.routeCheck,st.routeFarm,st.routeLabel=nil,nil,nil,nil,nil
                M.GUARD.routeStatus(st,nil)
            else M.GUARD.routeStatus(st,"RESTORE?") end
            return false
        elseif st.routeSince and now>=(st.routeCheck or 0) then
            st.routeCheck=now+6
            local ok,inside=pcall(M.GUARD.inField,pos,st.routeTarget)
            if not count then M.GUARD.routeStatus(st,"WAIT COUNT")
            elseif rawget(st.routeFarm,"field1")~=st.routeTarget then M.GUARD.routeStatus(st,"FIELD EDIT")
            elseif ok and inside then M.GUARD.routeStatus(st,st.routeLabel)
            elseif now-st.routeSince>=90 then M.GUARD.routeStatus(st,"CHECK ROUTE")
            else M.GUARD.routeStatus(st,st.routeLabel.."?") end
        end
    end
    if not count or count>=35 then
        st.path=nil
        if count and count>=35 then M.GUARD.routeStatus(st,nil) end
        return
    end
    local a=st.path
    local d=a and pos-a.pos
    if not a or now<a.last or now-a.last>4*M.CFG.FAST_TICK or d.X*d.X+d.Z*d.Z>144
        or math.abs(d.Y)>10 or pollen<a.pollen or a.char~=st.character then
        st.path={pos=pos,last=now,start=now,pollen=pollen,walk=0,char=st.character}
        return
    end
    if moving then a.walk=a.walk+math.min(now-a.last,2*M.CFG.FAST_TICK) end
    a.last=now
    local elapsed=now-a.start
    if elapsed>=M.CFG.NUDGE_AT_SEC and a.walk>=elapsed*0.65 and moving then
        -- With gains, require 90s confined outside the configured field. Never reset
        -- based on growing pollen. Zone lookups are bounded to one per 6s.
        local gaining=pollen>a.pollen
        if gaining or (st.routeSaved and elapsed>=90 and now>=(a.probe or 0)) then
            if elapsed<90 or now<(a.probe or 0) then return false end
            a.probe=now+6
            local cfg=M.GUARD.routeConfig()
            if not cfg then
                M.GUARD.routeStatus(st,"NO CFG")
                if gaining then return false end
            else
                local farm=cfg.autofarm
                local inside=M.GUARD.inField(pos,farm.field1)
                if inside then st.path=nil; return false end
                if gaining and inside==nil then M.GUARD.routeStatus(st,"NO ZONE"); return false end
                if inside==false and st.routeSaved and farm==st.routeFarm and st.routeTarget=="Bamboo Field"
                    and farm.field1==st.routeTarget and now-st.routeSince>=90 then
                    -- Reuse the saved field entry so restoration still points to Pine.
                    for _,v in ipairs(st.routeSaved) do
                        if v.tbl==farm and v.key=="field1" and v.temp==farm.field1 then
                            rawset(farm,"field1","Blue Flower Field")
                            v.temp=farm.field1
                            st.routeTarget,st.routeLabel,st.routeSince=v.temp,"BLUE",now
                            M.GUARD.routeStatus(st,"BLUE?")
                            break
                        end
                    end
                end
            end
        end
        if not st.routeSaved and now>=(st.nextRouteTry or 0) then
            st.nextRouteTry=now+120
            M.GUARD.fallback(st,now)
        end
        if gaining then return false end
        if elapsed>=M.CFG.RESET_AT_SEC then
            st.path=nil
            return true
        end
    elseif elapsed>=M.CFG.RESET_AT_SEC then
        st.path=nil
    end
    return false
end


-- Unknown inventory never authorizes a voluntary loss of the character.
function M.GUARD.emptyForRecovery()
    return BUS.atlasReady and not BUS.isReconnecting and not BUS.isConverting
        and not BUS.hiveBurstActive and M.U.getCoreStat("Pollen")==0
end

-- Ask Atlas to convert a qualifying bag. No forced movement or gameplay remote.
function M.GUARD.askConvert(st,now,pollen)
    if st.convertRequest or now<(st.nextBagRequest or 0) then return end
    local capacity=M.U.getCoreStat("Capacity")
    if not capacity or capacity<=0 or pollen<math.max(50,capacity*0.75) then return end
    local cfg=M.GUARD.routeConfig()
    local t=cfg and rawget(cfg,"convert")
    if type(t)~="table" or rawget(t,"convertHoney")~=true then return end
    local old=rawget(t,"convertHoneyAt")
    local target=math.min(99,math.floor(100*pollen/capacity)-1)
    if type(old)~="number" or not (old>target and old<=100) then return end
    local req={tbl=t,old=old,temp=target,at=now,char=LP.Character}
    rawset(t,"convertHoneyAt",target)
    st.convertRequest=req
    st.nextBagRequest=now+300
end

function M.GUARD.checkRequest(st,now,pollen)
    local r=st.convertRequest
    if not r then return end
    if rawget(r.tbl,"convertHoneyAt")~=r.temp then
        st.convertRequest=nil
    elseif not pollen or pollen==0 or BUS.isConverting or BUS.hiveBurstActive or BUS.isReconnecting
        or not BUS.atlasReady or LP.Character~=r.char or now<r.at or now-r.at>=45 then
        rawset(r.tbl,"convertHoneyAt",r.old)
        st.convertRequest=nil
    end
end

function M.GUARD.clearMotion(st)
    st.bagHold=nil
    st.stuckSec, st.idleTicks, st.stuckAt = 0, 0, nil
    st.nudgeDone, st.lastPos = false, nil
    st.cornerAt,st.cornerPos,st.cornerDone=nil,nil,false
end

function M.GUARD.recordReset(st, now)
    st.resetTimes[st.resetIdx] = now
    st.resetIdx = st.resetIdx % 3 + 1
    local oldest = st.resetTimes[st.resetIdx]
    if oldest > 0 and now - oldest <= M.CFG.LOOP_WINDOW_SEC then
        st.loopTripped, st.loopTripHoney = true, st.earnedTotal
        M.U.sendWebhook("Loop-Breaker Tripped", "3 resets in 12m | "..tostring(BUS.progSummary))
        pcall(M.UI.refreshPill)
    end
end

function M.GUARD.step()
    local st, cfg, now = M.ST, M.CFG, os.clock()
    if not BUS.atlasReady or BUS.isReconnecting then return end
    -- A suspended client cannot establish continuous immobility.
    -- Pending requests are bounded even across scheduler gaps.
    local wall=os.time()
    local gap=st.lastGuardAt and (now-st.lastGuardAt) or 0
    if gap>cfg.FAST_TICK*2 then
        st.longGaps=(st.longGaps or 0)+1
        st.longestGap=math.max(st.longestGap or 0,gap)
        st.gapTimes=st.gapTimes or {}
        st.gapIndex=(st.gapIndex or 0)%600+1
        st.gapTimes[st.gapIndex]=now
        -- Elapsed seconds, including yields. L is excess beyond the planned wake.
        st.gapWork=st.tickWork or 0
        st.gapLate=math.max(0,gap-st.gapWork-(st.tickWait or cfg.FAST_TICK))
        local consecutive=st.lastGapAt and now>=st.lastGapAt and now-st.lastGapAt<=60
        st.lastGapAt=now
        st.lightUntil=now+(consecutive and 60 or 15)
        if consecutive or gap>=10 then st.delayUntil=now+60 end
    end
    if (st.lastGuardAt and (now<st.lastGuardAt or now-st.lastGuardAt>4*cfg.FAST_TICK))
        or (st.guardWall and (wall<st.guardWall or wall-st.guardWall>4*cfg.FAST_TICK+1)) then
        M.GUARD.clearMotion(st)
        st.path=nil
        st.lastPollen,st.lastConvertClock = -1,-math.huge
        -- Do not starve dead recovery or the independent 30s RAM sampler on a slow phone.
        if st.deadAt and now<st.deadAt then st.deadAt,st.rescued=now,nil end
    end
    st.guardWall,st.lastGuardAt = wall,now
    local pollen, honey = M.U.getCoreStat("Pollen"), M.U.getCoreStat("Honey")
    if pollen and pollen < st.lastPollen then st.lastConvertClock = now end
    st.lastPollen = pollen or -1
    BUS.isConverting = now - st.lastConvertClock <= cfg.CONVERT_HOLD_SEC
    if st.convertRequest then pcall(M.GUARD.checkRequest,st,now,pollen) end
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local dead = hum and hum.Health <= 0
    local state
    if hum then
        local ok, value = pcall(function() return hum:GetState() end)
        if ok then state = value end
    end
    local head = char and char:FindFirstChild("Head")
    local detached = head and hrp and head:IsA("BasePart") and hrp:IsA("BasePart")
        and (head.Position - hrp.Position).Magnitude > 10
    local unusable = dead or not hum or not hrp or not hrp:IsA("BasePart") or not char.Parent
        or state == Enum.HumanoidStateType.Dead or detached
    pcall(M.DAILY.sample,now,pollen,char,not unusable)
    if unusable then
        st.path=nil
        M.GUARD.clearMotion(st)
        st.deadAt = st.deadAt or now
        st.deadSec = now - st.deadAt
        M.U.syncCap()
        if st.deadSec >= cfg.DEAD_REJOIN_SEC then
            M.U.sendWebhook("Dead Desync (30s)", "No usable character | "..tostring(BUS.progSummary), { urgent = true })
            M.RECON.trigger("Dead Desync","dead")
        elseif dead and st.deadSec >= cfg.DEAD_RESCUE_SEC and st.rescued ~= hum then
            st.rescued = hum
            pcall(function()
                if LP.Character == char and hum.Parent == char and hum.Health <= 0 then
                    hum:SetStateEnabled(Enum.HumanoidStateType.Dead,true)
                    hum:ChangeState(Enum.HumanoidStateType.Dead)
                    if hum.Health <= 0 and char.Parent then char:BreakJoints() end
                end
            end)
        end
        return
    end
    if st.deadAt or st.character ~= char then
        st.deadAt, st.rescued, st.resetAt, st.deadSec, st.character = nil, nil, nil, 0, char
        M.GUARD.clearMotion(st)
    elseif st.resetAt and now - st.resetAt >= 3 then
        st.resetAt = nil
    end
    M.U.syncCap()
    if state == nil or st.resetAt or BUS.isConverting or BUS.hiveBurstActive or not honey or not pollen then
        st.path=nil
        M.GUARD.clearMotion(st)
        return
    end
    if hum.Sit or hum.PlatformStand or hrp.Anchored or hum.WalkSpeed<=0 then
        st.path=nil
        M.GUARD.clearMotion(st)
        return
    end
    -- Independent of passive Honey income. No extra worker or game remote.
    local routeOK,paceReset=pcall(M.GUARD.routeTick,st,now,wall,hrp.Position,pollen,hum.MoveDirection.Magnitude>0.15)
    if st.loopTripped then
        if st.earnedTotal - st.loopTripHoney < 1000 then return end
        st.loopTripped, st.resetTimes, st.resetIdx = false, {0,0,0}, 1
    end
    local intent = hum.MoveDirection.Magnitude > 0.05 or hum.Jump
        or state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall
        or state == Enum.HumanoidStateType.Climbing
    if not intent then
        st.cornerAt,st.cornerPos=nil,nil
        st.idleTicks = st.idleTicks + 1
        if st.idleTicks >= 3 then M.GUARD.clearMotion(st) end
        return
    end
    st.idleTicks = 0
    local pos = hrp.Position
    local delta = st.lastPos and pos - st.lastPos
    if not (routeOK and paceReset) and (not st.stuckAt or not delta or delta.X^2 + delta.Z^2 >= cfg.STUCK_XZ_DIST^2
        or pollen ~= st.stuckPollen or (honey~=st.stuckHoney and hum.MoveDirection.Magnitude<=0.15)) then
        M.GUARD.clearMotion(st)
        st.lastPos, st.stuckHoney, st.stuckPollen, st.stuckAt = pos, honey, pollen, now
        return
    end
    st.stuckSec = (routeOK and paceReset) and cfg.RESET_AT_SEC or now - st.stuckAt
    -- More restrictive than the original 45s nudge. Idle, airborne, seated,
    -- converting and suspended intervals cannot count as a corner.
    local early=false
    if not st.cornerDone and not st.nudgeDone and pollen==0 and now-st.lastConvertClock>cfg.CONVERT_HOLD_SEC
        and state==Enum.HumanoidStateType.Running and hum.MoveDirection.Magnitude>0.15
        and not hum.Sit and not hum.PlatformStand and hum.WalkSpeed>0 and not hrp.Anchored then
        local offset=st.cornerPos and pos-st.cornerPos
        if not offset or offset.X^2+offset.Z^2>2.25 or math.abs(offset.Y)>2 then
            st.cornerPos,st.cornerAt=pos,now
        elseif now-st.cornerAt>=cfg.CORNER_AT_SEC and now-(st.lastCornerTry or -math.huge)>=45
            and st.stuckSec+cfg.FAST_TICK<cfg.NUDGE_AT_SEC then
            early=true
        end
    else
        st.cornerAt,st.cornerPos=nil,nil
    end
    local overdue=st.stuckSec>=cfg.RESET_AT_SEC
    local loaded=overdue and pollen>0
    if loaded then
        st.bagHold=pollen
        if st.lastBagTry and now>=st.lastBagTry and now-st.lastBagTry<cfg.NUDGE_AT_SEC then return end
    end
    if overdue and not loaded then
        if pollen~=0 then return end
        if state~=Enum.HumanoidStateType.Running or hum.MoveDirection.Magnitude<=0.15 then return end
        if BUS.isReconnecting or BUS.hiveBurstActive or BUS.isConverting or LP.Character ~= char
            or hum.Parent ~= char or hum.Health <= 0 then return end
        -- Recheck critical inputs at the point of reset.
        if not char.Parent or hrp.Parent ~= char or st.character ~= char
            or M.U.getCoreStat("Pollen") ~= pollen or M.U.getCoreStat("Honey") ~= honey then
            M.GUARD.clearMotion(st)
            return
        end
        M.GUARD.clearMotion(st)
        st.path=nil
        st.resetAt = now
        M.U.syncCap()
        local ok, done = pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead,true)
            if LP.Character~=char or not char.Parent or hum.Parent~=char or hum.Health<=0
                or hrp.Parent~=char or hrp.Anchored or hum.Sit or hum.PlatformStand
                or not M.GUARD.emptyForRecovery() then return false end
            hum.Health = 0
            return hum.Health <= 0
        end)
        if ok and done then
            if M.DAILY.row then M.DAILY.row.resets=M.DAILY.row.resets+1 end
            M.GUARD.recordReset(st,now)
        else
            st.resetAt = nil
            M.U.syncCap()
        end
    elseif loaded or early or (st.stuckSec >= cfg.NUDGE_AT_SEC and not st.nudgeDone) then
        st.isNudging = true
        M.U.syncCap()
        pcall(function()
            if not BUS.atlasReady or BUS.isReconnecting or BUS.isConverting or BUS.hiveBurstActive
                or LP.Character ~= char or not char.Parent or hum.Parent ~= char or hum.Health <= 0 then return end
            if hrp.Parent~=char or hrp.Anchored or hum.Sit or hum.PlatformStand or hum.WalkSpeed<=0
                or M.U.getCoreStat("Pollen")~=pollen or M.U.getCoreStat("Honey")~=honey then return end
            local dir=hum.MoveDirection
            local side=Vector3.new(-dir.Z,0,dir.X)
            if early or loaded then
                if dir.Magnitude<=0.15 or hum:GetState()~=Enum.HumanoidStateType.Running then return end
                -- Step diagonally away from the obstacle, leave the opposite side for 45s.
                st.cornerSign=-(st.cornerSign or -1)
                side=(side*st.cornerSign-Vector3.new(dir.X,0,dir.Z)*0.8)
                if side.Magnitude<0.05 then return end
                side=side.Unit
            else
                if side.Magnitude<0.05 then side=Vector3.new(1,0,0) end
                if st.cornerDone then side=side*(-st.cornerSign) end
            end
            hum.Jump=true
            hum:Move(side,false)
            if loaded then
                st.lastBagTry,st.nudgeDone=now,true
                pcall(M.GUARD.askConvert,st,now,pollen)
            elseif early then
                st.cornerDone,st.lastCornerTry=true,now
                st.cornerCount=(st.cornerCount or 0)+1
            else
                st.nudgeDone=true
            end
            task.wait(0.45)
            if BUS.atlasReady and not BUS.isReconnecting and not BUS.hiveBurstActive and not BUS.isConverting
                and LP.Character==char and char.Parent and hum.Parent==char and hum.Health>0
                and hrp.Parent==char and not hrp.Anchored and not hum.Sit and not hum.PlatformStand then
                hum:Move(Vector3.new(0,0,0),false)
            end
        end)
        st.isNudging = false
        M.U.syncCap()
    end
end

-- Honey events capture positive changes between slow samples. No additional polling task.
M.TELEM = {}

function M.TELEM.observeHoney()
    local st = M.ST
    local cs = LP:FindFirstChild("CoreStats")
    local obj = cs and cs:FindFirstChild("Honey")
    if obj ~= st.honeyObj or (obj and (not st.honeyConn or st.honeyConn.Connected == false)) then
        M.U.disconnect(st.honeyConn)
        if obj ~= st.honeyObj then st.prevRawHoney = nil end
        st.honeyObj, st.honeyConn = obj, nil
        M.TELEM.credit(M.U.getCoreStat("Honey"))
        if obj then
            st.honeyConn = M.U.connect(obj.Changed, function(value)
                if obj == st.honeyObj and obj.Parent == cs and cs.Parent == LP and not BUS.isReconnecting then
                    M.TELEM.credit(value)
                end
            end)
        end
    end
    if not st.honeyConn then M.TELEM.credit(M.U.getCoreStat("Honey")) end
end

function M.TELEM.credit(value)
    if type(value) ~= "number" or value < 0 or value ~= value or value == math.huge then return end
    local st = M.ST
    if st.prevRawHoney and value > st.prevRawHoney then
        st.earnedTotal = st.earnedTotal + value - st.prevRawHoney
    end
    st.prevRawHoney = value
end

-- Compare disjoint earning windows using existing timestamps. No additional sampler.
function M.TELEM.trend(now, oldest)
    local st, slots = M.ST, M.CFG.RING_SLOTS
    st.fastRate, st.rateChange = nil, nil
    for offset = 1, st.ringCount - 1 do
        local i = (st.ringHead - offset - 1) % slots + 1
        local elapsed = now - st.ringT[i]
        if elapsed >= 300 then
            if elapsed > 360 then break end
            local recent = (st.earnedTotal - st.ringH[i]) * 3600 / elapsed
            st.fastRate = math.floor(recent)
            local priorTime = st.ringT[i] - st.ringT[oldest]
            if priorTime >= 540 and priorTime <= 660 then
                local baseline = (st.ringH[i] - st.ringH[oldest]) * 3600 / priorTime
                if baseline >= math.max(1,M.CFG.STALL_RATE_MIN) then
                    st.rateChange = math.min(9999, math.max(-100,math.floor(100 * (recent / baseline - 1) + 0.5)))
                end
            end
            break
        end
    end
    -- Local warning only. A slow conversion or expired boost must never force a rejoin.
    if not st.rateChange or st.rateChange >= -25 then
        st.dropSince, st.slowRate = nil, false
    elseif st.rateChange <= -50 then
        st.dropSince = st.dropSince or now
        st.slowRate = now - st.dropSince >= 120
    elseif not st.slowRate then
        st.dropSince = nil
    end
end

function M.TELEM.updateHoneyRing(now)
    local st = M.ST
    local wall=os.time()
    if (st.lastSampleAt and (now<st.lastSampleAt or now-st.lastSampleAt>2*M.CFG.SLOW_TICK))
        or (st.ringWall and (wall<st.ringWall or wall-st.ringWall>2*M.CFG.SLOW_TICK+1)) then
        st.ringHead, st.ringCount, st.stallAt, st.stallSec = 0, 0, nil, 0
        st.stallAlerted, BUS.honeyPerHr = false, 0
        st.lastActClock,st.lastRamAt,st.oomStrikes=now,nil,0
    end
    st.ringWall,st.lastSampleAt=wall,now
    M.TELEM.observeHoney()
    local honey = M.U.getCoreStat("Honey")
    if not honey then
        st.ringHead, st.ringCount, st.stallAt, st.stallSec = 0, 0, nil, 0
        st.stallAlerted, BUS.honeyPerHr = false, 0
        st.fastRate, st.rateChange, st.dropSince, st.slowRate = nil, nil, nil, false
        return
    end
    local slots = M.CFG.RING_SLOTS
    st.ringHead = (st.ringHead % slots) + 1
    local oldestIdx = (st.ringCount < slots) and 1 or ((st.ringHead % slots) + 1)
    st.ringH[st.ringHead] = st.earnedTotal
    st.ringT[st.ringHead] = now
    if st.ringCount < slots then st.ringCount = st.ringCount + 1 end
    if st.ringCount >= 2 then
        local dt = now - st.ringT[oldestIdx]
        local dh = st.earnedTotal - st.ringH[oldestIdx]
        if dt >= 25 then
            BUS.honeyPerHr = (dh > 0) and math.floor((dh / dt) * 3600) or 0
        end
    end
    M.TELEM.trend(now,oldestIdx)
    if BUS.atlasReady and st.ringCount >= 2 then
        if BUS.honeyPerHr < M.CFG.STALL_RATE_MIN then
            st.stallAt = st.stallAt or now
            st.stallSec = now - st.stallAt
            if st.stallSec >= M.CFG.STALL_REJOIN_SEC and M.GUARD.emptyForRecovery() then
                pcall(M.U.sendWebhook,"Stall Rejoin (30m)", "Low rate for "..math.floor(st.stallSec).."s | "..tostring(BUS.progSummary),
                    {urgent=true,bypassCooldown=true})
                if M.GUARD.emptyForRecovery() then M.RECON.trigger("Zero Honey 30m","normal") end
                return
            end
            if st.stallSec >= M.CFG.STALL_RED_SEC and not st.stallAlerted then
                st.stallAlerted = true
                M.U.sendWebhook("Red Stall (20m)", "Low Honey/hr for 20m | "..tostring(BUS.progSummary))
            end
        else
            st.stallAt, st.stallSec = nil, 0
            st.stallAlerted = false
        end
    end
end

function M.TELEM.resolvePineBounds()
    if M.ST.ptBounds then return M.ST.ptBounds end
    local fz = workspace:FindFirstChild("FlowerZones")
    local pt = fz and fz:FindFirstChild("Pine Tree Forest")
    if pt and pt:IsA("BasePart") then
        local p, s = pt.Position, pt.Size
        local pad = 12
        M.ST.ptBounds = {
            minX = p.X - (s.X * 0.5) - pad,
            maxX = p.X + (s.X * 0.5) + pad,
            minZ = p.Z - (s.Z * 0.5) - pad,
            maxZ = p.Z + (s.Z * 0.5) + pad,
        }
        return M.ST.ptBounds
    end
    return {
        minX = M.CFG.PT_MIN_X, maxX = M.CFG.PT_MAX_X,
        minZ = M.CFG.PT_MIN_Z, maxZ = M.CFG.PT_MAX_Z,
    }
end

function M.TELEM.countPineTreeCrowd()
    local b = M.TELEM.resolvePineBounds()
    local count = 0
    for _, plr in ipairs(M.S.Players:GetPlayers()) do
        if plr ~= LP then
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local p = hrp.Position
                if p.X >= b.minX and p.X <= b.maxX
                    and p.Z >= b.minZ and p.Z <= b.maxZ
                    and p.Y > 0 and p.Y < 200 then
                    count = count + 1
                end
            end
        end
    end
    M.ST.pineCrowd = count
end

-- Fixed scalar samples. Never hold a per-object memory report.
function M.TELEM.sampleMemory(now)
    local st,stats=M.ST,M.S.Stats
    -- Sample the two light counters on the same tick as total RAM.
    st.vmMb,st.objCount=nil,nil
    if type(gcinfo)=="function" then
        local ok,kb=pcall(gcinfo)
        if ok and type(kb)=="number" and kb>=0 then st.vmMb=math.floor(kb/1024+0.5) end
    end
    local ok,n=pcall(function() return stats.InstanceCount end)
    if ok and type(n)=="number" and n>=0 then st.objCount=math.floor(n) end
    if now<(st.nextMemSample or 0) and now>=(st.memAt or 0) then return end
    st.memAt=now
    st.nextMemSample=now+60
    st.textureMb,st.luaMb,st.objectMb,st.fxMb=nil,nil,nil,nil
    st.soundMb=nil
    if not stats or not stats.MemoryTrackingEnabled then return end
    local function read(tag)
        local ok,n=pcall(function() return stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag[tag]) end)
        if ok and type(n)=="number" and n>=0 and n<math.huge then return math.floor(n+0.5) end
    end
    st.textureMb=read("GraphicsTexture")
    st.luaMb=read("LuaHeap")
    st.objectMb=read("Instances")
    st.fxMb=read("GraphicsParticles")
    pcall(function() if Enum.DeveloperMemoryTag.Sounds then st.soundMb=read("Sounds") end end)
end

-- Five pressure tiers. Shorten stale reference checks first, not scan budgets.
M.TELEM.tiers={{4.5,240,180},{3,180,135},{2,150,120},{1.5,120,90},{1,105,80}}
function M.TELEM.pressure(st,mb,now)
    local tier=mb<800 and 1 or mb<1000 and 2 or mb<1200 and 3 or mb<1400 and 4 or 5
    local t=M.TELEM.tiers[tier]
    local busy=now<(st.lightUntil or 0) or now<(st.delayUntil or 0)
    st.ramTier=tier
    st.auditInterval,st.cosInterval,st.facesInterval=t[1],t[2],t[3]
    if busy then
        st.cosInterval,st.facesInterval=240,180
    end
    -- Avoid repeated optional scans under pressure. Retain ownership checks.
    if busy or mb>=1050 or (st.ramDelta and st.ramDelta>=32) then
        st.auditInterval=math.max(st.auditInterval,3)
        st.cosInterval=math.max(st.cosInterval,mb>=1200 and 300 or 210)
        st.facesInterval=math.max(st.facesInterval,mb>=1200 and 240 or 150)
    end
end
-- Reduce optional work early. No new timers, no extra reconnect conditions.
function M.TELEM.fastPressure(st,mb,now)
    local elapsed=now-(st.quickAt or now)
    local rise=mb and st.quickMb and elapsed>=15 and elapsed<=61 and mb-st.quickMb>=96
    st.quickAt,st.quickMb=now,mb
    if not mb then st.quickUntil=nil return end
    if mb>=M.CFG.RAM_SOFT_2D_MB or (mb>=1200 and (rise or (st.ramDelta or 0)>=192)) then
        st.quickUntil=now+90
    elseif mb<M.CFG.RAM_CLEAR_2D_MB and not rise and (st.ramDelta or 0)<=0 then
        st.quickUntil=nil
    end
    if now<(st.quickUntil or 0) then
        st.growthUntil=math.max(st.growthUntil or 0,st.quickUntil)
        st.cosPass,st.faceBatch,st.trimPass=nil,nil,nil
        st.nextTrim=math.max(st.nextTrim or 0,st.quickUntil+SLOT*3)
    end
end
function M.TELEM.checkRamAndFlush(now)
    if BUS.isReconnecting then return end
    local st = M.ST
    local mb = M.U.getRamMb()
    st.lastRamMb = mb or 0
    if not M.CFG.EARLY_PARTICLES and mb and mb<=M.CFG.RAM_TRIM_MB then st.trimPass=nil st.emptyPasses=0 end
    if mb and mb<M.CFG.RAM_OOM_MB then
        pcall(M.TELEM.sampleMemory,now)
    else
        st.vmMb,st.objCount,st.soundMb,st.nextMemSample=nil,nil,nil,nil
        st.textureMb,st.luaMb,st.objectMb,st.fxMb=nil,nil,nil,nil
    end
    if st.lastDeltaAt and (now<st.lastDeltaAt or now-st.lastDeltaAt>2*(M.CFG.SLOW_TICK or 30)+1) then
        st.ramSamples,st.ramIndex={},0
        st.growthAt,st.growthRuns,st.growthUntil=nil,0,nil
    end
    st.lastDeltaAt=now
    if mb then
        st.ramPeak=math.max(st.ramPeak,mb)
        st.ramDelta=nil
        st.vmDelta,st.objDelta=nil,nil
        local nearest=46
        for _,sample in pairs(st.ramSamples) do
            local distance=math.abs(now-sample.at-300)
            if distance<nearest then
                nearest=distance
                st.ramDelta=math.floor(mb-sample.mb+0.5)
                st.vmDelta=st.vmMb and sample.vm and st.vmMb-sample.vm or nil
                st.objDelta=st.objCount and sample.objects and st.objCount-sample.objects or nil
            end
        end
        st.ramIndex=st.ramIndex%12+1
        local slot=st.ramSamples[st.ramIndex] or {}
        M.TELEM.pressure(st,mb,now)
        slot.at,slot.mb,slot.vm,slot.objects=now,mb,st.vmMb,st.objCount
        st.ramSamples[st.ramIndex]=slot
        -- Two independent five-minute windows. A single loading spike is insufficient.
        if not st.growthAt or now<st.growthAt or now-st.growthAt>360 then
            st.growthAt,st.growthMb,st.growthRuns=now,mb,0
        elseif now-st.growthAt>=300 then
            st.growthRuns=mb-st.growthMb>=64 and math.min(2,st.growthRuns+1) or 0
            st.growthAt,st.growthMb=now,mb
        end
        if st.growthRuns>=2 then st.growthUntil=now+65 else st.growthUntil=nil end
    else
        st.ramDelta,st.vmDelta,st.objDelta,st.ramTier=nil,nil,nil,nil
        st.auditInterval,st.cosInterval,st.facesInterval=nil,nil,nil
        st.growthAt,st.growthRuns,st.growthUntil=nil,0,nil
    end
    M.TELEM.fastPressure(st,mb,now)
    pcall(M.HIST.sample,mb)
    if BUS.isReconnecting then return end
    if mb and mb >= M.CFG.RAM_CRITICAL_MB then
        pcall(M.U.sendWebhook,"Critical OOM", "RAM "..M.U.fmtRam(mb).." | "..tostring(BUS.progSummary),
            {urgent=true,bypassCooldown=true})
        M.RECON.trigger("Critical OOM "..M.U.fmtRam(mb),"normal")
        return
    end
    M.U.syncCap(true)
    if mb and mb < M.CFG.RAM_SOFT_2D_MB and not st.previewAt then st.manual3DOverride=false end
    if st.previewAt and now-st.previewAt>=60 then st.manual3DOverride=false end
    -- Hard OOM Guard (2350MB x 3 strikes)
    if st.lastRamAt and now - st.lastRamAt > 2 * M.CFG.SLOW_TICK then
        st.oomStrikes = 0
    end
    st.lastRamAt = now
    if mb and mb >= M.CFG.RAM_OOM_MB then
        st.oomStrikes = st.oomStrikes + 1
        if st.oomStrikes >= M.CFG.RAM_OOM_STRIKES then
            pcall(M.U.sendWebhook,"OOM Rejoin", "RAM hit " .. M.U.fmtRam(mb) .. " | " .. tostring(BUS.progSummary), { urgent = true })
            M.RECON.trigger("OOM " .. M.U.fmtRam(mb), "normal")
            return
        end
    else
        st.oomStrikes = 0
    end
    -- Soft RAM Auto-2D Hysteresis (1950MB on / <1700MB clear)
    if mb and mb >= M.CFG.RAM_SOFT_2D_MB then
        if st.render3D and not st.manual3DOverride and M.U.set3D(false) then
            st.auto2DActive = true
        end
    elseif mb and mb < M.CFG.RAM_CLEAR_2D_MB and st.auto2DActive then
        if M.CFG.DISABLE_3D_ON_SETTLE or st.manual2DLocked or M.U.set3D(true) then
            st.auto2DActive = false
        end
    end
    -- Clear session-lock escalation file after 20 min of clean uptime
    if not st.healthyCleared and st.readyAt and (now - st.readyAt) >= 1200 then
        st.healthyCleared = true
        M.U.delFile(st.lockFile)
    end
    -- Forward milestone alerts from CUSTOM_PROG (keeps CUSTOM_PROG 100% zero-HTTP!)
    if type(BUS.milestoneMsg) == "string" and #BUS.milestoneMsg > 0 then
        local msg = BUS.milestoneMsg
        BUS.milestoneMsg = nil
        pcall(M.DAILY.note,msg)
        M.U.sendWebhook("Milestone", msg .. " | " .. tostring(BUS.progSummary))
    end
    -- Silent-Atlas-Freeze Watchdog (catches silent Atlas crashes where Anti-AFK prevents Error 278!)
    if M.CFG.FREEZE_REJOIN_SEC > 0 and BUS.atlasReady and not BUS.isReconnecting then
        if st.watchAt and now - st.watchAt > 2 * M.CFG.SLOW_TICK then
            st.lastActClock = now
        end
        st.watchAt = now
        if (BUS.isConverting or BUS.hiveBurstActive) and not st.busHoldAt then st.busHoldAt = now end
        if not BUS.isConverting and not BUS.hiveBurstActive then st.busHoldAt = nil end
        if st.busHoldAt and now - st.busHoldAt <= 60 then
            st.lastActClock = now
        else
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local pos = hrp and hrp.Position or nil
            local curH = M.U.getCoreStat("Honey")
            local curP = M.U.getCoreStat("Pollen")
            local moved = false
            if pos and st.lastActPos then
                local dx, dz = pos.X - st.lastActPos.X, pos.Z - st.lastActPos.Z
                if (dx * dx + dz * dz) >= 9 then moved = true end
            elseif pos then
                moved = true
            end
            if moved or (curH and curH ~= st.lastActHoney) or (curP and curP ~= st.lastActPollen) then
                st.lastActClock = now
                st.lastActPos = pos
                st.lastActHoney = curH or st.lastActHoney
                st.lastActPollen = curP or st.lastActPollen
            elseif (now - st.lastActClock) >= M.CFG.FREEZE_REJOIN_SEC and M.GUARD.emptyForRecovery() then
                M.U.sendWebhook("Silent Freeze (18m)", "Zero activity for 18m | " .. tostring(BUS.progSummary), { urgent = true })
                if M.GUARD.emptyForRecovery() then M.RECON.trigger("Atlas Freeze 18m", "normal") end
                return
            end
        end
    end
    -- Prune expired webhook cooldown timestamps for 21-day hygiene
    for ak, at in pairs(st.alertCooldowns) do
        if (now - at) > (M.CFG.WEBHOOK_COOLDOWN_SEC * 2) then st.alertCooldowns[ak] = nil end
    end
end

function M.TELEM.maintenance(now)
    if BUS.isReconnecting or not BUS.atlasReady then return end
    local st=M.ST
    -- Per-session benchmark log (initial baseline row + every 6h, per-UID CSV + staggered Discord digest)
    if M.CFG.BENCH_LOG_SEC > 0 and BUS.atlasReady then
        local wasInit = st.benchInitDone
        if (not wasInit or (now - st.lastBenchClock) >= M.CFG.BENCH_LOG_SEC)
            and M.U.appendBenchLog(now) then
            st.benchInitDone, st.lastBenchClock = true, now
            if wasInit and M.CFG.DISCORD_DIGEST_ENABLED then
                local upHrs = (now - st.bootClock) / 3600
                local curHoney = M.U.getCoreStat("Honey") or 0
                M.U.sendWebhook(
                    "6h Fleet Digest",
                    string.format("Uptime: %.1fh | Honey: %s | %s", upHrs, M.U.fmtNum(curHoney), tostring(BUS.progSummary)),
                    { bypassCooldown = true, extraDelay = SLOT * 10 }
                )
            end
        end
    end
    -- Best-effort render cycle. Texture eviction is engine-controlled.
    if not BUS.isReconnecting and (now - st.lastFlushClock) >= st.flushInterval then
        st.lastFlushClock = now
        if st.previewAt or st.renderPaused or st.renderRetryAt or now<(st.delayUntil or 0) then return end
        local pf = st.render3D and workspace:FindFirstChild("Particles")
        if pf then
            -- Like initial discovery, maintenance must not flood the live FIFO.
            M.VFX.walk(pf,function(obj)
                if not M.ST.queued[obj] then M.VFX.stripObject(obj,true) end
            end)
        end
        if st.render3D and not BUS.isReconnecting and M.U.set3D(false) then
            task.wait(1.2)
            if not BUS.isReconnecting and not st.auto2DActive and not st.manual2DLocked then
                M.U.set3D(true)
            end
        end
    end
end

--====================================================================
-- 8. BOOT ORCHESTRATOR (Hardened Loader + Home-Only Guard; Exits After Settle)

--====================================================================
M.BOOT = {}
local SIDEBAR_KW = {
    farming="farm", autofarm="farm", autofarming="farm", farm="farm",
    combat="combat", quests="quests", planters="planters", toys="toys", rbc="rbc"
}

function M.BOOT.guiContainers()
    local list = {}
    local root = M.U.guiRoot()
    if root then list[#list + 1] = root end
    if M.S.CoreGui and M.S.CoreGui ~= root then list[#list + 1] = M.S.CoreGui end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then list[#list + 1] = pg end
    return list
end

-- When the last validated script is byte-identical, do not carry its
-- downloaded source across the UI wait. Never stage an unvalidated update.
function M.BOOT.keepCandidate(src)
    if src and src~=M.U.readStr(M.CFG.CACHE_FILE) then return src end
    return nil
end

function M.BOOT.snapshotGuis()
    local snap = {}
    for _, parent in ipairs(M.BOOT.guiContainers()) do
        pcall(function()
            for _, g in ipairs(parent:GetChildren()) do
                if g:IsA("ScreenGui") then snap[g] = true end
            end
        end)
    end
    return snap
end

-- Close only the automatic boot preview, never a requested manual preview.
function M.BOOT.resume2D()
    local st=M.ST
    if st.render3D and M.CFG.EARLY_2D and st.waitForVisuals and not st.manual3DOverride
        and not BUS.isReconnecting and game.PlaceId==M.CFG.PLACE_ID then
        M.U.set3D(false)
    end
end

function M.BOOT.checkAtlasState(beforeSnap)
    local foundShell = false
    local visited={}
    for _, parent in ipairs(M.BOOT.guiContainers()) do
        local okC, children = pcall(function() return parent:GetChildren() end)
        if okC and type(children) == "table" then
            for _, g in ipairs(children) do
                if g:IsA("ScreenGui") and not beforeSnap[g] and not visited[g] then
                    visited[g]=true
                    local n = g.Name:lower()
                    if g.Name ~= "AtlasV6Status" and g.Name ~= "AtlasReconnectOverlay"
                        and not n:find("prog", 1, true)
                        and not n:find("roblox", 1, true)
                        and not n:find("topbar", 1, true)
                        and not n:find("freecam", 1, true)
                        and not n:find("delta", 1, true) then
                        local okD, desc = pcall(function() return g:GetDescendants() end)
                        if okD and type(desc) == "table" then
                            local hasBrand = n:match("^atlas") ~= nil or n:match("%f[%a]atlas%f[%A]") ~= nil
                            local matched, hits = {}, 0
                            for _, obj in ipairs(desc) do
                                if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                                    local txt = obj.Text
                                    if type(txt) == "string" and #txt <= 72 then
                                        local lt = txt:lower():gsub("<.->","")
                                        if lt:find("%f[%a]atlas%f[%A]") then hasBrand = true end
                                        local key = SIDEBAR_KW[lt:gsub("[^%a]","")]
                                        if key and not matched[key] then
                                            matched[key], hits = true, hits + 1
                                            if hasBrand and hits>=2 then return "full" end
                                        end
                                    end
                                end
                            end
                            if hasBrand and hits >= 2 then return "full" end
                            if hasBrand then foundShell = true end
                        end
                    end
                end
            end
        end
    end
    return foundShell and "home_only" or "none"
end

-- Both existing workers park during voluntary recovery. No replacement tasks.
function M.BOOT.workerReady()
    while BUS.isReconnecting and M.RECON.cancellable do task.wait(0.5) end
    return not BUS.isReconnecting and BUS.atlasReady
end

-- Five-minute elapsed-time peaks, bounded by the fixed call-site labels below.
-- Includes yields and suspension. This is not a CPU utilization measurement.
function M.BOOT.measure(label,fn,...)
    local t=os.clock()
    local ok=pcall(fn,...)
    local now=os.clock()
    local st=M.ST
    if not st.windowAt or now<st.windowAt or now-st.windowAt>=300 then
        st.windowAt,st.peakCost,st.peakLabel,st.costs=now,0,nil,{}
    end
    local cost=math.max(0,now-t)
    if cost>(st.costs[label] or 0) then st.costs[label]=cost end
    if cost>st.peakCost then st.peakLabel,st.peakCost=label,cost end
    return ok
end

-- Reconcile a failed 2D request without waiting for RAM pressure.
-- Manual 3D preview expires after 60 seconds, or after 30 seconds with repeated stalls.
function M.BOOT.renderPolicy(now)
    local st=M.ST
    if not BUS.atlasReady or BUS.isReconnecting or not st.render3D then return end
    if not (M.CFG.DISABLE_3D_ON_SETTLE or st.manual2DLocked) then return end
    if st.previewAt and not st.renderRetryAt then
        if now-st.previewAt<30 then return end
        if now-st.previewAt<60 and (now>=(st.delayUntil or 0)
            or (st.longGaps or 0)-(st.previewGaps or 0)<2) then return end
    elseif st.manual3DOverride and not (st.previewAt and st.renderRetryAt) then return end
    if now<(st.renderRetryAt or 0) then return end
    st.renderRetryAt=now+60
    if M.U.set3D(false) then
        st.manual3DOverride,st.previewAt,st.renderRetryAt=false,nil,nil
        st.renderFails,st.renderPaused=0,false
        st.auto2DActive=false
        if M.UI then pcall(M.UI.update3DBtn) end
    else
        st.renderFails=math.min(4,(st.renderFails or 0)+1)
        st.renderRetryAt=now+({5,15,60,300})[st.renderFails]
        if st.renderFails>=2 and not st.renderPaused then
            st.renderPaused=true
            pcall(M.VFX.sleep)
        end
    end
end

-- Prune detached bee decals even when recurring face scans are suspended.
-- Never restore a texture to an instance whose texture has since changed.
function M.VFX.pruneFaces(st,root)
    local count=0
    for d,id in pairs(st.faceIds) do
        if d.Parent and root and d:IsDescendantOf(root) and d.Texture=="" then
            count=count+1
        else
            st.faceIds[d]=nil
            if d.Texture=="" then pcall(function() d.Texture=id end) end
        end
    end
    st.faceCount=count
    if count==0 then st.faceIds=nil end
end
function M.BOOT.visualTick(now)
    local st=M.ST
    local light=now<math.max(st.lightUntil or 0,st.growthUntil or 0)
    if st.faceIds and now>=(st.facePruneAt or 0) then
        st.facePruneAt=now+60+SLOT
        pcall(M.VFX.pruneFaces,st,workspace:FindFirstChild("Bees"))
    end
    if st.faceBatch and now>=st.faceBatch.deadline then st.faceBatch=nil st.nextFaces=now+30+SLOT end
    if M.COS then pcall(M.COS.tick,now) end
    local trimDue=M.CFG.EARLY_PARTICLES and st.nextTrim and now>=st.nextTrim
    if M.CFG.TRIM_BEE_FACES and not st.trimPass and not st.cosPass and not light
        and (not trimDue or st.faceBatch) then
        pcall(M.VFX.faceTick,now)
    end
    if st.render3D and M.BOOT.renderPolicy then M.BOOT.renderPolicy(now) end
    if st.render3D==false and (st.trimPass or (not st.cosPass and not st.faceBatch and now>=(st.nextTrim or 0)
        and (M.CFG.EARLY_PARTICLES or (st.lastRamMb or 0)>M.CFG.RAM_TRIM_MB))) then
        if not M.BOOT.measure("TRIM",M.VFX.trimTick,now) then st.trimPass=nil st.nextTrim=now+300 end
    end
    local n=st.vfxSize or 0
    if n>0 and st.render3D~=false and not st.renderPaused and now>=(st.delayUntil or 0) then
        local budget=40
        if light and n<200 then budget=n<80 and 12 or 24
        elseif (st.lastDrain or 0)>0.003 and n<80 then budget=20 end
        local t=os.clock()
        M.BOOT.measure("VFX",M.VFX.drainQueue,budget)
        st.lastDrain=os.clock()-t
    end
    local page=st.reportPage or 0
    if page~=st.fastPage then st.fastPage,st.nextHud,st.lastQueue=page,0,nil end
    if now<(st.nextHud or 0) then return end
    if page==6 and n==st.lastQueue and st.lastDrops==st.vfxDropped and now<(st.expireHud or 0) then return end
    if page==6 or (page==4 and st.render3D) or page==7 or page==8 then
        st.nextHud=now+((light or BUS.isConverting or (st.ramTier or 0)>=4) and 9 or (page>=7 and 6 or M.CFG.FAST_TICK))
        st.lastQueue,st.lastDrops,st.expireHud=n,st.vfxDropped,now+6
        M.BOOT.measure("HUD",M.UI.refreshPill)
    end
end

function M.BOOT.cancelTimer()
    local pending = M.ST.bootTimer
    M.ST.bootTimer = nil
    if pending and type(task.cancel) == "function" then pcall(task.cancel,pending) end
end

function M.BOOT.run()
    local bootStart = os.clock()
    local limit = M.CFG.BOOT_HARD_CAP_SEC
    local function abortBoot()
        if BUS.isReconnecting or M.ST.bootExpired then return true end
        if not BUS.atlasReady and os.clock() - bootStart >= limit then
            M.ST.bootExpired = true
            M.RECON.trigger("Boot Hard Cap", "normal")
            return true
        end
        return false
    end
    -- One boot-only timer covers yields inside HTTP, initialization and settle.
    M.ST.bootTimer = task.delay(limit,function()
        if not M.ST.bootTimer then return end
        M.ST.bootTimer = nil
        if env.__ATLAS_MASTER_ACTIVE and not BUS.atlasReady and not BUS.isReconnecting then
            M.ST.bootExpired = true
            M.RECON.trigger("Boot Hard Cap","normal")
        end
    end)
    -- 1. Immediate safety net (boot cap + UI + Reconnect/Anti-AFK + VFX cull)
    M.U.syncCap(true)
    M.UI.build()
    M.ST.bootStart=bootStart
    pcall(M.RECON.hook)
    pcall(M.RECON.checkVisible279)
    M.UI.setStatusText("PREP VFX")
    M.ST.waitForVisuals=M.CFG.DISABLE_3D_ON_SETTLE
    if game.PlaceId==M.CFG.PLACE_ID and M.CFG.EARLY_2D and M.ST.waitForVisuals then
        M.U.set3D(false)
    end
    pcall(M.VFX.initOnce)
    if abortBoot() then return end
    M.U.connect(LP.CharacterRemoving, function(char)
        if BUS.atlasReady and (not LP.Character or LP.Character == char) then
            M.ST.deadAt = M.ST.deadAt or os.clock()
            M.U.syncCap()
        end
    end)
    M.U.connect(LP.CharacterAdded, function()
        if BUS.atlasReady then
            M.ST.resetAt = os.clock()
            M.U.syncCap()
        end
    end)
    -- 2. Wait for client readiness (CoreStats + Character RootPart)
    M.UI.setStatusText("SYNC CLIENT...")
    local visualGate=os.clock()+8
    local syncPreviewEnd
    local gateEnd = os.clock() + M.CFG.BOOT_TIMEOUT
    while os.clock() < gateEnd do
        if abortBoot() then return end
        if syncPreviewEnd and os.clock()>=syncPreviewEnd then
            M.BOOT.resume2D()
            syncPreviewEnd=nil
        end
        if M.ST.render3D==false and not M.ST.manual2DLocked and os.clock()>=visualGate then
            visualGate=math.huge
            if M.U.set3D(true) then syncPreviewEnd=os.clock()+5 end
        end
        if game.PlaceId ~= 0 and game.PlaceId ~= M.CFG.PLACE_ID then
            if M.ST.render3D==false then M.U.set3D(true) end
            env.__ATLAS_MASTER_ACTIVE = nil
            return
        end
        local char = LP.Character
        if game.PlaceId == M.CFG.PLACE_ID and LP:FindFirstChild("CoreStats") and char and char:FindFirstChild("HumanoidRootPart") then
            break
        end
        task.wait(0.5)
    end
    if abortBoot() then return end
    if game.PlaceId ~= M.CFG.PLACE_ID then
        env.__ATLAS_MASTER_ACTIVE = nil
        if M.ST.render3D==false then M.U.set3D(true) end
        warn("Atlas stopped because the place could not be verified")
        return
    end
    if not (LP:FindFirstChild("CoreStats") and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")) then
        M.RECON.trigger("Boot Timeout", "normal")
        return
    end
    M.BOOT.resume2D()
    pcall(M.VFX.faceTick,os.clock())
    pcall(M.COS.tick,os.clock())
    M.U.hideCoreGui()
    M.UI.setStatusText("BEE VFX")
    -- Skip roster / particle traversal when the session is headed straight to 2D.
    if not M.ST.waitForVisuals then
        task.defer(function()
            if not BUS.isReconnecting then pcall(M.VFX.ensureFolderHooks) end
        end)
    end
    if abortBoot() then return end
    -- 3. Deterministic per-UserId launch stagger (0s..30.7s before loading Atlas)
    local bootDelay = SLOT * 4 + (math.floor(UID / 8) % 10) * 0.3
    if bootDelay > 0 then
        M.UI.setStatusText(string.format("STAGGER %ds...", math.ceil(bootDelay)))
        -- Finish the face batch during the existing stagger, without a new worker.
        local stopAt=os.clock()+bootDelay
        while M.ST.faceBatch and os.clock()<stopAt and not BUS.isReconnecting do
            task.wait(math.min(0.25,math.max(0,stopAt-os.clock())))
            if abortBoot() then return end
            pcall(M.VFX.faceTick,os.clock())
        end
        if os.clock()<stopAt then task.wait(stopAt-os.clock()) end
    end
    if abortBoot() then return end
    -- 4. Pre-boot one-shot Atlas JSON patch (Red Cannon ON; prog/progblender/rejoin OFF)
    pcall(M.RC.patchJsonPreBoot)
    if abortBoot() then return end
    -- 5. Hardened Atlas loader (timeout + cache fallback + Home-Only guard)
    local beforeSnap
    local chunk, candidate, cached, usingCache
    local retryGaps = {3, 5, 8, 10}
    local function fetchBudget()
        return limit-(os.clock()-bootStart)-M.CFG.SETTLE_AFTER_LOAD-45
    end
    local fallbackFlag = "atlas_fallback_"..tostring(UID)..".txt"
    local lastFailure = tonumber(M.U.readStr(fallbackFlag) or "0") or 0
    if lastFailure > 0 and os.time() - lastFailure >= 0 and os.time() - lastFailure < 600 then
        cached = M.U.readStr(M.CFG.CACHE_FILE)
        chunk = M.U.compileLua(cached)
        usingCache = chunk ~= nil
        M.U.delFile(fallbackFlag)
    end
    for attempt = 1, M.CFG.MAX_LOAD_ATTEMPTS do
        if abortBoot() then return end
        if chunk then break end
        M.UI.setStatusText(string.format("LOAD ATLAS %d/%d",attempt,M.CFG.MAX_LOAD_ATTEMPTS))
        local budget=fetchBudget()
        if attempt>1 and budget<2 then break end
        local ok, src = M.U.httpGetTimeout(M.CFG.ATLAS_URL,math.min(15,math.max(2,budget)))
        if abortBoot() then return end
        if ok then
            chunk = M.U.compileLua(src)
            if chunk then candidate = src end
        end
        if not chunk and cached==nil then
            cached = M.U.readStr(M.CFG.CACHE_FILE) or false
            chunk = M.U.compileLua(cached)
            usingCache = chunk ~= nil
        end
        if chunk then break end
        if attempt < M.CFG.MAX_LOAD_ATTEMPTS then
            local delay=math.min(retryGaps[attempt] or 10,fetchBudget()-2)
            if delay<=0 then break end
            task.wait(delay)
        end
    end
    if abortBoot() then return end
    if not chunk then M.RECON.trigger("Atlas Load Failed","normal") return end
    cached=nil
    candidate=M.BOOT.keepCandidate(candidate)
    if abortBoot() then return end
    beforeSnap=M.BOOT.snapshotGuis()
    M.UI.setStatusText(usingCache and "CACHE ATLAS" or "EXEC ATLAS")
    -- Never execute a second chunk in a partially initialized client.
    if abortBoot() then return end
    if os.clock()+M.CFG.SETTLE_AFTER_LOAD+1>=bootStart+limit then
        M.RECON.trigger("Boot budget exhausted","normal")
        return
    end
    local failed, opened, sawShell = false, false, false
    task.spawn(function()
        if abortBoot() then return end
        local run=chunk
        chunk=nil
        local ok = pcall(run)
        if not ok then
            failed = true
            warn("Atlas chunk raised a runtime error")
            if BUS.atlasReady and not BUS.isReconnecting then M.RECON.trigger("Atlas runtime","normal") end
        end
    end)
    -- Permit a single short render window for a stalled UI.
    local uiPreviewEnd
    local retryVisualAt=os.clock()+12
    local uiLimit=bootStart+limit-M.CFG.SETTLE_AFTER_LOAD-1
    local deadline=math.min(uiLimit,os.clock()+60)
    while not failed and not BUS.isReconnecting and os.clock() < deadline do
        pcall(M.VFX.faceTick,os.clock())
        pcall(M.VFX.drainQueue,40)
        local ok, state = pcall(M.BOOT.checkAtlasState, beforeSnap)
        if ok and state == "full" then opened = true break end
        if uiPreviewEnd and os.clock()>=uiPreviewEnd then
            M.BOOT.resume2D()
            uiPreviewEnd=nil
        end
        if M.ST.render3D==false and not M.ST.manual2DLocked and os.clock()>=retryVisualAt then
            retryVisualAt=math.huge
            if M.U.set3D(true) then uiPreviewEnd=os.clock()+5 end
        end
        if ok and state == "home_only" and not sawShell then
            sawShell, deadline = true, math.min(uiLimit,math.max(deadline,os.clock() + M.CFG.SIDEBAR_WAIT_SEC))
            M.UI.setStatusText("ATLAS TABS WAIT")
        end
        task.wait(1.5)
    end
    if abortBoot() then return end
    if opened then
        M.BOOT.resume2D()
        M.UI.setStatusText("SETTLING...")
        task.wait(M.CFG.SETTLE_AFTER_LOAD)
        if abortBoot() then return end
        local ok, state = pcall(M.BOOT.checkAtlasState, beforeSnap)
        opened = ok and state == "full"
    end
    if abortBoot() then return end
    beforeSnap=nil
    if failed or not opened then
        if candidate and candidate ~= M.U.readStr(M.CFG.CACHE_FILE) then
            M.U.writeStr(fallbackFlag, os.time())
        elseif usingCache and failed then
            M.U.delFile(M.CFG.CACHE_FILE)
        end
        M.RECON.trigger(failed and "Atlas runtime" or (sawShell and "Atlas Home-Only" or "Atlas not ready"),"normal")
        return
    end
    if candidate and candidate ~= M.U.readStr(M.CFG.CACHE_FILE) then
        M.U.writeStr(M.CFG.CACHE_FILE, candidate)
    end
    beforeSnap,candidate=nil,nil
    pcall(M.RC.postBootOneShot)
    pcall(M.TELEM.observeHoney)
    if abortBoot() then return end
    if failed then M.RECON.trigger("Atlas runtime","normal") return end
    M.ST.lastActClock = os.clock()
    M.ST.readyAt = M.ST.lastActClock
    M.ST.progChecks,M.ST.progCheckAt=0,M.ST.readyAt+5
    M.ST.bootStart=nil
    if abortBoot() then return end
    M.BOOT.cancelTimer()
    BUS.atlasReady = true
    M.U.syncCap(true)
    if M.CFG.DISABLE_3D_ON_SETTLE and not M.ST.manual3DOverride then
        if not M.U.set3D(false) then M.ST.renderRetryAt=os.clock()+5 end
    end
    M.ST.nextTrim=os.clock()+(M.CFG.EARLY_PARTICLES and SLOT*0.25 or (5+SLOT*2))
    M.ST.waitForVisuals=nil
    -- Only these two periodic workers belong to master.
    task.spawn(function()
        while M.BOOT.workerReady() do
            local start = os.clock()
            local ok = M.BOOT.measure("GUARD",M.GUARD.step)
            if not ok then
                M.GUARD.clearMotion(M.ST)
                M.ST.isNudging = false
                M.U.syncCap()
            end
            local st=M.ST
            if not BUS.isReconnecting then pcall(M.BOOT.visualTick,os.clock()) end
            if st.progCheckAt then pcall(M.RC.recheck,os.clock()) end
            st.tickWork=math.max(0,os.clock()-start)
            st.tickWait=math.max(0.05,M.CFG.FAST_TICK-st.tickWork)
            task.wait(st.tickWait)
        end
    end)
    task.spawn(function()
        pcall(M.DAILY.start)
        while M.BOOT.workerReady() do
            local now = os.clock()
            local st,measure=M.ST,M.BOOT.measure
            pcall(M.RECON.checkVisible279)
            if not M.BOOT.workerReady() then return end
            measure("HONEY",M.TELEM.updateHoneyRing,now)
            if not M.BOOT.workerReady() then return end
            measure("RAM",M.TELEM.checkRamAndFlush,os.clock())
            if not M.BOOT.workerReady() then return end
            -- Split optional stages across wakes. Never replay missed cycles.
            task.wait(0.15+0.18*SLOT)
            if not M.BOOT.workerReady() then return end
            local t=os.clock()
            local light=t<math.max(st.lightUntil or 0,st.growthUntil or 0) or t-now>3
                or (st.render3D==false and (st.lastRamMb or 0)>M.CFG.RAM_TRIM_MB)
            if not light or t>=(st.crowdDue or 0) then
                measure("PINE",M.TELEM.countPineTreeCrowd)
                st.crowdDue=t+60
            end
            if not st.render3D and (M.CFG.EARLY_TEXTURES or st.accessoryIds or (st.lastRamMb or 0)>M.CFG.RAM_TRIM_MB) then
                measure("TEX",M.VFX.trimAccessories,t)
            end
            measure("HUD",M.UI.refreshPill)
            if not M.BOOT.workerReady() then return end
            task.wait(0.12+0.08*(7-SLOT))
            if not M.BOOT.workerReady() then return end
            measure("SAVE",M.DAILY.save,os.clock(),false)
            if not M.BOOT.workerReady() then return end
            if not light or os.clock()>=(st.maintDue or 0) then
                measure("MAINT",M.TELEM.maintenance,os.clock())
                st.maintDue=os.clock()+60
            end
            if not M.BOOT.workerReady() then return end
            if st.render3D and not st.renderPaused and not st.renderRetryAt and os.clock()>=(st.delayUntil or 0) then
                measure("HOOK",M.VFX.ensureFolderHooks)
                pcall(M.DAILY.syncFrames)
            end
            local remaining=M.CFG.SLOW_TICK-(os.clock()-now)
            -- If an entire period elapsed, sample once after a short slot offset.
            -- No replay of missed work and no burst of back-to-back RAM strikes.
            task.wait(remaining>=1 and remaining or math.min(M.CFG.SLOW_TICK,5+0.25*SLOT))
        end
    end)
    if M.ST.render3D and M.CFG.DISABLE_3D_ON_SETTLE and not M.ST.renderRetryAt and not BUS.isReconnecting then
        pcall(M.VFX.ensureFolderHooks)
    end
end

local okBoot = pcall(M.BOOT.run)
M.BOOT.cancelTimer()
if not okBoot and not BUS.isReconnecting then
    warn("Atlas boot failed")
    M.RECON.trigger("Boot error","normal")
end
