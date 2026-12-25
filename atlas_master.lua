-- ==========================================
-- ATLAS MAX-STABILITY v4.7 (49-BOT CENTRALIZED EDITION - FINAL AUDIT)
--   + Fixed false RJ:BLANK: only treats a GUI containing 'Atlas' text as the Atlas shell
--   + Fixed workspace.Flowers protection: no longer wipes Decal/Texture on protected BSS folders
--   + Fixed Hop->SessionLock race: ignores non-kick teleport popups during hop + 15s hop settle
--   + Fixed random mid-farm rejoins: MAX_RAM_MB = 0 by default (850MB false-triggered on BSS Android)
--   + Shows live RAM on green pill (A4.7: 15fps 940M) & exact rejoin reason tag (RJ:ERR / RJ:STUCK / RJ:RAM / RJ:4H)
--   + Added visible-prompt guard so hidden/empty ErrorPrompts never false-rejoin
--   + Session-Locked Auto-Cooldown (waits ~100s on 'Session locked' instead of 10s loop)
--   + Early-Kick Guard (catches loading-screen kicks even if game:IsLoaded() stalls)
--   + Switched ATLAS_URL to official GitHub Releases (faster, no ScriptBlox rate-limits)
--   + Uses safe walk-only 1.0 release by default (old tween build is flagged detected)
-- FIXES IN v4.3:
--   + 60 FPS Boot Boost: keeps 60 FPS while Atlas loads its 15s catalogue & config,
--     then drops to 15 FPS AFTER full load (fixes slow Redfinger 15s timeout / blank panel)
--   + SKY_CAMERA_CULL = false by default (fixes plain gray screen; map & bot stay visible)
--   + Fresh-first loader + wipes stale v4.1/v4.2 cache (fixes "still broken after rejoin")
--   + Strict Catalogue + Content Verifier (catches both Home-only AND blank black panel)
--   + Fast 120s First-Farm Gate (rejoins in 2m if bot sits at 0 pollen doing nothing)
--   + Status pill moved to Y=114 with "A4.7:" label (zero overlap with PROG HUD)
-- ==========================================
local CONFIG = {
    PLACE_ID            = 1537690962,
    AUTO_SMALL_SERVER   = true,  -- Auto-hop if server has > MAX_PLAYERS
    MAX_PLAYERS         = 3,     -- Stay if <= 3 players total
    AUTO_RECONNECT      = true,  -- Auto-rejoin on disconnect / ErrorPrompt / dead boot
    RECONNECT_DELAY     = 10,    -- Base seconds before rejoin (+0-5s random)
    SESSION_LOCK_DELAY  = 100,   -- Cooldown on BSS 'Session locked' so save file unlocks
    BOOT_FPS_CAP        = 60,    -- Full speed during Atlas 15s catalogue/config boot
    FPS_CAP             = 15,    -- Locked 15 FPS after Atlas settles (3D always ON)
    SETTLE_BEFORE_15FPS = 12,    -- Seconds at 60 FPS after Atlas opens so config/hive claim finish
    HIDE_CHAT_GUI       = true,  -- Hides Chat/Emotes/PlayerList/Backpack
    SHIFT_HONEY_BAR     = true,  -- Shifts Honey/Pollen bar right
    HONEY_OFFSET_X      = 75,

    -- GPU & Memory Reducers (3D stays ON, normal visible map)
    SKY_CAMERA_CULL     = false, -- Keep false so map/bot stay visible (true = blank sky cull)
    CAMERA_FOV          = 5,     -- Used only if SKY_CAMERA_CULL = true
    HIDE_BEES           = true,  -- Hides bee meshes/wings via LocalTransparencyModifier
    MAX_RAM_MB          = 0,     -- Off by default (BSS Android normally uses 900-1200MB; set e.g. 1500 after checking pill)
    MAX_SESSION_MINS    = 240,   -- Staggered memory-flush rejoin (4h + per-bot offset; 0 = off)

    -- Fresh-First Loader, Catalogue Verifier & Dual Watchdog
    -- Official safe 1.0 release (NO tween; safe for 49-bot fleet)
    ATLAS_URL           = "https://github.com/chris12089/atlasbss/releases/latest/download/script.lua",
    -- HIGH DETECTION RISK (old tween build — do NOT use on main/49-bot fleet):
    -- ATLAS_URL        = "https://github.com/Chris12089/atlasbss/releases/download/v1.0/old-script-detected.lua",
    CACHE_FIRST         = false, -- Always fetch fresh first; cache is offline fallback only
    CACHE_FILE          = "atlas_cache_v47.lua",
    BOOT_TIMEOUT        = 60,    -- Rejoin if Character/CoreStats freezes at loading screen
    MAX_LOAD_ATTEMPTS   = 5,     -- Retries when Atlas fails to spawn at all
    CATALOGUE_WAIT_SEC  = 35,    -- Full wait after Atlas shell spawns for tabs + content to load
    MIN_ATLAS_GUI_DESC  = 15,    -- Minimum descendants to detect Atlas UI shell
    MIN_FULL_UI_DESC    = 110,   -- Descendant count fallback indicating populated tab pages
    FIRST_FARM_TIMEOUT  = 120,   -- Rejoin in 2m if bot never moves/farms after A4.7: OK
    STUCK_TIMEOUT       = 360,   -- 6 mins unchanged Position + Honey + Pollen -> rejoin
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
if env.ATLAS_MAX_V47 then return end
env.ATLAS_MAX_V47 = true
env.ATLAS_BOOT_READY = false

-- Wipe any stale v4.1/v4.2 cache files that could poison rejoins
if delfile and isfile then
    for _, oldFile in ipairs({ "atlas_cache_v4.lua", "atlas_cache_v4_ts.txt", "atlas_cache_v43.lua", "atlas_cache_v44.lua", "atlas_cache_v45.lua", "atlas_cache_v46.lua" }) do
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

-- Runtime State
local teleportMode       = nil -- "hop" | "reconnect" | nil
local lastAttemptedJobId = nil
local lastTeleportResult = nil
local hopFailed          = false
local isReconnecting     = false
local reconnectFailed    = false
local failedJobIds       = {}
local atlasLoaded        = false
local fpsLockedTo15      = false
local statusLabel        = nil
local lastStatusText     = "A4.7: BOOT"
local lastStatusColor    = Color3.fromRGB(24, 28, 34)

-- Deterministic 49-bot stagger derived from UserId
local userSlot = (tonumber(LocalPlayer.UserId) or 1) % 49
local hopDelay = 2 + (userSlot % 12) * 3 + math.random(0, 2)
local netDelay = tonumber(env.ATLAS_START_DELAY) or (5 + (userSlot % 10) * 3 + math.random(0, 2))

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
        lbl.Size = UDim2.new(0, 134, 0, 18)
        lbl.Position = UDim2.new(1, -142, 0, 114) -- Cleanly below PROG HUD on Redfinger & EysClone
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

-- Build status pill as soon as PlayerGui appears so boot/hop phases are visible live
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
-- Keep 60 FPS during boot so Atlas finishes its 15s catalogue/config build at full speed!
applyFPS(CONFIG.BOOT_FPS_CAP)

-- Anti-AFK
LocalPlayer.Idled:Connect(function()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

-- Auto-Reconnect + TeleportInitFailed Fallback
local function triggerReconnect(reason, shortTag)
    if not CONFIG.AUTO_RECONNECT or isReconnecting then return end
    isReconnecting = true
    teleportMode = "reconnect"
    local tag = shortTag or "REJOIN"
    setStatus("A4.7: " .. tostring(tag), Color3.fromRGB(130, 35, 35))

    task.spawn(function()
        local lowerMsg = string.lower(tostring(reason or ""))
        if string.find(lowerMsg, "session lock", 1, true)
            or string.find(lowerMsg, "player file", 1, true)
            or string.find(lowerMsg, "few minutes", 1, true) then
            local lockWait = (CONFIG.SESSION_LOCK_DELAY or 100) + math.random(0, 15)
            setStatus("A4.7: LOCK " .. tostring(lockWait) .. "s", Color3.fromRGB(145, 70, 20))
            task.wait(lockWait)
        elseif string.find(lowerMsg, "273", 1, true) or string.find(lowerMsg, "same account", 1, true) then
            task.wait(20)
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
    else
        local ok, activeErr = pcall(function() return GuiService:GetErrorMessage() end)
        if ok and type(activeErr) == "string" and activeErr ~= "" then
            triggerReconnect(activeErr, "RJ:ERR")
        end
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

local function isHopTeleportNotice(msg)
    if teleportMode ~= "hop" then return false end
    local l = string.lower(tostring(msg or ""))
    if string.find(l, "disconnected", 1, true)
        or string.find(l, "kicked", 1, true)
        or string.find(l, "session lock", 1, true)
        or string.find(l, "same account", 1, true)
        or string.find(l, "277", 1, true)
        or string.find(l, "273", 1, true)
        or string.find(l, "267", 1, true) then
        return false
    end
    return true
end

if CONFIG.AUTO_RECONNECT then
    pcall(function()
        GuiService.ErrorMessageChanged:Connect(function(msg)
            if type(msg) == "string" and msg ~= "" and not isHopTeleportNotice(msg) then
                triggerReconnect(msg, "RJ:ERR")
            end
        end)
        local existingErr = GuiService:GetErrorMessage()
        if type(existingErr) == "string" and existingErr ~= "" then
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
                task.wait(0.5)
                if not child.Parent then return end
                local isVis = true
                pcall(function()
                    if child:IsA("GuiObject") and not child.Visible then isVis = false end
                end)
                local txt = extractPromptText(child)
                if isVis and txt ~= "" and not isHopTeleportNotice(txt) then
                    triggerReconnect(txt, "RJ:ERR")
                end
            end
        end

        local existing = overlay:FindFirstChild("ErrorPrompt")
        if existing then handleOverlayChild(existing) end
        overlay.ChildAdded:Connect(handleOverlayChild)
    end)
end

-- Instant, Zero-Loop Graphics & Legacy Lighting (keeps Sky intact so background isn't plain gray)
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
-- PHASE 2: TIMEOUT-GUARDED SMALL-SERVER HOP
-- ==========================================
local function hopIfCrowded()
    if not CONFIG.AUTO_SMALL_SERVER or isReconnecting then return end

    setStatus("A4.7: HOP WAIT")
    task.wait(hopDelay)

    if isReconnecting or #Players:GetPlayers() <= CONFIG.MAX_PLAYERS then
        return
    end

    setStatus("A4.7: HOPPING")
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

    if teleportMode == "hop" then
        teleportMode = nil
    end
end

hopIfCrowded()
if isReconnecting then return end

-- ==========================================
-- PHASE 3: CLIENT READINESS GATE
-- ==========================================
local gateDeadline = os.clock() + CONFIG.BOOT_TIMEOUT
local playerGui, coreStats, rootPart = nil, nil, nil

setStatus("A4.7: SYNC")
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
-- PHASE 4: FRESH-FIRST LOADER + STRICT CATALOGUE & CONTENT VERIFIER
-- (Runs at 60 FPS so Atlas finishes its 15s load reliably!)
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

-- Sample bot state so a bot that ALREADY started moving/farming is never falsely flagged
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
    if p0 and p1 and (p1 - p0).Magnitude >= 6 then return true end
    if h0 ~= nil and h1 ~= nil and h1 ~= h0 then return true end
    if pol0 ~= nil and pol1 ~= nil and pol1 ~= pol0 then return true end
    return false
end

-- Sidebar tab names vs inner tab-page control keywords (catches BOTH Home-only AND blank black panel)
local SIDEBAR_KEYWORDS = {
    "farming", "autofarm", "auto farm", "combat", "quests", "planters", "toys", "rbc",
}
local CONTENT_KEYWORDS = {
    "auto dig", "auto farm", "auto convert", "convert", "sprinkler", "claim hive",
    "walkspeed", "auto kill", "auto load", "collect", "field", "dispensers", "tokens",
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
                        local sideMatched, contentMatched = {}, {}
                        local sideHits, contentHits = 0, 0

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
                                        end
                                    end
                                    for _, kw in ipairs(CONTENT_KEYWORDS) do
                                        if not contentMatched[kw] and string.find(lowerTxt, kw, 1, true) then
                                            contentMatched[kw] = true
                                            contentHits = contentHits + 1
                                        end
                                    end
                                end
                            end
                        end

                        -- Only count GUIs that actually belong to Atlas (ignores random Roblox/BSS popups)
                        if hasAtlasBrand or sideHits >= 2 then
                            foundShell = true
                            if sideHits >= 2 and (contentHits >= 2 or #desc >= CONFIG.MIN_FULL_UI_DESC) then
                                return "full"
                            end
                        end
                    end
                end
            end
        end
    end

    if foundShell then
        return "shell_only"
    end
    return "none"
end

-- Respect staggered delay to protect ScriptBlox from 49-bot simultaneous bursts
local remaining = netDelay - (os.clock() - bootStart)
if remaining > 0 then
    setStatus("A4.7: WAIT " .. tostring(math.ceil(remaining)) .. "s")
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
        elseif preState == "shell_only" then
            setStatus("A4.7: BLANK UI", Color3.fromRGB(160, 75, 20))
            triggerReconnect("Atlas partial load: Home-only or blank right panel", "RJ:BLANK")
            return
        end
    end

    local chunk = nil
    local usedCacheThisTry = false

    -- Fresh-first fetch (cache used only as offline fallback when ScriptBlox fails)
    setStatus("A4.7: LOAD " .. tostring(attempt) .. "/" .. tostring(CONFIG.MAX_LOAD_ATTEMPTS))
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
                setStatus("A4.7: CACHE " .. tostring(attempt))
            end
        end
    end

    if chunk then
        task.spawn(function()
            xpcall(chunk, function() end)
        end)

        -- Wait for Atlas shell, then ALWAYS grant a full CATALOGUE_WAIT_SEC for tabs + content
        local maxWait = (attempt == 1) and 42 or 30
        local shellSeenAt = 0
        local sawShell = false
        local pollStart = os.clock()

        while (not sawShell and (os.clock() - pollStart) < maxWait)
            or (sawShell and (os.clock() - shellSeenAt) < CONFIG.CATALOGUE_WAIT_SEC) do
            if isReconnecting then return end
            task.wait(2)

            local state = checkAtlasState(guiBaseline)
            if state == "full" or (sawShell and hasBotActivityChanged(initPos, initHoney, initPollen)) then
                atlasLoaded = true
                break
            elseif state == "shell_only" and not sawShell then
                sawShell = true
                shellSeenAt = os.clock()
                setStatus("A4.7: TABS WAIT", Color3.fromRGB(135, 95, 20))
            end
        end

        if atlasLoaded then
            break
        elseif sawShell then
            if usedCacheThisTry then clearCache() end
            setStatus("A4.7: BLANK UI", Color3.fromRGB(160, 75, 20))
            triggerReconnect("Atlas stuck on Home-only or blank panel after " .. tostring(CONFIG.CATALOGUE_WAIT_SEC) .. "s", "RJ:BLANK")
            return
        elseif usedCacheThisTry then
            cacheTriedAndFailed = true
            clearCache()
        end
    end

    if attempt < CONFIG.MAX_LOAD_ATTEMPTS then
        local waitGap = backoffSchedule[attempt] or 20
        setStatus("A4.7: RETRY " .. tostring(waitGap) .. "s")
        task.wait(waitGap)
    end
end

if not atlasLoaded then
    triggerReconnect("Atlas failed to open after " .. tostring(CONFIG.MAX_LOAD_ATTEMPTS) .. " attempts", "RJ:LOAD")
    return
end

-- Release LOADER_PROG.lua handshake now that full Atlas catalogue is confirmed
env.ATLAS_BOOT_READY = true
setStatus("A4.7: SETTLE", Color3.fromRGB(28, 86, 118))

-- Keep 60 FPS for SETTLE_BEFORE_15FPS seconds so Atlas Auto-Load Config & hive claim finish smoothly,
-- THEN lock to 15 FPS with a 30s re-apply guard.
task.spawn(function()
    task.wait(CONFIG.SETTLE_BEFORE_15FPS)
    if isReconnecting then return end
    fpsLockedTo15 = true
    applyFPS(CONFIG.FPS_CAP)
    setStatus("A4.7: OK 15fps", Color3.fromRGB(22, 92, 46))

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

-- Optional sky camera cull (OFF by default in v4.3 so screen is never plain gray)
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

-- Delay heavy workspace sweep until AFTER Atlas settles so zero CPU contention during boot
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
-- PHASE 6: DUAL-STAGE WATCHDOG (FAST 120s FIRST-FARM GATE + 360s ANTI-FREEZE + RAM)
-- ==========================================
task.spawn(function()
    local sessionStart = os.clock()
    local maxSessionSec = (CONFIG.MAX_SESSION_MINS > 0)
        and ((CONFIG.MAX_SESSION_MINS + (userSlot * 2)) * 60)
        or 0

    -- Stage 1: Fast First-Farm Gate (rejoins in 2m if bot sits frozen at 0 pollen after boot)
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
        setStatus("A4.7: NO FARM!", Color3.fromRGB(160, 75, 20))
        triggerReconnect("First-farm timeout: bot never moved or farmed within " .. tostring(CONFIG.FIRST_FARM_TIMEOUT) .. "s", "RJ:NOFARM")
        return
    end

    -- Stage 2: Ongoing Anti-Freeze + RAM Ceiling + Staggered Session Rejoin
    local highRamStrikes = 0
    local stuckSeconds = 0
    local lastPos, lastHoney, lastPollen = sampleBotActivity()

    while not isReconnecting do
        task.wait(30)
        if isReconnecting then return end
        hookTargetedFolders()

        if maxSessionSec > 0 and (os.clock() - sessionStart) >= maxSessionSec then
            triggerReconnect("Scheduled memory-flush rejoin", "RJ:4H")
            return
        end

        local okMem, memMb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        if okMem and type(memMb) == "number" then
            if fpsLockedTo15 and not isReconnecting then
                setStatus("A4.7: 15f " .. tostring(math.floor(memMb)) .. "M", Color3.fromRGB(22, 92, 46))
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
end)
