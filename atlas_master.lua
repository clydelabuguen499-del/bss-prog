-- ==========================================
-- ATLAS MAX-STABILITY v5.10 (BEESMAS SESSION-LOCK IMMUNITY EDITION)
-- FIXES IN v5.10 ("This file is still saving on the previous server" LOOP FIX):
--   + AUTO_SMALL_SERVER = false by default (stops voluntary 10-30s boot hops that trigger Beesmas save-file locks!)
--   + Full Session-Lock detection ("still saving", "previous server", "this file", "few minutes", "session lock")
--   + Anti-race check inside triggerReconnect: inspects live ErrorPrompt + GuiService text before picking delay (never rejoins in 12s!)
--   + Escalating per-account Session-Lock backoff (120s -> 180s -> 240s, persisted & auto-cleared once farming)
--   + Live 1s countdown on Status Pill rendered via gethui()/CoreGui (DisplayOrder 999999) so LOCK timer shows ON TOP of Disconnected screen!
--   + Raised Teleport in-flight wait (15s -> 35s) to prevent overlapping double-teleport Session Locks on slow Android/Redfinger loads
--   + Per-UserId state files (LAST_REJOIN, HOP_TS, LOCK_STREAK) + keeps ALL v5.9 Beesmas Anti-Lag, [3D]/[2D], RC+, & Anti-Stuck features
-- ==========================================
local CONFIG = {
    PLACE_ID            = 1537690962,
    AUTO_SMALL_SERVER   = false, -- OFF during Beesmas: stops boot hops that cause "still saving on previous server" kicks
    MAX_PLAYERS         = 3,     -- Stay if <= 3 players total (used only if AUTO_SMALL_SERVER = true)
    HOP_COOLDOWN_SEC    = 600,   -- Min seconds between server hops if enabled (10m prevents chain-hops & Session Locked)
    AUTO_RECONNECT      = true,  -- Auto-rejoin ONLY on true disconnect/kick or true Home-only fail
    RECONNECT_DELAY     = 18,    -- Base seconds before rejoin (+0-7s random)
    SESSION_LOCK_DELAY  = 120,   -- Strike 1 cooldown on BSS 'still saving' / 'Session locked' (escalates 120s -> 180s -> 240s)
    SESSION_LOCK_MAX    = 240,   -- Max escalating cooldown on repeated Beesmas save-file locks
    BOOT_FPS_CAP        = 60,    -- Full speed during Atlas 15s catalogue/config boot
    FPS_CAP             = 12,    -- Beesmas-tuned 12 FPS after Atlas settles (saves ~20% GPU/CPU per clone)
    SETTLE_BEFORE_15FPS = 12,    -- Seconds at 60 FPS after Atlas opens so config/hive claim finish
    HIDE_CHAT_GUI       = true,  -- Hides Chat/Emotes/PlayerList/Backpack (re-applied after CoreGui init)
    SHIFT_HONEY_BAR     = true,  -- Shifts Honey/Pollen bar right
    AUTO_RED_CANNON           = true,  -- Auto-enables 'Use Red Cannon' at boot & keeps it ON
    AUTO_DISABLE_JUMP_SHORTCUTS = false, -- OFF: keeps 'Use Jump Shortcuts' ON (Anti-Stuck Rescue handles snags)
    RED_CANNON_CHECK_SEC      = 20,    -- Re-verifies Use Red Cannon every 20s all session via zero-lag cache
    ANTI_STUCK_ENABLED        = true,  -- Safe physics nudge (45s) + Character Reset to hive (105s), zero tween/rejoin
    ANTI_STUCK_NUDGE_SEC      = 45,    -- Seconds wedged on ledge before 45fps jump/step nudge
    ANTI_STUCK_RESET_SEC      = 105,   -- Seconds wedged on ledge before clean respawn at hive (Humanoid.Health = 0)
    HONEY_OFFSET_X      = 75,

    -- Beesmas GPU & Memory Reducers
    BEESMAS_ANTI_LAG    = true,  -- Live Snowstorm/Weather/Light/Particle/Sound killer (safe for Collectibles)
    DISABLE_3D_ON_SETTLE = false,-- Set true to auto-turn 3D OFF after settle (or tap the [3D] button on screen anytime)
    SKY_CAMERA_CULL     = false, -- Keep false so map/bot stay visible
    CAMERA_FOV          = 5,     -- Used only if SKY_CAMERA_CULL = true
    HIDE_BEES           = true,  -- Hides bee meshes/wings via LocalTransparencyModifier
    MAX_RAM_MB          = 2350,  -- Clean rejoin after 3 strikes (90s) >= 2350MB BEFORE Android OOM (safe above Beesmas ~1850MB)
    MAX_SESSION_MINS    = 180,   -- Staggered 3h memory-flush rejoin for Beesmas RAM leaks (0 = off)

    -- Official Safe 1.0 Loader & Gentle Watchdogs (No False Rejoins)
    ATLAS_URL           = "https://github.com/chris12089/atlasbss/releases/latest/download/script.lua",
    CACHE_FILE          = "atlas_cache_v510.lua",
    CANNON_DEBUG_FILE   = "atlas_cannon_debug.txt",
    LAST_REJOIN_FILE    = "atlas_last_rejoin.txt",
    HOP_TS_FILE         = "atlas_last_hop_ts.txt",
    BOOT_TIMEOUT        = 75,    -- Rejoin if Character/CoreStats freezes at loading screen
    MAX_LOAD_ATTEMPTS   = 5,     -- Retries when Atlas fails to spawn at all
    SIDEBAR_WAIT_SEC    = 45,    -- Wait for Farming/Combat/Quests sidebar tabs (catches Home-only bug)
    MIN_ATLAS_GUI_DESC  = 15,    -- Minimum descendants to detect Atlas UI shell
    FIRST_FARM_TIMEOUT  = 0,     -- OFF (prevents false RJ:NOFARM when config isn't auto-loaded)
    STUCK_TIMEOUT       = 0,     -- OFF by default (set e.g. 600 for 10-min anti-freeze once stable)
}

local bootStart = os.clock()

local _earlyGui = game:GetService("GuiService")
local _loadDeadline = os.clock() + 20
while not game:IsLoaded() and os.clock() < _loadDeadline do
    local okErr, errMsg = pcall(function() return _earlyGui:GetErrorMessage() end)
    if okErr and type(errMsg) == "string" and errMsg ~= "" then break end
    local okCg, cg0 = pcall(function() return game:GetService("CoreGui") end)
    if okCg and cg0 then
        local pg0 = cg0:FindFirstChild("RobloxPromptGui")
        local ov0 = pg0 and pg0:FindFirstChild("promptOverlay")
        if ov0 and ov0:FindFirstChild("ErrorPrompt", true) then break end
    end
    task.wait(0.5)
end
-- Keep alive if PlaceId == 0 (kicked during blue loading screen) so Phase 0 auto-rejoins
if game.PlaceId ~= 0 and game.PlaceId ~= CONFIG.PLACE_ID then return end

local env = (getgenv and getgenv()) or _G
if env.ATLAS_MAX_V510 then return end
env.ATLAS_MAX_V510 = true
env.ATLAS_BOOT_READY = false

-- Wipe stale cache files from older versions
if delfile and isfile then
    for _, oldFile in ipairs({
        "atlas_cache_v4.lua", "atlas_cache_v4_ts.txt",
        "atlas_cache_v43.lua", "atlas_cache_v44.lua",
        "atlas_cache_v45.lua", "atlas_cache_v46.lua",
        "atlas_cache_v47.lua", "atlas_cache_v48.lua",
        "atlas_cache_v49.lua", "atlas_cache_v50.lua",
        "atlas_cache_v51.lua", "atlas_cache_v52.lua", "atlas_cache_v53.lua", "atlas_cache_v54.lua", "atlas_cache_v55.lua", "atlas_cache_v56.lua", "atlas_cache_v57.lua", "atlas_cache_v58.lua", "atlas_cache_v59.lua",
    }) do
        pcall(function()
            if isfile(oldFile) then delfile(oldFile) end
        end)
    end
end

-- Services
local Players         = game:GetService("Players")
local Lighting        = game:GetService("Lighting")
local StarterGui      = game:GetService("StarterGui")
local GuiService      = game:GetService("GuiService")
local HttpService     = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser     = game:GetService("VirtualUser")
local Stats           = game:GetService("Stats")
local RunService      = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait(0.2)
    LocalPlayer = Players.LocalPlayer
end

local UID_STR = tostring(tonumber(LocalPlayer.UserId) or 0)
local PER_UID_REJOIN_FILE = "atlas_last_rejoin_" .. UID_STR .. ".txt"
local PER_UID_HOP_FILE    = "atlas_last_hop_" .. UID_STR .. ".txt"
local PER_UID_LOCK_FILE   = "atlas_lock_streak_" .. UID_STR .. ".txt"

-- Read & clear previous rejoin reason (ignores stale logs older than 10 minutes)
local prevRejoinTag = "NONE"
if isfile and readfile then
    pcall(function()
        local fPath = isfile(PER_UID_REJOIN_FILE) and PER_UID_REJOIN_FILE or CONFIG.LAST_REJOIN_FILE
        if isfile(fPath) then
            local raw = readfile(fPath)
            if type(raw) == "string" and raw ~= "" then
                local tag = raw:match("^([^\n\r|]+)")
                local savedTs = tonumber(raw:match("|(%d+)%s*$")) or 0
                local isRecent = (savedTs == 0) or ((os.time() - savedTs) <= 600)
                if tag and tag ~= "" and isRecent then
                    prevRejoinTag = tag
                end
            end
            if delfile then
                pcall(delfile, fPath)
            end
        end
    end)
end

local function logRejoinReason(tag, reason)
    if not writefile then return end
    pcall(writefile, PER_UID_REJOIN_FILE, tostring(tag) .. "|" .. tostring(reason or "") .. "|" .. tostring(os.time()))
end

local function bumpSessionLockStreak()
    local streak = 1
    if isfile and readfile then
        pcall(function()
            if isfile(PER_UID_LOCK_FILE) then
                local raw = readfile(PER_UID_LOCK_FILE)
                local prevS = tonumber(tostring(raw):match("^(%d+)")) or 0
                local prevT = tonumber(tostring(raw):match("|(%d+)%s*$")) or 0
                if prevS > 0 and prevT > 0 and (os.time() - prevT) <= 900 then
                    streak = math.min(4, prevS + 1)
                end
            end
        end)
    end
    if writefile then
        pcall(writefile, PER_UID_LOCK_FILE, tostring(streak) .. "|" .. tostring(os.time()))
    end
    return streak
end

local function clearSessionLockStreak()
    if delfile and isfile then
        pcall(function()
            if isfile(PER_UID_LOCK_FILE) then delfile(PER_UID_LOCK_FILE) end
        end)
    end
end

-- Runtime State
local teleportMode       = nil -- "hop" | "reconnect" | nil
local lastAttemptedJobId = nil
local lastTeleportResult = nil
local hopFailed          = false
local isReconnecting     = false
local reconnectFailed    = false
local failedJobIds       = {}
local atlasLoaded        = false
local atlasGuiRef        = nil
local fpsLockedTo15      = false
local redCannonConfirmed = false
local redCannonShortCode = ""
local lastMemMb          = nil
local statusLabel        = nil
local toggle3DBtn        = nil
local is3DRenderEnabled  = true
local isNudging          = false
local lastStatusText     = (prevRejoinTag ~= "NONE") and ("A5.10: P=" .. prevRejoinTag) or "A5.10: BOOT"
local lastStatusColor    = (prevRejoinTag ~= "NONE") and Color3.fromRGB(115, 72, 24) or Color3.fromRGB(24, 28, 34)

-- Deterministic 49-bot stagger derived from UserId
local userSlot = (tonumber(LocalPlayer.UserId) or 1) % 49
local hopDelay = 10 + (userSlot % 10) * 2 + math.random(0, 2)
local netDelay = tonumber(env.ATLAS_START_DELAY) or (4 + (userSlot % 10) * 3 + math.random(0, 2))

-- ==========================================
-- HELPERS: STATUS PILL, FPS CAP, COREGUI HIDE, TIMEOUT HTTP, CACHE
-- ==========================================
local function setStatus(text, bgColor)
    lastStatusText = text
    if bgColor then lastStatusColor = bgColor end
    if statusLabel and statusLabel.Parent then
        pcall(function()
            statusLabel.Text = lastStatusText
            statusLabel.BackgroundColor3 = lastStatusColor
        end)
    end
end

local function set3DRendering(enabled)
    local target = (enabled == true)
    local ok = pcall(function()
        RunService:Set3dRenderingEnabled(target)
    end)
    if ok then
        is3DRenderEnabled = target
        if toggle3DBtn and toggle3DBtn.Parent then
            pcall(function()
                toggle3DBtn.Text = is3DRenderEnabled and "3D" or "2D"
                toggle3DBtn.BackgroundColor3 = is3DRenderEnabled and Color3.fromRGB(32, 62, 96) or Color3.fromRGB(130, 68, 22)
            end)
        end
    end
end

local function refreshSteadyPill()
    if isReconnecting or not fpsLockedTo15 then return end
    local rcTag = ""
    if CONFIG.AUTO_RED_CANNON then
        rcTag = redCannonConfirmed and " RC+" or (" RC?" .. tostring(redCannonShortCode or ""))
    end
    local fpsTag = tostring(CONFIG.FPS_CAP or 12) .. "f"
    if lastMemMb then
        setStatus("A5.10: " .. fpsTag .. " " .. tostring(lastMemMb) .. "M" .. rcTag, Color3.fromRGB(22, 92, 46))
    else
        setStatus("A5.10: OK " .. fpsTag .. rcTag, Color3.fromRGB(22, 92, 46))
    end
end

local function getTopOverlayParent(fallbackPGui)
    if gethui then
        local okH, hui = pcall(gethui)
        if okH and typeof(hui) == "Instance" then return hui end
    end
    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
    if okC and typeof(cg) == "Instance" then return cg end
    return fallbackPGui
end

local function buildStatusPill(pGui)
    local parentObj = getTopOverlayParent(pGui)
    if not parentObj then return end
    pcall(function()
        local oldGui = parentObj:FindFirstChild("AtlasV4Status")
        if oldGui then oldGui:Destroy() end
        if pGui and pGui ~= parentObj then
            local oldP = pGui:FindFirstChild("AtlasV4Status")
            if oldP then oldP:Destroy() end
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "AtlasV4Status"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 999999
        gui.Parent = parentObj

        local lbl = Instance.new("TextLabel")
        lbl.Name = "StatusPill"
        lbl.Size = UDim2.new(0, 162, 0, 18)
        lbl.Position = UDim2.new(1, -200, 0, 114) -- Cleanly below PROG HUD on Redfinger & EysClone
        lbl.BackgroundColor3 = lastStatusColor
        lbl.BackgroundTransparency = 0.22
        lbl.TextColor3 = Color3.fromRGB(235, 240, 245)
        lbl.TextSize = 11
        lbl.Font = Enum.Font.GothamBold
        lbl.Text = lastStatusText
        lbl.Active = false
        lbl.Parent = gui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 5)
        corner.Parent = lbl

        -- 1-Tap [3D]/[2D] GPU saver button right beside the status pill
        local btn = Instance.new("TextButton")
        btn.Name = "Toggle3DBtn"
        btn.Size = UDim2.new(0, 28, 0, 18)
        btn.Position = UDim2.new(1, -34, 0, 114)
        btn.BackgroundColor3 = is3DRenderEnabled and Color3.fromRGB(32, 62, 96) or Color3.fromRGB(130, 68, 22)
        btn.BackgroundTransparency = 0.18
        btn.TextColor3 = Color3.fromRGB(235, 240, 245)
        btn.TextSize = 10
        btn.Font = Enum.Font.GothamBold
        btn.Text = is3DRenderEnabled and "3D" or "2D"
        btn.AutoButtonColor = true
        btn.Parent = gui

        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 5)
        btnCorner.Parent = btn

        btn.Activated:Connect(function()
            set3DRendering(not is3DRenderEnabled)
        end)

        statusLabel = lbl
        toggle3DBtn = btn
    end)
