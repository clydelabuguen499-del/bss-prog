-- ==========================================
-- ATLAS MAX-STABILITY v5.0 (AUTO RED CANNON + SAFE SMALL SERVER + ZERO-FALSE-REJOIN)
-- NEW IN v5.0:
--   + AUTO_RED_CANNON = true: automatically enables "Use Red Cannon" on all 49 bots every boot/rejoin!
--     * Layer 1: Safely patches existing Atlas Workspace JSON configs (false -> true) before boot
--     * Layer 2: Checks global Atlas Toggles/Flags tables if exposed in getgenv() / _G
--     * Layer 3: Live Atlas UI auto-checker at +4s, +14s, +28s (never unchecks if already ON)
--   + Keeps all v4.9 fixes (Safe Auto Small Server w/ 180s cooldown, 60fps boot boost,
--     official GitHub Releases safe 1.0, 105s Session-Locked cooldown, zero false rejoins)
-- ==========================================
local CONFIG = {
    PLACE_ID            = 1537690962,
    AUTO_SMALL_SERVER   = true,  -- ON: hops once if > MAX_PLAYERS, then 180s cooldown stops loops
    MAX_PLAYERS         = 3,     -- Stay if <= 3 players total
    HOP_COOLDOWN_SEC    = 180,   -- Min seconds between server hops (prevents chain-hops & Session Locked)
    AUTO_RECONNECT      = true,  -- Auto-rejoin ONLY on true disconnect/kick or true Home-only fail
    RECONNECT_DELAY     = 12,    -- Base seconds before rejoin (+0-5s random)
    SESSION_LOCK_DELAY  = 105,   -- Cooldown on BSS 'Session locked' so save file unlocks
    BOOT_FPS_CAP        = 60,    -- Full speed during Atlas 15s catalogue/config boot
    FPS_CAP             = 15,    -- Locked 15 FPS after Atlas settles (3D always ON)
    SETTLE_BEFORE_15FPS = 12,    -- Seconds at 60 FPS after Atlas opens so config/hive claim finish
    HIDE_CHAT_GUI       = true,  -- Hides Chat/Emotes/PlayerList/Backpack
    SHIFT_HONEY_BAR     = true,  -- Shifts Honey/Pollen bar right
    AUTO_RED_CANNON     = true,  -- Auto-enables 'Use Red Cannon' in Atlas after every rejoin
    HONEY_OFFSET_X      = 75,

    -- GPU & Memory Reducers (3D stays ON, normal visible map)
    SKY_CAMERA_CULL     = false, -- Keep false so map/bot stay visible
    CAMERA_FOV          = 5,     -- Used only if SKY_CAMERA_CULL = true
    HIDE_BEES           = true,  -- Hides bee meshes/wings via LocalTransparencyModifier
    MAX_RAM_MB          = 0,     -- OFF by default (check live MB on green pill first)
    MAX_SESSION_MINS    = 240,   -- Staggered 4h memory-flush rejoin (0 = off)

    -- Official Safe 1.0 Loader & Gentle Watchdogs (No False Rejoins)
    ATLAS_URL           = "https://github.com/chris12089/atlasbss/releases/latest/download/script.lua",
    CACHE_FILE          = "atlas_cache_v50.lua",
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
local _loadDeadline = os.clock() + 25
while not game:IsLoaded() and os.clock() < _loadDeadline do
    local okErr, errMsg = pcall(function() return _earlyGui:GetErrorMessage() end)
    if okErr and type(errMsg) == "string" and errMsg ~= "" then break end
    task.wait(0.5)
end
if game.PlaceId ~= CONFIG.PLACE_ID then return end

local env = (getgenv and getgenv()) or _G
if env.ATLAS_MAX_V50 then return end
env.ATLAS_MAX_V50 = true
env.ATLAS_BOOT_READY = false

-- Wipe stale cache files from older versions
if delfile and isfile then
    for _, oldFile in ipairs({
        "atlas_cache_v4.lua", "atlas_cache_v4_ts.txt",
        "atlas_cache_v43.lua", "atlas_cache_v44.lua",
        "atlas_cache_v45.lua", "atlas_cache_v46.lua", "atlas_cache_v47.lua", "atlas_cache_v48.lua", "atlas_cache_v49.lua",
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

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait(0.2)
    LocalPlayer = Players.LocalPlayer
end

-- Read & clear previous rejoin reason (tells you if atlas_master or something else caused the last rejoin)
local prevRejoinTag = "NONE"
if isfile and readfile then
    pcall(function()
        if isfile(CONFIG.LAST_REJOIN_FILE) then
            local raw = readfile(CONFIG.LAST_REJOIN_FILE)
            if type(raw) == "string" and raw ~= "" then
                local tag = raw:match("^([^\n\r|]+)")
                if tag and tag ~= "" then
                    prevRejoinTag = tag
                end
            end
            if delfile then
                pcall(delfile, CONFIG.LAST_REJOIN_FILE)
            end
        end
    end)
end

local function logRejoinReason(tag, reason)
    if not writefile then return end
    pcall(writefile, CONFIG.LAST_REJOIN_FILE, tostring(tag) .. "|" .. tostring(reason or "") .. "|" .. tostring(os.time()))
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
local statusLabel        = nil
local lastStatusText     = (prevRejoinTag ~= "NONE") and ("A5.0: P=" .. prevRejoinTag) or "A5.0: BOOT"
local lastStatusColor    = (prevRejoinTag ~= "NONE") and Color3.fromRGB(115, 72, 24) or Color3.fromRGB(24, 28, 34)

-- Deterministic 49-bot stagger derived from UserId
local userSlot = (tonumber(LocalPlayer.UserId) or 1) % 49
local hopDelay = 10 + (userSlot % 10) * 2 + math.random(0, 2)
local netDelay = tonumber(env.ATLAS_START_DELAY) or (4 + (userSlot % 10) * 3 + math.random(0, 2))

-- ==========================================
-- HELPERS: STATUS PILL, FPS CAP, TIMEOUT HTTP, CACHE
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

local function buildStatusPill(pGui)
    if not pGui then return end
    pcall(function()
        local oldGui = pGui:FindFirstChild("AtlasV4Status")
        if oldGui then oldGui:Destroy() end

        local gui = Instance.new("ScreenGui")
        gui.Name = "AtlasV4Status"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 999
        gui.Parent = pGui

        local lbl = Instance.new("TextLabel")
        lbl.Name = "StatusPill"
        lbl.Size = UDim2.new(0, 142, 0, 18)
        lbl.Position = UDim2.new(1, -150, 0, 114) -- Cleanly below PROG HUD on Redfinger & EysClone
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

        statusLabel = lbl
    end)
end

task.spawn(function()
    local pGui = LocalPlayer:WaitForChild("PlayerGui", 30)
    if pGui and not statusLabel then
        buildStatusPill(pGui)
    end
end)

local function applyFPS(target)
    if setfpscap then
        pcall(setfpscap, target)
    end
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

-- Auto-Reconnect (ONLY triggers on verified real errors / kicks)
local function triggerReconnect(reason, shortTag)
    if not CONFIG.AUTO_RECONNECT or isReconnecting then return end
    isReconnecting = true
    teleportMode = "reconnect"
    local tag = shortTag or "REJOIN"
    logRejoinReason(tag, reason)
    setStatus("A5.0: " .. tostring(tag), Color3.fromRGB(130, 35, 35))

    task.spawn(function()
        local lowerMsg = string.lower(tostring(reason or ""))
        if string.find(lowerMsg, "session lock", 1, true)
            or string.find(lowerMsg, "player file", 1, true)
            or string.find(lowerMsg, "few minutes", 1, true) then
            local lockWait = (CONFIG.SESSION_LOCK_DELAY or 105) + math.random(0, 15)
            setStatus("A5.0: LOCK " .. tostring(lockWait) .. "s", Color3.fromRGB(145, 70, 20))
            task.wait(lockWait)
        elseif string.find(lowerMsg, "273", 1, true) or string.find(lowerMsg, "same account", 1, true) then
            task.wait(25)
        end

        while isReconnecting do
            local waitTime = CONFIG.RECONNECT_DELAY + math.random(0, 5)
            if lastTeleportResult == Enum.TeleportResult.Flooded then
                waitTime = waitTime + 15
            end
            task.wait(waitTime)

            reconnectFailed = false
            lastTeleportResult = nil

            pcall(function()
                TeleportService:Teleport(CONFIG.PLACE_ID, LocalPlayer)
            end)

            for _ = 1, 15 do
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

local function isRealDisconnectError(msg)
    local okCode, code = pcall(function() return GuiService:GetErrorCode() end)
    if okCode and code ~= nil and code ~= Enum.ConnectionError.OK then
        return true
    end
    local l = string.lower(tostring(msg or ""))
    if l == "" then return false end
    local keywords = {
        "disconnected", "kicked", "session lock", "player file", "same account",
        "internet", "connection", "lost", "idle", "20 minutes",
        "267", "268", "273", "277", "278", "279", "288", "291", "292", "529",
    }
    for _, kw in ipairs(keywords) do
        if string.find(l, kw, 1, true) then
            return true
        end
    end
    return false
end

if CONFIG.AUTO_RECONNECT then
    pcall(function()
        GuiService.ErrorMessageChanged:Connect(function(msg)
            if type(msg) == "string" and msg ~= "" and isRealDisconnectError(msg) then
                triggerReconnect(msg, "RJ:ERR")
            end
        end)
        local existingErr = GuiService:GetErrorMessage()
        if type(existingErr) == "string" and existingErr ~= "" and isRealDisconnectError(existingErr) then
            triggerReconnect(existingErr, "RJ:ERR")
        end
    end)

    task.spawn(function()
        local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
        if not ok or not coreGui then return end

        local promptGui = coreGui:WaitForChild("RobloxPromptGui", 15)
        local overlay = promptGui and promptGui:WaitForChild("promptOverlay", 15)
        if not overlay then return end

        local function handleOverlayChild(child)
            if child.Name == "ErrorPrompt" then
                task.wait(0.6)
                if not child.Parent then return end
                local isVis = true
                pcall(function()
                    if promptGui:IsA("ScreenGui") and not promptGui.Enabled then isVis = false end
                    if overlay:IsA("GuiObject") and not overlay.Visible then isVis = false end
                    if child:IsA("GuiObject") and not child.Visible then isVis = false end
                end)
                local txt = extractPromptText(child)
                if isVis and isRealDisconnectError(txt) then
                    triggerReconnect(txt, "RJ:ERR")
                end
            end
        end

        local existing = overlay:FindFirstChild("ErrorPrompt")
        if existing then handleOverlayChild(existing) end
        overlay.ChildAdded:Connect(handleOverlayChild)
    end)
end

-- Instant, Zero-Loop Graphics & Legacy Lighting (keeps Sky intact)
if CONFIG.HIDE_CHAT_GUI then
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end)
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false) end)
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
    pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
end

pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)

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
-- PHASE 2: SAFE AUTO SMALL-SERVER HOP (1-HOP COOLDOWN + SAVE-FILE GUARD)
-- ==========================================
local function isHopOnCooldown()
    if not (CONFIG.HOP_COOLDOWN_SEC and CONFIG.HOP_COOLDOWN_SEC > 0) then return false end
    if not (isfile and readfile) then return false end
    local okEx, exists = pcall(isfile, CONFIG.HOP_TS_FILE)
    if not okEx or not exists then return false end
    local okRd, rawTs = pcall(readfile, CONFIG.HOP_TS_FILE)
    local ts = okRd and tonumber(rawTs) or 0
    if ts > 0 and (os.time() - ts) < CONFIG.HOP_COOLDOWN_SEC then
        return true
    end
    return false
