-- ATLAS MAX-STABILITY v4.1 (COMPACT <500 LINES | 49-BOT CENTRALIZED EDITION)
-- 3D ON + 15 FPS + SKY CULL + CACHE-FIRST + RAM/HIVE WATCHDOG + PROG HANDSHAKE
local CONFIG = {
    PLACE_ID = 1537690962, AUTO_SMALL_SERVER = true, MAX_PLAYERS = 3,
    AUTO_RECONNECT = true, RECONNECT_DELAY = 10, FPS_CAP = 15,
    HIDE_CHAT_GUI = true, SHIFT_HONEY_BAR = true, HONEY_OFFSET_X = 75,
    SKY_CAMERA_CULL = true, CAMERA_FOV = 5, HIDE_BEES = true,
    MAX_RAM_MB = 850, MAX_SESSION_MINS = 240,
    ATLAS_URL = "https://scriptblox.com/raw/Bee-Swarm-Simulator-Atlas-BSS-39753",
    CACHE_FIRST = true, CACHE_TTL_HOURS = 24,
    CACHE_FILE = "atlas_cache_v4.lua", CACHE_TS_FILE = "atlas_cache_v4_ts.txt",
    BOOT_TIMEOUT = 60, MAX_LOAD_ATTEMPTS = 5, MIN_ATLAS_GUI_DESC = 15,
    WATCHDOG_GRACE_SEC = 90, STUCK_TIMEOUT = 360,
}

local bootStart = os.clock()
repeat task.wait(0.5) until game:IsLoaded()
if game.PlaceId ~= CONFIG.PLACE_ID then return end

local env = (getgenv and getgenv()) or _G
if env.ATLAS_MAX_V41 then return end
env.ATLAS_MAX_V41, env.ATLAS_BOOT_READY = true, false

local Players, Lighting = game:GetService("Players"), game:GetService("Lighting")
local StarterGui, GuiService = game:GetService("StarterGui"), game:GetService("GuiService")
local HttpService, TeleportService = game:GetService("HttpService"), game:GetService("TeleportService")
local VirtualUser, Stats = game:GetService("VirtualUser"), game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do task.wait(0.2); LocalPlayer = Players.LocalPlayer end

local teleportMode, lastAttemptedJobId, lastTeleportResult = nil, nil, nil
local hopFailed, isReconnecting, reconnectFailed, atlasLoaded = false, false, false, false
local failedJobIds, statusLabel, lastStatusText = {}, nil, "A4: BOOT"

local userSlot = (tonumber(LocalPlayer.UserId) or 1) % 49
local hopDelay = 2 + (userSlot % 12) * 3 + math.random(0, 2)
local netDelay = tonumber(env.ATLAS_START_DELAY) or (6 + (userSlot % 10) * 4 + math.random(0, 3))

local function setStatus(text, bgColor)
    lastStatusText = text
    if statusLabel and statusLabel.Parent then
        pcall(function()
            statusLabel.Text = text
            if bgColor then statusLabel.BackgroundColor3 = bgColor end
        end)
    end
end

local function applyFPS(target)
    if setfpscap then pcall(setfpscap, target) end
end

local function httpGetWithTimeout(url, timeoutSec)
    local done, ok, res = false, false, "timeout"
    task.spawn(function()
        local s, r = pcall(function() return game:HttpGet(url) end)
        ok, res, done = s, r, true
    end)
    local deadline = os.clock() + (timeoutSec or 15)
    while not done and os.clock() < deadline do
        if isReconnecting then return false, "reconnecting" end
        task.wait(0.25)
    end
    if not done then return false, "timeout" end
    return ok, res
end

local function validateLua(source)
    if type(source) ~= "string" or #source < 40 then return nil, "too_short" end
    local trimmed = source:match("^%s*(.-)%s*$") or ""
    if trimmed == "" or trimmed:sub(1, 1) == "<" then return nil, "html_or_empty" end
    local fn, err = loadstring(source)
    if type(fn) ~= "function" then return nil, tostring(err or "compile_error") end
    return fn, nil
end

local function writeCache(source)
    if not writefile then return end
    pcall(writefile, CONFIG.CACHE_FILE, source)
    pcall(writefile, CONFIG.CACHE_TS_FILE, tostring(os.time()))