end

task.spawn(function()
    buildStatusPill(LocalPlayer:FindFirstChild("PlayerGui"))
    if not statusLabel then
        local pGui = LocalPlayer:WaitForChild("PlayerGui", 30)
        if pGui and not statusLabel then
            buildStatusPill(pGui)
        end
    end
end)

local function applyFPS(target)
    if setfpscap then
        pcall(setfpscap, target)
    end
end

local function applyCoreGuiHide()
    if not CONFIG.HIDE_CHAT_GUI then return end
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end)
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false) end)
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
end

local function httpGetWithTimeout(url, timeoutSec)
    local done = false
    local ok, res = false, "timeout"
    task.spawn(function()
        local s, r = pcall(function()
            return game:HttpGet(url)
        end)
        ok, res = s, r
        done = true
    end)

    local deadline = os.clock() + (timeoutSec or 15)
    while not done and os.clock() < deadline do
        if isReconnecting then
            return false, "reconnecting"
        end
        task.wait(0.25)
    end

    if not done then
        return false, "timeout"
    end
    return ok, res
end

local function validateLua(source)
    if type(source) ~= "string" or #source < 40 then
        return nil, "too_short"
    end
    local trimmed = source:match("^%s*(.-)%s*$") or ""
    if trimmed == "" or trimmed:sub(1, 1) == "<" then
        return nil, "html_or_empty"
    end
    local fn, err = loadstring(source)
    if type(fn) ~= "function" then
        return nil, tostring(err or "compile_error")
    end
    return fn, nil
end

local function writeCache(source)
    if not writefile then return end
    pcall(writefile, CONFIG.CACHE_FILE, source)
end

local function clearCache()
    if delfile and isfile then
        pcall(function()
            if isfile(CONFIG.CACHE_FILE) then delfile(CONFIG.CACHE_FILE) end
        end)
    end
end

local function readCache()
    if not (isfile and readfile) then return nil end
    local okExists, exists = pcall(isfile, CONFIG.CACHE_FILE)
    if not okExists or not exists then return nil end
    local okRead, content = pcall(readfile, CONFIG.CACHE_FILE)
    if okRead and type(content) == "string" and #content >= 40 then
        return content
    end
    return nil
end

-- ==========================================
-- PHASE 0: INSTANT SAFETY NET + 60 FPS BOOT BOOST
-- ==========================================
applyFPS(CONFIG.BOOT_FPS_CAP)