end

local function markHopTimestamp()
    if not writefile then return end
    pcall(writefile, CONFIG.HOP_TS_FILE, tostring(os.time()))
end

local function clearLastRejoinFile()
    if delfile and isfile then
        pcall(function()
            if isfile(CONFIG.LAST_REJOIN_FILE) then delfile(CONFIG.LAST_REJOIN_FILE) end
        end)
    end
end

local function hopIfCrowded()
    if not CONFIG.AUTO_SMALL_SERVER or isReconnecting then return end

    -- Anti-loop guard: if we just hopped recently, stay in this server & farm!
    if isHopOnCooldown() then
        return
    end

    -- Wait 10-30s AND ensure CoreStats loaded before leaving so BSS won't Session-Lock
    if prevRejoinTag == "NONE" then
        setStatus("A5.0: HOP WAIT")
    end
    task.wait(hopDelay)

    local csWait = os.clock() + 12
    while not LocalPlayer:FindFirstChild("CoreStats") and os.clock() < csWait do
        if isReconnecting then return end
        task.wait(0.5)
    end

    if isReconnecting or #Players:GetPlayers() <= CONFIG.MAX_PLAYERS then
        return
    end

    setStatus("A5.0: HOPPING")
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

        for _ = 1, 30 do
            task.wait(0.5)
            if hopFailed or isReconnecting then break end
        end

        if hopFailed and not isReconnecting then
            local retryGap = (lastTeleportResult == Enum.TeleportResult.Flooded) and 6 or 2
            task.wait(retryGap)
        end
    end

    -- All hop attempts failed and we stayed in current server -> clear HOP tag so next boot is accurate
    if teleportMode == "hop" then
        teleportMode = nil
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
    setStatus("A5.0: SYNC")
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
-- AUTO "USE RED CANNON" ENABLER (3-LAYER: WORKSPACE JSON + ENV FLAGS + LIVE UI)
-- ==========================================
local function normKey(s)
    return (string.lower(tostring(s or "")):gsub("[^%w]", ""))
