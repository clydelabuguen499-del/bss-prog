--====================================================================
-- atlas_master.lua v6.5 | Dead-Desync Recovery (60 FPS Respawn + 12s Rescue + 30s Rejoin)
-- PlaceId: 1537690962 | Zero-Override Contract via env.BSS_BUS
-- Steady-state: 2 background threads | 15 FPS floor | 0 BSS remotes
--====================================================================

local M = {}

M.CFG = {
    PLACE_ID             = 1537690962,
    ATLAS_URL            = "https://github.com/chris12089/atlasbss/releases/latest/download/script.lua",
    CACHE_FILE           = "atlas_cache_v6.lua",
    BOOT_FPS             = 60,
    STEADY_FPS           = 15,      -- Hard floor: never below 15 FPS
    NUDGE_FPS            = 45,
    DISABLE_3D_ON_SETTLE = false,   -- Set true to auto-enable 2D after boot settle
    BOOT_TIMEOUT         = 75,
    MAX_LOAD_ATTEMPTS    = 5,
    SIDEBAR_WAIT_SEC     = 45,
    SETTLE_AFTER_LOAD    = 8,

    -- RAM Hysteresis & OOM Guard (MB)
    RAM_SOFT_2D_MB       = 1950,
    RAM_CLEAR_2D_MB      = 1700,
    RAM_OOM_MB           = 2350,
    RAM_OOM_STRIKES      = 3,

    -- Telemetry & Stall Detection (15-min rolling window)
    FAST_TICK            = 1.5,
    SLOW_TICK            = 30,
    RING_SLOTS           = 30,
    STALL_RATE_MIN       = 100,
    STALL_AMBER_SEC      = 600,     -- 10 min -> Amber
    STALL_RED_SEC        = 1200,    -- 20 min -> Red

    -- Convert-Aware Anti-Stuck & Dead-Desync Recovery (100% legit walking / respawn)
    STUCK_XZ_DIST        = 5.0,
    NUDGE_AT_SEC         = 45,
    RESET_AT_SEC         = 105,
    LOOP_WINDOW_SEC      = 720,     -- 3 resets within 12 min trips loop-breaker
    CONVERT_HOLD_SEC     = 6,
    DEAD_RESCUE_SEC      = 12,      -- Try 60 FPS Dead-state sync if stuck dead >12s
    DEAD_REJOIN_SEC      = 30,      -- Clean rejoin if character never respawns after 30s

    -- Reconnect & Session-Lock Backoff
    NORMAL_REJOIN_SEC    = 18,
    LOCK_BACKOFF         = { 120, 180, 240 },
    TP_COOLDOWN_SEC      = 35,
    FLUSH_BASE_SEC       = 10800,   -- 3 hours (+ per-UID stagger)

    -- Silent-Atlas-Freeze Watchdog, Static Map Strip, Discord Webhook & 21-Day Bench Log
    FREEZE_REJOIN_SEC    = 1080,    -- 18 min zero-activity rejoin (catches silent Atlas freezes)
    STATIC_MAP_STRIP     = true,    -- One-time frame-sliced SmoothPlastic/Performance map pass
    DISCORD_WEBHOOK      = "https://discord.com/api/webhooks/1586465504178995235/8xQcp8sfJu0GnUcjmKF9o79fG99BAg8RgADAsrtrw7CCc5l2G7U0a-z0ycmficHCgSvk", -- Alert-only Discord webhook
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
local GuiService = game:GetService("GuiService")
local loadDeadline = os.clock() + 20
while not game:IsLoaded() and os.clock() < loadDeadline do
    local okE, msg = pcall(function() return GuiService:GetErrorMessage() end)
    if okE and type(msg) == "string" and msg ~= "" then break end
    local okC, cg0 = pcall(function() return game:GetService("CoreGui") end)
    if okC and cg0 then
        local pg0 = cg0:FindFirstChild("RobloxPromptGui")
        local ov0 = pg0 and pg0:FindFirstChild("promptOverlay")
        if ov0 and ov0:FindFirstChild("ErrorPrompt", true) then break end
    end
    task.wait(0.5)
end
if game.PlaceId ~= 0 and game.PlaceId ~= M.CFG.PLACE_ID then return end

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.__ATLAS_MASTER_ACTIVE then return end
env.__ATLAS_MASTER_ACTIVE = true

-- Shared Zero-Override Coordination Bus (preserve fields if CUSTOM_PROG loaded first)
env.BSS_BUS = env.BSS_BUS or {}
local BUS = env.BSS_BUS
if BUS.atlasReady == nil then BUS.atlasReady = false end
if BUS.isReconnecting == nil then BUS.isReconnecting = false end
if BUS.hiveBurstActive == nil then BUS.hiveBurstActive = false end
if BUS.isConverting == nil then BUS.isConverting = false end
if BUS.honeyPerHr == nil then BUS.honeyPerHr = 0 end
if BUS.progSummary == nil then BUS.progSummary = "" end
if BUS.milestoneMsg == nil then BUS.milestoneMsg = nil end
env.ATLAS_BOOT_READY = BUS.atlasReady

-- Services
M.S = {
    Players      = game:GetService("Players"),
    RunService   = game:GetService("RunService"),
    Lighting     = game:GetService("Lighting"),
    StarterGui   = game:GetService("StarterGui"),
    SoundService = game:GetService("SoundService"),
    GuiService   = GuiService,
    Teleport     = game:GetService("TeleportService"),
    VirtualUser  = game:GetService("VirtualUser"),
    Stats        = game:GetService("Stats"),
    HttpService  = game:GetService("HttpService"),
    CoreGui      = game:GetService("CoreGui"),
}

while not M.S.Players.LocalPlayer do task.wait(0.2) end
local LP = M.S.Players.LocalPlayer
local UID = tonumber(LP.UserId) or 0
local SLOT = UID % 8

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
    loopAlerted      = false,
    currentFps       = M.CFG.BOOT_FPS,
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
    lastConvertClock = 0,
    lastPos          = nil,
    stuckHoney       = nil,
    stuckPollen      = nil,
    stuckSec         = 0,
    idleTicks        = 0,
    nudgeDone        = false,
    isNudging        = false,
    deadSec          = 0,
    deadRescueTried  = false,
    resetTimes       = { 0, 0, 0 },
    resetIdx         = 1,
    loopTripped      = false,
    loopTripHoney    = 0,

    -- Deferred VFX Queue & Late-Folder Flags
    vfxQueue         = {},
    vfxHead          = 1,
    vfxTail          = 0,
    hookedParticles  = false,
    hookedBees       = false,
    hookedCamRef     = nil,
    camSignalHooked  = false,

    -- Reconnect Teleport Status
    tpFailed         = false,
    lastTpResult     = nil,
}