-- Anti-AFK
LocalPlayer.Idled:Connect(function()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

local function extractPromptText(prompt)
    local collected = {}
    pcall(function()
        for _, d in ipairs(prompt:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then
                table.insert(collected, d.Text)
            end
        end
    end)
    return table.concat(collected, " ")
end

local function readAllLiveErrorText()
    local parts = {}
    pcall(function()
        local gm = GuiService:GetErrorMessage()
        if type(gm) == "string" and gm ~= "" then
            table.insert(parts, gm)
        end
    end)
    pcall(function()
        local cg = game:GetService("CoreGui")
        local pg = cg and cg:FindFirstChild("RobloxPromptGui")
        local ov = pg and pg:FindFirstChild("promptOverlay")
        if ov then
            local ep = ov:FindFirstChild("ErrorPrompt", true) or ov
            local pt = extractPromptText(ep)
            if pt ~= "" then table.insert(parts, pt) end
        end
    end)
    return table.concat(parts, " ")
end

local function isSessionLockMsg(msg)
    local l = string.lower(tostring(msg or ""))
    return string.find(l, "still saving", 1, true) ~= nil
        or string.find(l, "previous server", 1, true) ~= nil
        or string.find(l, "this file", 1, true) ~= nil
        or string.find(l, "saving on", 1, true) ~= nil
        or string.find(l, "session lock", 1, true) ~= nil
        or string.find(l, "player file", 1, true) ~= nil
        or string.find(l, "few minutes", 1, true) ~= nil
        or string.find(l, "rejoin in", 1, true) ~= nil
end

-- Auto-Reconnect (ONLY triggers on verified real errors / kicks; anti-race Session-Lock detection + escalating backoff!)
local function triggerReconnect(reason, shortTag)
    if not CONFIG.AUTO_RECONNECT or isReconnecting then return end
    isReconnecting = true
    teleportMode = "reconnect"
    if not is3DRenderEnabled then
        set3DRendering(true)
    end
    local tag = shortTag or "REJOIN"
    setStatus("A5.10: " .. tostring(tag), Color3.fromRGB(130, 35, 35))

    task.spawn(function()
        -- Wait 0.8s so ErrorPrompt finishes populating, then merge reason + live prompt text (fixes short-string race!)
        task.wait(0.8)
        local fullMsg = tostring(reason or "") .. " " .. readAllLiveErrorText()
        local lowerMsg = string.lower(fullMsg)
        local didLongCooldown = false

        if isSessionLockMsg(fullMsg) then
            didLongCooldown = true
            local streak = bumpSessionLockStreak()
            local baseWait = (CONFIG.SESSION_LOCK_DELAY or 120) + ((streak - 1) * 60)
            local maxWait = CONFIG.SESSION_LOCK_MAX or 240
            local lockWait = math.min(maxWait, baseWait) + math.random(0, 20)
            logRejoinReason("RJ:LOCK" .. tostring(streak), fullMsg:sub(1, 140))
            for rem = lockWait, 1, -1 do
                if not isReconnecting then return end
                setStatus("A5.10: LOCK" .. tostring(streak) .. " " .. tostring(rem) .. "s", Color3.fromRGB(145, 70, 20))
                task.wait(1)
            end
        elseif string.find(lowerMsg, "273", 1, true) or string.find(lowerMsg, "same account", 1, true) then
            didLongCooldown = true
            logRejoinReason("RJ:273", fullMsg:sub(1, 140))
            for rem = 45, 1, -1 do
                if not isReconnecting then return end
                setStatus("A5.10: 273 " .. tostring(rem) .. "s", Color3.fromRGB(145, 70, 20))
                task.wait(1)
            end
        else
            logRejoinReason(tag, fullMsg:sub(1, 140))
        end

        local firstTry = true
        while isReconnecting do
            if not (firstTry and didLongCooldown) then
                local waitTime = CONFIG.RECONNECT_DELAY + math.random(0, 7)
                if lastTeleportResult == Enum.TeleportResult.Flooded then
                    waitTime = waitTime + 25
                end
                for rem = waitTime, 1, -1 do
                    if not isReconnecting then return end
                    setStatus("A5.10: " .. tostring(tag) .. " " .. tostring(rem) .. "s", Color3.fromRGB(130, 35, 35))
                    task.wait(1)
                end
            end
            firstTry = false

            reconnectFailed = false
            lastTeleportResult = nil
            setStatus("A5.10: JOINING...", Color3.fromRGB(115, 52, 22))

            pcall(function()
                TeleportService:Teleport(CONFIG.PLACE_ID, LocalPlayer)
            end)

            -- Wait 35s for slow mobile/Redfinger teleport completion (prevents double-teleport Session Locks!)
            for _ = 1, 35 do
                task.wait(1)
                if reconnectFailed then break end
            end
        end
    end)
end

TeleportService.TeleportInitFailed:Connect(function(player, teleportResult)
    if player ~= LocalPlayer then return end
    lastTeleportResult = teleportResult

    if teleportMode == "hop" then
        if lastAttemptedJobId then
            failedJobIds[lastAttemptedJobId] = true
        end
        hopFailed = true
    elseif teleportMode == "reconnect" then
        reconnectFailed = true
    end
end)

local function isRealDisconnectError(msg)
    local l = string.lower(tostring(msg or ""))

    -- Explicitly ignore non-fatal teleport/server-full popups (769-775) so failed hops NEVER false-rejoin
    local isTeleportNotice = string.find(l, "teleport", 1, true)
        or string.find(l, "server is full", 1, true)
        or string.find(l, "game is full", 1, true)
        or string.find(l, "restricted", 1, true)
        or string.find(l, "769", 1, true)
        or string.find(l, "770", 1, true)
        or string.find(l, "771", 1, true)
        or string.find(l, "772", 1, true)
        or string.find(l, "773", 1, true)
        or string.find(l, "774", 1, true)
        or string.find(l, "775", 1, true)

    local isTrueKick = isSessionLockMsg(msg)
        or string.find(l, "disconnected", 1, true)
        or string.find(l, "kicked", 1, true)
        or string.find(l, "same account", 1, true)
        or string.find(l, "internet", 1, true)
        or string.find(l, "connection", 1, true)
        or string.find(l, "lost", 1, true)
        or string.find(l, "idle", 1, true)
        or string.find(l, "20 minutes", 1, true)
        or string.find(l, "267", 1, true)
        or string.find(l, "268", 1, true)
        or string.find(l, "273", 1, true)
        or string.find(l, "277", 1, true)
        or string.find(l, "278", 1, true)
        or string.find(l, "279", 1, true)
        or string.find(l, "288", 1, true)
        or string.find(l, "291", 1, true)
        or string.find(l, "292", 1, true)
        or string.find(l, "529", 1, true)

    if isTrueKick then
        return true
    end
    if isTeleportNotice or teleportMode == "hop" then
        return false
    end

    -- Check GuiService error code, explicitly excluding OK and TeleportError* codes
    local okCode, code = pcall(function() return GuiService:GetErrorCode() end)
    if okCode and code ~= nil and code ~= Enum.ConnectionError.OK then
        local codeStr = string.lower(tostring(code))
        if not string.find(codeStr, "teleport", 1, true) and not string.find(codeStr, "placelaunch", 1, true) then
            return true
        end
    end

    return false
end

if CONFIG.AUTO_RECONNECT then
    pcall(function()
        GuiService.ErrorMessageChanged:Connect(function(msg)
            if type(msg) == "string" and msg ~= "" and isRealDisconnectError(msg) then
                triggerReconnect(msg, isSessionLockMsg(msg) and "RJ:LOCK" or "RJ:ERR")
            end
        end)
        local existingErr = GuiService:GetErrorMessage()
        if type(existingErr) == "string" and existingErr ~= "" and isRealDisconnectError(existingErr) then
            triggerReconnect(existingErr, isSessionLockMsg(existingErr) and "RJ:LOCK" or "RJ:ERR")
        end
    end)

    task.spawn(function()
        local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
        if not ok or not coreGui then return end

        local promptGui = coreGui:WaitForChild("RobloxPromptGui", 15)
        local overlay = promptGui and promptGui:WaitForChild("promptOverlay", 15)
        if not overlay then return end

        local function handlePromptNode(child)
            if not child then return end
            local ep = (child.Name == "ErrorPrompt") and child or child:FindFirstChild("ErrorPrompt", true)
            if ep then
                task.wait(0.6)
                if not ep.Parent then return end
                local isVis = true
                pcall(function()
                    if promptGui:IsA("ScreenGui") and not promptGui.Enabled then isVis = false end
                    if overlay:IsA("GuiObject") and not overlay.Visible then isVis = false end
                    if ep:IsA("GuiObject") and not ep.Visible then isVis = false end
                end)
                local txt = extractPromptText(ep)
                if isVis and isRealDisconnectError(txt) then
                    triggerReconnect(txt, isSessionLockMsg(txt) and "RJ:LOCK" or "RJ:ERR")
                end
            end
        end

        local existing = overlay:FindFirstChild("ErrorPrompt", true)
        if existing then handlePromptNode(existing) end
        overlay.ChildAdded:Connect(handlePromptNode)
    end)
end

-- Instant, Zero-Loop Graphics & Legacy Lighting (keeps Sky intact)
applyCoreGuiHide()

pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)

local function flattenLighting()
    pcall(function()
        if sethiddenproperty then
            pcall(sethiddenproperty, Lighting, "Technology", Enum.Technology.Compatibility)
        end
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        Lighting.Brightness = 1
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        for _, obj in ipairs(Lighting:GetChildren()) do
            if obj:IsA("PostEffect") or obj:IsA("Clouds") or obj:IsA("Atmosphere") then
                obj:Destroy()
            end
        end
    end)
end

flattenLighting()
if CONFIG.BEESMAS_ANTI_LAG then
    pcall(function()
        Lighting.ChildAdded:Connect(function(child)
            if isReconnecting or not child then return end
            pcall(function()
                if child:IsA("PostEffect") or child:IsA("Clouds") or child:IsA("Atmosphere") then
                    task.defer(function()
                        pcall(function()
                            if child and child.Parent then child:Destroy() end
                        end)
                    end)
                end
            end)
        end)
    end)
end

pcall(function()
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        terrain.WaterWaveSize = 0
        terrain.WaterWaveSpeed = 0
        terrain.WaterReflectance = 0
        terrain.WaterTransparency = 0
        if sethiddenproperty then
            pcall(sethiddenproperty, terrain, "Decoration", false)
        end
    end
end)

-- ==========================================
-- PHASE 2: SAFE AUTO SMALL-SERVER HOP (1-HOP COOLDOWN + SAVE-FILE GUARD + NO DOUBLE-TP)
-- ==========================================
local function isHopOnCooldown()
    if not (CONFIG.HOP_COOLDOWN_SEC and CONFIG.HOP_COOLDOWN_SEC > 0) then return false end
    if not (isfile and readfile) then return false end
    local okPer, perEx = pcall(isfile, PER_UID_HOP_FILE)
    local fHop = (okPer and perEx) and PER_UID_HOP_FILE or CONFIG.HOP_TS_FILE
    local okEx, exists = pcall(isfile, fHop)
    if not okEx or not exists then return false end
    local okRd, rawTs = pcall(readfile, fHop)
    local ts = okRd and tonumber(rawTs) or 0
    if ts > 0 and (os.time() - ts) < CONFIG.HOP_COOLDOWN_SEC then
        return true
    end
    return false
end

local function markHopTimestamp()
    if not writefile then return end
    pcall(writefile, PER_UID_HOP_FILE, tostring(os.time()))
end

local function clearLastRejoinFile()
    if delfile and isfile then
        pcall(function()
            if isfile(PER_UID_REJOIN_FILE) then delfile(PER_UID_REJOIN_FILE) end
        end)
    end
end

local function hopIfCrowded()
    if not CONFIG.AUTO_SMALL_SERVER or isReconnecting then return end

    -- Never hop right after a Session-Lock or error rejoin (prevents re-triggering "still saving"!)
    if prevRejoinTag ~= "NONE" then
        return
    end

    -- Anti-loop guard: if we just hopped recently, stay in this server & farm!
    if isHopOnCooldown() then
        return
    end

    -- Fast-path: if server is ALREADY small after 2s, don't waste 10-30s waiting!
    task.wait(2)
    if isReconnecting or #Players:GetPlayers() <= CONFIG.MAX_PLAYERS then
        return
    end

    -- Server is crowded -> wait full hopDelay + CoreStats load so BSS save file won't Session-Lock
    if prevRejoinTag == "NONE" then
        setStatus("A5.10: HOP WAIT")
    end
    local extraWait = math.max(8, hopDelay - 2)
    task.wait(extraWait)

    local csWait = os.clock() + 12
    while not LocalPlayer:FindFirstChild("CoreStats") and os.clock() < csWait do
        if isReconnecting then return end
        task.wait(0.5)
    end

    if isReconnecting or #Players:GetPlayers() <= CONFIG.MAX_PLAYERS then
        return
    end

    setStatus("A5.10: HOPPING")
    local url = "https://games.roblox.com/v1/games/"
        .. tostring(CONFIG.PLACE_ID)
        .. "/servers/Public?sortOrder=Asc&limit=100"

    local ok, raw = httpGetWithTimeout(url, 12)
    if not ok or type(raw) ~= "string" then return end

    local decodedOk, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not decodedOk or type(data) ~= "table" or type(data.data) ~= "table" then
        return
    end

    local candidates = {}
    for _, srv in ipairs(data.data) do
        local playing = tonumber(srv.playing) or 99
        local maxP = tonumber(srv.maxPlayers) or 6
        if srv.id
            and srv.id ~= game.JobId
            and not failedJobIds[srv.id]
            and playing < CONFIG.MAX_PLAYERS
            and playing < maxP then
            table.insert(candidates, srv.id)
        end
    end

    if #candidates == 0 then return end

    for _ = 1, math.min(3, #candidates) do
        if isReconnecting then break end

        local idx = math.random(1, #candidates)
        local targetId = table.remove(candidates, idx)

        hopFailed = false
        lastTeleportResult = nil
        lastAttemptedJobId = targetId
        teleportMode = "hop"
        markHopTimestamp()
        logRejoinReason("HOP", "Small server hop")

        local tpOk = pcall(function()
            TeleportService:TeleportToPlaceInstance(CONFIG.PLACE_ID, targetId, LocalPlayer)
        end)
        if not tpOk then
            failedJobIds[targetId] = true
            hopFailed = true
        end

        -- Wait up to 20s; only retry next candidate if TeleportInitFailed actually fired!
        for _ = 1, 40 do
            task.wait(0.5)
            if hopFailed or isReconnecting then break end
        end

        if hopFailed and not isReconnecting then
            pcall(function() GuiService:ClearError() end)
            local retryGap = (lastTeleportResult == Enum.TeleportResult.Flooded) and 6 or 2
            task.wait(retryGap)
        else
            -- Teleport is either in-flight or silently dropped: NEVER overlap a second TeleportToPlaceInstance!
            task.wait(8)
            break
        end
    end

    -- If we are still in the current server, clear residual teleport error & HOP tag
    if teleportMode == "hop" then
        teleportMode = nil
        pcall(function() GuiService:ClearError() end)
        clearLastRejoinFile()
    end
end

hopIfCrowded()
if isReconnecting then return end

-- ==========================================
-- PHASE 3: CLIENT READINESS GATE
-- ==========================================
local gateDeadline = os.clock() + CONFIG.BOOT_TIMEOUT
local playerGui, coreStats, rootPart = nil, nil, nil

if prevRejoinTag == "NONE" then
    setStatus("A5.10: SYNC")
end
while os.clock() < gateDeadline do
    if isReconnecting then return end

    if not playerGui then
        playerGui = LocalPlayer:FindFirstChild("PlayerGui")
        if playerGui and not statusLabel then
            buildStatusPill(playerGui)
        end
    end

    coreStats = coreStats or LocalPlayer:FindFirstChild("CoreStats")
    local char = LocalPlayer.Character
    rootPart = char and char:FindFirstChild("HumanoidRootPart")

    if playerGui and coreStats and rootPart then
        break
    end
    task.wait(0.5)
end

if not (playerGui and coreStats and rootPart) then
    triggerReconnect("Boot timeout: stuck on loading screen", "RJ:BOOT")
    return
end

-- Re-apply CoreGui hide now that PlayerGui/TopBar are live
applyCoreGuiHide()

-- ==========================================
-- PHASE 4: OFFICIAL GITHUB LOADER + TRUE HOME-ONLY GUARD
-- (Passes as soon as sidebar tabs appear — NEVER false-rejoins on blank/minimized panels!)
-- ==========================================
local function getGuiContainers()
    local list = {}
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then
            table.insert(list, hui)
        end
    end
    local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if okCore and coreGui then
        table.insert(list, coreGui)
    end
    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
    if pGui then
        table.insert(list, pGui)
    end
    return list
end

local function collectScreenGuis(container, out)
    pcall(function()
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("ScreenGui") then
                table.insert(out, child)
            elseif child:IsA("Folder") then
                for _, sub in ipairs(child:GetChildren()) do
                    if sub:IsA("ScreenGui") then
                        table.insert(out, sub)
                    end
                end
            end
        end
    end)
end

local function snapshotGUIs()
    local snap = {}
    for _, container in ipairs(getGuiContainers()) do
        local guis = {}
        collectScreenGuis(container, guis)
        for _, g in ipairs(guis) do
            snap[g] = true
        end
    end
    return snap
end

local function sampleBotActivity()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local sf = LocalPlayer:FindFirstChild("CoreStats")
    local hObj = sf and sf:FindFirstChild("Honey")
    local pObj = sf and sf:FindFirstChild("Pollen")
    return hrp and hrp.Position or nil, hObj and hObj.Value or nil, pObj and pObj.Value or nil
end

local function hasBotActivityChanged(p0, h0, pol0)
    local p1, h1, pol1 = sampleBotActivity()
    if p0 and p1 and (p1 - p0).Magnitude >= 5 then return true end
    if h0 ~= nil and h1 ~= nil and h1 ~= h0 then return true end
    if pol0 ~= nil and pol1 ~= nil and pol1 ~= pol0 then return true end
    return false
end

local SIDEBAR_KEYWORDS = {
    "farming", "autofarm", "auto farm", "combat", "quests", "planters", "toys", "rbc",
}

local function checkAtlasState(baseline)
    local foundShell = false

    for _, container in ipairs(getGuiContainers()) do
        local guis = {}
        collectScreenGuis(container, guis)
        for _, g in ipairs(guis) do
            if not baseline[g] then
                local n = string.lower(g.Name)
                if g.Name ~= "AtlasV4Status"
                    and not string.find(n, "prog", 1, true)
                    and not string.find(n, "roblox", 1, true)
                    and not string.find(n, "topbar", 1, true)
                    and not string.find(n, "freecam", 1, true)
                    and not string.find(n, "delta", 1, true) then

                    local okDesc, desc = pcall(function() return g:GetDescendants() end)
                    if okDesc and type(desc) == "table" and #desc >= CONFIG.MIN_ATLAS_GUI_DESC then
                        local hasAtlasBrand = string.find(n, "atlas", 1, true) ~= nil
                        local sideMatched = {}
                        local sideHits = 0

                        for _, obj in ipairs(desc) do
                            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                                local okTxt, txt = pcall(function() return obj.Text end)
                                if okTxt and type(txt) == "string" and #txt > 0 and #txt <= 48 then
                                    local lowerTxt = string.lower(txt)
                                    if not hasAtlasBrand and string.find(lowerTxt, "atlas", 1, true) then
                                        hasAtlasBrand = true
                                    end
                                    for _, kw in ipairs(SIDEBAR_KEYWORDS) do
                                        if not sideMatched[kw] and string.find(lowerTxt, kw, 1, true) then
                                            sideMatched[kw] = true
                                            sideHits = sideHits + 1
                                            if sideHits >= 2 then
                                                atlasGuiRef = g
                                                return "full"
                                            end
                                        end
                                    end
                                end
                            end
                        end

                        if hasAtlasBrand then
                            foundShell = true
                        end
                    end
                end
            end
        end
    end

    if foundShell then
        return "home_only"
    end
    return "none"
end

-- ==========================================
-- AUTO "USE RED CANNON" ENABLER v5.7 (WORKSPACE JSON + LIVE UI + ALL-SIGNAL CLICKER + GC/ENV)
-- ==========================================
local function normKey(s)
    return (string.lower(tostring(s or "")):gsub("[^%w]", ""))
end

local function isRedCannonKey(k)
    local nk = normKey(k)
    return nk == "useredcannon" or nk == "redcannon" or nk == "autoredcannon"
end

local function isJumpShortcutKey(k)
    local nk = normKey(k)
    return nk == "usejumpshortcuts" or nk == "jumpshortcuts"
end

local function writeCannonDebug(msg)
    if not writefile or not CONFIG.CANNON_DEBUG_FILE then return end
    pcall(writefile, CONFIG.CANNON_DEBUG_FILE, tostring(os.time()) .. " | " .. tostring(msg))
end

local workspacePatchedCount = 0

-- Layer 1: Pre-boot Workspace JSON patcher (handles raw boolean AND table-shaped toggles)
local TOGGLE_VAL_FIELDS = { "Value", "State", "Enabled", "Toggled", "CurrentValue", "Checked", "value", "state", "enabled" }

local function cloneToggleTableAsTrue(sampleTbl)
    local copy = {}
    local setBool = false
    for k, v in pairs(sampleTbl) do
        if type(v) == "boolean" then
            copy[k] = true
            setBool = true
        elseif type(v) ~= "table" then
            copy[k] = v
        end
    end
    if not setBool then
        copy.Value = true
    end
    return copy
end

local function patchRedCannonInTable(tbl, visited)
    if type(tbl) ~= "table" or visited[tbl] then return false end
    visited[tbl] = true
    local changed = false
    local foundRedKey = false
    local jumpKeySample = nil
    local jumpValSample = nil

    for k, v in pairs(tbl) do
        if type(k) == "string" then
            if isRedCannonKey(k) then
                foundRedKey = true
                if v == false then
                    tbl[k] = true
                    changed = true
                elseif type(v) == "table" then
                    for _, field in ipairs(TOGGLE_VAL_FIELDS) do
                        if v[field] == false then
                            v[field] = true
                            changed = true
                        end
                    end
                end
            elseif isJumpShortcutKey(k) then
                jumpKeySample = k
                jumpValSample = v
                if CONFIG.AUTO_DISABLE_JUMP_SHORTCUTS then
                    if v == true then
                        tbl[k] = false
                        changed = true
                    elseif type(v) == "table" then
                        for _, field in ipairs(TOGGLE_VAL_FIELDS) do
                            if v[field] == true then
                                v[field] = false
                                changed = true
                            end
                        end
                    end
                end
            end
        end
        if type(v) == "table" then
            if patchRedCannonInTable(v, visited) then
                changed = true
            end
        end
    end

    -- If config predates "Use Red Cannon", insert matching key/shape next to "Use Jump Shortcuts"
    if not foundRedKey and jumpKeySample ~= nil then
        local newKey = string.find(jumpKeySample, " ", 1, true) and "Use Red Cannon"
            or (string.find(jumpKeySample, "_", 1, true) and "use_red_cannon" or "UseRedCannon")
        if type(jumpValSample) == "boolean" then
            tbl[newKey] = true
            changed = true
        elseif type(jumpValSample) == "table" then
            tbl[newKey] = cloneToggleTableAsTrue(jumpValSample)
            changed = true
        end
    end

    return changed
end

local function patchAtlasWorkspaceConfigs()
    if not (CONFIG.AUTO_RED_CANNON or CONFIG.AUTO_DISABLE_JUMP_SHORTCUTS) then return end
    if not (listfiles and readfile and writefile) then return end

    local scannedDirs = {}
    local scannedFiles = {}

    local function tryPatchFile(rawPath, insideAtlasDir)
        if scannedFiles[rawPath] then return end
        scannedFiles[rawPath] = true

        local lowerPath = string.lower(rawPath)
        if string.find(lowerPath, "atlas_cache_", 1, true)
            or string.find(lowerPath, "atlas_last_", 1, true)
            or string.find(lowerPath, "atlas_cannon_", 1, true)
            or string.find(lowerPath, "atlas_master", 1, true) then
            return
        end

        local isJsonExt = lowerPath:sub(-5) == ".json"
            or lowerPath:sub(-4) == ".txt"
            or lowerPath:sub(-4) == ".cfg"
            or lowerPath:sub(-6) == ".atlas"
        local hasNoExt = not string.find(lowerPath:match("([^/\\]+)$") or "", ".", 1, true)

        if not (isJsonExt or (insideAtlasDir and hasNoExt)) then
            return
        end

        local okRd, content = pcall(readfile, rawPath)
        if not okRd or type(content) ~= "string" or #content < 2 or #content > 300000 then
            return
        end

        local trim = content:match("^%s*(.-)%s*$") or ""
        if trim:sub(1, 1) ~= "{" and trim:sub(1, 1) ~= "[" then
            return
        end

        local lowerContent = string.lower(content)
        local looksLikeAtlas = insideAtlasDir
            or string.find(lowerContent, "red cannon", 1, true)
            or string.find(lowerContent, "redcannon", 1, true)
            or string.find(lowerContent, "jump shortcuts", 1, true)
            or string.find(lowerContent, "coconut crab", 1, true)

        if not looksLikeAtlas then return end

        local okDec, decoded = pcall(function()
            return HttpService:JSONDecode(content)
        end)
        if okDec and type(decoded) == "table" then
            if patchRedCannonInTable(decoded, {}) then
                local okEnc, encoded = pcall(function()
                    return HttpService:JSONEncode(decoded)
                end)
                if okEnc and type(encoded) == "string" and #encoded >= 2 then
                    if pcall(writefile, rawPath, encoded) then
                        workspacePatchedCount = workspacePatchedCount + 1
                    end
                end
            end
        end
    end

    local function scanPath(dir, depth, insideAtlasDir)
        if depth > 3 or scannedDirs[dir] then return end
        scannedDirs[dir] = true

        local okList, entries = pcall(listfiles, dir)
        if not okList or type(entries) ~= "table" then return end

        for _, rawPath in ipairs(entries) do
            if type(rawPath) == "string" then
                local lowerPath = string.lower(rawPath)
                local isAtlasName = insideAtlasDir
                    or string.find(lowerPath, "atlas", 1, true) ~= nil
                    or string.find(lowerPath, "bss", 1, true) ~= nil
                    or string.find(lowerPath, "bee", 1, true) ~= nil
                    or string.find(lowerPath, "swarm", 1, true) ~= nil
                    or string.find(lowerPath, "1537690962", 1, true) ~= nil
                    or string.find(lowerPath, "config", 1, true) ~= nil
                    or string.find(lowerPath, "save", 1, true) ~= nil
                    or string.find(lowerPath, "profile", 1, true) ~= nil

                local okDir, isDir = false, false
                if isfolder then
                    okDir, isDir = pcall(isfolder, rawPath)
                end
                if okDir and isDir then
                    if isAtlasName or depth < 1 then
                        scanPath(rawPath, depth + 1, isAtlasName)
                    end
                else
                    tryPatchFile(rawPath, isAtlasName)
                end
            end
        end
    end

    pcall(scanPath, "", 0, false)
    pcall(scanPath, ".", 0, false)
end

-- Layer 2: Cached Zero-Lag Toggle/Flag Watcher + Iris/ImGui lowercase .value/:set(true) + getgc(true) discovery
local ALL_TOGGLE_BOOL_FIELDS = {
    "Value", "value", "State", "state", "Enabled", "enabled",
    "CurrentValue", "currentValue", "Toggled", "toggled",
    "Checked", "checked", "isChecked", "IsChecked",
}

local ALL_TOGGLE_SETTERS = {
    "SetValue", "setValue", "Set", "set", "SetState", "setState",
    "Toggle", "toggle", "Update", "update",
}

local function readToggleBool(v)
    for _, f in ipairs(ALL_TOGGLE_BOOL_FIELDS) do
        local val = rawget(v, f)
        if type(val) == "boolean" then
            return val
        elseif type(val) == "table" then
            local inner = rawget(val, "value")
            if inner == nil then inner = rawget(val, "Value") end
            if type(inner) == "boolean" then
                return inner
            end
        end
    end
    return nil
end

-- Returns: "already_on" | "enabled" | "none"
local function ensureToggleObjectTrue(v)
    if type(v) ~= "table" then return "none" end

    local innerState = rawget(v, "isChecked") or rawget(v, "IsChecked")
    if type(innerState) == "table" then
        local r = ensureToggleObjectTrue(innerState)
        if r ~= "none" then return r end
    end
    local subStateTbl = rawget(v, "state")
    if type(subStateTbl) == "table" then
        local stChecked = rawget(subStateTbl, "isChecked") or rawget(subStateTbl, "IsChecked")
        if type(stChecked) == "table" then
            local r = ensureToggleObjectTrue(stChecked)
            if r ~= "none" then return r end
        end
    end

    local cur = readToggleBool(v)
    if cur == true then
        return "already_on"
    elseif cur == false then
        for _, mName in ipairs(ALL_TOGGLE_SETTERS) do
            local okGet, fn = pcall(function() return v[mName] end)
            if okGet and type(fn) == "function" then
                pcall(function() fn(v, true) end)
                if readToggleBool(v) == true then
                    return "enabled"
                end
            end
        end
        pcall(function()
            for _, f in ipairs(ALL_TOGGLE_BOOL_FIELDS) do
                if rawget(v, f) == false then
                    v[f] = true
                end
            end
        end)
        local cb = rawget(v, "Callback") or rawget(v, "callback")
        if type(cb) == "function" then
            pcall(cb, true)
        end
        local cf = rawget(v, "ConnectedFunctions")
        if type(cf) == "table" then
            for _, fn in pairs(cf) do
                if type(fn) == "function" then
                    pcall(fn, true)
                end
            end
        end
        return "enabled"
    end
    return "none"
end

-- Only explicit Red Cannon keys (never generic "cannon") to avoid touching unrelated tables
local GC_RED_CANNON_KEYS = {
    "Use Red Cannon", "Red Cannon", "UseRedCannon", "RedCannon",
    "useRedCannon", "redCannon", "use_red_cannon", "red_cannon",
    "use red cannon", "red cannon", "AutoRedCannon",
}

-- Cached references to discovered Atlas Red Cannon toggle/flag entries for zero-lag 20s enforcement
local cachedRcEntries = {}
local cachedRcSeen = {}

local function registerCachedRcEntry(kind, tbl, keyName)
    local sig = (kind == "key") and (tostring(tbl) .. ":" .. tostring(keyName)) or tostring(tbl)
    if cachedRcSeen[sig] then return end
    cachedRcSeen[sig] = true
    table.insert(cachedRcEntries, { kind = kind, tbl = tbl, key = keyName })
end

-- Fast O(1) verification & enforcement using cached memory targets (zero GC overhead!)
-- Returns: isOnOrEnabled (bool), flippedCount (int), confirmedCount (int)
local function enforceCachedRedCannonTargets()
    if #cachedRcEntries == 0 then
        return false, 0, 0
    end
    local flipped = 0
    local confirmed = 0
    for _, entry in ipairs(cachedRcEntries) do
        if entry.kind == "key" and type(entry.tbl) == "table" then
            local val = rawget(entry.tbl, entry.key)
            if val == true then
                confirmed = confirmed + 1
            elseif val == false then
                if pcall(function() entry.tbl[entry.key] = true end) then
                    flipped = flipped + 1
                    confirmed = confirmed + 1
                end
            elseif type(val) == "table" then
                local st = ensureToggleObjectTrue(val)
                if st == "already_on" then
                    confirmed = confirmed + 1
                elseif st == "enabled" then
                    flipped = flipped + 1
                    confirmed = confirmed + 1
                end
            end
        elseif entry.kind == "obj" and type(entry.tbl) == "table" then
            local st = ensureToggleObjectTrue(entry.tbl)
            if st == "already_on" then
                confirmed = confirmed + 1
            elseif st == "enabled" then
                flipped = flipped + 1
                confirmed = confirmed + 1
            end
        end
    end
    return confirmed > 0, flipped, confirmed
end

-- Discovers & caches ALL Atlas Red Cannon toggle/flag tables in env/_G and optionally getgc(true)
-- Recognizes BOTH false (flips -> true) AND already-true (confirms RC+ immediately!)
local function discoverAndEnableRedCannonInEnvAndGC(allowGC)
    local flipped = 0
    local confirmed = 0
    local roots = { env, _G }
    local containerNames = { "Toggles", "Flags", "Options", "Atlas", "AtlasConfig", "Settings", "Config", "Library", "Window", "Iris" }

    local function inspectTable(tbl, depth, visited)
        if type(tbl) ~= "table" or depth > 2 or visited[tbl] then return end
        visited[tbl] = true
        for k, v in pairs(tbl) do
            if type(k) == "string" and isRedCannonKey(k) then
                if v == true then
                    registerCachedRcEntry("key", tbl, k)
                    confirmed = confirmed + 1
                elseif v == false then
                    registerCachedRcEntry("key", tbl, k)
                    if pcall(function() tbl[k] = true end) then
                        flipped = flipped + 1
                        confirmed = confirmed + 1
                    end
                elseif type(v) == "table" then
                    local st = ensureToggleObjectTrue(v)
                    if st ~= "none" then
                        registerCachedRcEntry("key", tbl, k)
                        confirmed = confirmed + 1
                        if st == "enabled" then flipped = flipped + 1 end
                    end
                end
            elseif depth < 2 and type(v) == "table" and type(k) == "string" then
                local lk = string.lower(k)
                if string.find(lk, "toggle", 1, true)
                    or string.find(lk, "flag", 1, true)
                    or string.find(lk, "option", 1, true)
                    or string.find(lk, "atlas", 1, true)
                    or string.find(lk, "setting", 1, true)
                    or string.find(lk, "config", 1, true)
                    or string.find(lk, "movement", 1, true)
                    or string.find(lk, "state", 1, true) then
                    inspectTable(v, depth + 1, visited)
                end
            end
        end
    end

    local visited = {}
    for _, root in ipairs(roots) do
        if type(root) == "table" then
            for _, cname in ipairs(containerNames) do
                local sub = rawget(root, cname)
                if type(sub) == "table" then
                    inspectTable(sub, 0, visited)
                end
            end
            inspectTable(root, 1, visited)
        end
    end

    if allowGC and getgc then
        local okGc, objs = pcall(getgc, true)
        if okGc and type(objs) == "table" then
            for i = 1, #objs do
                if (i % 3000) == 0 then
                    task.wait()
                    if isReconnecting then return confirmed > 0, flipped, confirmed end
                end
                local t = objs[i]
                if type(t) == "table" and t ~= CONFIG then
                    -- Case 1: Keyed flag/settings table { ["Use Red Cannon"] = true/false }
                    for _, keyName in ipairs(GC_RED_CANNON_KEYS) do
                        local val = rawget(t, keyName)
                        if val == true then
                            registerCachedRcEntry("key", t, keyName)
                            confirmed = confirmed + 1
                        elseif val == false then
                            registerCachedRcEntry("key", t, keyName)
                            if pcall(function() t[keyName] = true end) then
                                flipped = flipped + 1
                                confirmed = confirmed + 1
                            end
                        elseif type(val) == "table" then
                            local st = ensureToggleObjectTrue(val)
                            if st ~= "none" then
                                registerCachedRcEntry("key", t, keyName)
                                confirmed = confirmed + 1
                                if st == "enabled" then flipped = flipped + 1 end
                            end
                        end
                    end
                    -- Case 2: Toggle widget object { Text/Name/Title/Flag/Label = "Use Red Cannon" }
                    local nm = rawget(t, "Text") or rawget(t, "Name") or rawget(t, "Title") or rawget(t, "Flag") or rawget(t, "Label")
                    if type(nm) == "string" and isRedCannonKey(nm) then
                        local st = ensureToggleObjectTrue(t)
                        if st ~= "none" then
                            registerCachedRcEntry("obj", t, nil)
                            confirmed = confirmed + 1
                            if st == "enabled" then flipped = flipped + 1 end
                        end
                    end
                    -- Case 3: Iris immediate-mode widget { arguments = { "Use Red Cannon" }, state = { isChecked = StateObj } }
                    local args = rawget(t, "arguments")
                    if type(args) == "table" then
                        local arg1 = rawget(args, 1)
                        if type(arg1) == "string" and isRedCannonKey(arg1) then
                            local st = ensureToggleObjectTrue(t)
                            if st ~= "none" then
                                registerCachedRcEntry("obj", t, nil)
                                confirmed = confirmed + 1
                                if st == "enabled" then flipped = flipped + 1 end
                            end
                        end
                    end
                end
            end
        end
    end

    return confirmed > 0, flipped, confirmed
end

-- Layer 3: Auto-Navigating Live Atlas UI Checker + Native VIM Tap Fallback
local function getVirtualInputManager()
    local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
    if ok and vim then return vim end
    return nil
end

local function isEffectivelyVisibleOnScreen(guiObj)
    if not guiObj or not guiObj.Parent or not guiObj:IsA("GuiObject") then return false end
    local cur = guiObj
    while cur and cur ~= game do
        if cur:IsA("GuiObject") then
            local okV, vis = pcall(function() return cur.Visible end)
            if okV and not vis then return false end
        elseif cur:IsA("ScreenGui") then
            local okE, en = pcall(function() return cur.Enabled end)
            if okE and not en then return false end
            break
        end
        cur = cur.Parent
    end
    local okPos, pos = pcall(function() return guiObj.AbsolutePosition end)
    local okSz, sz = pcall(function() return guiObj.AbsoluteSize end)
    if not (okPos and okSz and pos and sz) then return false end
    if sz.X < 4 or sz.Y < 4 then return false end

    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local cx = pos.X + (sz.X * 0.5)
    local cy = pos.Y + (sz.Y * 0.5)
    if cx < 2 or cy < 2 or cx > (vp.X - 2) or cy > (vp.Y - 2) then
        return false
    end
    return true
end

local function sendNativeTap(guiObj)
    if not isEffectivelyVisibleOnScreen(guiObj) then return false end
    local vim = getVirtualInputManager()
    if not vim then return false end

    local okPos, pos = pcall(function() return guiObj.AbsolutePosition end)
    local okSz, sz = pcall(function() return guiObj.AbsoluteSize end)
    if not (okPos and okSz and pos and sz) then return false end

    local insetX, insetY = 0, 0
    local sg = guiObj:FindFirstAncestorOfClass("ScreenGui")
    if not (sg and sg.IgnoreGuiInset) then
        local okIn, topLeft = pcall(function() return GuiService:GetGuiInset() end)
        if okIn and topLeft then
            insetX = topLeft.X
            insetY = topLeft.Y
        end
    end

    local cx = math.floor(pos.X + (sz.X * 0.5) + insetX)
    local cy = math.floor(pos.Y + (sz.Y * 0.5) + insetY)

    local okTap = pcall(function()
        vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
        task.wait(0.06)
        vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
    end)
    return okTap
end

local function findToggleLabelLive(searchPhrase, exactTrimmedOnly)
    local function scanRoot(root)
        local okDesc, desc = pcall(function() return root:GetDescendants() end)
        if not okDesc or type(desc) ~= "table" then return nil end
        local fallbackHidden = nil
        for _, obj in ipairs(desc) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                local okT, txt = pcall(function() return obj.Text end)
                if okT and type(txt) == "string" and #txt > 0 and #txt <= 40 then
                    local trimLow = string.lower((txt:match("^%s*(.-)%s*$") or ""))
                    local matched = exactTrimmedOnly
                        and (trimLow == searchPhrase)
                        or (string.find(trimLow, searchPhrase, 1, true) ~= nil)
                    if matched then
                        if isEffectivelyVisibleOnScreen(obj) then
                            return obj, root
                        elseif not fallbackHidden then
                            fallbackHidden = obj
                        end
                    end
                end
            end
        end
        if fallbackHidden then
            return fallbackHidden, root
        end
        return nil
    end

    if atlasGuiRef and atlasGuiRef.Parent then
        local lbl, g = scanRoot(atlasGuiRef)
        if lbl then return lbl, g end
    end

    for _, container in ipairs(getGuiContainers()) do
        local okCh, children = pcall(function() return container:GetChildren() end)
        if okCh and type(children) == "table" then
            for _, child in ipairs(children) do
                local n = string.lower(child.Name)
                if child.Name ~= "AtlasV4Status"
                    and n ~= "chat"
                    and n ~= "bubblechat"
                    and n ~= "freecam"
                    and n ~= "robloxpromptgui" then
                    local lbl, foundRoot = scanRoot(child)
                    if lbl then
                        atlasGuiRef = foundRoot
                        return lbl, foundRoot
                    end
                end
            end
        end
    end

    return nil, nil
end

local function hasNonZeroGuiSize(guiObj)
    local okSz, sz = pcall(function() return guiObj.Size end)
    if okSz and sz then
        local hasX = (sz.X.Scale > 0.01) or (sz.X.Offset >= 4)
        local hasY = (sz.Y.Scale > 0.01) or (sz.Y.Offset >= 4)
        if not (hasX and hasY) then
            return false
        end
    end
    return true
end

local function isSectionListContainer(container, targetLabel, targetPhrase)
    local okCh, children = pcall(function() return container:GetChildren() end)
    if okCh and type(children) == "table" then
        for _, ch in ipairs(children) do
            if ch:IsA("UIListLayout") then
                local okDir, dir = pcall(function() return ch.FillDirection end)
                if okDir and dir == Enum.FillDirection.Vertical then
                    return true
                end
            elseif ch:IsA("UIGridLayout") then
                return true
            end
        end
    end

    local okDesc, desc = pcall(function() return container:GetDescendants() end)
    if not okDesc or type(desc) ~= "table" then return false end
    for _, d in ipairs(desc) do
        if d ~= targetLabel and (d:IsA("TextLabel") or d:IsA("TextButton")) then
            local okV, vis = pcall(function() return d.Visible end)
            local okTr, tr = pcall(function() return d.TextTransparency end)
            local okT, t = pcall(function() return d.Text end)
            if okV and vis and (not okTr or tr < 0.85) and okT and type(t) == "string" then
                local trim = t:match("^%s*(.-)%s*$") or ""
                local low = string.lower(trim)
                if #trim >= 4
                    and low ~= "button"
                    and low ~= "label"
                    and not string.find(low, targetPhrase, 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

local function findToggleRowAndSiblings(targetLabel, targetPhrase)
    local row = targetLabel
    local cur = targetLabel.Parent
    for _ = 1, 3 do
        if not cur or not cur:IsA("GuiObject") then break end
        if isSectionListContainer(cur, targetLabel, targetPhrase) then break end
        local okAbs, absSz = pcall(function() return cur.AbsoluteSize end)
        if okAbs and absSz and absSz.Y > 120 then break end
        row = cur
        cur = cur.Parent
    end

    local objects = { row }
    local seen = { [row] = true }
    local okDesc, desc = pcall(function() return row:GetDescendants() end)
    if okDesc and type(desc) == "table" then
        for _, d in ipairs(desc) do
            if not seen[d] then
                seen[d] = true
                table.insert(objects, d)
            end
        end
    end

    if #objects <= 1 and targetLabel.Parent and targetLabel.Parent:IsA("GuiObject") then
        local okLP, lPos = pcall(function() return targetLabel.AbsolutePosition end)
        local okLS, lSz = pcall(function() return targetLabel.AbsoluteSize end)
        if okLP and okLS and lPos and lSz and lSz.Y > 0 then
            local lCenterY = lPos.Y + (lSz.Y * 0.5)
            local okSibs, sibs = pcall(function() return targetLabel.Parent:GetChildren() end)
            if okSibs and type(sibs) == "table" then
                for _, sib in ipairs(sibs) do
                    if sib ~= targetLabel and sib:IsA("GuiObject") and not seen[sib] then
                        local okSP, sPos = pcall(function() return sib.AbsolutePosition end)
                        local okSS, sSz = pcall(function() return sib.AbsoluteSize end)
                        if okSP and okSS and sPos and sSz and sSz.Y > 0 and sSz.Y <= 95 then
                            local sCenterY = sPos.Y + (sSz.Y * 0.5)
                            if math.abs(sCenterY - lCenterY) <= 22 then
                                seen[sib] = true
                                table.insert(objects, sib)
                                local okSD, sDesc = pcall(function() return sib:GetDescendants() end)
                                if okSD and type(sDesc) == "table" then
                                    for _, sd in ipairs(sDesc) do
                                        if not seen[sd] then
                                            seen[sd] = true
                                            table.insert(objects, sd)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return row, objects
end

local CHECK_SYMBOLS = {
    ["✓"] = true, ["✔"] = true, ["☑"] = true, ["√"] = true,
    ["x"] = true, ["X"] = true, ["v"] = true, ["V"] = true,
}

local function isToggleRowChecked(row, objects, labelObj)
    for _, obj in ipairs(objects) do
        if obj:IsA("BoolValue") then
            return obj.Value
        end
        for _, attr in ipairs({ "Checked", "Value", "State", "Enabled", "Toggled" }) do
            local okA, av = pcall(function() return obj:GetAttribute(attr) end)
            if okA and type(av) == "boolean" then return av end
        end
    end

    for _, d in ipairs(objects) do
        if d ~= labelObj and (d:IsA("TextLabel") or d:IsA("TextButton")) then
            local okV, vis = pcall(function() return d.Visible end)
            local okTr, tr = pcall(function() return d.TextTransparency end)
            local okTxt, txt = pcall(function() return d.Text end)
            if okV and vis and (not okTr or tr < 0.6) and hasNonZeroGuiSize(d) and okTxt and type(txt) == "string" then
                local trimmed = txt:match("^%s*(.-)%s*$") or ""
                if CHECK_SYMBOLS[trimmed] or string.find(trimmed, "\226\156", 1, true) then
                    return true
                end
                if #trimmed >= 2 and #trimmed <= 4 and string.byte(trimmed, 1) >= 128 then
                    return true
                end
            end
        end
    end

    for _, d in ipairs(objects) do
        if d ~= labelObj and (d:IsA("ImageLabel") or d:IsA("ImageButton")) then
            local okV, vis = pcall(function() return d.Visible end)
            local okTr, tr = pcall(function() return d.ImageTransparency end)
            local okImg, img = pcall(function() return d.Image end)
            local okSc, sc = pcall(function() return d.ScaleType end)
            local okCol, col = pcall(function() return d.ImageColor3 end)
            local isNineSlice = okSc and sc == Enum.ScaleType.Slice

            if okV and vis and (not okTr or tr < 0.6) and hasNonZeroGuiSize(d)
                and okImg and type(img) == "string" and img ~= "" and not isNineSlice then
                local lowName = string.lower(d.Name)
                local isBackgroundAsset = string.find(lowName, "bg", 1, true) ~= nil
                    or string.find(lowName, "back", 1, true) ~= nil
                    or string.find(lowName, "shadow", 1, true) ~= nil
                    or string.find(lowName, "stroke", 1, true) ~= nil
                    or string.find(lowName, "border", 1, true) ~= nil
                local isBright = okCol and col and ((col.R + col.G + col.B) >= 1.40)
                if isBright and not isBackgroundAsset then
                    return true
                end
            end
        end
    end

    return false
end

local function snapshotRowCheckState(objects)
    local parts = {}
    for _, d in ipairs(objects) do
        pcall(function()
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                table.insert(parts, d.Name .. ":T:" .. tostring(d.Visible) .. ":" .. tostring(d.Text) .. ":" .. string.format("%.1f", d.TextTransparency) .. ":" .. tostring(d.Size))
            elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
                table.insert(parts, d.Name .. ":I:" .. tostring(d.Visible) .. ":" .. tostring(d.Image) .. ":" .. string.format("%.1f", d.ImageTransparency) .. ":" .. tostring(d.ImageColor3) .. ":" .. tostring(d.Size))
            elseif d:IsA("BoolValue") then
                table.insert(parts, d.Name .. ":B:" .. tostring(d.Value))
            end
        end)
    end
    return table.concat(parts, "|")
end

local function describeRowObjects(row, objects)
    local parts = { "row=" .. row.ClassName .. "(" .. row.Name .. ")#" .. tostring(#objects) }
    for i = 1, math.min(#objects, 10) do
        local d = objects[i]
        pcall(function()
            if d:IsA("ImageLabel") or d:IsA("ImageButton") then
                local c = d.ImageColor3
                table.insert(parts, d.ClassName .. "(" .. d.Name .. ",v=" .. tostring(d.Visible) .. ",tr=" .. string.format("%.1f", d.ImageTransparency) .. ",rgb=" .. string.format("%.1f", c.R + c.G + c.B) .. ",img=" .. tostring(d.Image ~= "") .. ")")
            elseif d:IsA("TextLabel") or d:IsA("TextButton") then
                table.insert(parts, d.ClassName .. "(" .. d.Name .. ",v=" .. tostring(d.Visible) .. ",tr=" .. string.format("%.1f", d.TextTransparency) .. ",t=" .. tostring(d.Text):sub(1, 14) .. ")")
            elseif d:IsA("Frame") then
                table.insert(parts, "Frame(" .. d.Name .. ",v=" .. tostring(d.Visible) .. ")")
            end
        end)
    end
    return table.concat(parts, ";")
end

local function invokeConnectionList(conns, mode, arg1, arg2)
    local fired = false
    for _, c in ipairs(conns) do
        local ok = false
        if mode == "fn" then
            local okFn, fn = pcall(function() return c.Function end)
            if okFn and type(fn) == "function" then
                if arg1 ~= nil then
                    ok = pcall(fn, arg1, arg2)
                else
                    ok = pcall(fn)
                end
            end
        else
            if arg1 ~= nil then
                ok = pcall(function() c:Fire(arg1, arg2) end)
            else
                ok = pcall(function() c:Fire() end)
            end
        end
        if ok then fired = true end
    end
    return fired
end

local function makeFakeInput(inputType, inputState)
    return {
        UserInputType = inputType,
        UserInputState = inputState,
        Position = Vector3.new(0, 0, 0),
        Delta = Vector3.new(0, 0, 0),
        KeyCode = Enum.KeyCode.Unknown,
    }
end

-- Simple single-shot click helper for navigating to "Config" tab / "Movement" header
local function clickNavigationElement(targetLabel)
    if not targetLabel then return false end
    local clickables = {}
    local seen = {}
    local function push(obj)
        if obj and not seen[obj] and obj:IsA("GuiObject") then
            seen[obj] = true
            table.insert(clickables, obj)
        end
    end
    if targetLabel:IsA("GuiButton") then push(targetLabel) end
    if targetLabel.Parent and targetLabel.Parent:IsA("GuiButton") then push(targetLabel.Parent) end
    if targetLabel.Parent and targetLabel.Parent.Parent and targetLabel.Parent.Parent:IsA("GuiButton") then
        push(targetLabel.Parent.Parent)
    end
    push(targetLabel)
    if targetLabel.Parent and targetLabel.Parent:IsA("GuiObject") then push(targetLabel.Parent) end

    if getconnections then
        for _, obj in ipairs(clickables) do
            if obj:IsA("GuiButton") then
                for _, sigName in ipairs({ "MouseButton1Click", "Activated" }) do
                    local okSig, sig = pcall(function() return obj[sigName] end)
                    if okSig and sig then
                        local okC, conns = pcall(getconnections, sig)
                        if okC and type(conns) == "table" and #conns > 0 then
                            if invokeConnectionList(conns, "fire") or invokeConnectionList(conns, "fn") then
                                return true
                            end
                        end
                    end
                end
            end
            local okIn, inSig = pcall(function() return obj.InputBegan end)
            if okIn and inSig then
                local okC, conns = pcall(getconnections, inSig)
                if okC and type(conns) == "table" and #conns > 0 then
                    if invokeConnectionList(conns, "fn", makeFakeInput(Enum.UserInputType.MouseButton1, Enum.UserInputState.Begin), false) then
                        return true
                    end
                end
            end
        end
    end

    if firesignal then
        for _, obj in ipairs(clickables) do
            if obj:IsA("GuiButton") then
                for _, sigName in ipairs({ "MouseButton1Click", "Activated" }) do
                    local okSig, sig = pcall(function() return obj[sigName] end)
                    if okSig and sig and pcall(firesignal, sig) then
                        return true
                    end
                end
            end
        end
    end

    for _, obj in ipairs(clickables) do
        if sendNativeTap(obj) then
            return true
        end
    end

    return false
end

local function ensureConfigMovementVisible()
    local lbl = findToggleLabelLive("red cannon", false)
    if lbl and isEffectivelyVisibleOnScreen(lbl) then
        return true
    end

    -- Step 1: Click exact "Config" sidebar tab (never matches "Auto-Load Config" or "Delete Config")
    local cfgLbl = findToggleLabelLive("config", true)
    if cfgLbl then
        clickNavigationElement(cfgLbl)
        task.wait(0.45)
    end

    lbl = findToggleLabelLive("red cannon", false)
    if lbl and isEffectivelyVisibleOnScreen(lbl) then
        return true
    end

    -- Step 2: Expand exact "Movement" section header if collapsed
    local movLbl = findToggleLabelLive("movement", true)
    if movLbl then
        clickNavigationElement(movLbl)
        task.wait(0.45)
    end

    lbl = findToggleLabelLive("red cannon", false)
    return lbl ~= nil
end

local function tryFireElementSafely(guiObj, row, objects, targetLabel, desiredState, beforeSnap, triedLog)
    local function evaluateAndRevertIfUnsafe(fireActionFn, tag)
        table.insert(triedLog, tag)
        task.wait(0.45)
        if isToggleRowChecked(row, objects, targetLabel) == desiredState then
            return "matched"
        end
        if snapshotRowCheckState(objects) ~= beforeSnap then
            -- Visual changed without reaching desiredState -> immediately revert & lock!
            pcall(fireActionFn)
            task.wait(0.35)
            if isToggleRowChecked(row, objects, targetLabel) == desiredState then
                return "matched"
            end
            return "reverted"
        end
        return "none"
    end

    if getconnections then
        if guiObj:IsA("GuiButton") then
            for _, sigName in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down" }) do
                local okSig, sig = pcall(function() return guiObj[sigName] end)
                if okSig and sig then
                    local okC, conns = pcall(getconnections, sig)
                    if okC and type(conns) == "table" and #conns > 0 then
                        for _, mode in ipairs({ "fire", "fn" }) do
                            local function doClick()
                                local fired = invokeConnectionList(conns, mode)
                                if sigName == "MouseButton1Down" then
                                    local okUp, upSig = pcall(function() return guiObj.MouseButton1Up end)
                                    if okUp and upSig then
                                        local okCU, uConns = pcall(getconnections, upSig)
                                        if okCU and type(uConns) == "table" and #uConns > 0 then
                                            invokeConnectionList(uConns, mode)
                                        end
                                    end
                                end
                                return fired
                            end
                            if doClick() then
                                local res = evaluateAndRevertIfUnsafe(doClick, guiObj.ClassName .. "(" .. guiObj.Name .. ")@" .. sigName .. ":" .. mode)
                                if res ~= "none" then return res end
                            end
                        end
                    end
                end
            end
        end

        local okIn, inSig = pcall(function() return guiObj.InputBegan end)
        local okEnd, endSig = pcall(function() return guiObj.InputEnded end)
        local inConns, endConns = nil, nil
        if okIn and inSig then
            local okC, c = pcall(getconnections, inSig)
            if okC and type(c) == "table" and #c > 0 then inConns = c end
        end
        if okEnd and endSig then
            local okCE, c = pcall(getconnections, endSig)
            if okCE and type(c) == "table" and #c > 0 then endConns = c end
        end

        if inConns or endConns then
            for _, iType in ipairs({ Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch }) do
                for _, mode in ipairs({ "fn", "fire" }) do
                    local function doInput()
                        local fired = false
                        if inConns then
                            fired = invokeConnectionList(inConns, mode, makeFakeInput(iType, Enum.UserInputState.Begin), false) or fired
                        end
                        if endConns then
                            fired = invokeConnectionList(endConns, mode, makeFakeInput(iType, Enum.UserInputState.End), false) or fired
                        end
                        return fired
                    end
                    if doInput() then
                        local res = evaluateAndRevertIfUnsafe(doInput, guiObj.ClassName .. "(" .. guiObj.Name .. ")@Input_" .. iType.Name .. ":" .. mode)
                        if res ~= "none" then return res end
                    end
                end
            end
        end
    end

    if firesignal and guiObj:IsA("GuiButton") then
        for _, sigName in ipairs({ "MouseButton1Click", "Activated" }) do
            local okSig, sig = pcall(function() return guiObj[sigName] end)
            if okSig and sig then
                local function doFireSig()
                    return pcall(firesignal, sig)
                end
                if doFireSig() then
                    local res = evaluateAndRevertIfUnsafe(doFireSig, guiObj.ClassName .. "(" .. guiObj.Name .. ")@fs:" .. sigName)
                    if res ~= "none" then return res end
                end
            end
        end
    end

    -- 4. Native VirtualInputManager tap on visible checkbox/row (100% engine-level tap!)
    if isEffectivelyVisibleOnScreen(guiObj) then
        local function doVimTap()
            return sendNativeTap(guiObj)
        end
        if doVimTap() then
            local res = evaluateAndRevertIfUnsafe(doVimTap, guiObj.ClassName .. "(" .. guiObj.Name .. ")@VIM")
            if res ~= "none" then return res end
        end
    end

    return "none"
end

local autoClickLocks = {}

local function trySetToggleUI(searchPhrase, desiredState, allowNavigate)
    local targetLabel = findToggleLabelLive(searchPhrase, false)
    if (not targetLabel or not isEffectivelyVisibleOnScreen(targetLabel)) and allowNavigate then
        ensureConfigMovementVisible()
        targetLabel = findToggleLabelLive(searchPhrase, false)
    end
    if not targetLabel then return "not_found", "label_missing" end

    local row, objects = findToggleRowAndSiblings(targetLabel, searchPhrase)

    -- 1. Already in desired state -> NEVER click!
    if isToggleRowChecked(row, objects, targetLabel) == desiredState then
        return "already_ok", "already_" .. tostring(desiredState) .. "|" .. describeRowObjects(row, objects)
    end

    -- 2. Safety lock if an earlier click reverted
    if autoClickLocks[searchPhrase] then
        return "locked", "safety_locked|" .. describeRowObjects(row, objects)
    end

    -- 3. Collect clickable candidates in priority order (small checkbox square first!)
    local seen = {}
    local p1, p2, p3 = {}, {}, {}
    local function addCand(obj)
        if not obj or seen[obj] or not obj:IsA("GuiObject") then return end
        seen[obj] = true
        if obj:IsA("GuiButton") then
            local okSz, sz = pcall(function() return obj.AbsoluteSize end)
            if okSz and sz and sz.X > 0 and sz.X <= 95 and sz.Y > 0 and sz.Y <= 95 then
                table.insert(p1, obj)
            else
                table.insert(p2, obj)
            end
        elseif obj:IsA("Frame") or obj:IsA("ImageLabel") or obj:IsA("TextLabel") then
            table.insert(p3, obj)
        end
    end

    for _, ch in ipairs(objects) do
        if ch ~= targetLabel then addCand(ch) end
    end
    addCand(targetLabel)

    local candidates = {}
    for _, list in ipairs({ p1, p2, p3 }) do
        for _, item in ipairs(list) do table.insert(candidates, item) end
    end

    local beforeSnap = snapshotRowCheckState(objects)
    local triedLog = {}

    for _, cand in ipairs(candidates) do
        local res = tryFireElementSafely(cand, row, objects, targetLabel, desiredState, beforeSnap, triedLog)
        if res == "matched" then
            return "changed", "clicked:" .. table.concat(triedLog, ",") .. "|" .. describeRowObjects(row, objects)
        elseif res == "reverted" then
            autoClickLocks[searchPhrase] = true
            return "reverted", "auto_reverted:" .. table.concat(triedLog, ",") .. "|" .. describeRowObjects(row, objects)
        end
    end

    return "clicked_unverified", describeRowObjects(row, objects) .. "|tried=" .. table.concat(triedLog, ",")
end

local function ensureRedCannonEnabled()
    if not (CONFIG.AUTO_RED_CANNON or CONFIG.AUTO_DISABLE_JUMP_SHORTCUTS) or isReconnecting then return end
    task.spawn(function()
        local function markRcOn(isBootFlash)
            redCannonConfirmed = true
            redCannonShortCode = ""
            if fpsLockedTo15 then
                refreshSteadyPill()
            elseif isBootFlash then
                setStatus("A5.10: CANNON ON", Color3.fromRGB(22, 110, 68))
            end
        end

        local function runPass(passLabel, allowGC, allowNavigate)
            if CONFIG.AUTO_RED_CANNON then
                -- Step A: Instant zero-lag check on cached Atlas memory targets (works even on Home tab!)
                local cacheOk, cacheFlipped, cacheCount = enforceCachedRedCannonTargets()

                -- Step B: Check live UI (and auto-navigate Config -> Movement only if needed)
                local uiRes, detail = trySetToggleUI("red cannon", true, allowNavigate and not cacheOk)
                local uiConfirmed = (uiRes == "changed" or uiRes == "already_ok")

                -- Step C: If neither cache nor UI confirmed (or if we have 0 cached memory targets yet on an allowGC pass),
                -- run GC discovery so future 20s checks stay instant & work on Home tab!
                local gcOk, gcFlipped, gcCount = false, 0, 0
                if allowGC and ((not uiConfirmed and not cacheOk) or (#cachedRcEntries == 0)) then
                    gcOk, gcFlipped, gcCount = discoverAndEnableRedCannonInEnvAndGC(true)
                    -- If GC flipped an off flag while UI was visible, re-check UI state too
                    if gcFlipped > 0 and uiRes == "clicked_unverified" then
                        uiRes, detail = trySetToggleUI("red cannon", true, false)
                        uiConfirmed = (uiRes == "changed" or uiRes == "already_ok")
                    end
                end

                local info = passLabel
                    .. ":ui=" .. tostring(uiRes)
                    .. ":cache=" .. tostring(cacheCount) .. "(f=" .. tostring(cacheFlipped) .. ")"
                    .. ":gc=" .. tostring(gcCount) .. "(f=" .. tostring(gcFlipped) .. ")"
                    .. ":wsPatched=" .. tostring(workspacePatchedCount)
                    .. "|" .. tostring(detail)
                writeCannonDebug(info)

                local uiSawUnchecked = (uiRes ~= "not_found" and not uiConfirmed)
                local effectiveOn = uiConfirmed or (not uiSawUnchecked and (cacheOk or gcOk))
                if effectiveOn then
                    markRcOn(uiRes == "changed" or cacheFlipped > 0 or gcFlipped > 0)
                else
                    redCannonConfirmed = false
                    if uiRes == "not_found" then
                        redCannonShortCode = "NF"
                    elseif uiRes == "locked" or uiRes == "reverted" then
                        redCannonShortCode = "LK"
                    else
                        redCannonShortCode = "UV"
                    end
                    if fpsLockedTo15 then
                        refreshSteadyPill()
                    end
                end
            end

            -- Optional Jump Shortcuts override (OFF by default so Jump Shortcuts stays ON)
            if CONFIG.AUTO_DISABLE_JUMP_SHORTCUTS and not isReconnecting then
                trySetToggleUI("jump shortcuts", false, allowNavigate)
            end
        end

        -- Fast boot passes at +6s, +16s, +30s, +50s (fixes 4-minute wait AND catches late Auto-Load Config overwrites!)
        local bootSchedule = {
            { waitSec = 6,  gc = true,  nav = false, name = "boot1" },
            { waitSec = 10, gc = true,  nav = false, name = "boot2" },
            { waitSec = 14, gc = true,  nav = true,  name = "boot3" },
            { waitSec = 20, gc = true,  nav = false, name = "boot4" },
        }
        for _, step in ipairs(bootSchedule) do
            task.wait(step.waitSec)
            if isReconnecting then return end
            runPass(step.name, step.gc, step.nav)
        end

        -- Continuous Always-Check watcher every 20s all session (zero-lag via cachedRcEntries; keeps RC+ even on Home tab!)
        local interval = CONFIG.RED_CANNON_CHECK_SEC or 0
        if interval <= 0 then return end

        local cycle = 0
        while not isReconnecting do
            task.wait(interval)
            if isReconnecting then return end
            cycle = cycle + 1
            local needRediscovery = (#cachedRcEntries == 0) and ((cycle % 3) == 1)
            local needNav = (not redCannonConfirmed) and (cycle <= 2)
            runPass("watch" .. tostring(cycle), needRediscovery, needNav)
        end
    end)
end

-- Layer 1 runs BEFORE Atlas executes so saved configs already have Red Cannon ON (Jump Shortcuts untouched)
patchAtlasWorkspaceConfigs()

local remaining = netDelay - (os.clock() - bootStart)
if remaining > 0 then
    if prevRejoinTag == "NONE" then
        setStatus("A5.10: WAIT " .. tostring(math.ceil(remaining)) .. "s")
    end
    task.wait(remaining)
end
if isReconnecting then return end

local guiBaseline = snapshotGUIs()
local initPos, initHoney, initPollen = sampleBotActivity()
local cacheTriedAndFailed = false
local backoffSchedule = { 10, 15, 20, 25, 25 }

for attempt = 1, CONFIG.MAX_LOAD_ATTEMPTS do
    if isReconnecting then return end

    if attempt > 1 then
        local preState = checkAtlasState(guiBaseline)
        if preState == "full" or hasBotActivityChanged(initPos, initHoney, initPollen) then
            atlasLoaded = true
            break
        elseif preState == "home_only" then
            setStatus("A5.10: HOME ONLY", Color3.fromRGB(160, 75, 20))
            triggerReconnect("Atlas partial load: Home tab only (missing Farming/Combat)", "RJ:HOME")
            return
        end
    end

    local chunk = nil
    local usedCacheThisTry = false

    setStatus("A5.10: LOAD " .. tostring(attempt) .. "/" .. tostring(CONFIG.MAX_LOAD_ATTEMPTS))
    local okNet, source = httpGetWithTimeout(CONFIG.ATLAS_URL, 15)
    if okNet then
        chunk = validateLua(source)
        if chunk then
            writeCache(source)
        end
    end

    if not chunk and not cacheTriedAndFailed then
        local fallbackSrc = readCache()
        if fallbackSrc then
            chunk = validateLua(fallbackSrc)
            if chunk then
                usedCacheThisTry = true
                setStatus("A5.10: CACHE " .. tostring(attempt))
            end
        end
    end

    if chunk then
        task.spawn(function()
            xpcall(chunk, function() end)
        end)

        local maxWait = (attempt == 1) and 42 or 30
        local shellSeenAt = 0
        local sawShell = false
        local pollStart = os.clock()

        while (not sawShell and (os.clock() - pollStart) < maxWait)
            or (sawShell and (os.clock() - shellSeenAt) < CONFIG.SIDEBAR_WAIT_SEC) do
            if isReconnecting then return end
            task.wait(2)

            local state = checkAtlasState(guiBaseline)
            if state == "full" or (sawShell and hasBotActivityChanged(initPos, initHoney, initPollen)) then
                atlasLoaded = true
                break
            elseif state == "home_only" and not sawShell then
                sawShell = true
                shellSeenAt = os.clock()
                setStatus("A5.10: TABS WAIT", Color3.fromRGB(135, 95, 20))
            end
        end

        if atlasLoaded then
            break
        elseif sawShell then
            if usedCacheThisTry then clearCache() end
            setStatus("A5.10: HOME ONLY", Color3.fromRGB(160, 75, 20))
            triggerReconnect("Atlas stuck on Home-only after " .. tostring(CONFIG.SIDEBAR_WAIT_SEC) .. "s", "RJ:HOME")
            return
        elseif usedCacheThisTry then
            cacheTriedAndFailed = true
            clearCache()
        end
    end

    if attempt < CONFIG.MAX_LOAD_ATTEMPTS then
        local waitGap = backoffSchedule[attempt] or 20
        setStatus("A5.10: RETRY " .. tostring(waitGap) .. "s")
        task.wait(waitGap)
    end
end

if not atlasLoaded then
    triggerReconnect("Atlas failed to open after " .. tostring(CONFIG.MAX_LOAD_ATTEMPTS) .. " attempts", "RJ:LOAD")
    return
end

-- Release LOADER_PROG.lua handshake & start Auto "Use Red Cannon" verifier
env.ATLAS_BOOT_READY = true
clearSessionLockStreak()
ensureRedCannonEnabled()
setStatus((prevRejoinTag ~= "NONE") and ("A5.10: P=" .. prevRejoinTag) or "A5.10: SETTLE", Color3.fromRGB(28, 86, 118))

task.spawn(function()
    task.wait(CONFIG.SETTLE_BEFORE_15FPS)
    if isReconnecting then return end
    fpsLockedTo15 = true
    applyFPS(CONFIG.FPS_CAP)
    if CONFIG.DISABLE_3D_ON_SETTLE then
        set3DRendering(false)
    end
    refreshSteadyPill()

    while not isReconnecting do
        task.wait(30)
        if not isReconnecting and not isNudging then
            applyFPS(CONFIG.FPS_CAP)
        end
    end
end)

-- ==========================================
-- PHASE 5: DEFERRED SAFE POTATO MODE (STARTS AFTER SETTLE)
-- ==========================================
task.spawn(function()
    task.wait(5)
    if isReconnecting then return end
    applyCoreGuiHide()
end)

if CONFIG.SHIFT_HONEY_BAR then
    task.spawn(function()
        task.wait(4)
        pcall(function()
            for _, obj in ipairs(playerGui:GetDescendants()) do
                if obj:IsA("TextLabel") and obj.Text == "Pollen" then
                    local bar = obj.Parent and obj.Parent.Parent
                    if bar and bar:IsA("GuiObject") and not bar:GetAttribute("HoneyShifted") then
                        bar:SetAttribute("HoneyShifted", true)
                        bar.Position = UDim2.new(
                            bar.Position.X.Scale,
                            bar.Position.X.Offset + CONFIG.HONEY_OFFSET_X,
                            bar.Position.Y.Scale,
                            bar.Position.Y.Offset
                        )
                        local uiScale = bar:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
                        uiScale.Scale = 0.88
                        uiScale.Parent = bar
                    end
                    break
                end
            end
        end)
    end)
end

if CONFIG.SKY_CAMERA_CULL then
    task.spawn(function()
        task.wait(CONFIG.SETTLE_BEFORE_15FPS + 2)
        while not isReconnecting do
            pcall(function()
                local cam = workspace.CurrentCamera
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if cam and hrp then
                    cam.CameraType = Enum.CameraType.Scriptable
                    cam.FieldOfView = CONFIG.CAMERA_FOV
                    cam.Focus = CFrame.new(hrp.Position)
                    cam.CFrame = CFrame.new(
                        hrp.Position + Vector3.new(0, 6, 0),
                        hrp.Position + Vector3.new(0, 500, 0)
                    )
                end
            end)
            task.wait(2)
        end
    end)
end

local function hideOtherCharacter(char)
    task.defer(function()
        for _, obj in ipairs(char:GetDescendants()) do
            pcall(function()
                if obj:IsA("BasePart") then
                    obj.LocalTransparencyModifier = 1
                    obj.CastShadow = false
                elseif obj:IsA("Decal") or obj:IsA("Texture") then
                    obj.Transparency = 1
                elseif obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") then
                    obj:Destroy()
                elseif obj:IsA("BillboardGui") then
                    obj.Enabled = false
                end
            end)
        end
    end)
end

local function watchPlayer(plr)
    if plr == LocalPlayer then return end
    if plr.Character then hideOtherCharacter(plr.Character) end
    plr.CharacterAdded:Connect(hideOtherCharacter)
end

for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
Players.PlayerAdded:Connect(watchPlayer)

local function cullBeeObject(obj)
    pcall(function()
        if obj:IsA("BasePart") then
            obj.LocalTransparencyModifier = 1
            obj.CastShadow = false
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            obj.Transparency = 1
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("BillboardGui") then
            obj.Enabled = false
        elseif obj:IsA("Sound") then
            obj.Volume = 0
            obj.Playing = false
        end
    end)
end

local function cullParticleTree(root)
    task.defer(function()
        local function hit(o)
            pcall(function()
                if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("BillboardGui") then
                    o.Enabled = false
                elseif o:IsA("Sound") then
                    o.Volume = 0
                    o.Playing = false
                end
            end)
        end
        hit(root)
        for _, d in ipairs(root:GetDescendants()) do
            hit(d)
        end
    end)
end

local particlesHooked = false
local beesHooked = false
local beesmasLiveHooked = false
local hookedCameraRef = nil
local collectiblesFolderRef = nil

-- O(1) lookup table so DescendantAdded ignores 98% of instances in nanoseconds
local FAST_VFX_CLASS_ACTION = {
    ParticleEmitter = "disable",
    Trail           = "disable",
    Beam            = "disable",
    Fire            = "disable",
    Smoke           = "disable",
    Sparkles        = "disable",
    PointLight      = "disable",
    SpotLight       = "disable",
    SurfaceLight    = "disable",
    Explosion       = "hide",
    Sound           = "mute",
}

local function killDynamicBeesmasVfx(obj)
    local action = FAST_VFX_CLASS_ACTION[obj.ClassName]
    if not action then return end
    if collectiblesFolderRef and collectiblesFolderRef.Parent then
        local okIn, inColl = pcall(function() return obj:IsDescendantOf(collectiblesFolderRef) end)
        if okIn and inColl then return end
    end
    task.defer(function()
        pcall(function()
            if action == "disable" then
                obj.Enabled = false
            elseif action == "hide" then
                obj.Visible = false
            elseif action == "mute" then
                obj.Volume = 0
                obj.Playing = false
            end
        end)
    end)
end

local function hookTargetedFolders()
    if not (collectiblesFolderRef and collectiblesFolderRef.Parent) then
        collectiblesFolderRef = workspace:FindFirstChild("Collectibles")
    end

    local function hookActiveCamera()
        if not CONFIG.BEESMAS_ANTI_LAG then return end
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam and cam ~= hookedCameraRef then
                hookedCameraRef = cam
                for _, d in ipairs(cam:GetDescendants()) do
                    killDynamicBeesmasVfx(d)
                end
                cam.DescendantAdded:Connect(killDynamicBeesmasVfx)
            end
        end)
    end

    if CONFIG.BEESMAS_ANTI_LAG then
        if not beesmasLiveHooked then
            beesmasLiveHooked = true
            pcall(function()
                workspace.DescendantAdded:Connect(killDynamicBeesmasVfx)
            end)
            pcall(function()
                workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookActiveCamera)
            end)
        end
        hookActiveCamera()
    end
    local pFolder = workspace:FindFirstChild("Particles")
    if pFolder and not particlesHooked then
        particlesHooked = true
        for _, c in ipairs(pFolder:GetChildren()) do
            cullParticleTree(c)
        end
        pFolder.ChildAdded:Connect(cullParticleTree)
    end

    if CONFIG.HIDE_BEES then
        local bFolder = workspace:FindFirstChild("Bees")
        if bFolder and not beesHooked then
            beesHooked = true
            for _, d in ipairs(bFolder:GetDescendants()) do
                cullBeeObject(d)
            end
            bFolder.ChildAdded:Connect(function(bee)
                task.defer(function()
                    cullBeeObject(bee)
                    for _, d in ipairs(bee:GetDescendants()) do
                        cullBeeObject(d)
                    end
                end)
            end)
        end
    end
end

local PROTECTED_TOP = {
    Collectibles  = true,
    FlowerZones   = true,
    Flowers       = true,
    HivePlatforms = true,
    Honeycombs    = true,
    Toys          = true,
    NPCs          = true,
    Monsters      = true,
    Gates         = true,
}

local function getTopWorkspaceAncestor(obj)
    local cur = obj
    while cur and cur.Parent and cur.Parent ~= workspace do
        cur = cur.Parent
    end
    return cur
end

local function stripWorkspaceObject(obj)
    local top = getTopWorkspaceAncestor(obj)
    local topName = top and top.Name or ""
    if topName == "Collectibles" then return end

    local isLocalChar = (LocalPlayer.Character ~= nil and top == LocalPlayer.Character)
    local isProtected = isLocalChar or PROTECTED_TOP[topName] == true

    pcall(function()
        if obj:IsA("BasePart") then
            obj.Material = Enum.Material.SmoothPlastic
            obj.Reflectance = 0
            obj.CastShadow = false
            -- Isolate restricted MeshPart properties so they NEVER abort LocalTransparencyModifier!
            if obj:IsA("MeshPart") then
                pcall(function() obj.TextureID = "" end)
                pcall(function() obj.RenderFidelity = Enum.RenderFidelity.Performance end)
            end
            if not isProtected and not obj.CanCollide then
                obj.LocalTransparencyModifier = 1
            end
        elseif (obj:IsA("Decal") or obj:IsA("Texture")) and not isProtected then
            obj.Transparency = 1
            obj.Texture = ""
        elseif obj:IsA("SpecialMesh") then
            pcall(function() obj.TextureId = "" end)
        elseif obj:IsA("SurfaceAppearance") or obj:IsA("Shirt") or obj:IsA("Pants")
            or obj:IsA("ShirtGraphic") or obj:IsA("CharacterMesh") then
            obj:Destroy()
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
            or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
            obj.Enabled = false
        elseif obj:IsA("Explosion") then
            obj.Visible = false
        elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
            obj.Enabled = false
        elseif obj:IsA("Sound") then
            obj.Volume = 0
            obj.Playing = false
        elseif obj:IsA("BillboardGui") and topName == "Particles" then
            obj.Enabled = false
        elseif obj:IsA("Accessory") and not isLocalChar then
            obj:Destroy()
        end
    end)
end

task.spawn(function()
    task.wait(CONFIG.SETTLE_BEFORE_15FPS + 3)
    if isReconnecting then return end
    hookTargetedFolders()

    local all = workspace:GetDescendants()
    local sliceStart = os.clock()
    for i = 1, #all do
        if isReconnecting then return end
        stripWorkspaceObject(all[i])
        if (os.clock() - sliceStart) > 0.004 then
            task.wait(0.08)
            sliceStart = os.clock()
        end
    end
end)

-- ==========================================
-- PHASE 6: LIVE RAM + RC BADGE + SMART ANTI-STUCK RESCUE (ZERO-TWEEN, ZERO-REJOIN)
-- ==========================================
local function sampleMoveOrJumpIntent()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local active = false
    pcall(function()
        if hum.MoveDirection.Magnitude > 0.08 then
            active = true
        elseif hum.Jump then
            active = true
        else
            local st = hum:GetState()
            if st == Enum.HumanoidStateType.Jumping
                or st == Enum.HumanoidStateType.Freefall
                or st == Enum.HumanoidStateType.Climbing then
                active = true
            end
        end
    end)
    return active
end

local function performSafePhysicsNudge()
    -- Legit non-tween unstick: briefly raise FPS to 45 for clean Roblox jump physics, hop & sidestep
    isNudging = true
    setStatus("A5.10: NUDGE", Color3.fromRGB(38, 102, 138))
    applyFPS(45)
    pcall(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 then
            local backDir = -hrp.CFrame.LookVector
            local sideSign = (math.random(0, 1) == 0) and -1 or 1
            local nudgeDir = Vector3.new(
                backDir.X + (hrp.CFrame.RightVector.X * sideSign * 0.7),
                0,
                backDir.Z + (hrp.CFrame.RightVector.Z * sideSign * 0.7)
            )
            if nudgeDir.Magnitude > 0.01 then
                nudgeDir = nudgeDir.Unit
            end
            hum.Jump = true
            hum:Move(nudgeDir, false)
            task.wait(0.8)
            hum.Jump = true
            hum:Move(nudgeDir, false)
            task.wait(0.8)
            hum:Move(Vector3.new(0, 0, 0), false)
        end
    end)
    task.wait(2)
    isNudging = false
    if not isReconnecting and fpsLockedTo15 then
        applyFPS(CONFIG.FPS_CAP)
        refreshSteadyPill()
    end
end

local function performSafeHiveReset()
    -- Standard Roblox Character Reset (same as R -> Enter in BSS): respawns cleanly at hive with ZERO rejoin!
    setStatus("A5.10: UNSTUCK", Color3.fromRGB(165, 92, 20))
    pcall(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            hum.Health = 0
        end
    end)
    task.wait(6)
    if not isReconnecting and fpsLockedTo15 then
        refreshSteadyPill()
    end
end

task.spawn(function()
    local sessionStart = os.clock()
    local maxSessionSec = (CONFIG.MAX_SESSION_MINS > 0)
        and ((CONFIG.MAX_SESSION_MINS + (userSlot * 2)) * 60)
        or 0

    if CONFIG.FIRST_FARM_TIMEOUT > 0 then
        local basePos, baseHoney, basePollen = sampleBotActivity()
        local farmConfirmed = false
        local gateStart = os.clock()
        while not isReconnecting and (os.clock() - gateStart) < CONFIG.FIRST_FARM_TIMEOUT do
            task.wait(15)
            if hasBotActivityChanged(basePos, baseHoney, basePollen) then
                farmConfirmed = true
                break
            end
        end
        if isReconnecting then return end
        if not farmConfirmed then
            setStatus("A5.10: NO FARM!", Color3.fromRGB(160, 75, 20))
            triggerReconnect("First-farm timeout", "RJ:NOFARM")
            return
        end
    end

    local highRamStrikes = 0
    local stuckSeconds = 0
    local nudgedThisStuck = false
    local sawWalkOrJumpThisStuck = false
    local tickCount = 0
    local anchorPos, lastHoney, lastPollen = sampleBotActivity()

    while not isReconnecting do
        -- Sample walk/jump intent 3x during each 15s cycle so intermittent MoveTo pulses are always caught
        for _ = 1, 3 do
            task.wait(5)
            if isReconnecting then return end
            if sampleMoveOrJumpIntent() then
                sawWalkOrJumpThisStuck = true
            end
        end

        tickCount = tickCount + 1
        if (tickCount % 2) == 0 then
            hookTargetedFolders()

            if maxSessionSec > 0 and (os.clock() - sessionStart) >= maxSessionSec then
                triggerReconnect("Scheduled memory-flush rejoin", "RJ:FLUSH")
                return
            end

            local okMem, memMb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
            if okMem and type(memMb) == "number" then
                lastMemMb = math.floor(memMb)
                if fpsLockedTo15 and not isReconnecting then
                    refreshSteadyPill()
                end
                if CONFIG.BEESMAS_ANTI_LAG then
                    pcall(function()
                        Lighting.GlobalShadows = false
                        Lighting.FogEnd = 9e9
                    end)
                end
                if CONFIG.MAX_RAM_MB > 0 then
                    if memMb >= CONFIG.MAX_RAM_MB then
                        highRamStrikes = highRamStrikes + 1
                        if highRamStrikes >= 3 then
                            triggerReconnect("RAM ceiling reached: " .. tostring(lastMemMb) .. "MB", "RJ:RAM")
                            return
                        end
                    else
                        highRamStrikes = 0
                    end
                end
            end
        end

        if CONFIG.ANTI_STUCK_ENABLED or CONFIG.STUCK_TIMEOUT > 0 then
            local curPos, curHoney, curPollen = sampleBotActivity()
            if curPos and curHoney ~= nil and curPollen ~= nil then
                if anchorPos ~= nil then
                    -- Measure HORIZONTAL XZ distance so jumping up-and-down on a ledge still counts as stuck!
                    local dx = curPos.X - anchorPos.X
                    local dz = curPos.Z - anchorPos.Z
                    local horizMoved = math.sqrt((dx * dx) + (dz * dz))

                    if horizMoved < 7 and curHoney == lastHoney and curPollen == lastPollen then
                        stuckSeconds = stuckSeconds + 15
                    else
                        stuckSeconds = 0
                        nudgedThisStuck = false
                        sawWalkOrJumpThisStuck = false
                        anchorPos = curPos
                    end
                else
                    anchorPos = curPos
                end

                lastHoney = curHoney
                lastPollen = curPollen

                -- Smart Anti-Stuck Rescue: only fires when bot was actively trying to walk/jump (never resets idle bots!)
                if CONFIG.ANTI_STUCK_ENABLED and sawWalkOrJumpThisStuck then
                    local nudgeSec = CONFIG.ANTI_STUCK_NUDGE_SEC or 45
                    local resetSec = CONFIG.ANTI_STUCK_RESET_SEC or 105
                    if nudgeSec > 0 and not nudgedThisStuck and stuckSeconds >= nudgeSec then
                        nudgedThisStuck = true
                        performSafePhysicsNudge()
                    elseif resetSec > 0 and stuckSeconds >= resetSec then
                        stuckSeconds = 0
                        nudgedThisStuck = false
                        sawWalkOrJumpThisStuck = false
                        performSafeHiveReset()
                        anchorPos, lastHoney, lastPollen = sampleBotActivity()
                    end
                end

                if CONFIG.STUCK_TIMEOUT > 0 and stuckSeconds >= CONFIG.STUCK_TIMEOUT then
                    triggerReconnect("Watchdog: Bot frozen for " .. tostring(stuckSeconds) .. "s", "RJ:STUCK")
                    return
                end
            end
        end
    end
end)