end

local function isRedCannonKey(k)
    local nk = normKey(k)
    return nk == "useredcannon" or nk == "redcannon" or nk == "autoredcannon"
end

-- Layer 1: Pre-boot Workspace JSON patcher (only modifies valid JSON inside Atlas folders/files)
local function patchRedCannonInTable(tbl, visited)
    if type(tbl) ~= "table" or visited[tbl] then return false end
    visited[tbl] = true
    local changed = false
    for k, v in pairs(tbl) do
        if type(k) == "string" and isRedCannonKey(k) then
            if v == false then
                tbl[k] = true
                changed = true
            elseif type(v) == "table" then
                for _, field in ipairs({ "Value", "State", "Enabled", "Toggled", "CurrentValue", "Checked", "value", "state", "enabled" }) do
                    if v[field] == false then
                        v[field] = true
                        changed = true
                    end
                end
            end
        elseif type(v) == "table" then
            if patchRedCannonInTable(v, visited) then
                changed = true
            end
        end
    end
    return changed
end

local function patchAtlasWorkspaceConfigs()
    if not CONFIG.AUTO_RED_CANNON then return end
    if not (listfiles and readfile and writefile) then return end

    local function scanPath(dir, depth)
        if depth > 3 then return end
        local okList, entries = pcall(listfiles, dir)
        if not okList or type(entries) ~= "table" then return end

        for _, rawPath in ipairs(entries) do
            if type(rawPath) == "string" then
                local lowerPath = string.lower(rawPath)
                local isAtlasPath = string.find(lowerPath, "atlas", 1, true) ~= nil
                local isOwnHelper = string.find(lowerPath, "atlas_cache_", 1, true) ~= nil
                    or string.find(lowerPath, "atlas_last_", 1, true) ~= nil
                    or string.find(lowerPath, "atlas_master", 1, true) ~= nil

                if isAtlasPath and not isOwnHelper then
                    local okDir, isDir = false, false
                    if isfolder then
                        okDir, isDir = pcall(isfolder, rawPath)
                    end
                    if okDir and isDir then
                        scanPath(rawPath, depth + 1)
                    else
                        local isJsonLike = lowerPath:sub(-5) == ".json"
                            or lowerPath:sub(-4) == ".txt"
                            or lowerPath:sub(-4) == ".cfg"
                            or lowerPath:sub(-6) == ".atlas"
                        if isJsonLike then
                            local okRd, content = pcall(readfile, rawPath)
                            if okRd and type(content) == "string" and #content >= 2 then
                                local trim = content:match("^%s*(.-)%s*$") or ""
                                if trim:sub(1, 1) == "{" or trim:sub(1, 1) == "[" then
                                    local okDec, decoded = pcall(function()
                                        return HttpService:JSONDecode(content)
                                    end)
                                    if okDec and type(decoded) == "table" then
                                        if patchRedCannonInTable(decoded, {}) then
                                            local okEnc, encoded = pcall(function()
                                                return HttpService:JSONEncode(decoded)
                                            end)
                                            if okEnc and type(encoded) == "string" and #encoded >= 2 then
                                                pcall(writefile, rawPath, encoded)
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
    end

    pcall(scanPath, "", 0)