end

local function readCache(requireFresh)
    if not (isfile and readfile) then return nil end
    local okE, exists = pcall(isfile, CONFIG.CACHE_FILE)
    if not okE or not exists then return nil end
    if requireFresh then
        local okTE, tsExists = pcall(isfile, CONFIG.CACHE_TS_FILE)
        if not okTE or not tsExists then return nil end
        local okT, tsRaw = pcall(readfile, CONFIG.CACHE_TS_FILE)
        if (os.time() - (okT and tonumber(tsRaw) or 0)) > (CONFIG.CACHE_TTL_HOURS * 3600) then return nil end
    end
    local okR, content = pcall(readfile, CONFIG.CACHE_FILE)
    return (okR and type(content) == "string" and #content >= 40) and content or nil
end

-- PHASE 0: INSTANT SAFETY NET (FPS, ANTI-AFK, RECONNECT, GRAPHICS)
applyFPS(CONFIG.FPS_CAP)
task.spawn(function() while not isReconnecting do task.wait(30); applyFPS(CONFIG.FPS_CAP) end end)
LocalPlayer.Idled:Connect(function()
    pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
end)

local function triggerReconnect(reason)
    if not CONFIG.AUTO_RECONNECT or isReconnecting then return end
    isReconnecting, teleportMode = true, "reconnect"
    setStatus("A4: REJOIN", Color3.fromRGB(130, 35, 35))
    task.spawn(function()
        local lowerMsg = string.lower(tostring(reason or ""))
        if string.find(lowerMsg, "273", 1, true) or string.find(lowerMsg, "same account", 1, true) then task.wait(20) end
        while isReconnecting do
            local waitTime = CONFIG.RECONNECT_DELAY + math.random(0, 5)
            if lastTeleportResult == Enum.TeleportResult.Flooded then waitTime = waitTime + 15 end
            task.wait(waitTime)
            reconnectFailed, lastTeleportResult = false, nil
            pcall(function() TeleportService:Teleport(CONFIG.PLACE_ID, LocalPlayer) end)
            for _ = 1, 15 do task.wait(1); if reconnectFailed then break end end
        end
    end)
end

TeleportService.TeleportInitFailed:Connect(function(player, teleportResult)
    if player ~= LocalPlayer then return end
    lastTeleportResult = teleportResult
    if teleportMode == "hop" then
        if lastAttemptedJobId then failedJobIds[lastAttemptedJobId] = true end
        hopFailed = true
    elseif teleportMode == "reconnect" then
        reconnectFailed = true
    else
        local ok, activeErr = pcall(function() return GuiService:GetErrorMessage() end)
        if ok and type(activeErr) == "string" and activeErr ~= "" then triggerReconnect(activeErr) end
    end
end)

local function extractPromptText(prompt)
    local collected = {}
    pcall(function()
        for _, d in ipairs(prompt:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then table.insert(collected, d.Text) end
        end
    end)
    return table.concat(collected, " ")
end

if CONFIG.AUTO_RECONNECT then
    pcall(function()
        GuiService.ErrorMessageChanged:Connect(function(msg)
            if type(msg) == "string" and msg ~= "" then triggerReconnect(msg) end
        end)
        local existingErr = GuiService:GetErrorMessage()
        if type(existingErr) == "string" and existingErr ~= "" then triggerReconnect(existingErr) end
    end)
    task.spawn(function()
        local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
        if not ok or not coreGui then return end
        local promptGui = coreGui:WaitForChild("RobloxPromptGui", 15)
        local overlay = promptGui and promptGui:WaitForChild("promptOverlay", 15)
        if not overlay then return end
        local function handleChild(child)
            if child.Name == "ErrorPrompt" then task.wait(0.5); triggerReconnect(extractPromptText(child)) end
        end
        local existing = overlay:FindFirstChild("ErrorPrompt")
        if existing then handleChild(existing) end
        overlay.ChildAdded:Connect(handleChild)
    end)
end

if CONFIG.HIDE_CHAT_GUI then
    for _, t in ipairs({Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack}) do
        pcall(function() StarterGui:SetCoreGuiEnabled(t, false) end)
    end
end
pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)
pcall(function()
    if sethiddenproperty then pcall(sethiddenproperty, Lighting, "Technology", Enum.Technology.Compatibility) end
    Lighting.GlobalShadows, Lighting.FogEnd, Lighting.Brightness = false, 9e9, 1
    Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0, 0
    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("PostEffect") or obj:IsA("Clouds") or obj:IsA("Atmosphere") or obj:IsA("Sky") then obj:Destroy() end
    end
end)
pcall(function()
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance, terrain.WaterTransparency = 0, 0, 0, 0
        if sethiddenproperty then pcall(sethiddenproperty, terrain, "Decoration", false) end
    end
end)

-- PHASE 2: TIMEOUT-GUARDED SMALL-SERVER HOP
local function hopIfCrowded()
    if not CONFIG.AUTO_SMALL_SERVER or isReconnecting then return end
    setStatus("A4: HOP WAIT")
    task.wait(hopDelay)
    if isReconnecting or #Players:GetPlayers() <= CONFIG.MAX_PLAYERS then return end
    setStatus("A4: HOPPING")
    local url = "https://games.roblox.com/v1/games/" .. tostring(CONFIG.PLACE_ID) .. "/servers/Public?sortOrder=Asc&limit=100"
    local ok, raw = httpGetWithTimeout(url, 12)
    if not ok or type(raw) ~= "string" then return end
    local decOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not decOk or type(data) ~= "table" or type(data.data) ~= "table" then return end
    local candidates = {}
    for _, srv in ipairs(data.data) do
        local playing, maxP = tonumber(srv.playing) or 99, tonumber(srv.maxPlayers) or 6
        if srv.id and srv.id ~= game.JobId and not failedJobIds[srv.id] and playing < CONFIG.MAX_PLAYERS and playing < maxP then
            table.insert(candidates, srv.id)
        end
    end
    if #candidates == 0 then return end
    for _ = 1, math.min(3, #candidates) do
        if isReconnecting then break end
        local targetId = table.remove(candidates, math.random(1, #candidates))
        hopFailed, lastTeleportResult, lastAttemptedJobId, teleportMode = false, nil, targetId, "hop"
        local tpOk = pcall(function() TeleportService:TeleportToPlaceInstance(CONFIG.PLACE_ID, targetId, LocalPlayer) end)
        if not tpOk then failedJobIds[targetId] = true; hopFailed = true end
        for _ = 1, 16 do task.wait(0.5); if hopFailed or isReconnecting then break end end
        if hopFailed and not isReconnecting then task.wait((lastTeleportResult == Enum.TeleportResult.Flooded) and 6 or 2) end
    end
    if teleportMode == "hop" then teleportMode = nil end
end
hopIfCrowded()
if isReconnecting then return end

-- PHASE 3: CLIENT READINESS GATE + STATUS PILL
local function buildStatusPill(pGui)
    pcall(function()
        local oldGui = pGui:FindFirstChild("AtlasV4Status")
        if oldGui then oldGui:Destroy() end
        local gui = Instance.new("ScreenGui")
        gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Parent = "AtlasV4Status", false, 999, pGui
        local lbl = Instance.new("TextLabel")
        lbl.Name, lbl.Active = "StatusPill", false
        lbl.Size, lbl.Position = UDim2.new(0, 112, 0, 20), UDim2.new(1, -120, 0, 74)
        lbl.BackgroundColor3, lbl.BackgroundTransparency = Color3.fromRGB(24, 28, 34), 0.25
        lbl.TextColor3, lbl.TextSize, lbl.Font, lbl.Text = Color3.fromRGB(235, 240, 245), 11, Enum.Font.GothamBold, lastStatusText
        lbl.Parent = gui
        local corner = Instance.new("UICorner")
        corner.CornerRadius, corner.Parent = UDim.new(0, 5), lbl
        statusLabel = lbl
    end)
end

local gateDeadline = os.clock() + CONFIG.BOOT_TIMEOUT
local playerGui, coreStats, rootPart = nil, nil, nil
while os.clock() < gateDeadline do
    if isReconnecting then return end
    if not playerGui then
        playerGui = LocalPlayer:FindFirstChild("PlayerGui")
        if playerGui then buildStatusPill(playerGui); setStatus("A4: SYNC") end
    end
    coreStats = coreStats or LocalPlayer:FindFirstChild("CoreStats")
    rootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if playerGui and coreStats and rootPart then break end
    task.wait(0.5)
end
if not (playerGui and coreStats and rootPart) then
    triggerReconnect("Boot timeout: stuck on loading screen")
    return
end

-- PHASE 4: CACHE-FIRST, VERIFIED ATLAS LOADER
local function getGuiContainers()
    local list = {}
    if gethui then local ok, hui = pcall(gethui); if ok and typeof(hui) == "Instance" then table.insert(list, hui) end end
    local okC, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if okC and coreGui then table.insert(list, coreGui) end
    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
    if pGui then table.insert(list, pGui) end
    return list
end

local function collectScreenGuis(container, out)
    pcall(function()
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("ScreenGui") then table.insert(out, child)
            elseif child:IsA("Folder") then
                for _, sub in ipairs(child:GetChildren()) do
                    if sub:IsA("ScreenGui") then table.insert(out, sub) end
                end
            end
        end
    end)
end

local function snapshotGUIs()
    local snap = {}
    for _, container in ipairs(getGuiContainers()) do
        local guis = {}; collectScreenGuis(container, guis)
        for _, g in ipairs(guis) do snap[g] = true end
    end
    return snap
end

local function detectNewAtlasGUI(baseline)
    for _, container in ipairs(getGuiContainers()) do
        local guis = {}; collectScreenGuis(container, guis)
        for _, g in ipairs(guis) do
            if not baseline[g] then
                local n = string.lower(g.Name)
                if g.Name ~= "AtlasV4Status" and not string.find(n, "prog", 1, true)
                    and not string.find(n, "roblox", 1, true) and not string.find(n, "topbar", 1, true)
                    and not string.find(n, "freecam", 1, true) and not string.find(n, "delta", 1, true) then
                    local okCount, count = pcall(function() return #g:GetDescendants() end)
                    if okCount and count >= CONFIG.MIN_ATLAS_GUI_DESC then return true end
                end
            end
        end
    end
    return false
end

local freshCache = CONFIG.CACHE_FIRST and readCache(true) or nil
if freshCache then
    setStatus("A4: CACHE WAIT"); task.wait(2 + (userSlot % 5))
else
    local remaining = netDelay - (os.clock() - bootStart)
    if remaining > 0 then setStatus("A4: WAIT " .. tostring(math.ceil(remaining)) .. "s"); task.wait(remaining) end
end
if isReconnecting then return end

local guiBaseline, cacheTriedAndFailed = snapshotGUIs(), false
local backoffSchedule = {12, 15, 20, 25, 25}

for attempt = 1, CONFIG.MAX_LOAD_ATTEMPTS do
    if isReconnecting then return end
    if attempt > 1 and detectNewAtlasGUI(guiBaseline) then atlasLoaded = true; break end

    local chunk, usedCacheThisTry = nil, false
    if attempt == 1 and freshCache then
        setStatus("A4: CACHE 1/" .. tostring(CONFIG.MAX_LOAD_ATTEMPTS))
        chunk = validateLua(freshCache)
        if chunk then usedCacheThisTry = true else cacheTriedAndFailed = true end
    end
    if not chunk then
        setStatus("A4: LOAD " .. tostring(attempt) .. "/" .. tostring(CONFIG.MAX_LOAD_ATTEMPTS))
        local okNet, source = httpGetWithTimeout(CONFIG.ATLAS_URL, 15)
        if okNet then chunk = validateLua(source); if chunk then writeCache(source) end end
        if not chunk and not cacheTriedAndFailed then
            local fallbackSrc = readCache(false)
            if fallbackSrc then
                chunk = validateLua(fallbackSrc)
                if chunk then usedCacheThisTry = true; setStatus("A4: FALLBACK " .. tostring(attempt)) end
            end
        end
    end
    if chunk then
        task.spawn(function() xpcall(chunk, function() end) end)
        for _ = 1, math.floor(((attempt == 1) and 38 or 25) / 2) do
            if isReconnecting then return end
            task.wait(2)
            if detectNewAtlasGUI(guiBaseline) then atlasLoaded = true; break end
        end
        if atlasLoaded then break elseif usedCacheThisTry then cacheTriedAndFailed = true end
    end
    if attempt < CONFIG.MAX_LOAD_ATTEMPTS then
        local waitGap = backoffSchedule[attempt] or 20
        setStatus("A4: RETRY " .. tostring(waitGap) .. "s"); task.wait(waitGap)
    end
end

if not atlasLoaded then
    triggerReconnect("Atlas failed to open after " .. tostring(CONFIG.MAX_LOAD_ATTEMPTS) .. " attempts")
    return
end

env.ATLAS_BOOT_READY = true
applyFPS(CONFIG.FPS_CAP)
setStatus("A4: OK 15fps", Color3.fromRGB(22, 92, 46))

-- PHASE 5: DEFERRED POTATO MODE + SKY CAMERA CULL + BEE/PARTICLE CULL
if CONFIG.SHIFT_HONEY_BAR then
    task.spawn(function()
        task.wait(4)
        pcall(function()
            for _, obj in ipairs(playerGui:GetDescendants()) do
                if obj:IsA("TextLabel") and obj.Text == "Pollen" then
                    local bar = obj.Parent and obj.Parent.Parent
                    if bar and bar:IsA("GuiObject") and not bar:GetAttribute("HoneyShifted") then
                        bar:SetAttribute("HoneyShifted", true)
                        bar.Position = UDim2.new(bar.Position.X.Scale, bar.Position.X.Offset + CONFIG.HONEY_OFFSET_X, bar.Position.Y.Scale, bar.Position.Y.Offset)
                        local uiScale = bar:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
                        uiScale.Scale, uiScale.Parent = 0.88, bar
                    end
                    break
                end
            end
        end)
    end)
end

if CONFIG.SKY_CAMERA_CULL then
    task.spawn(function()
        task.wait(3)
        while not isReconnecting do
            pcall(function()
                local cam = workspace.CurrentCamera
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if cam and hrp then
                    cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, CONFIG.CAMERA_FOV
                    cam.Focus = CFrame.new(hrp.Position)
                    cam.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 6, 0), hrp.Position + Vector3.new(0, 500, 0))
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
                if obj:IsA("BasePart") then obj.LocalTransparencyModifier, obj.CastShadow = 1, false
                elseif obj:IsA("Decal") or obj:IsA("Texture") then obj.Transparency = 1
                elseif obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") then obj:Destroy()
                elseif obj:IsA("BillboardGui") then obj.Enabled = false end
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
        if obj:IsA("BasePart") then obj.LocalTransparencyModifier, obj.CastShadow = 1, false
        elseif obj:IsA("Decal") or obj:IsA("Texture") then obj.Transparency = 1
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("BillboardGui") then obj.Enabled = false
        elseif obj:IsA("Sound") then obj.Volume, obj.Playing = 0, false end
    end)
end

local function cullParticleTree(root)
    task.defer(function()
        local function hit(o)
            pcall(function()
                if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("BillboardGui") then o.Enabled = false
                elseif o:IsA("Sound") then o.Volume, o.Playing = 0, false end
            end)
        end
        hit(root)
        for _, d in ipairs(root:GetDescendants()) do hit(d) end
    end)
end

local particlesHooked, beesHooked = false, false
local function hookTargetedFolders()
    local pFolder = workspace:FindFirstChild("Particles")
    if pFolder and not particlesHooked then
        particlesHooked = true
        for _, c in ipairs(pFolder:GetChildren()) do cullParticleTree(c) end
        pFolder.ChildAdded:Connect(cullParticleTree)
    end
    if CONFIG.HIDE_BEES then
        local bFolder = workspace:FindFirstChild("Bees")
        if bFolder and not beesHooked then
            beesHooked = true
            for _, d in ipairs(bFolder:GetDescendants()) do cullBeeObject(d) end
            bFolder.ChildAdded:Connect(function(bee)
                task.defer(function()
                    cullBeeObject(bee)
                    for _, d in ipairs(bee:GetDescendants()) do cullBeeObject(d) end
                end)
            end)
        end
    end
end

local PROTECTED_TOP = {
    Collectibles = true, FlowerZones = true, Flowers = true, HivePlatforms = true,
    Honeycombs = true, Toys = true, NPCs = true, Monsters = true, Gates = true,
}

local function stripWorkspaceObject(obj)
    local top = obj
    while top and top.Parent and top.Parent ~= workspace do top = top.Parent end
    local topName = top and top.Name or ""
    if topName == "Collectibles" then return end
    local isLocalChar = (LocalPlayer.Character ~= nil and top == LocalPlayer.Character)
    local isProtected = isLocalChar or PROTECTED_TOP[topName] == true
    pcall(function()
        if obj:IsA("BasePart") then
            obj.Material, obj.Reflectance, obj.CastShadow = Enum.Material.SmoothPlastic, 0, false
            if obj:IsA("MeshPart") then obj.TextureID, obj.RenderFidelity = "", Enum.RenderFidelity.Performance end
            if not isProtected and not obj.CanCollide then obj.LocalTransparencyModifier = 1 end
        elseif obj:IsA("Decal") or obj:IsA("Texture") then obj.Transparency, obj.Texture = 1, ""
        elseif obj:IsA("SpecialMesh") then obj.TextureId = ""
        elseif obj:IsA("SurfaceAppearance") or obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") or obj:IsA("CharacterMesh") then obj:Destroy()
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then obj.Enabled = false
        elseif obj:IsA("Explosion") then obj.Visible = false
        elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then obj.Enabled = false
        elseif obj:IsA("Sound") then obj.Volume, obj.Playing = 0, false
        elseif obj:IsA("BillboardGui") and topName == "Particles" then obj.Enabled = false
        elseif obj:IsA("Accessory") and not isLocalChar then obj:Destroy() end
    end)
end

task.spawn(function()
    task.wait(5); hookTargetedFolders()
    local all, sliceStart = workspace:GetDescendants(), os.clock()
    for i = 1, #all do
        if isReconnecting then return end
        stripWorkspaceObject(all[i])
        if (os.clock() - sliceStart) > 0.004 then task.wait(0.08); sliceStart = os.clock() end
    end
end)

-- PHASE 6: HIVE-FREEZE + RAM-CEILING + SESSION WATCHDOG
task.spawn(function()
    local sessionStart = os.clock()
    local maxSessionSec = (CONFIG.MAX_SESSION_MINS > 0) and ((CONFIG.MAX_SESSION_MINS + (userSlot * 2)) * 60) or 0
    local highRamStrikes, stuckSeconds = 0, 0
    local lastPos, lastHoney, lastPollen = nil, nil, nil
    task.wait(CONFIG.WATCHDOG_GRACE_SEC)
    while not isReconnecting do
        hookTargetedFolders()
        if maxSessionSec > 0 and (os.clock() - sessionStart) >= maxSessionSec then
            triggerReconnect("Scheduled memory-flush rejoin"); return
        end
        if CONFIG.MAX_RAM_MB > 0 then
            local okMem, memMb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
            if okMem and type(memMb) == "number" then
                if memMb >= CONFIG.MAX_RAM_MB then
                    highRamStrikes = highRamStrikes + 1
                    if highRamStrikes >= 2 then triggerReconnect("RAM ceiling: " .. tostring(math.floor(memMb)) .. "MB"); return end
                else highRamStrikes = 0 end
            end
        end
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local sf = LocalPlayer:FindFirstChild("CoreStats")
        local honeyObj, pollenObj = sf and sf:FindFirstChild("Honey"), sf and sf:FindFirstChild("Pollen")
        if hrp and honeyObj and pollenObj then
            local curPos, curHoney, curPollen = hrp.Position, honeyObj.Value, pollenObj.Value
            if lastPos ~= nil then
                if (curPos - lastPos).Magnitude < 4 and curHoney == lastHoney and curPollen == lastPollen then
                    stuckSeconds = stuckSeconds + 30
                else stuckSeconds = 0 end
            end
            lastPos, lastHoney, lastPollen = curPos, curHoney, curPollen
            if stuckSeconds >= CONFIG.STUCK_TIMEOUT then
                triggerReconnect("Watchdog: Bot frozen for " .. tostring(stuckSeconds) .. "s"); return
            end
        end
        task.wait(30)
    end
end)