--====================================================================
-- 1. UTILITIES & PER-USERID FILE ISOLATION
--====================================================================
M.U = {}

function M.U.setFps(fps)
    fps = math.max(M.CFG.STEADY_FPS, math.floor(fps))
    M.ST.currentFps = fps
    if type(setfpscap) == "function" then
        pcall(setfpscap, fps)
    end
end

function M.U.set3D(enabled)
    M.ST.render3D = (enabled == true)
    pcall(function()
        M.S.RunService:Set3dRenderingEnabled(M.ST.render3D)
    end)
    if M.UI and M.UI.update3DBtn then
        M.UI.update3DBtn()
    end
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
        pcall(writefile, path, tostring(content))
    end
end

function M.U.delFile(path)
    if type(isfile) == "function" and type(delfile) == "function" then
        local okE, exists = pcall(isfile, path)
        if okE and exists then pcall(delfile, path) end
    end
end

function M.U.getCoreStat(name)
    local cs = LP:FindFirstChild("CoreStats")
    if not cs then return nil end
    local obj = cs:FindFirstChild(name)
    if obj and type(obj.Value) == "number" then return obj.Value end
    return nil
end

function M.U.getRamMb()
    local ok, mb = pcall(function() return M.S.Stats:GetTotalMemoryUsageMb() end)
    if ok and type(mb) == "number" and mb > 0 then return mb end
    return (collectgarbage("count") or 0) / 1024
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
    if mb >= 1024 then return string.format("%.1fG", mb / 1024) end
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
    task.spawn(function()
        ok, res = pcall(function() return game:HttpGet(url) end)
        done = true
    end)
    local deadline = os.clock() + (timeoutSec or 15)
    while not done and os.clock() < deadline do
        if BUS.isReconnecting then return false, "reconnecting" end
        task.wait(0.25)
    end
    return done and ok, done and res or "timeout"
end

function M.U.compileLua(source)
    if type(source) ~= "string" or #source < 40 then return nil end
    local trimmed = source:match("^%s*(.-)%s*$") or ""
    if trimmed == "" or trimmed:sub(1, 1) == "<" then return nil end
    local fn = loadstring(source)
    return (type(fn) == "function") and fn or nil
end