end

-- Layer 2: Check global Toggles / Flags tables if Atlas exposes them in getgenv() / _G
local function tryEnableRedCannonInEnv()
    local roots = { env, _G }
    local containerNames = { "Toggles", "Flags", "Options", "Atlas", "AtlasConfig", "Settings", "Config", "Library", "Window" }

    local function inspectTable(tbl, depth, visited)
        if type(tbl) ~= "table" or depth > 2 or visited[tbl] then return false end
        visited[tbl] = true
        for k, v in pairs(tbl) do
            if type(k) == "string" and isRedCannonKey(k) then
                if v == false then
                    pcall(function() tbl[k] = true end)
                    return true
                elseif v == true then
                    return true
                elseif type(v) == "table" then
                    local cur = v.Value
                    if cur == nil then cur = v.State end
                    if cur == nil then cur = v.Enabled end
                    if cur == nil then cur = v.CurrentValue end
                    if cur == true then
                        return true
                    elseif cur == false then
                        if type(v.SetValue) == "function" then
                            local ok = pcall(function() v:SetValue(true) end)
                            if ok then return true end
                        elseif type(v.Set) == "function" then
                            local ok = pcall(function() v:Set(true) end)
                            if ok then return true end
                        end
                        pcall(function()
                            if v.Value == false then v.Value = true end
                            if v.State == false then v.State = true end
                            if v.Enabled == false then v.Enabled = true end
                            if v.CurrentValue == false then v.CurrentValue = true end
                        end)
                        return true
                    end
                end
            elseif depth < 2 and type(v) == "table" and type(k) == "string" then
                local lk = string.lower(k)
                if string.find(lk, "toggle", 1, true)
                    or string.find(lk, "flag", 1, true)
                    or string.find(lk, "option", 1, true)
                    or string.find(lk, "atlas", 1, true)
                    or string.find(lk, "setting", 1, true)
                    or string.find(lk, "config", 1, true) then
                    if inspectTable(v, depth + 1, visited) then
                        return true
                    end
                end
            end
        end
        return false
    end

    local visited = {}
    for _, root in ipairs(roots) do
        if type(root) == "table" then
            for _, cname in ipairs(containerNames) do
                local sub = rawget(root, cname)
                if type(sub) == "table" and inspectTable(sub, 0, visited) then
                    return true
                end
            end
            if inspectTable(root, 1, visited) then
                return true
            end
        end
    end
    return false
end

-- Layer 3: Live Atlas UI auto-checker (reads Atlas checkbox checkmark state before clicking!)
local function findAtlasGuiLive()
    if atlasGuiRef and atlasGuiRef.Parent then
        return atlasGuiRef
    end
    for _, container in ipairs(getGuiContainers()) do
        local guis = {}
        collectScreenGuis(container, guis)
        for _, g in ipairs(guis) do
            if g.Name ~= "AtlasV4Status" then
                local okDesc, desc = pcall(function() return g:GetDescendants() end)
                if okDesc and type(desc) == "table" and #desc >= CONFIG.MIN_ATLAS_GUI_DESC then
                    for _, obj in ipairs(desc) do
                        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                            local okT, t = pcall(function() return obj.Text end)
                            if okT and type(t) == "string" and string.find(string.lower(t), "atlas", 1, true) then
                                atlasGuiRef = g
                                return g
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function isToggleRowChecked(row, labelObj)
    for _, attr in ipairs({ "Checked", "Value", "State", "Enabled", "Toggled" }) do
        local okA, av = pcall(function() return row:GetAttribute(attr) end)
        if okA and type(av) == "boolean" then
            return av
        end
    end
    local okDesc, desc = pcall(function() return row:GetDescendants() end)
    if not okDesc or type(desc) ~= "table" then return nil end

    for _, d in ipairs(desc) do
        if d:IsA("BoolValue") then
            return d.Value
        end
    end

    for _, d in ipairs(desc) do
        if d ~= labelObj then
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                local okV, vis = pcall(function() return d.Visible end)
                local okTr, tr = pcall(function() return d.TextTransparency end)
                local okTxt, txt = pcall(function() return d.Text end)
                if okV and vis and (not okTr or tr < 0.6) and okTxt and type(txt) == "string" then
                    local trimmed = txt:match("^%s*(.-)%s*$") or ""
                    if trimmed ~= "" and #trimmed <= 4 and not string.find(string.lower(trimmed), "red", 1, true) then
                        return true
                    end
                end
            elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
                local okV, vis = pcall(function() return d.Visible end)
                local okTr, tr = pcall(function() return d.ImageTransparency end)
                local okImg, img = pcall(function() return d.Image end)
                local okSc, sc = pcall(function() return d.ScaleType end)
                local isNineSlice = okSc and sc == Enum.ScaleType.Slice
                if okV and vis and (not okTr or tr < 0.6) and okImg and type(img) == "string" and img ~= "" and not isNineSlice then
                    return true
                end
            end
        end
    end

    return false