function M.U.sendWebhook(title, detail)
    local url = M.CFG.DISCORD_WEBHOOK
    if type(url) ~= "string" or #url < 20 then return end
    local req = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(http) == "table" and type(http.request) == "function" and http.request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
    if not req then return end
    local body = string.format(
        "**[%s | UID %d]** %s\n%s | RAM: %s | Rate: %s/h | PT:%d",
        tostring(LP.Name), UID, tostring(title), tostring(detail or ""),
        M.U.fmtRam(M.ST.lastRamMb), M.U.fmtNum(BUS.honeyPerHr), M.ST.pineCrowd
    )
    task.spawn(function()
        pcall(function()
            local payload = M.S.HttpService:JSONEncode({ content = body })
            req({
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
    local existing = M.U.readStr(path)
    local header = "UnixTime,UptimeHrs,Honey,HoneyPerHr,RamMB,ProgSummary\n"
    if not existing or #existing == 0 then existing = header end
    local uptimeHrs = string.format("%.2f", (now - M.ST.bootClock) / 3600)
    local honey = M.U.getCoreStat("Honey") or 0
    local cleanProg = tostring(BUS.progSummary or ""):gsub("[,\r\n]", " ")
    local row = string.format(
        "%d,%s,%.0f,%d,%d,%s\n",
        os.time(), uptimeHrs, honey, tonumber(BUS.honeyPerHr) or 0, math.floor(M.ST.lastRamMb), cleanProg
    )
    M.U.writeStr(path, existing .. row)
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
        if cur.Parent == workspace and M.PROTECTED[cur.Name] then
            return true
        end
        cur = cur.Parent
    end
    return false
end

function M.VFX.enqueue(inst)
    if not inst or (M.ST.vfxTail - M.ST.vfxHead) > 600 then return end
    M.ST.vfxTail = M.ST.vfxTail + 1
    M.ST.vfxQueue[M.ST.vfxTail] = inst
end

function M.VFX.stripObject(inst, hideParts)
    if not inst or not inst.Parent then return end
    if M.VFX.isProtected(inst) then return end

    local cls = inst.ClassName
    if cls == "ParticleEmitter" or cls == "Trail" or cls == "Beam"
        or cls == "Fire" or cls == "Smoke" or cls == "Sparkles"
        or cls == "PointLight" or cls == "SpotLight" or cls == "SurfaceLight"
        or cls == "Highlight" or cls == "BillboardGui" then
        pcall(function() inst.Enabled = false end)
    elseif cls == "Explosion" then
        pcall(function() inst.Visible = false end)
    elseif cls == "Sound" then
        pcall(function() inst.Volume = 0; inst.Playing = false end)
    elseif inst:IsA("BasePart") then
        pcall(function()
            inst.CastShadow = false
            if hideParts then inst.LocalTransparencyModifier = 1 end
        end)
    elseif cls == "Decal" or cls == "Texture" then
        if hideParts then pcall(function() inst.Transparency = 1 end) end
    end
end

function M.VFX.cullSubtree(root, hideParts)
    if not root or not root.Parent or M.VFX.isProtected(root) then return end
    M.VFX.stripObject(root, hideParts)
    for _, d in ipairs(root:GetDescendants()) do
        M.VFX.stripObject(d, hideParts)
    end
end

function M.VFX.drainQueue(budget)
    local st = M.ST
    local done = 0
    while st.vfxHead <= st.vfxTail and done < budget do
        local entry = st.vfxQueue[st.vfxHead]
        st.vfxQueue[st.vfxHead] = nil
        st.vfxHead = st.vfxHead + 1
        if entry and entry.Parent then
            -- hideParts = true for Particles, Bees, and other players (isProtected guards LP.Character & map)
            M.VFX.cullSubtree(entry, true)
        end
        done = done + 1
    end
    if st.vfxHead > st.vfxTail then
        st.vfxHead = 1
        st.vfxTail = 0
    end
end

function M.VFX.hookOtherPlayer(plr)
    if plr == LP then return end
    local function onChar(char)
        task.defer(function()
            if char and char.Parent then M.VFX.enqueue(char) end
        end)
    end
    if plr.Character then onChar(plr.Character) end
    plr.CharacterAdded:Connect(onChar)
end

-- Safe to re-call on 30s tick so late-spawning Particles/Bees/Camera are always caught!
function M.VFX.ensureFolderHooks()
    local st = M.ST
    local function hookCam()
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam and cam ~= st.hookedCamRef then
                st.hookedCamRef = cam
                for _, child in ipairs(cam:GetDescendants()) do
                    M.VFX.stripObject(child, false)
                end
                cam.DescendantAdded:Connect(function(d)
                    M.VFX.stripObject(d, false)
                end)
            end
        end)
    end
    if not st.camSignalHooked then
        st.camSignalHooked = true
        pcall(function() workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam) end)
    end
    hookCam()

    if not st.hookedParticles then
        local pf = workspace:FindFirstChild("Particles")
        if pf then
            st.hookedParticles = true
            for _, c in ipairs(pf:GetChildren()) do M.VFX.enqueue(c) end
            pf.ChildAdded:Connect(function(c) M.VFX.enqueue(c) end)
        end
    end

    if not st.hookedBees then
        local bf = workspace:FindFirstChild("Bees")
        if bf then
            st.hookedBees = true
            for _, c in ipairs(bf:GetChildren()) do M.VFX.enqueue(c) end
            bf.ChildAdded:Connect(function(c) M.VFX.enqueue(c) end)
        end
    end
end

function M.VFX.initOnce()
    M.U.hideCoreGui()
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
    pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)

    local L = M.S.Lighting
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
    L.ChildAdded:Connect(function(child)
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
    for _, snd in ipairs(workspace:GetChildren()) do
        if snd:IsA("Sound") then
            pcall(function() snd.Volume = 0; snd:Stop() end)
        end
    end

    for _, plr in ipairs(M.S.Players:GetPlayers()) do
        M.VFX.hookOtherPlayer(plr)
    end
    M.S.Players.PlayerAdded:Connect(M.VFX.hookOtherPlayer)
end

function M.VFX.runStaticMapStrip()
    if not M.CFG.STATIC_MAP_STRIP then return end
    local all = workspace:GetDescendants()
    local slice = os.clock()
    for i = 1, #all do
        if BUS.isReconnecting then return end
        local obj = all[i]
        if obj and obj.Parent and not M.VFX.isProtected(obj) then
            if obj:IsA("BasePart") then
                pcall(function()
                    obj.Material = Enum.Material.SmoothPlastic
                    obj.Reflectance = 0
                    obj.CastShadow = false
                    if obj:IsA("MeshPart") then
                        obj.RenderFidelity = Enum.RenderFidelity.Performance
                    end
                end)
            elseif obj:IsA("SurfaceAppearance") then
                pcall(function() obj:Destroy() end)
            end
        end
        if (os.clock() - slice) > 0.004 then
            task.wait(0.08)
            slice = os.clock()
        end
    end
end

--====================================================================
-- 3. UI PILL ("AtlasV6Status" @ Top-Right Y=114) & RECONNECT OVERLAY
--====================================================================
M.UI = {}

function M.UI.setStatusText(txt)
    if M.UI.lbl and M.UI.lbl.Parent then
        pcall(function() M.UI.lbl.Text = tostring(txt or "") end)
    end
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
    bar.AnchorPoint = Vector2.new(1, 0)
    bar.Position = UDim2.new(1, -8, 0, 114)
    bar.Size = UDim2.new(0, 238, 0, 22)
    bar.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
    bar.BackgroundTransparency = 0.15
    bar.BorderSizePixel = 0
    bar.Parent = sg

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = bar

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.2
    stroke.Color = Color3.fromRGB(55, 200, 110)
    stroke.Parent = bar

    local lbl = Instance.new("TextLabel")
    lbl.Name = "Telemetry"
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 6, 0, 0)
    lbl.Size = UDim2.new(1, -44, 1, 0)
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextColor3 = Color3.fromRGB(230, 240, 235)
    lbl.Text = "BOOT..."
    lbl.Parent = bar

    local btn = Instance.new("TextButton")
    btn.Name = "Toggle3D"
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -3, 0.5, 0)
    btn.Size = UDim2.new(0, 34, 0, 16)
    btn.BackgroundColor3 = Color3.fromRGB(40, 95, 65)
    btn.Font = Enum.Font.Code
    btn.TextSize = 10
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = "[3D]"
    btn.AutoButtonColor = true
    btn.Parent = bar

    local bCorner = Instance.new("UICorner")
    bCorner.CornerRadius = UDim.new(0, 4)
    bCorner.Parent = btn

    btn.Activated:Connect(function()
        if BUS.isReconnecting then return end
        local next3D = not M.ST.render3D
        M.ST.manual3DOverride = next3D
        M.ST.manual2DLocked = not next3D
        M.ST.auto2DActive = false
        M.U.set3D(next3D)
    end)

    M.UI.sg = sg
    M.UI.bar = bar
    M.UI.stroke = stroke
    M.UI.lbl = lbl
    M.UI.btn = btn
    end)
end

function M.UI.update3DBtn()
    if not M.UI.btn then return end
    if M.ST.render3D then
        M.UI.btn.Text = "[3D]"
        M.UI.btn.BackgroundColor3 = Color3.fromRGB(40, 95, 65)
    else
        M.UI.btn.Text = M.ST.auto2DActive and "[2A]" or "[2D]"
        M.UI.btn.BackgroundColor3 = Color3.fromRGB(55, 75, 130)
    end
end

function M.UI.refreshPill()
    if not M.UI.lbl then return end
    local st = M.ST
    local rateStr = M.U.fmtNum(BUS.honeyPerHr) .. "/h"
    local rcTag = st.rcConfirmed and " RC+" or ""
    M.UI.lbl.Text = string.format(
        "%df %s %s PT:%d%s",
        st.currentFps, M.U.fmtRam(st.lastRamMb), rateStr, st.pineCrowd, rcTag
    )

    if st.loopTripped or st.stallSec >= M.CFG.STALL_RED_SEC then
        M.UI.stroke.Color = Color3.fromRGB(235, 65, 65)
        M.UI.bar.BackgroundColor3 = Color3.fromRGB(48, 16, 16)
    elseif st.stallSec >= M.CFG.STALL_AMBER_SEC or st.auto2DActive then
        M.UI.stroke.Color = Color3.fromRGB(240, 175, 45)
        M.UI.bar.BackgroundColor3 = Color3.fromRGB(42, 32, 14)
    else
        M.UI.stroke.Color = Color3.fromRGB(55, 200, 110)
        M.UI.bar.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
    end
    M.UI.update3DBtn()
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