end

local function fireSingleClick(guiObj)
    -- Prefer getconnections (fires only ONE wired event type so we never double-toggle or hit dead buttons)
    if getconnections then
        for _, sigName in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down" }) do
            local okSig, sig = pcall(function() return guiObj[sigName] end)
            if okSig and sig then
                local okC, conns = pcall(getconnections, sig)
                if okC and type(conns) == "table" and #conns > 0 then
                    for _, c in ipairs(conns) do
                        pcall(function() c:Fire() end)
                    end
                    if sigName == "MouseButton1Down" then
                        local okUp, upSig = pcall(function() return guiObj.MouseButton1Up end)
                        if okUp and upSig then
                            local okCU, uConns = pcall(getconnections, upSig)
                            if okCU and type(uConns) == "table" then
                                for _, c in ipairs(uConns) do
                                    pcall(function() c:Fire() end)
                                end
                            end
                        end
                    end
                    return true
                end
            end
        end
        return false
    end

    if firesignal then
        for _, sigName in ipairs({ "MouseButton1Click", "Activated" }) do
            local okSig, sig = pcall(function() return guiObj[sigName] end)
            if okSig and sig then
                local okF = pcall(firesignal, sig)
                if okF then return true end
            end
        end
    end

    return false
end

local function tryClickRedCannonUI()
    local g = findAtlasGuiLive()
    if not g then return "no_gui" end

    local okDesc, desc = pcall(function() return g:GetDescendants() end)
    if not okDesc or type(desc) ~= "table" then return "no_gui" end

    local targetLabel = nil
    for _, obj in ipairs(desc) do
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local okT, txt = pcall(function() return obj.Text end)
            if okT and type(txt) == "string" and #txt > 0 and #txt <= 34 then
                local low = string.lower(txt)
                if string.find(low, "red cannon", 1, true) then
                    targetLabel = obj
                    break
                end
            end
        end
    end

    if not targetLabel then return "not_found" end

    local row = targetLabel.Parent
    if row and not row:IsA("GuiObject") then row = nil end
    if row and row.Parent and row.Parent:IsA("GuiObject") then
        local hasSiblingBtn = false
        for _, ch in ipairs(row:GetDescendants()) do
            if ch ~= targetLabel and (ch:IsA("GuiButton") or ch:IsA("ImageLabel") or ch:IsA("Frame")) then
                hasSiblingBtn = true
                break
            end
        end
        if not hasSiblingBtn then
            row = row.Parent
        end
    end
    if not row then row = targetLabel end

    -- If already checked, NEVER click it (prevents accidental toggle OFF)
    local alreadyOn = isToggleRowChecked(row, targetLabel)
    if alreadyOn == true then
        return "already_on"
    end

    local smallBtns, otherBtns = {}, {}
    local function addBtn(b)
        if not (b and b:IsA("GuiButton")) then return end
        local okSz, sz = pcall(function() return b.AbsoluteSize end)
        if okSz and sz and sz.X > 0 and sz.X <= 65 and sz.Y > 0 and sz.Y <= 65 then
            table.insert(smallBtns, b)
        else
            table.insert(otherBtns, b)
        end
    end

    if row:IsA("GuiButton") then addBtn(row) end
    for _, ch in ipairs(row:GetDescendants()) do
        if ch:IsA("GuiButton") then addBtn(ch) end
    end
    if #smallBtns == 0 and #otherBtns == 0 and targetLabel:IsA("GuiButton") then
        addBtn(targetLabel)
    end

    local candidates = {}
    for _, b in ipairs(smallBtns) do table.insert(candidates, b) end
    for _, b in ipairs(otherBtns) do table.insert(candidates, b) end

    for _, btn in ipairs(candidates) do
        if fireSingleClick(btn) then
            task.wait(0.45)
            if isToggleRowChecked(row, targetLabel) == true then
                return "enabled"
            end
        end
    end

    return "clicked_unverified"
end

local function ensureRedCannonEnabled()
    if not CONFIG.AUTO_RED_CANNON or isReconnecting then return end
    task.spawn(function()
        local checkpoints = { 4, 10, 14 }
        for _, gap in ipairs(checkpoints) do
            task.wait(gap)
            if isReconnecting then return end
            local uiRes = tryClickRedCannonUI()
            if uiRes == "enabled" then
                setStatus("A5.0: CANNON ON", Color3.fromRGB(22, 110, 68))
            elseif uiRes == "not_found" or uiRes == "clicked_unverified" then
                tryEnableRedCannonInEnv()
            end
        end
    end)
end

-- Layer 1 runs BEFORE Atlas executes so any saved config already has Use Red Cannon = true
patchAtlasWorkspaceConfigs()

local remaining = netDelay - (os.clock() - bootStart)
if remaining > 0 then
    if prevRejoinTag == "NONE" then
        setStatus("A5.0: WAIT " .. tostring(math.ceil(remaining)) .. "s")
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
            setStatus("A5.0: HOME ONLY", Color3.fromRGB(160, 75, 20))
            triggerReconnect("Atlas partial load: Home tab only (missing Farming/Combat)", "RJ:HOME")
            return
        end
    end

    local chunk = nil
    local usedCacheThisTry = false

    setStatus("A5.0: LOAD " .. tostring(attempt) .. "/" .. tostring(CONFIG.MAX_LOAD_ATTEMPTS))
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
                setStatus("A5.0: CACHE " .. tostring(attempt))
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
                setStatus("A5.0: TABS WAIT", Color3.fromRGB(135, 95, 20))
            end
        end

        if atlasLoaded then
            break
        elseif sawShell then
            if usedCacheThisTry then clearCache() end
            setStatus("A5.0: HOME ONLY", Color3.fromRGB(160, 75, 20))
            triggerReconnect("Atlas stuck on Home-only after " .. tostring(CONFIG.SIDEBAR_WAIT_SEC) .. "s", "RJ:HOME")
            return
        elseif usedCacheThisTry then
            cacheTriedAndFailed = true
            clearCache()
        end
    end

    if attempt < CONFIG.MAX_LOAD_ATTEMPTS then
        local waitGap = backoffSchedule[attempt] or 20
        setStatus("A5.0: RETRY " .. tostring(waitGap) .. "s")
        task.wait(waitGap)
    end