function M.RECON.nextBackoff(mode)
    if mode == "lock" then
        local now = os.time()
        local strikes = 1
        local raw = M.U.readStr(M.ST.lockFile)
        if raw then
            local sStr, tStr = raw:match("^(%d+)|(%d+)$")
            local prevS, prevT = tonumber(sStr), tonumber(tStr)
            if prevS and prevT and (now - prevT) >= 0 and (now - prevT) < 1800 then
                strikes = math.min(prevS + 1, #M.CFG.LOCK_BACKOFF)
            end
        end
        M.U.writeStr(M.ST.lockFile, tostring(strikes) .. "|" .. tostring(now))
        return M.CFG.LOCK_BACKOFF[strikes] + (UID % 17), strikes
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
        if ep then
            for _, d in ipairs(ep:GetDescendants()) do
                if d:IsA("TextLabel") and type(d.Text) == "string" and #d.Text > 0 then
                    text = text .. " " .. d.Text
                end
            end
        end
    end
    return text
end

function M.RECON.trigger(reason, mode)
    if M.RECON.active then return end
    M.RECON.active = true
    BUS.isReconnecting = true

    -- Always restore 3D and 60 FPS for clean prompt visibility & teleport
    M.U.set3D(true)
    M.U.setFps(M.CFG.BOOT_FPS)

    task.spawn(function()
        local waitSec, strikes = M.RECON.nextBackoff(mode or "normal")
        local label = (mode == "lock") and string.format("%s (x%d)", reason, strikes) or reason

        local rem = waitSec
        while rem > 0 do
            M.UI.showReconnectOverlay(label, rem)
            task.wait(1)
            rem = rem - 1
        end

        while true do
            local lastTp = tonumber(M.U.readStr(M.ST.rejoinFile) or "0") or 0
            local elapsed = os.time() - lastTp
            if elapsed >= 0 and elapsed < M.CFG.TP_COOLDOWN_SEC then
                M.UI.showReconnectOverlay("TP Guard", M.CFG.TP_COOLDOWN_SEC - elapsed)
                task.wait(1)
            else
                M.ST.tpFailed = false
                M.ST.lastTpResult = nil
                M.U.writeStr(M.ST.rejoinFile, tostring(os.time()))
                M.UI.showReconnectOverlay("Teleporting...", 0)
                pcall(function() M.S.Teleport:Teleport(M.CFG.PLACE_ID, LP) end)

                for cd = M.CFG.TP_COOLDOWN_SEC, 1, -1 do
                    M.UI.showReconnectOverlay("Awaiting TP", cd)
                    task.wait(1)
                    if M.ST.tpFailed then break end
                end

                if M.ST.lastTpResult == Enum.TeleportResult.Flooded then
                    for extra = 25, 1, -1 do
                        M.UI.showReconnectOverlay("TP Flooded", extra)
                        task.wait(1)
                    end
                end
            end
        end
    end)
end

function M.RECON.handleErrorSignal(rawMsg)
    if M.RECON.active then return end
    task.spawn(function()
        task.wait(0.8) -- Let ErrorPrompt UI finish populating
        if M.RECON.active then return end

        local codeVal, codeStr = 0, ""
        pcall(function()
            local c = M.S.GuiService:GetErrorCode()
            codeVal = c.Value
            codeStr = tostring(c):lower()
        end)
        -- Ignore transient Teleport codes 769-775
        if (codeVal >= 769 and codeVal <= 775)
            or codeStr:find("teleport", 1, true)
            or codeStr:find("placelaunch", 1, true) then
            return
        end

        local liveGuiMsg = ""
        pcall(function() liveGuiMsg = M.S.GuiService:GetErrorMessage() or "" end)
        local fullMsg = (tostring(rawMsg or "") .. " " .. liveGuiMsg .. " " .. M.RECON.readPromptText()):lower()
        if #fullMsg <= 2 and codeVal == 0 then return end

        if M.RECON.isSessionLockText(fullMsg) then
            M.RECON.trigger("Session Lock", "lock")
            return
        end

        if fullMsg:find("teleport", 1, true) or fullMsg:find("server is full", 1, true) or fullMsg:find("game is full", 1, true) then
            return
        end

        if codeVal == 273 or fullMsg:find("same account", 1, true) or fullMsg:find("273", 1, true) then
            M.RECON.trigger("Same Account #273", "273")
        else
            M.RECON.trigger("DC #" .. tostring(codeVal), "normal")
        end
    end)
end

function M.RECON.hook()
    -- Anti-AFK (prevents 20-min Error 278 idle kicks)
    LP.Idled:Connect(function()
        pcall(function()
            M.S.VirtualUser:CaptureController()
            M.S.VirtualUser:ClickButton2(Vector2.new())
        end)
    end)

    -- Teleport failure feedback
    M.S.Teleport.TeleportInitFailed:Connect(function(player, result)
        if player ~= LP then return end
        M.ST.lastTpResult = result
        if M.RECON.active then M.ST.tpFailed = true end
    end)

    -- Hook 1: GuiService (live + already-present loading screen error)
    pcall(function()
        M.S.GuiService.ErrorMessageChanged:Connect(function(msg)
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
    local function watchOverlay(rpg, overlay)
        local function onChild(child)
            local ep = (child.Name == "ErrorPrompt") and child or child:FindFirstChild("ErrorPrompt", true)
            if not ep then return end
            task.defer(function()
                task.wait(0.4)
                if not ep.Parent then return end
                local vis = true
                pcall(function()
                    if rpg:IsA("ScreenGui") and not rpg.Enabled then vis = false end
                    if overlay:IsA("GuiObject") and not overlay.Visible then vis = false end
                    if ep:IsA("GuiObject") and not ep.Visible then vis = false end
                end)
                if vis then M.RECON.handleErrorSignal("") end
            end)
        end

        local curEp = overlay:FindFirstChild("ErrorPrompt", true)
        if curEp then onChild(curEp) end
        overlay.ChildAdded:Connect(onChild)
    end

    local rpg = M.S.CoreGui:FindFirstChild("RobloxPromptGui")
    if rpg then
        local ov = rpg:FindFirstChild("promptOverlay")
        if ov then
            watchOverlay(rpg, ov)
        else
            rpg.ChildAdded:Connect(function(c)
                if c.Name == "promptOverlay" then watchOverlay(rpg, c) end
            end)
        end
    end
end

--====================================================================
-- 5. ONE-SHOT RED CANNON PATCHER (Join Only, Zero Watchers / Zero getgc)
--====================================================================
M.RC = {}

local TOGGLE_FIELDS = { "Value", "value", "State", "state", "Enabled", "enabled", "CurrentValue", "Toggled", "Checked" }
local TOGGLE_SETTERS = { "SetValue", "setValue", "Set", "set", "SetState", "Toggle" }

function M.RC.normKey(k)
    return (string.lower(tostring(k or "")):gsub("[^%w]", ""))
end

function M.RC.isRedCannonKey(nk)
    return nk == "useredcannon" or nk == "redcannon" or nk == "autoredcannon"
end

function M.RC.isDisableKey(nk)
    return nk == "prog" or nk == "progblender" or nk == "autorejoin"
end

function M.RC.patchTable(tbl, depth, visited, invokeSetters)
    if type(tbl) ~= "table" or depth > 4 or visited[tbl] then return false, false end
    visited[tbl] = true
    local changed, rcFound = false, false

    for k, v in pairs(tbl) do
        if type(k) == "string" then
            local nk = M.RC.normKey(k)
            if M.RC.isRedCannonKey(nk) then
                rcFound = true
                if v == false then
                    if pcall(function() tbl[k] = true end) then changed = true end
                elseif type(v) == "table" then
                    for _, f in ipairs(TOGGLE_FIELDS) do
                        local cur = rawget(v, f)
                        if cur == false then
                            if invokeSetters then
                                for _, m in ipairs(TOGGLE_SETTERS) do
                                    local okM, fn = pcall(function() return v[m] end)
                                    if okM and type(fn) == "function" then pcall(fn, v, true) end
                                end
                            end
                            pcall(function() v[f] = true end)
                            if invokeSetters then
                                local cb = rawget(v, "Callback") or rawget(v, "callback")
                                if type(cb) == "function" then pcall(cb, true) end
                            end
                            changed = true
                        end
                    end
                end
            elseif M.RC.isDisableKey(nk) then
                if v == true then
                    if pcall(function() tbl[k] = false end) then changed = true end
                elseif type(v) == "table" then
                    for _, f in ipairs(TOGGLE_FIELDS) do
                        if rawget(v, f) == true then
                            pcall(function() v[f] = false end)
                            changed = true
                        end
                    end
                end
            elseif type(v) == "table" then
                local c2, f2 = M.RC.patchTable(v, depth + 1, visited, invokeSetters)
                if c2 then changed = true end
                if f2 then rcFound = true end
            end
        elseif type(v) == "table" then
            local c2, f2 = M.RC.patchTable(v, depth + 1, visited, invokeSetters)
            if c2 then changed = true end
            if f2 then rcFound = true end
        end
    end
    return changed, rcFound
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
                    and not pl:find("atlas_cache", 1, true)
                    and not pl:find("atlas_rejoin", 1, true)
                    and not pl:find("atlas_lock", 1, true)
                    and not pl:find("atlas_master", 1, true) then
                    local raw = M.U.readStr(p)
                    if raw and #raw >= 2 and #raw <= 300000 and raw:match("^%s*{") then
                        local rl = raw:lower()
                        if rl:find("red cannon", 1, true) or rl:find("redcannon", 1, true) or rl:find("progblender", 1, true) then
                            local okD, data = pcall(M.S.HttpService.JSONDecode, M.S.HttpService, raw)
                            if okD and type(data) == "table" then
                                local changed, rcFound = M.RC.patchTable(data, 1, {}, false)
                                if rcFound then M.ST.rcConfirmed = true end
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

function M.RC.postBootOneShot()
    local visited = {}
    local roots = { "Toggles", "Flags", "Options", "AtlasConfig", "AtlasSettings", "Atlas", "atlas", "Settings", "Config" }
    for _, container in ipairs({ env, _G }) do
        if type(container) == "table" then
            for _, key in ipairs(roots) do
                local sub = rawget(container, key)
                if type(sub) == "table" then
                    local _, found = M.RC.patchTable(sub, 1, visited, true)
                    if found then M.ST.rcConfirmed = true end
                end
            end
        end
    end
end

--====================================================================
-- 6. THREAD 1 (1.5s): CONVERT TRACKER, VFX DRAIN & XZ ANTI-STUCK
--====================================================================
M.GUARD = {}

function M.GUARD.step()
    local st = M.ST
    local now = os.clock()

    -- Drain batched VFX queue (max 40 items/tick -> zero frame spikes)
    M.VFX.drainQueue(40)

    -- Zero-remote Pollen-decreasing conversion check
    local pollen = M.U.getCoreStat("Pollen")
    local honey = M.U.getCoreStat("Honey")
    if pollen then
        if st.lastPollen >= 0 and pollen < st.lastPollen then
            st.lastConvertClock = now
        end
        st.lastPollen = pollen
    end
    BUS.isConverting = (now - st.lastConvertClock) <= M.CFG.CONVERT_HOLD_SEC

    if not BUS.atlasReady or BUS.isReconnecting then
        st.stuckSec = 0
        st.nudgeDone = false
        return
    end

    -- Dead-Desync Recovery (runs BEFORE convert/loop gates so 15 FPS client-dead desyncs recover fast!)
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")

    local isDead = (not char) or (not hum) or (not hrp) or (hum.Health <= 0)
    if not isDead then
        local okSt, hSt = pcall(function() return hum:GetState() end)
        if okSt and hSt == Enum.HumanoidStateType.Dead then
            isDead = true
        elseif head and head:IsA("BasePart") and (head.Position - hrp.Position).Magnitude > 10 then
            -- Detects client-side BreakJoints zombie desync (head detached from body!)
            isDead = true
        end
    end

    if isDead then
        st.stuckSec = 0
        st.nudgeDone = false
        st.lastPos = nil
        st.deadSec = st.deadSec + M.CFG.FAST_TICK

        -- Boost to 60 FPS during death/respawn so Roblox never drops death/respawn replication at 15 FPS
        if st.currentFps < M.CFG.BOOT_FPS then
            M.U.setFps(M.CFG.BOOT_FPS)
        end

        -- 12s stuck dead: force server-side Dead state replication once
        if st.deadSec >= M.CFG.DEAD_RESCUE_SEC and not st.deadRescueTried then
            st.deadRescueTried = true
            pcall(function()
                if hum and hum.Parent then
                    hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
                    hum:ChangeState(Enum.HumanoidStateType.Dead)
                    hum.Health = 0
                end
                if char and char.Parent then
                    char:BreakJoints()
                end
            end)
        end

        -- 30s stuck dead: server desync confirmed -> clean rejoin immediately (never stays dead forever!)
        if st.deadSec >= M.CFG.DEAD_REJOIN_SEC then
            M.U.sendWebhook("Dead Desync (30s)", "Character stuck dead >30s | " .. tostring(BUS.progSummary))
            M.RECON.trigger("Dead Desync", "normal")
        end
        return
    elseif st.deadSec > 0 then
        -- Character cleanly respawned -> restore 15 FPS steady cap immediately
        st.deadSec = 0
        st.deadRescueTried = false
        if not st.isNudging and not BUS.isReconnecting then
            M.U.setFps(M.CFG.STEADY_FPS)
        end
    end

    -- Pause Anti-Stuck during Hive burst or active conversion
    if BUS.hiveBurstActive or BUS.isConverting then
        st.stuckSec = 0
        st.nudgeDone = false
        return
    end

    -- Auto-clear 3-reset loop-breaker once Honey resumes flowing
    if st.loopTripped then
        if (honey or 0) - st.loopTripHoney >= 1000 then
            st.loopTripped = false
            st.loopAlerted = false
            st.resetTimes = { 0, 0, 0 }
        else
            return
        end
    end

    -- Movement-intent gate: tolerate brief Atlas waypoint pauses (require 3 idle ticks = 4.5s before wiping stuckSec!)
    local moveDir = hum.MoveDirection
    local hState = hum:GetState()
    local hasIntent = moveDir.Magnitude > 0.05 or hum.Jump == true
        or hState == Enum.HumanoidStateType.Jumping
        or hState == Enum.HumanoidStateType.Freefall
        or hState == Enum.HumanoidStateType.Climbing
    local pos = hrp.Position

    if not hasIntent then
        st.idleTicks = st.idleTicks + 1
        if st.idleTicks >= 3 then
            st.stuckSec = 0
            st.nudgeDone = false
            st.lastPos = pos
            st.stuckHoney = honey
            st.stuckPollen = pollen
        end
        return
    end
    st.idleTicks = 0

    -- Measure HORIZONTAL XZ distance + unchanged Honey/Pollen (catches ledge jump-spam, ignores active bubble farming!)
    local isStuck = false
    if st.lastPos then
        local dx = pos.X - st.lastPos.X
        local dz = pos.Z - st.lastPos.Z
        local xzSq = (dx * dx) + (dz * dz)
        local maxSq = M.CFG.STUCK_XZ_DIST * M.CFG.STUCK_XZ_DIST
        if xzSq < maxSq and honey == st.stuckHoney and pollen == st.stuckPollen then
            isStuck = true
        end
    end

    if isStuck then
        st.stuckSec = st.stuckSec + M.CFG.FAST_TICK
    else
        st.stuckSec = 0
        st.nudgeDone = false
        st.lastPos = pos
        st.stuckHoney = honey
        st.stuckPollen = pollen
        return
    end

    -- 45s: Legit physics nudge (brief 45 FPS hop + perpendicular walk input; guaranteed FPS restore!)
    if st.stuckSec >= M.CFG.NUDGE_AT_SEC and not st.nudgeDone then
        st.nudgeDone = true
        st.isNudging = true
        M.U.setFps(M.CFG.NUDGE_FPS)
        pcall(function()
            local side = Vector3.new(-moveDir.Z, 0, moveDir.X)
            if side.Magnitude < 0.05 then side = Vector3.new(1, 0, 0) end
            side = side.Unit * ((math.floor(now) % 2 == 0) and 1 or -1)
            hum.Jump = true
            hum:Move(side, false)
            task.wait(0.45)
            if hum and hum.Parent then hum:Move(Vector3.new(0, 0, 0), false) end
        end)
        st.isNudging = false
        if not BUS.isReconnecting then M.U.setFps(M.CFG.STEADY_FPS) end
        return
    end

    -- 105s: Clean Hive reset with 3-resets-in-12-min loop-breaker
    if st.stuckSec >= M.CFG.RESET_AT_SEC then
        local oldest = st.resetTimes[st.resetIdx]
        if oldest > 0 and (now - oldest) <= M.CFG.LOOP_WINDOW_SEC then
            st.loopTripped = true
            st.loopTripHoney = honey or 0
            st.stuckSec = 0
            st.nudgeDone = false
            if not st.loopAlerted then
                st.loopAlerted = true
                M.U.sendWebhook("Loop-Breaker Tripped", "3 resets in 12m | " .. tostring(BUS.progSummary))
            end
            M.UI.refreshPill()
            return
        end
        st.resetTimes[st.resetIdx] = now
        st.resetIdx = (st.resetIdx % 3) + 1
        st.stuckSec = 0
        st.nudgeDone = false
        st.isNudging = true
        M.U.setFps(M.CFG.BOOT_FPS)
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
            hum:ChangeState(Enum.HumanoidStateType.Dead)
            hum.Health = 0
        end)
        task.wait(1.2)
        st.isNudging = false
    end
end

--====================================================================
-- 7. THREAD 2 (30s): EARNED HONEY/HR, RAM AUTO-2D, PT CROWD & FLUSH
--====================================================================
M.TELEM = {}

function M.TELEM.updateHoneyRing(now)
    local st = M.ST
    local honey = M.U.getCoreStat("Honey")
    if not honey then return end

    -- Track cumulative earned Honey so spending Honey on gear/slots/treats NEVER drops Honey/hr to 0!
    if st.prevRawHoney == nil then
        st.prevRawHoney = honey
    else
        if honey > st.prevRawHoney then
            st.earnedTotal = st.earnedTotal + (honey - st.prevRawHoney)
        end
        st.prevRawHoney = honey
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

    if BUS.atlasReady and st.ringCount >= 2 then
        if BUS.honeyPerHr < M.CFG.STALL_RATE_MIN then
            st.stallSec = st.stallSec + M.CFG.SLOW_TICK
            if st.stallSec >= M.CFG.STALL_RED_SEC and not st.stallAlerted then
                st.stallAlerted = true
                M.U.sendWebhook("Red Stall (20m)", "0 Honey/hr for 20m | " .. tostring(BUS.progSummary))
            end
        else
            st.stallSec = 0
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

function M.TELEM.checkRamAndFlush(now)
    local st = M.ST
    local mb = M.U.getRamMb()
    st.lastRamMb = mb

    -- Re-assert 15 FPS floor cleanly on 30s tick (when not nudging or respawning) + catch late-spawning folders
    if not st.isNudging and st.deadSec == 0 and not BUS.isReconnecting then M.U.setFps(M.CFG.STEADY_FPS) end
    M.VFX.ensureFolderHooks()

    -- Hard OOM Guard (2350MB x 3 strikes)
    if mb >= M.CFG.RAM_OOM_MB then
        st.oomStrikes = st.oomStrikes + 1
        if st.oomStrikes >= M.CFG.RAM_OOM_STRIKES then
            M.U.sendWebhook("OOM Rejoin", "RAM hit " .. M.U.fmtRam(mb) .. " | " .. tostring(BUS.progSummary))
            M.RECON.trigger("OOM " .. M.U.fmtRam(mb), "normal")
            return
        end
    else
        st.oomStrikes = 0
    end

    -- Soft RAM Auto-2D Hysteresis (1950MB on / <1700MB clear)
    if mb >= M.CFG.RAM_SOFT_2D_MB then
        if st.render3D and not st.manual3DOverride then
            st.auto2DActive = true
            M.U.set3D(false)
        end
    elseif mb < M.CFG.RAM_CLEAR_2D_MB and st.auto2DActive then
        st.auto2DActive = false
        if not M.CFG.DISABLE_3D_ON_SETTLE and not st.manual2DLocked then
            M.U.set3D(true)
        end
    end

    -- Clear session-lock escalation file after 20 min of clean uptime
    if not st.healthyCleared and (now - st.bootClock) >= 1200 then
        st.healthyCleared = true
        M.U.delFile(st.lockFile)
    end

    -- Forward milestone alerts from CUSTOM_PROG (keeps CUSTOM_PROG 100% zero-HTTP!)
    if type(BUS.milestoneMsg) == "string" and #BUS.milestoneMsg > 0 then
        local msg = BUS.milestoneMsg
        BUS.milestoneMsg = nil
        M.U.sendWebhook("Milestone", msg .. " | " .. tostring(BUS.progSummary))
    end

    -- Silent-Atlas-Freeze Watchdog (catches silent Atlas crashes where Anti-AFK prevents Error 278!)
    if M.CFG.FREEZE_REJOIN_SEC > 0 and BUS.atlasReady and not BUS.isReconnecting then
        if BUS.isConverting or BUS.hiveBurstActive then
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
            if moved or curH ~= st.lastActHoney or curP ~= st.lastActPollen then
                st.lastActClock = now
                st.lastActPos = pos
                st.lastActHoney = curH
                st.lastActPollen = curP
            elseif (now - st.lastActClock) >= M.CFG.FREEZE_REJOIN_SEC then
                M.U.sendWebhook("Silent Freeze (18m)", "Zero activity for 18m | " .. tostring(BUS.progSummary))
                M.RECON.trigger("Atlas Freeze 18m", "normal")
                return
            end
        end
    end

    -- Automated 21-Day Benchmark Log (initial baseline row + every 6h, per-UID CSV)
    if M.CFG.BENCH_LOG_SEC > 0 and BUS.atlasReady then
        if (not st.benchInitDone and type(BUS.progSummary) == "string" and #BUS.progSummary > 0)
            or (st.benchInitDone and (now - st.lastBenchClock) >= M.CFG.BENCH_LOG_SEC) then
            st.benchInitDone = true
            st.lastBenchClock = now
            M.U.appendBenchLog(now)
        end
    end

    -- Staggered 3h GPU texture flush
    if (now - st.lastFlushClock) >= st.flushInterval then
        st.lastFlushClock = now
        local pf = workspace:FindFirstChild("Particles")
        if pf then
            for _, c in ipairs(pf:GetChildren()) do M.VFX.enqueue(c) end
        end
        if st.render3D and not BUS.isReconnecting then
            M.U.set3D(false)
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

local SIDEBAR_KW = { "farming", "autofarm", "auto farm", "combat", "quests", "planters", "toys", "rbc" }

function M.BOOT.guiContainers()
    local list = {}
    local root = M.U.guiRoot()
    if root then list[#list + 1] = root end
    if M.S.CoreGui and M.S.CoreGui ~= root then list[#list + 1] = M.S.CoreGui end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then list[#list + 1] = pg end
    return list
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

function M.BOOT.sampleActivity()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    return hrp and hrp.Position or nil, M.U.getCoreStat("Honey"), M.U.getCoreStat("Pollen")
end

function M.BOOT.activityChanged(p0, h0, pol0)
    local p1, h1, pol1 = M.BOOT.sampleActivity()
    if p0 and p1 and (p1 - p0).Magnitude >= 5 then return true end
    if h0 ~= nil and h1 ~= nil and h1 ~= h0 then return true end
    if pol0 ~= nil and pol1 ~= nil and pol1 ~= pol0 then return true end
    return false
end

function M.BOOT.checkAtlasState(beforeSnap)
    local foundShell = false
    for _, parent in ipairs(M.BOOT.guiContainers()) do
        local okC, children = pcall(function() return parent:GetChildren() end)
        if okC and type(children) == "table" then
            for _, g in ipairs(children) do
                if g:IsA("ScreenGui") and not beforeSnap[g] then
                    local n = g.Name:lower()
                    if g.Name ~= "AtlasV6Status" and g.Name ~= "AtlasReconnectOverlay"
                        and not n:find("prog", 1, true)
                        and not n:find("roblox", 1, true)
                        and not n:find("topbar", 1, true)
                        and not n:find("freecam", 1, true)
                        and not n:find("delta", 1, true) then
                        local okD, desc = pcall(function() return g:GetDescendants() end)
                        if okD and type(desc) == "table" and #desc >= 15 then
                            local hasBrand = n:find("atlas", 1, true) ~= nil
                            local matched, hits = {}, 0
                            for _, obj in ipairs(desc) do
                                if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                                    local okT, txt = pcall(function() return obj.Text end)
                                    if okT and type(txt) == "string" and #txt > 0 and #txt <= 48 then
                                        local lt = txt:lower()
                                        if not hasBrand and lt:find("atlas", 1, true) then hasBrand = true end
                                        for _, kw in ipairs(SIDEBAR_KW) do
                                            if not matched[kw] and lt:find(kw, 1, true) then
                                                matched[kw] = true
                                                hits = hits + 1
                                                if hits >= 2 then return "full" end
                                            end
                                        end
                                    end
                                end
                            end
                            if hasBrand then foundShell = true end
                        end
                    end
                end
            end
        end
    end
    return foundShell and "home_only" or "none"
end

function M.BOOT.run()
    -- 1. Immediate safety net (60 FPS + UI + Reconnect/Anti-AFK + VFX cull)
    M.U.setFps(M.CFG.BOOT_FPS)
    M.UI.build()
    M.RECON.hook()
    M.VFX.initOnce()

    -- 2. Wait for client readiness (CoreStats + Character RootPart)
    M.UI.setStatusText("SYNC CLIENT...")
    local gateEnd = os.clock() + M.CFG.BOOT_TIMEOUT
    while os.clock() < gateEnd do
        if BUS.isReconnecting then return end
        local char = LP.Character
        if LP:FindFirstChild("CoreStats") and char and char:FindFirstChild("HumanoidRootPart") then
            break
        end
        task.wait(0.5)
    end
    if BUS.isReconnecting then return end
    if not (LP:FindFirstChild("CoreStats") and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")) then
        M.RECON.trigger("Boot Timeout", "normal")
        return
    end
    M.U.hideCoreGui()

    -- 3. Deterministic per-UserId launch stagger (0s..17.5s across 8 instances)
    local bootDelay = SLOT * 2.5
    if bootDelay > 0 then
        M.UI.setStatusText(string.format("STAGGER %ds...", math.ceil(bootDelay)))
        task.wait(bootDelay)
    end
    if BUS.isReconnecting then return end

    -- 4. Pre-boot one-shot Atlas JSON patch (Red Cannon ON; prog/progblender/rejoin OFF)
    M.RC.patchJsonPreBoot()

    -- 5. Hardened Atlas loader (timeout + cache fallback + Home-Only guard)
    local beforeSnap = M.BOOT.snapshotGuis()
    local p0, h0, pol0 = M.BOOT.sampleActivity()
    local atlasOpened, cacheFailed = false, false
    local retryGaps = { 10, 15, 20, 25, 25 }

    for attempt = 1, M.CFG.MAX_LOAD_ATTEMPTS do
        if BUS.isReconnecting then return end

        if attempt > 1 then
            local pre = M.BOOT.checkAtlasState(beforeSnap)
            if pre == "full" or M.BOOT.activityChanged(p0, h0, pol0) then
                atlasOpened = true
                break
            elseif pre == "home_only" then
                M.RECON.trigger("Atlas Home-Only", "normal")
                return
            end
        end

        M.UI.setStatusText(string.format("LOAD ATLAS %d/%d", attempt, M.CFG.MAX_LOAD_ATTEMPTS))
        local chunk, usedCache = nil, false
        local okNet, src = M.U.httpGetTimeout(M.CFG.ATLAS_URL, 15)
        if okNet then
            chunk = M.U.compileLua(src)
            if chunk then M.U.writeStr(M.CFG.CACHE_FILE, src) end
        end
        if not chunk and not cacheFailed then
            local cached = M.U.readStr(M.CFG.CACHE_FILE)
            chunk = M.U.compileLua(cached)
            if chunk then
                usedCache = true
                M.UI.setStatusText(string.format("CACHE ATLAS %d", attempt))
            end
        end

        if chunk then
            task.spawn(function() xpcall(chunk, function() end) end)
            local maxWait = (attempt == 1) and 40 or 28
            local sawShell, shellAt, t0 = false, 0, os.clock()

            while (not sawShell and (os.clock() - t0) < maxWait)
                or (sawShell and (os.clock() - shellAt) < M.CFG.SIDEBAR_WAIT_SEC) do
                if BUS.isReconnecting then return end
                task.wait(1.5)
                local st = M.BOOT.checkAtlasState(beforeSnap)
                if st == "full" or (sawShell and M.BOOT.activityChanged(p0, h0, pol0)) then
                    atlasOpened = true
                    break
                elseif st == "home_only" and not sawShell then
                    sawShell = true
                    shellAt = os.clock()
                    M.UI.setStatusText("ATLAS TABS WAIT")
                end
            end

            if atlasOpened then
                break
            elseif sawShell then
                if usedCache then M.U.delFile(M.CFG.CACHE_FILE) end
                M.RECON.trigger("Atlas Home-Only", "normal")
                return
            elseif usedCache then
                cacheFailed = true
                M.U.delFile(M.CFG.CACHE_FILE)
            end
        end

        if attempt < M.CFG.MAX_LOAD_ATTEMPTS then
            local gap = retryGaps[attempt] or 20
            M.UI.setStatusText(string.format("RETRY IN %ds", gap))
            task.wait(gap)
        end
    end

    if not atlasOpened then
        M.RECON.trigger("Atlas Load Failed", "normal")
        return
    end

    -- 6. Settle -> One-Shot Post-Boot Red Cannon -> Signal BUS -> 15 FPS Cap
    M.UI.setStatusText("SETTLING...")
    task.wait(M.CFG.SETTLE_AFTER_LOAD)
    if BUS.isReconnecting then return end

    M.RC.postBootOneShot()
    M.ST.lastActClock = os.clock()
    BUS.atlasReady = true
    env.ATLAS_BOOT_READY = true
    M.U.setFps(M.CFG.STEADY_FPS)

    if M.CFG.DISABLE_3D_ON_SETTLE and not M.ST.manual3DOverride then
        M.U.set3D(false)
    end

    -- Attach targeted Particles/Bees/Camera hooks right as Thread 1 starts draining
    M.VFX.ensureFolderHooks()

    -- 7. Start strictly 2 steady-state background threads FIRST so pill & VFX drain immediately
    task.spawn(function()
        while not BUS.isReconnecting do
            pcall(M.GUARD.step)
            task.wait(M.CFG.FAST_TICK)
        end
    end)

    task.spawn(function()
        while not BUS.isReconnecting do
            local now = os.clock()
            pcall(M.TELEM.updateHoneyRing, now)
            pcall(M.TELEM.countPineTreeCrowd)
            pcall(M.TELEM.checkRamAndFlush, now)
            pcall(M.UI.refreshPill)
            task.wait(M.CFG.SLOW_TICK)
        end
    end)

    -- 8. One-time frame-sliced static map strip runs while Threads 1 & 2 are live, then boot thread exits permanently
    pcall(M.VFX.runStaticMapStrip)
end

M.BOOT.run()