end

if not atlasLoaded then
    triggerReconnect("Atlas failed to open after " .. tostring(CONFIG.MAX_LOAD_ATTEMPTS) .. " attempts", "RJ:LOAD")
    return
end

-- Release LOADER_PROG.lua handshake & start Auto "Use Red Cannon" verifier
env.ATLAS_BOOT_READY = true
ensureRedCannonEnabled()
setStatus((prevRejoinTag ~= "NONE") and ("A5.0: P=" .. prevRejoinTag) or "A5.0: SETTLE", Color3.fromRGB(28, 86, 118))

task.spawn(function()
    task.wait(CONFIG.SETTLE_BEFORE_15FPS)
    if isReconnecting then return end
    fpsLockedTo15 = true
    applyFPS(CONFIG.FPS_CAP)
    setStatus("A5.0: OK 15fps", Color3.fromRGB(22, 92, 46))

    while not isReconnecting do
        task.wait(30)
        applyFPS(CONFIG.FPS_CAP)
    end
end)

-- ==========================================
-- PHASE 5: DEFERRED SAFE POTATO MODE (STARTS AFTER SETTLE)
-- ==========================================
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

local function hookTargetedFolders()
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
            if obj:IsA("MeshPart") then
                obj.TextureID = ""
                obj.RenderFidelity = Enum.RenderFidelity.Performance
            end
            if not isProtected and not obj.CanCollide then
                obj.LocalTransparencyModifier = 1
            end
        elseif (obj:IsA("Decal") or obj:IsA("Texture")) and not isProtected then
            obj.Transparency = 1
            obj.Texture = ""
        elseif obj:IsA("SpecialMesh") then
            obj.TextureId = ""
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
-- PHASE 6: LIVE RAM DISPLAY + OPTIONAL WATCHDOG (NO FALSE REJOINS)
-- ==========================================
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
            setStatus("A5.0: NO FARM!", Color3.fromRGB(160, 75, 20))
            triggerReconnect("First-farm timeout", "RJ:NOFARM")
            return
        end
    end

    local highRamStrikes = 0
    local stuckSeconds = 0
    local lastPos, lastHoney, lastPollen = sampleBotActivity()

    while not isReconnecting do
        task.wait(30)
        if isReconnecting then return end
        hookTargetedFolders()

        if maxSessionSec > 0 and (os.clock() - sessionStart) >= maxSessionSec then
            triggerReconnect("Scheduled 4h memory-flush rejoin", "RJ:4H")
            return
        end

        local okMem, memMb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        if okMem and type(memMb) == "number" then
            if fpsLockedTo15 and not isReconnecting then
                setStatus("A5.0: 15f " .. tostring(math.floor(memMb)) .. "M", Color3.fromRGB(22, 92, 46))
            end
            if CONFIG.MAX_RAM_MB > 0 then
                if memMb >= CONFIG.MAX_RAM_MB then
                    highRamStrikes = highRamStrikes + 1
                    if highRamStrikes >= 2 then
                        triggerReconnect("RAM ceiling reached: " .. tostring(math.floor(memMb)) .. "MB", "RJ:RAM")
                        return
                    end
                else
                    highRamStrikes = 0
                end
            end
        end

        if CONFIG.STUCK_TIMEOUT > 0 then
            local curPos, curHoney, curPollen = sampleBotActivity()
            if curPos and curHoney ~= nil and curPollen ~= nil then
                if lastPos ~= nil then
                    local moved = (curPos - lastPos).Magnitude
                    if moved < 4 and curHoney == lastHoney and curPollen == lastPollen then
                        stuckSeconds = stuckSeconds + 30
                    else
                        stuckSeconds = 0
                    end
                end
                lastPos = curPos
                lastHoney = curHoney
                lastPollen = curPollen
                if stuckSeconds >= CONFIG.STUCK_TIMEOUT then
                    triggerReconnect("Watchdog: Bot frozen for " .. tostring(stuckSeconds) .. "s", "RJ:STUCK")
                    return
                end
            end
        end
    end
end)
