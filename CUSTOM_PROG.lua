-- ==========================================
-- CUSTOM_PROG.lua — STANDALONE PURE REMOTE PROGRESSION (49-BOT READY)
-- Zero Movement | Zero Hive Rolling | Zero Tickets | Phase-Gated Blender
-- Set "prog": false and "progblender": false in Atlas JSON
-- ==========================================

local CONFIG = {
  CYCLE_INTERVAL          = 15,    -- 1 shared inventory snapshot per 15s cycle
  ACTION_COOLDOWN         = 4,     -- Min 3-5s cooldown between remote actions
  VERIFY_WAIT             = 2.5,   -- 2-3s post-action server verification wait
  BLENDER_INTERVAL        = 40,    -- Check Blender every 30-60s
  BLENDER_FAST_BATCH      = 8,     -- Micro-batch cap (6-10) for standard 5m crafts
  BLENDER_HEAVY_BATCH     = 2,     -- Micro-batch cap (1-3) for composite/endgame crafts
  HUD_REFRESH_INTERVAL    = 12,    -- Refresh compact HUD every 10-15s
  HUD_Y_OFFSET            = 88,    -- Top-right HUD Y position
  FAIL_MAX_STREAK         = 2,     -- 2 consecutive fails -> 5-10 min backoff + bypass
  BACKOFF_MIN_SEC         = 300,   -- 5 min minimum backoff
  BACKOFF_MAX_SEC         = 600,   -- 10 min maximum backoff
  BOOT_STAGGER_MIN        = 5,     -- 5-10s random startup stagger for 49-bot fleet
  BOOT_STAGGER_MAX        = 10,
  BUY_STARTER_GEAR        = true,  -- Pure-Honey 0-24B starter collectors/packs (0 mats, 0 blacklisted items)
  BUY_SPRINKLERS          = true,  -- Side-track Basic -> Silver -> Golden -> Diamond Sprinklers
  AUTO_HIVE_SLOTS         = true,  -- Pure-remote Hive Slots (1-50) & Basic Egg fill
  AUTO_TREATS             = true,  -- Pure-remote Regular Treats ONLY (Vicious Lv12 -> Overflow 10/12/15)
  TREAT_BATCH_MIN         = 1000,  -- Micro-batch Treat buy min
  TREAT_BATCH_MAX         = 5000,  -- Micro-batch Treat buy max
  AUTO_BLENDER            = true,  -- Phase-gated Blender with Beesmas reserve floors
  AUTO_TICKET_SHOP        = false, -- Strictly OFF (zero Ticket spending)
  SHOW_STATUS_HUD         = true,
}

-- Single-instance reload guard
local env = (getgenv and getgenv()) or _G
env.BSS_CUSTOM_PROG_GEN = (tonumber(env.BSS_CUSTOM_PROG_GEN) or 0) + 1
local MY_GEN = env.BSS_CUSTOM_PROG_GEN

-- Boot Guard Step 1: Wait for game load
repeat task.wait(0.5) until game:IsLoaded()

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer       = Players.LocalPlayer
while not LocalPlayer do
  task.wait(0.5)
  LocalPlayer = Players.LocalPlayer
end

-- Boot Guard Step 2: Wait for CoreStats + Honey before any remote call
local CoreStats = LocalPlayer:WaitForChild("CoreStats", 60)
if CoreStats then
  CoreStats:WaitForChild("Honey", 30)
end

-- Boot Guard Step 3: 5-10s random stagger across 49-bot fleet
math.randomseed(os.time() + (LocalPlayer.UserId % 100000))
task.wait(math.random(CONFIG.BOOT_STAGGER_MIN * 10, CONFIG.BOOT_STAGGER_MAX * 10) / 10)
if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end

-- ==========================================
-- SINGLE CONSOLIDATED NAMESPACE (8 / 200 TOP-LEVEL LOCALS)
-- ==========================================
local P = {
  state = {
    lastActionAt        = 0,
    lastBlenderAt       = 0,
    lastHudAt           = 0,
    lastHudText         = "Booting...",
    fails               = {},
    backoffUntil        = {},
    sessionOwned        = {}, -- In-memory only (confirmed by server reply/purchase this session; ZERO permanent JSON false-skips!)
    dynamicSlotCost     = {},
    dynamicEggCost      = 0,
    dynamicEggBees      = -1,
    workingSprinklerCat = nil,
    payloadCursor       = {},
    blenderTrack        = { startT = 0, firstSeenClock = 0 },
    invalidEmptyCells   = {},
    hudLabel            = nil,
  },
}

-- ==========================================
-- HARD-BLACKLIST (NEVER PURCHASED UNDER ANY CONDITION)
-- ==========================================
P.HARD_BLACKLIST = {
  ["Golden Rake"]    = true,
  ["Spark Staff"]    = true,
  ["Honeycomb Belt"] = true,
  ["Petal Wand"]     = true,
  ["Honey Mask"]     = true,
  ["Fire Mask"]      = true,
  ["Gummy Mask"]     = true,
  ["Demon Mask"]     = true,
  ["Tickets"]        = true,
  ["Ticket"]         = true,
}

P.HARD_BLACKLIST_NORM = {}
for k in pairs(P.HARD_BLACKLIST) do
  P.HARD_BLACKLIST_NORM[string.gsub(string.lower(k), "%s+", "")] = true
end

-- ==========================================
-- GEAR TIERS (TIER-AWARE OWNERSHIP CHECK)
-- ==========================================
P.TIERS = {
  Collector = {
    ["Scooper"] = 1, ["Rake"] = 2, ["Clippers"] = 3, ["Magnet"] = 4,
    ["Vacuum"] = 5, ["Super-Scooper"] = 6, ["Pulsar"] = 7, ["Electro-Magnet"] = 8,
    ["Scissors"] = 9, ["Honey Dipper"] = 10, ["Bubble Wand"] = 11, ["Scythe"] = 11,
    ["Golden Rake"] = 12, ["Spark Staff"] = 12, ["Porcelain Dipper"] = 13,
    ["Petal Wand"] = 14, ["Tide Popper"] = 15, ["Dark Scythe"] = 15, ["Gummyballer"] = 15,
  },
  Container = {
    ["Pouch"] = 1, ["Jar"] = 2, ["Backpack"] = 3, ["Canister"] = 4,
    ["Mega-Jug"] = 5, ["Compressor"] = 6, ["Elite Barrel"] = 7, ["Port-O-Hive"] = 8,
    ["Blue Port-O-Hive"] = 9, ["Red Port-O-Hive"] = 9,
    ["Porcelain Port-O-Hive"] = 10, ["Coconut Canister"] = 11,
  },
  Hat = {
    ["Helmet"] = 1, ["Propeller Hat"] = 2, ["Beekeeper's Mask"] = 3,
    ["Bubble Mask"] = 4, ["Honey Mask"] = 4, ["Fire Mask"] = 4,
    ["Diamond Mask"] = 5, ["Gummy Mask"] = 5, ["Demon Mask"] = 5,
  },
  Belt = {
    ["Belt Pocket"] = 1, ["Belt Bag"] = 2, ["Mondo Belt Bag"] = 3,
    ["Honeycomb Belt"] = 4, ["Petal Belt"] = 5, ["Coconut Belt"] = 6,
  },
  Boots = {
    ["Basic Boots"] = 1, ["Hiking Boots"] = 2, ["Beekeeper's Boots"] = 3,
    ["Coconut Clogs"] = 4, ["Gummy Boots"] = 5,
  },
  LeftGuard = {
    ["Blue Guard"] = 1, ["Elite Blue Guard"] = 2, ["Bucko Guard"] = 3, ["Cobalt Guard"] = 4,
  },
  RightGuard = {
    ["Red Guard"] = 1, ["Elite Red Guard"] = 2, ["Riley Guard"] = 3, ["Crimson Guard"] = 4,
  },
  Parachute = {
    ["Parachute"] = 1, ["Glider"] = 2,
  },
  Sprinkler = {
    ["Basic Sprinkler"]       = 1,
    ["Silver Soakers"]        = 2,
    ["Golden Gushers"]        = 3,
    ["Diamond Drenchers"]     = 4,
    ["The Supreme Saturator"] = 5,
    ["Supreme Saturator"]     = 5,
  },
}

-- ==========================================
-- PURE-HONEY STARTER GEAR (0-24 BEES, 0 MATS, 0 BLACKLIST; NEVER BLOCKS CHEAP SLOTS 1-25)
-- ==========================================
P.STARTER_GEAR = {
  { name = "Magnet",         cat = "Collector", slot = "Collector", cost = 5500,    minBees = 0 },
  { name = "Backpack",       cat = "Container", slot = "Container", cost = 5500,    minBees = 0 },
  { name = "Vacuum",         cat = "Collector", slot = "Collector", cost = 14000,   minBees = 5 },
  { name = "Mega-Jug",       cat = "Container", slot = "Container", cost = 50000,   minBees = 5 },
  { name = "Pulsar",         cat = "Collector", slot = "Collector", cost = 125000,  minBees = 10 },
  { name = "Compressor",     cat = "Container", slot = "Container", cost = 160000,  minBees = 10 },
  { name = "Electro-Magnet", cat = "Collector", slot = "Collector", cost = 300000,  minBees = 15 },
  { name = "Port-O-Hive",    cat = "Container", slot = "Container", cost = 1250000, minBees = 15 },
  { name = "Honey Dipper",   cat = "Collector", slot = "Collector", cost = 1500000, minBees = 15 },
  { name = "Bubble Wand",    cat = "Collector", slot = "Collector", cost = 3500000, minBees = 20 },
}

-- ==========================================
-- 5-PHASE MAIN GEAR LADDER (VERIFIED LIVE BSS RECIPES)
-- ==========================================
P.GEAR_LADDER = {
  -- PHASE 1: Mountain Top (100% Honey-only — 0 mats; Glider moved here so minBees = 25 is always reachable!)
  { phase = 1, name = "Glider",                cat = "Accessory", slot = "Parachute",  cost = 5000000,       minBees = 25 },
  { phase = 1, name = "Mondo Belt Bag",        cat = "Accessory", slot = "Belt",       cost = 12400000,      minBees = 25 },
  { phase = 1, name = "Beekeeper's Boots",     cat = "Accessory", slot = "Boots",      cost = 15000000,      minBees = 25 },
  { phase = 1, name = "Beekeeper's Mask",      cat = "Accessory", slot = "Hat",        cost = 20000000,      minBees = 25 },
  { phase = 1, name = "Porcelain Dipper",      cat = "Collector", slot = "Collector",  cost = 150000000,     minBees = 25 },
  { phase = 1, name = "Porcelain Port-O-Hive", cat = "Container", slot = "Container",  cost = 250000000,     minBees = 25 },

  -- PHASE 2: Blue Core
  { phase = 2, name = "Bubble Mask",           cat = "Accessory", slot = "Hat",        cost = 100000000,     minBees = 25,
    mats = { Blueberry = 500, BlueExtract = 50, Oil = 25, Glitter = 15 } },
  { phase = 2, name = "Diamond Mask",          cat = "Accessory", slot = "Hat",        cost = 5000000000,    minBees = 35,
    isDiamondMask = true,
    mats = { BlueExtract = 250, Oil = 150, Glitter = 100, Diamond = 5, ComfortingVial = 1 } },

  -- PHASE 3: Blue Guard & Belt (Petal Belt directly from Mondo Belt Bag)
  { phase = 3, name = "Cobalt Guard",          cat = "Accessory", slot = "LeftGuard",  cost = 200000000,     minBees = 35,
    mats = { BlueExtract = 100, Stinger = 100, Enzymes = 50, Glitter = 25 } },
  { phase = 3, name = "Petal Belt",            cat = "Accessory", slot = "Belt",       cost = 15000000000,   minBees = 35,
    mats = { SpiritPetal = 1, StarJelly = 25, Glitter = 50, Glue = 100 } },

  -- PHASE 4: Red Guard & Coco (Bypass Crimson Guard -> Clogs/Canister when short on Stingers)
  { phase = 4, name = "Crimson Guard",         cat = "Accessory", slot = "RightGuard", cost = 200000000,     minBees = 35,
    bypassOnLowStingers = true,
    mats = { RedExtract = 100, Stinger = 100, Oil = 50, Glitter = 25 } },
  { phase = 4, name = "Coconut Clogs",         cat = "Accessory", slot = "Boots",      cost = 10000000000,   minBees = 35,
    isCocoGear = true,
    mats = { Coconut = 150, TropicalDrink = 50, Glue = 100, Oil = 100, RefreshingVial = 1 } },
  { phase = 4, name = "Coconut Canister",      cat = "Container", slot = "Container",  cost = 25000000000,   minBees = 35,
    isCocoGear = true,
    mats = { Coconut = 250, TropicalDrink = 150, RedExtract = 150, BlueExtract = 150, RefreshingVial = 2 } },

  -- PHASE 5: Endgame
  { phase = 5, name = "The Supreme Saturator", cat = "Accessory", slot = "Sprinkler",  cost = 55555555555,   minBees = 40,
    minBadgeRank = 5, minBadgeCount = 10 },
  { phase = 5, name = "Tide Popper",           cat = "Collector", slot = "Collector",  cost = 2500000000000, minBees = 45,
    minBuckoQuests = 250,
    mats = { BlueExtract = 1500, Stinger = 150, TropicalDrink = 150, SwirledWax = 75, SuperSmoothie = 50, ComfortingVial = 3 } },
}

-- ==========================================
-- SIDE-TRACK SPRINKLERS (BADGE-GATED, RESPECTS HONEY-LOCK)
-- ==========================================
P.SIDE_SPRINKLERS = {
  { name = "Basic Sprinkler",   cat = "Accessory", slot = "Sprinkler", cost = 1111111,    minBadgeRank = 1, minBadgeCount = 10 },
  { name = "Silver Soakers",    cat = "Accessory", slot = "Sprinkler", cost = 22222222,   minBadgeRank = 2, minBadgeCount = 10 },
  { name = "Golden Gushers",    cat = "Accessory", slot = "Sprinkler", cost = 333333333,  minBadgeRank = 3, minBadgeCount = 10 },
  { name = "Diamond Drenchers", cat = "Accessory", slot = "Sprinkler", cost = 4444444444, minBadgeRank = 4, minBadgeCount = 10 },
}

-- Diamond Egg Stall Surplus Lock Constants (applied to ALL Phase 3, 4 & 5 gear + Slots 41-45 + Treats!)
P.DIAMOND_LOCK = {
  Honey       = 5000000000,
  BlueExtract = 250,
  Oil         = 150,
  Glitter     = 100,
}

-- Exact BSS Hive Slot Costs (Slots 26-50) & Basic Egg Costs (0-25+)
P.SLOT_COSTS = {
  [26] = 3000000,        [27] = 7750000,        [28] = 14562500,       [29] = 24057292,       [30] = 37085938,
  [31] = 54774609,       [32] = 78597363,       [33] = 110474899,      [34] = 152902986,      [35] = 209117953,
  [36] = 283309237,      [37] = 380891931,      [38] = 508855908,      [39] = 676212647,      [40] = 894566712,
  [41] = 1327768458,     [42] = 2375844017,     [43] = 4554611273,     [44] = 9296140310,     [45] = 20132877003,
  [46] = 46154052716,    [47] = 111775127496,   [48] = 285456003884,   [49] = 767503162196,   [50] = 2169203229760,
}

P.BASIC_EGG_COSTS = {
  [0] = 1000, [1] = 1000, [2] = 1000, [3] = 1500, [4] = 2000,
  [5] = 3500, [6] = 5500, [7] = 8500, [8] = 13000, [9] = 20000,
  [10] = 30000, [11] = 45000, [12] = 70000, [13] = 110000, [14] = 170000,
  [15] = 260000, [16] = 400000, [17] = 600000, [18] = 900000, [19] = 1400000,
  [20] = 2100000, [21] = 3200000, [22] = 4800000, [23] = 7000000, [24] = 9000000,
}

-- ==========================================
-- BLENDER RECIPES & METADATA
-- ==========================================
P.RECIPES = {
  BlueExtract   = { mats = { Blueberry = 50, RoyalJelly = 10 },                                        heavy = false },
  RedExtract    = { mats = { Strawberry = 50, RoyalJelly = 10 },                                       heavy = false },
  Oil           = { mats = { SunflowerSeed = 50, RoyalJelly = 10 },                                    heavy = false },
  Enzymes       = { mats = { Pineapple = 50, RoyalJelly = 10 },                                        heavy = false },
  Glue          = { mats = { Gumdrops = 50, RoyalJelly = 10 },                                         heavy = false },
  Glitter       = { mats = { MoonCharm = 25, MagicBean = 1 },                                          heavy = false },
  TropicalDrink = { mats = { Coconut = 10, Enzymes = 2, Oil = 2 },                                     heavy = false },
  StarJelly     = { mats = { RoyalJelly = 100, Glitter = 3 },                                          heavy = true  },
  PurplePotion  = { mats = { Neonberry = 3, RedExtract = 3, BlueExtract = 3, Glue = 3 },               heavy = true  },
  HardWax       = { mats = { SoftWax = 3, Enzymes = 3, Bitterberry = 33, RoyalJelly = 33 },            heavy = true  },
  SwirledWax    = { mats = { HardWax = 3, SoftWax = 9, PurplePotion = 6, RoyalJelly = 3333 },          heavy = true  },
  SuperSmoothie = { mats = { Neonberry = 3, StarJelly = 3, PurplePotion = 3, TropicalDrink = 6 },      heavy = true  },
}

P.BLENDER_DISPLAY = {
  BlueExtract   = "Blue Extract",
  RedExtract    = "Red Extract",
  Oil           = "Oil",
  Enzymes       = "Enzymes",
  Glue          = "Glue",
  Glitter       = "Glitter",
  TropicalDrink = "Tropical Drink",
  StarJelly     = "Star Jelly",
  PurplePotion  = "Purple Potion",
  HardWax       = "Hard Wax",
  SwirledWax    = "Swirled Wax",
  SuperSmoothie = "Super Smoothie",
}

P.ITEM_ALIASES = {
  Diamond        = { "Diamond", "DiamondEgg" },
  ComfortingVial = { "ComfortingVial", "ComfortingVials", "ComfortingNectarVial", "Comforting Vial", "Comforting Vials" },
  RefreshingVial = { "RefreshingVial", "RefreshingVials", "RefreshingNectarVial", "Refreshing Vial", "Refreshing Vials" },
  SpiritPetal    = { "SpiritPetal", "SpiritPetals", "Spirit Petal" },
  RoyalJelly     = { "RoyalJelly", "Royal Jelly" },
  Gumdrops       = { "Gumdrops", "Gumdrop" },
  Enzymes        = { "Enzymes", "Enzyme" },
  Stinger        = { "Stinger", "Stingers" },
  Blueberry      = { "Blueberry", "Blueberries" },
  Strawberry     = { "Strawberry", "Strawberries" },
  SunflowerSeed  = { "SunflowerSeed", "SunflowerSeeds" },
  Pineapple      = { "Pineapple", "Pineapples" },
  Coconut        = { "Coconut", "Coconuts" },
  MoonCharm      = { "MoonCharm", "MoonCharms" },
  MagicBean      = { "MagicBean", "MagicBeans" },
  Bitterberry    = { "Bitterberry", "Bitterberries" },
  Neonberry      = { "Neonberry", "Neonberries" },
  SoftWax        = { "SoftWax", "Soft Wax" },
  HardWax        = { "HardWax", "Hard Wax" },
  SwirledWax     = { "SwirledWax", "Swirled Wax" },
  BlueExtract    = { "BlueExtract", "Blue Extract" },
  RedExtract     = { "RedExtract", "Red Extract" },
  TropicalDrink  = { "TropicalDrink", "Tropical Drink" },
  StarJelly      = { "StarJelly", "Star Jelly" },
  PurplePotion   = { "PurplePotion", "Purple Potion" },
  SuperSmoothie  = { "SuperSmoothie", "Super Smoothie" },
  Oil            = { "Oil", "Oils" },
  Glue           = { "Glue", "Glues" },
  Glitter        = { "Glitter", "Glitters" },
  Treat          = { "Treat", "Treats" },
  Basic          = { "Basic", "BasicEgg" },
}

P.KNOWN_EQUIP_BUCKETS = {
  "OwnedAccessories", "EquippedAccessories", "Accessories",
  "OwnedParachutes", "Parachutes", "EquippedParachutes",
  "OwnedSprinklers", "Sprinklers", "EquippedSprinklers",
  "OwnedCollectors", "Collectors", "OwnedContainers", "Containers",
  "Backpacks", "OwnedEquipment", "Equipment", "OwnedTools", "Tools",
}

-- ==========================================
-- UTILITIES, ANTI-SPAM & COMPACT HUD
-- ==========================================
function P.normStr(s)
  return string.gsub(string.lower(tostring(s or "")), "%s+", "")
end

function P.fmtNum(n)
  n = tonumber(n) or 0
  if n >= 1e12 then return string.format("%.1fT", n / 1e12)
  elseif n >= 1e9 then return string.format("%.1fB", n / 1e9)
  elseif n >= 1e6 then return string.format("%.1fM", n / 1e6)
  elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
  end
  return tostring(math.floor(n))
end

function P.isBlacklisted(name)
  if type(name) ~= "string" then return true end
  if P.HARD_BLACKLIST[name] then return true end
  return P.HARD_BLACKLIST_NORM[P.normStr(name)] == true
end

function P.callRemote(remote, ...)
  if not remote then return nil end
  if remote:IsA("RemoteFunction") then
    return remote:InvokeServer(...)
  elseif remote:IsA("RemoteEvent") then
    remote:FireServer(...)
  end
  return nil
end

function P.actionReady()
  return (os.clock() - P.state.lastActionAt) >= CONFIG.ACTION_COOLDOWN
end

function P.markAction()
  P.state.lastActionAt = os.clock()
end

function P.isBackedOff(key)
  return os.clock() < (P.state.backoffUntil[key] or 0)
end

function P.recordSuccess(key)
  P.state.fails[key] = nil
  P.state.backoffUntil[key] = nil
end

function P.recordFail(key, forceBackoffSec)
  if forceBackoffSec and forceBackoffSec > 0 then
    P.state.fails[key] = 0
    P.state.backoffUntil[key] = os.clock() + forceBackoffSec
    return
  end
  local f = (P.state.fails[key] or 0) + 1
  if f >= CONFIG.FAIL_MAX_STREAK then
    P.state.fails[key] = 0
    P.state.backoffUntil[key] = os.clock() + math.random(CONFIG.BACKOFF_MIN_SEC, CONFIG.BACKOFF_MAX_SEC)
  else
    P.state.fails[key] = f
  end
end

function P.initHUD()
  if not CONFIG.SHOW_STATUS_HUD then return end
  task.spawn(function()
    local pg = LocalPlayer:WaitForChild("PlayerGui", 30)
    if not pg then return end
    pcall(function()
      local old = pg:FindFirstChild("CustomProgHUD")
      if old then old:Destroy() end

      local gui = Instance.new("ScreenGui")
      gui.Name = "CustomProgHUD"
      gui.ResetOnSpawn = false
      gui.DisplayOrder = 998
      gui.Parent = pg

      local lbl = Instance.new("TextLabel")
      lbl.Size = UDim2.new(0, 320, 0, 22)
      lbl.Position = UDim2.new(1, -330, 0, CONFIG.HUD_Y_OFFSET)
      lbl.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
      lbl.BackgroundTransparency = 0.22
      lbl.TextColor3 = Color3.fromRGB(150, 240, 185)
      lbl.TextSize = 10
      lbl.Font = Enum.Font.GothamBold
      lbl.TextXAlignment = Enum.TextXAlignment.Left
      lbl.Text = "PROG: Waiting for Hive..."
      lbl.Parent = gui

      local pad = Instance.new("UIPadding")
      pad.PaddingLeft = UDim.new(0, 6)
      pad.Parent = lbl

      local corner = Instance.new("UICorner")
      corner.CornerRadius = UDim.new(0, 5)
      corner.Parent = lbl

      P.state.hudLabel = lbl
    end)
  end)
end

function P.setHUD(text, force)
  P.state.lastHudText = tostring(text or "")
  local lbl = P.state.hudLabel
  if not lbl then return end
  local now = os.clock()
  if force or (now - P.state.lastHudAt) >= CONFIG.HUD_REFRESH_INTERVAL then
    P.state.lastHudAt = now
    pcall(function()
      lbl.Text = "PROG: " .. P.state.lastHudText
    end)
  end
end

-- ==========================================
-- INVENTORY, STATS, BADGES & QUEST READERS
-- ==========================================
function P.getHoney(stats)
  local cs = LocalPlayer:FindFirstChild("CoreStats")
  local hObj = cs and cs:FindFirstChild("Honey")
  local liveH = hObj and tonumber(hObj.Value) or nil
  if liveH ~= nil then return liveH end
  return (type(stats) == "table" and tonumber(stats.Honey)) or 0
end

function P.getItemCount(eggs, name)
  if type(eggs) ~= "table" or not name then return 0 end
  local direct = tonumber(eggs[name])
  if direct then return direct end
  local aliases = P.ITEM_ALIASES[name]
  if aliases then
    for _, ak in ipairs(aliases) do
      local av = tonumber(eggs[ak])
      if av then return av end
    end
  end
  local target = P.normStr(name)
  for k, val in pairs(eggs) do
    local nk = P.normStr(k)
    if nk == target then return tonumber(val) or 0 end
    if aliases then
      for _, ak in ipairs(aliases) do
        if nk == P.normStr(ak) then return tonumber(val) or 0 end
      end
    end
  end
  return 0
end

function P.getServerPlayTime(stats)
  if type(stats) ~= "table" then return 0 end
  local d = tonumber(stats.PlayTime or stats.Playtime or stats.TotalPlaytime or stats.TotalPlayTime or stats.TimePlayed)
  if d and d > 0 then return d end
  if type(stats.Totals) == "table" then
    local t = tonumber(stats.Totals.Playtime or stats.Totals.PlayTime or stats.Totals.TimePlayed)
    if t and t > 0 then return t end
  end
  return 0
end

function P.badgeRankFromValue(v)
  local n = tonumber(v)
  if n then return math.floor(n) end
  if type(v) == "string" then
    local lv = string.lower(v)
    if string.find(lv, "grandmaster", 1, true) then return 5 end
    if string.find(lv, "master", 1, true) then return 4 end
    if string.find(lv, "ace", 1, true) then return 3 end
    if string.find(lv, "hotshot", 1, true) then return 2 end
    if string.find(lv, "cadet", 1, true) then return 1 end
  elseif type(v) == "table" then
    local lv = tonumber(v.Level or v.Tier or v.Rank)
    if lv then return math.floor(lv) end
  end
  return 0
end

-- Returns: countAtRank, badgesReadable
function P.countBadgesAtLeast(stats, minRank)
  if type(stats) ~= "table" then return 0, false end
  local badges = stats.Badges
  if type(badges) ~= "table" then return 0, false end
  local count, totalEntries = 0, 0
  for _, v in pairs(badges) do
    totalEntries = totalEntries + 1
    if P.badgeRankFromValue(v) >= minRank then
      count = count + 1
    end
  end
  return count, (totalEntries > 0)
end

function P.getBuckoQuests(stats)
  local done = 0
  if type(stats) ~= "table" then return 0 end
  local qTbl = stats.Quests or stats.QuestData
  if type(qTbl) == "table" then
    local completed = qTbl.Completed or qTbl.CompletedQuests
    if type(completed) == "table" then
      local c = 0
      for k, v in pairs(completed) do
        local name = (type(v) == "string" and v) or (type(k) == "string" and k) or ""
        local nn = P.normStr(name)
        if string.find(nn, "bucko", 1, true) or string.find(nn, "bluehq", 1, true) then
          c = c + 1
        end
      end
      if c > done then done = c end
    end
    for _, subKey in ipairs({ "CompletedCount", "Counts", "NPCCounts", "Repeatable", "Pools" }) do
      local sub = qTbl[subKey]
      if type(sub) == "table" then
        for sk, sv in pairs(sub) do
          local nsv = tonumber(sv)
          if nsv and nsv > done and string.find(P.normStr(sk), "bucko", 1, true) then
            done = math.floor(nsv)
          end
        end
      end
    end
  end
  for _, tKey in ipairs({ "Totals", "QuestTotals", "NPCQuests", "QuestCounts" }) do
    local tbl = stats[tKey]
    if type(tbl) == "table" then
      for k, v in pairs(tbl) do
        local nk = P.normStr(k)
        local nv = tonumber(v)
        if nv and nv > done and (string.find(nk, "bucko", 1, true) or nk == "bluequests") then
          done = math.floor(nv)
        end
      end
    end
  end
  return done
end

-- ==========================================
-- OWNED GEAR DETECTION (KNOWN EQUIPMENT TABLES ONLY; ZERO RECURSIVE SCAN / ZERO JSON CACHE)
-- ==========================================
function P.bucketHasItem(tbl, itemName, noSpace, altName, altNoSpace)
  if type(tbl) ~= "table" then return false end
  local function isTruthy(v)
    return v == true or (type(v) == "number" and v > 0)
  end
  if isTruthy(tbl[itemName]) or isTruthy(tbl[noSpace]) then return true end
  if altName and (isTruthy(tbl[altName]) or isTruthy(tbl[altNoSpace])) then return true end
  for _, v in pairs(tbl) do
    if v == itemName or v == noSpace or (altName and (v == altName or v == altNoSpace)) then
      return true
    elseif type(v) == "table" then
      if isTruthy(v[itemName]) or isTruthy(v[noSpace]) then return true end
      if altName and (isTruthy(v[altName]) or isTruthy(v[altNoSpace])) then return true end
    end
  end
  return false
end

function P.getEquippedRankInSlot(stats, slot)
  local tierMap = P.TIERS[slot]
  if not tierMap then return 0 end
  local best = 0
  local function chk(n)
    if type(n) == "string" and tierMap[n] and tierMap[n] > best then
      best = tierMap[n]
    end
  end
  if type(stats) == "table" then
    local ea = stats.EquippedAccessories or stats.Accessories
    if slot == "Collector" then
      chk(stats.Collector); chk(stats.EquippedCollector)
      if type(ea) == "table" then chk(ea.Collector) end
    elseif slot == "Container" then
      chk(stats.EquippedBackpack); chk(stats.Backpack); chk(stats.Container); chk(stats.EquippedContainer)
      if type(ea) == "table" then chk(ea.Container); chk(ea.Backpack) end
    elseif slot == "Parachute" then
      chk(stats.EquippedParachute); chk(stats.Parachute); chk(stats.Glider)
      if type(ea) == "table" then chk(ea.Parachute); chk(ea.Glider) end
    elseif slot == "Sprinkler" then
      chk(stats.EquippedSprinkler); chk(stats.Sprinkler)
      if type(ea) == "table" then chk(ea.Sprinkler) end
    elseif type(ea) == "table" then
      chk(ea[slot])
    end

    for _, bKey in ipairs(P.KNOWN_EQUIP_BUCKETS) do
      local bucket = stats[bKey]
      if type(bucket) == "table" then
        for k, v in pairs(bucket) do
          if v == true or (type(v) == "number" and v > 0) then chk(k)
          elseif type(v) == "string" then chk(v) end
        end
      end
    end
  end
  local char = LocalPlayer.Character
  if char then
    for _, ch in ipairs(char:GetChildren()) do chk(ch.Name) end
  end
  return best
end

function P.hasOwned(stats, itemName, slot)
  if P.state.sessionOwned[itemName] then return true end
  if type(stats) ~= "table" then return false end
  local noSpace = string.gsub(itemName, "%s+", "")
  local altName = (itemName == "The Supreme Saturator") and "Supreme Saturator" or nil
  local altNoSpace = altName and string.gsub(altName, "%s+", "") or nil

  -- 1. Direct equipped fields on stats
  if stats.Collector == itemName or stats.EquippedCollector == itemName
    or stats.EquippedBackpack == itemName or stats.Backpack == itemName
    or stats.Container == itemName or stats.EquippedContainer == itemName
    or stats.Parachute == itemName or stats.EquippedParachute == itemName or stats.Glider == itemName
    or stats.Sprinkler == itemName or stats.EquippedSprinkler == itemName
    or (altName and (stats.Sprinkler == altName or stats.EquippedSprinkler == altName)) then
    return true
  end

  -- 2. Equipped Character / Backpack tools
  local char = LocalPlayer.Character
  if char and (char:FindFirstChild(itemName) or char:FindFirstChild(noSpace)) then
    return true
  end
  local bp = LocalPlayer:FindFirstChild("Backpack")
  if bp and (bp:FindFirstChild(itemName) or bp:FindFirstChild(noSpace)) then
    return true
  end

  -- 3. Tier-aware check (strictly > targetRank so side-grades never falsely skip target gear)
  if slot and P.TIERS[slot] then
    local targetRank = P.TIERS[slot][itemName]
    if targetRank and P.getEquippedRankInSlot(stats, slot) > targetRank then
      return true
    end
  end

  -- 4. Known explicit equipment tables ONLY (no recursive deep scan across unrelated stats!)
  for _, bKey in ipairs(P.KNOWN_EQUIP_BUCKETS) do
    local list = stats[bKey]
    if type(list) == "table" and P.bucketHasItem(list, itemName, noSpace, altName, altNoSpace) then
      return true
    end
  end

  return false
end

-- ==========================================
-- HIVE READER (EXACT COL/ROW & LEVEL READER, ZERO MOVEMENT)
-- ==========================================
function P.getServerMaxSlots(stats, filledHint)
  if type(stats) == "table" then
    local uc = tonumber(stats.UnlockedCells)
    if uc and uc >= 0 and uc <= 50 then
      uc = math.floor(uc)
      if uc > 25 then return uc
      elseif uc < 25 then return 25 + uc
      else return ((filledHint or 0) > 25) and 50 or 25 end
    end
    for _, k in ipairs({ "MaxBees", "HiveSlots", "MaxHiveSlots", "MaxSlots", "HiveSlotCount" }) do
      local v = tonumber(stats[k])
      if v and v >= 25 and v <= 50 then return math.floor(v) end
    end
  end
  return nil
end

function P.isCellVisuallyUnlocked(cell)
  if not cell then return false end
  if cell:GetAttribute("Locked") == true or cell:GetAttribute("CellLocked") == true then return false end
  local lv = cell:FindFirstChild("CellLocked") or cell:FindFirstChild("Locked")
  if lv and lv:IsA("BoolValue") and lv.Value == true then return false end
  if cell:IsA("BasePart") then return cell.Transparency < 0.85 end
  local sawPart = false
  for _, d in ipairs(cell:GetDescendants()) do
    if d:IsA("BasePart") then
      sawPart = true
      if d.Transparency < 0.85 then return true end
    end
  end
  return not sawPart
end

function P.normalizeBeeName(rawType)
  local s = tostring(rawType or "")
  s = string.gsub(s, "^%s*[Gg]ifted%s*", "")
  s = string.gsub(s, "%s*[Bb]ee$", "")
  return string.match(s, "^%s*(.-)%s*$") or s
end

function P.readStatsCell(stats, x, y, cellName)
  if type(stats) ~= "table" then return nil end
  local hc = stats.Honeycomb or stats.Hive
  if type(hc) ~= "table" then return nil end
  local grid = hc.Grid or hc.Cells or hc
  if type(grid) ~= "table" then return nil end

  local xCol = grid["x" .. tostring(x)] or grid["X" .. tostring(x)]
  if type(xCol) == "table" then
    local e = xCol["y" .. tostring(y)] or xCol["Y" .. tostring(y)] or xCol[y] or xCol[tostring(y)]
    if type(e) == "table" or type(e) == "string" then return e end
  end
  local col = grid[x] or grid[tostring(x)]
  if type(col) == "table" then
    local e = col[y] or col[tostring(y)]
    if type(e) == "table" or type(e) == "string" then return e end
  end
  local slotIdx = (y - 1) * 5 + x
  return (cellName and grid[cellName]) or grid["C" .. tostring(x) .. "," .. tostring(y)] or grid[slotIdx]
end

function P.getEntryBeeName(sEntry, cell)
  if type(sEntry) == "string" and #sEntry > 0 then
    return P.normalizeBeeName(sEntry)
  elseif type(sEntry) == "table" then
    local tVal = sEntry.T or sEntry.t or sEntry.Type or sEntry.type or sEntry.BeeType
      or sEntry.Bee or sEntry.bee or sEntry.CellType or sEntry.Name
    if type(tVal) == "string" and #tVal > 0 then
      return P.normalizeBeeName(tVal)
    end
    if type(sEntry.B) == "string" and #sEntry.B > 0 then
      return P.normalizeBeeName(sEntry.B)
    end
  end
  local ct = cell and cell:FindFirstChild("CellType")
  if ct and ct.Value ~= nil then
    return P.normalizeBeeName(ct.Value)
  end
  return ""
end

function P.analyzeHive(stats)
  local hive = nil
  local hcRef = LocalPlayer:FindFirstChild("Honeycomb")
  if hcRef and hcRef:IsA("ObjectValue") and hcRef.Value then
    hive = hcRef.Value
  end
  if not hive then
    local hcs = workspace:FindFirstChild("Honeycombs")
    if hcs then
      for _, h in ipairs(hcs:GetChildren()) do
        local owner = h:FindFirstChild("Owner")
        if owner and (owner.Value == LocalPlayer or tostring(owner.Value) == LocalPlayer.Name) then
          hive = h
          break
        end
      end
    end
  end
  if not hive then return nil end

  local cellsFolder = hive:FindFirstChild("Cells")
  if not cellsFolder then return nil end

  local quickFilled = 0
  for _, c0 in ipairs(cellsFolder:GetChildren()) do
    local ct0 = c0:FindFirstChild("CellType")
    if ct0 then
      local s0 = tostring(ct0.Value or "")
      if s0 ~= "Empty" and s0 ~= "" and s0 ~= "Locked" and s0 ~= "None" then
        quickFilled = quickFilled + 1
      end
    end
  end

  local serverMax = P.getServerMaxSlots(stats, quickFilled)
  local nowClk = os.clock()
  local info = {
    hive         = hive,
    totalSlots   = 25,
    filledBees   = 0,
    emptyCell    = nil,
    cells        = {},
    hasVicious   = false,
    viciousLevel = 0,
    viciousCell  = nil,
    minBeeLevel  = 999,
    lowestCell   = nil,
  }
  local emptyCells = {}
  local visUnlocked = 0

  for _, cell in ipairs(cellsFolder:GetChildren()) do
    local ctObj = cell:FindFirstChild("CellType")
    if ctObj then
      local cx = cell:FindFirstChild("CellX")
      local cy = cell:FindFirstChild("CellY")
      local x = (cx and tonumber(cx.Value)) or tonumber(cell:GetAttribute("CellX"))
      local y = (cy and tonumber(cy.Value)) or tonumber(cell:GetAttribute("CellY"))
      if not (x and y) then
        local sx, sy = string.match(cell.Name, "(%d+)[,_](%d+)")
        x, y = tonumber(sx), tonumber(sy)
      end

      local rawCt = tostring(ctObj.Value or "")
      local isLocked = (rawCt == "Locked" or rawCt == "None")
      local isFilled = (rawCt ~= "" and rawCt ~= "Empty" and not isLocked)

      if isFilled and x and y then
        info.filledBees = info.filledBees + 1
        visUnlocked = visUnlocked + 1
        local sEntry = P.readStatsCell(stats, x, y, cell.Name)
        local beeName = P.getEntryBeeName(sEntry, cell)
        if beeName == "" then beeName = P.normalizeBeeName(rawCt) end
        local lvl = 1
        local lvlKnown = false
        if type(sEntry) == "table" then
          local rl = tonumber(sEntry.L or sEntry.Lvl or sEntry.Level)
          if rl and rl >= 1 then
            lvl = math.floor(rl)
            lvlKnown = true
          end
        end
        local rec = { x = x, y = y, beeType = beeName, level = lvl, levelKnown = lvlKnown }
        table.insert(info.cells, rec)

        if beeName == "Vicious" then
          info.hasVicious = true
          local curVic = info.viciousCell
          if (not curVic) or (lvlKnown and not curVic.levelKnown) or (lvlKnown and curVic.levelKnown and lvl > info.viciousLevel) then
            info.viciousLevel = lvl
            info.viciousCell = rec
          end
        end
        if lvlKnown and lvl < info.minBeeLevel then
          info.minBeeLevel = lvl
          info.lowestCell = rec
        end
      elseif (not isLocked) and x and y then
        local slotIdx = (y - 1) * 5 + x
        local visOpen = P.isCellVisuallyUnlocked(cell)
        local withinCap = (serverMax == nil) or (slotIdx <= serverMax)
        if visOpen and withinCap then
          visUnlocked = visUnlocked + 1
          local cKey = tostring(x) .. "," .. tostring(y)
          if (P.state.invalidEmptyCells[cKey] or 0) <= nowClk then
            table.insert(emptyCells, { x = x, y = y, slotIdx = slotIdx })
          end
        end
      end
    end
  end

  info.totalSlots = math.min(50, serverMax and math.max(info.filledBees, serverMax) or math.max(info.filledBees, visUnlocked))
  if info.filledBees < info.totalSlots and #emptyCells > 0 then
    table.sort(emptyCells, function(a, b)
      if a.y == b.y then return a.x < b.x end
      return a.y < b.y
    end)
    info.emptyCell = emptyCells[1]
  end
  if info.minBeeLevel == 999 then info.minBeeLevel = 1 end
  return info
end

-- ==========================================
-- PURE-REMOTE PURCHASING (MAX 1-2 TARGETED PAYLOADS/TICK, ZERO GC SCAN!)
-- ==========================================
function P.replyAlreadyOwned(res)
  if type(res) ~= "string" then return false end
  local lr = string.lower(res)
  return string.find(lr, "already", 1, true) ~= nil
    or string.find(lr, "owned", 1, true) ~= nil
    or string.find(lr, "you have", 1, true) ~= nil
end

function P.buildGearAttempts(itemName, cat, slot)
  local noSpace = string.gsub(itemName, "%s+", "")
  if slot == "Sprinkler" then
    -- Strictly NEVER use Category = "Eggs"; max 2 targeted payloads per 15s tick!
    local primaryCat = P.state.workingSprinklerCat or "Accessory"
    local altCat = (primaryCat == "Sprinkler") and "Accessory" or "Sprinkler"
    local pool = {
      { Category = primaryCat, Type = itemName, Amount = 1 },
      { Category = altCat,     Type = itemName, Amount = 1 },
      { Category = "Sprinklers", Type = itemName, Amount = 1 },
      { Category = "Tool",     Type = itemName, Amount = 1 },
    }
    if itemName == "The Supreme Saturator" then
      table.insert(pool, { Category = primaryCat, Type = "Supreme Saturator", Amount = 1 })
      table.insert(pool, { Category = altCat,     Type = "Supreme Saturator", Amount = 1 })
    end
    local idx = P.state.payloadCursor[itemName] or 1
    local batch = {}
    for k = 0, 1 do
      local pos = ((idx - 1 + k) % #pool) + 1
      table.insert(batch, pool[pos])
    end
    P.state.payloadCursor[itemName] = ((idx + 1) % #pool) + 1
    return batch
  elseif slot == "Parachute" then
    return {
      { Category = "Accessory", Type = itemName, Amount = 1 },
      { Category = "Parachute", Type = itemName, Amount = 1 },
    }
  elseif cat == "Container" then
    return {
      { Category = "Accessory", Type = itemName, Amount = 1 },
      { Category = "Backpack",  Type = itemName, Amount = 1 },
    }
  elseif cat == "Collector" then
    return {
      { Category = "Collector", Type = itemName, Amount = 1 },
      { Category = "Accessory", Type = itemName, Amount = 1 },
    }
  else
    local out = { { Category = cat, Type = itemName, Amount = 1 } }
    if noSpace ~= itemName then
      table.insert(out, { Category = cat, Type = noSpace, Amount = 1 })
    end
    return out
  end
end

function P.buyGearRemote(itemEvent, statsEvent, itemName, cat, slot, expectedCost)
  if P.isBlacklisted(itemName) then return false end
  if P.isBackedOff(itemName) or not P.actionReady() then return false end

  local beforeHoney = P.getHoney(nil)
  local attempts = P.buildGearAttempts(itemName, cat, slot) -- Strictly max 1-2 payloads per tick!

  P.markAction()
  local badgeOrQuestLocked = false
  local notAfford = false
  local lastCategoryTried = nil

  for i, payload in ipairs(attempts) do
    if i > 2 then break end
    -- Hard safety check: NEVER send Category = "Eggs" for Sprinklers
    if slot ~= "Sprinkler" or P.normStr(payload.Category) ~= "eggs" then
      lastCategoryTried = payload.Category
      local okCall, res = pcall(function() return itemEvent:InvokeServer("Purchase", payload) end)
      if okCall and res ~= nil then
        if P.replyAlreadyOwned(res) then
          P.state.sessionOwned[itemName] = true
          P.recordSuccess(itemName)
          return true
        end
        local lres = string.lower(tostring(res))
        if string.find(lres, "badge", 1, true) or string.find(lres, "quest", 1, true)
          or string.find(lres, "grandmaster", 1, true) or string.find(lres, "master", 1, true) then
          badgeOrQuestLocked = true
          break
        end
        if string.find(lres, "not enough", 1, true) or string.find(lres, "afford", 1, true) then
          notAfford = true
          break
        end
      end
      -- Zero-remote Honey delta check before trying payload #2 (avoids redundant 2nd call!)
      if i < #attempts then
        task.wait(0.45)
        local curH = P.getHoney(nil)
        if expectedCost and expectedCost > 0 and (beforeHoney - curH) >= (expectedCost * 0.75) then
          break
        end
      end
    end
  end

  -- Single post-action verification wait (2.5s) + single RetrievePlayerStats invoke
  task.wait(CONFIG.VERIFY_WAIT)
  local okV, freshV = pcall(function() return statsEvent:InvokeServer() end)
  if okV and type(freshV) == "table" and P.hasOwned(freshV, itemName, slot) then
    if slot == "Sprinkler" and lastCategoryTried then
      P.state.workingSprinklerCat = lastCategoryTried
    end
    P.state.payloadCursor[itemName] = nil
    P.recordSuccess(itemName)
    return true
  end
  if slot == "Sprinkler" and expectedCost and expectedCost >= 1000000 and beforeHoney >= expectedCost then
    local afterHoney = P.getHoney(okV and freshV or nil)
    if (beforeHoney - afterHoney) >= (expectedCost * 0.75) then
      if lastCategoryTried then P.state.workingSprinklerCat = lastCategoryTried end
      P.state.sessionOwned[itemName] = true
      P.state.payloadCursor[itemName] = nil
      P.recordSuccess(itemName)
      return true
    end
  end

  if badgeOrQuestLocked then
    P.recordFail(itemName, CONFIG.BACKOFF_MAX_SEC)
  elseif notAfford then
    P.recordFail(itemName, 60)
  else
    P.recordFail(itemName)
  end
  return false
end

function P.getSlotCost(nextSlot)
  return math.max(P.SLOT_COSTS[nextSlot] or 2169203229760, P.state.dynamicSlotCost[nextSlot] or 0)
end

function P.getBasicEggCost(filledBees)
  local b = math.floor(tonumber(filledBees) or 0)
  if P.state.dynamicEggBees ~= b then
    P.state.dynamicEggBees = b
    P.state.dynamicEggCost = 0
  end
  local base = (b >= 25) and 10000000 or (P.BASIC_EGG_COSTS[b] or 1000)
  return math.min(10000000, math.max(base, P.state.dynamicEggCost or 0))
end

function P.buyHiveSlotRemote(itemEvent, statsEvent, currentSlots)
  local nextSlot = currentSlots + 1
  if nextSlot > 50 or P.isBackedOff("HiveSlot") or not P.actionReady() then return false end

  local beforeHoney = P.getHoney(nil)
  P.markAction()
  local okCall, res = pcall(function()
    return itemEvent:InvokeServer("Purchase", { Category = "HiveSlot", Type = "Hive Slot", Amount = 1 })
  end)
  if okCall and type(res) == "string" then
    local lr = string.lower(res)
    if string.find(lr, "not enough", 1, true) or string.find(lr, "afford", 1, true) then
      local digits = tonumber(string.gsub(res, "[^%d]", ""))
      if digits and digits > beforeHoney then
        P.state.dynamicSlotCost[nextSlot] = digits
      end
      P.recordFail("HiveSlot", 60)
      return false
    end
  end

  task.wait(CONFIG.VERIFY_WAIT)
  local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
  if okF and type(fresh) == "table" then
    local srvMax = P.getServerMaxSlots(fresh, currentSlots)
    local afterH = P.getHoney(fresh)
    if (srvMax and srvMax > currentSlots) or (beforeHoney - afterH >= 2500000) then
      P.state.dynamicSlotCost[nextSlot] = nil
      P.recordSuccess("HiveSlot")
      P.setHUD("Bought Hive Slot #" .. tostring(nextSlot), true)
      return true
    end
  end

  P.recordFail("HiveSlot")
  return false
end

function P.buyBasicEggRemote(itemEvent, statsEvent, beforeEggs, filledBees)
  if P.isBackedOff("BasicEgg") or not P.actionReady() then return false end
  local beforeHoney = P.getHoney(nil)
  P.markAction()
  local okCall, res = pcall(function()
    return itemEvent:InvokeServer("Purchase", { Category = "Eggs", Type = "Basic", Amount = 1 })
  end)
  if okCall and type(res) == "string" then
    local lr = string.lower(res)
    if string.find(lr, "not enough", 1, true) or string.find(lr, "afford", 1, true) then
      local digits = tonumber(string.gsub(res, "[^%d]", ""))
      if digits and digits > beforeHoney and digits <= 10000000 then
        P.state.dynamicEggCost = digits
      end
      P.recordFail("BasicEgg", 45)
      return false
    end
  end

  task.wait(CONFIG.VERIFY_WAIT)
  local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
  if okF and type(fresh) == "table" then
    local afterEggs = P.getItemCount(fresh.Eggs, "Basic")
    if afterEggs > beforeEggs then
      P.state.dynamicEggCost = 0
      P.recordSuccess("BasicEgg")
      P.setHUD("Bought Basic Egg (" .. tostring(filledBees) .. "B)", true)
      return true
    end
  end
  P.recordFail("BasicEgg")
  return false
end

function P.hatchBasicEggRemote(hatchEvent, statsEvent, emptyCell, beforeBees)
  if not (hatchEvent and emptyCell) or P.isBackedOff("HatchBasic") or not P.actionReady() then return false end
  P.markAction()
  pcall(P.callRemote, hatchEvent, emptyCell.x, emptyCell.y, "Basic", 1, false)
  task.wait(CONFIG.VERIFY_WAIT)
  local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
  local afterInfo = P.analyzeHive(okF and fresh or nil)
  if afterInfo and afterInfo.filledBees > beforeBees then
    P.recordSuccess("HatchBasic")
    P.setHUD("Hatched Bee #" .. tostring(afterInfo.filledBees), true)
    return true
  end
  local cKey = tostring(emptyCell.x) .. "," .. tostring(emptyCell.y)
  P.state.invalidEmptyCells[cKey] = os.clock() + 180
  P.recordFail("HatchBasic")
  return false
end

-- Pure-Remote Regular Treat Buy (NO movement, NO proximity!)
function P.buyRegularTreatsRemote(itemEvent, statsEvent, qty, beforeTreats)
  qty = math.floor(tonumber(qty) or 0)
  if qty <= 0 or P.isBackedOff("BuyTreat") or not P.actionReady() then return false end
  P.markAction()
  pcall(function()
    itemEvent:InvokeServer("Purchase", { Category = "Eggs", Type = "Treat", Amount = qty })
  end)
  task.wait(CONFIG.VERIFY_WAIT)
  local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
  if okF and type(fresh) == "table" then
    local afterT = P.getItemCount(fresh.Eggs, "Treat")
    if afterT > beforeTreats then
      P.recordSuccess("BuyTreat")
      P.setHUD("Bought " .. tostring(afterT - beforeTreats) .. " Treats", true)
      return true
    end
  end
  P.recordFail("BuyTreat")
  return false
end

-- Pure-Remote Regular Treat Feed Directly to (col, row) Cell (NO movement, NO fruits/special treats!)
function P.feedRegularTreatsRemote(hatchEvent, statsEvent, targetCell, qty, beforeTreats, label)
  if not (hatchEvent and targetCell) or qty <= 0 then return false end
  if P.isBackedOff("FeedTreat") or not P.actionReady() then return false end
  P.markAction()
  -- STRICTLY regular "Treat" ONLY (zero fruits or special treats!)
  pcall(P.callRemote, hatchEvent, targetCell.x, targetCell.y, "Treat", qty, false)
  task.wait(CONFIG.VERIFY_WAIT)
  local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
  if okF and type(fresh) == "table" then
    local afterT = P.getItemCount(fresh.Eggs, "Treat")
    if afterT < beforeTreats then
      P.recordSuccess("FeedTreat")
      P.setHUD("Fed " .. tostring(beforeTreats - afterT) .. "T -> " .. tostring(label), true)
      return true
    end
  end
  P.recordFail("FeedTreat")
  return false
end

-- ==========================================
-- [2] GEAR LADDER EVALUATOR (SURPLUS LOCK + HONEY-LOCK + HIVE SLOT BRACKETS)
-- ==========================================
function P.hasAllMats(eggs, mats, extraLock)
  if not mats then return true end
  for mat, req in pairs(mats) do
    local lockAmt = (extraLock and extraLock[mat]) or 0
    if P.getItemCount(eggs, mat) < (req + lockAmt) then
      return false
    end
  end
  return true
end

function P.getSlotBracketCap(stats, diamondEggStall)
  local hasPorcDipper = P.hasOwned(stats, "Porcelain Dipper", "Collector")
  local hasPorcHive   = P.hasOwned(stats, "Porcelain Port-O-Hive", "Container")
  local hasBubble     = P.hasOwned(stats, "Bubble Mask", "Hat")
  local hasDiamond    = P.hasOwned(stats, "Diamond Mask", "Hat")
  local hasCocoCan    = P.hasOwned(stats, "Coconut Canister", "Container")
  local hasSaturator  = P.hasOwned(stats, "The Supreme Saturator", "Sprinkler")

  -- Phase 5: Slots 46-50 ONLY after Coco Canister & Supreme Saturator
  if hasCocoCan and hasSaturator then
    return 50
  end
  -- Phase 3: Slots 41-45 after Diamond Mask OR while stalled on Diamond Eggs (<5)
  if hasDiamond or (hasBubble and diamondEggStall) then
    return 45
  end
  -- Phase 2: Slots 36-40 once Bubble Mask owned
  if hasBubble then
    return 40
  end
  -- Phase 1: Slots 26-35 ONLY after Porcelain set (Dipper + Port-O-Hive)
  if hasPorcDipper and hasPorcHive then
    return 35
  end
  -- Slots 1-25 (before/with Mondo)
  return 25
end

-- Evaluates the ladder cleanly and returns:
--   buyStep (table|nil): ready to buy NOW
--   honeyLockStep (table|nil): mats + badges + quests ALL met, waiting on Honey ONLY
--   diamondEggStall (bool): 35B+ & Bubble Mask owned & Diamond Mask unowned & Diamond Eggs < 5
--   activeLabel (string): concise HUD target label
function P.evaluateLadder(stats, eggs, hiveInfo, honey)
  local filledBees = hiveInfo.filledBees
  local hasBubble  = P.hasOwned(stats, "Bubble Mask", "Hat")
  local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
  local diamondEggStall = hasBubble and (filledBees >= 35) and (not hasDiamond) and (P.getItemCount(eggs, "Diamond") < 5)
  local buckoQuests = P.getBuckoQuests(stats)

  -- Check pure-Honey starter gear first if <25B and enabled (NEVER Honey-Locks cheap Slots 1-25!)
  if CONFIG.BUY_STARTER_GEAR and filledBees < 25 then
    for _, st in ipairs(P.STARTER_GEAR) do
      if (not P.isBlacklisted(st.name)) and filledBees >= (st.minBees or 0)
        and (not P.hasOwned(stats, st.name, st.slot)) and (not P.isBackedOff(st.name)) then
        if honey >= st.cost then
          return st, nil, diamondEggStall, st.name
        else
          local nextEggCost = P.getBasicEggCost(filledBees)
          local lockStarter = (nextEggCost > st.cost)
          return nil, (lockStarter and st or nil), diamondEggStall, st.name .. " (" .. P.fmtNum(honey) .. "/" .. P.fmtNum(st.cost) .. ")"
        end
      end
    end
  end

  local firstPendingLabel = nil
  local firstHoneyLock = nil
  local viciousPending = (filledBees >= 35) and hiveInfo.hasVicious
    and hiveInfo.viciousCell and (hiveInfo.viciousCell.levelKnown == true)
    and (hiveInfo.viciousLevel < 12)

  for _, step in ipairs(P.GEAR_LADDER) do
    if (not P.isBlacklisted(step.name)) and (not P.hasOwned(stats, step.name, step.slot)) then
      local bypassed = false

      if P.isBackedOff(step.name) then
        bypassed = true
      elseif filledBees < (step.minBees or 0) then
        bypassed = true
      elseif step.isDiamondMask and diamondEggStall then
        -- Diamond Egg stall: bypass Diamond Mask into surplus-only Phase 3-5 gear & Slots 41-45!
        bypassed = true
        firstPendingLabel = firstPendingLabel or ("DiaMask(Eggs " .. tostring(P.getItemCount(eggs, "Diamond")) .. "/5)")
      elseif step.bypassOnLowStingers and P.getItemCount(eggs, "Stinger") < 100 then
        -- Phase 4: Bypass Crimson Guard -> Clogs/Canister when short on Stingers!
        bypassed = true
      elseif step.isCocoGear and viciousPending then
        -- Priority 1: Vicious Bee Lv12 has priority over Phase 4 Coco set!
        bypassed = true
      end

      if not bypassed then
        -- Apply P.DIAMOND_LOCK to ALL Phase 3, 4, and 5 gear whenever diamondEggStall == true!
        local extraLock = (diamondEggStall and (step.phase or 0) >= 3) and P.DIAMOND_LOCK or nil
        local lockedHoney = extraLock and extraLock.Honey or 0
        local reqHoney = (step.cost or 0) + lockedHoney

        local matsOK = P.hasAllMats(eggs, step.mats, extraLock)
        local badgeOK = true
        if step.minBadgeRank then
          local cnt, readable = P.countBadgesAtLeast(stats, step.minBadgeRank)
          if readable and cnt < (step.minBadgeCount or 10) then
            badgeOK = false
          end
        end
        local questOK = (not step.minBuckoQuests) or (buckoQuests >= step.minBuckoQuests)

        if matsOK and badgeOK and questOK then
          if honey >= reqHoney then
            return step, nil, diamondEggStall, step.name
          else
            -- HONEY-LOCK RULE: All mats + badges + quests ready; pause Slots & Treats until bought!
            firstHoneyLock = firstHoneyLock or step
            firstPendingLabel = firstPendingLabel or ("LOCK:" .. step.name .. " " .. P.fmtNum(honey) .. "/" .. P.fmtNum(reqHoney))
            break
          end
        else
          firstPendingLabel = firstPendingLabel or (step.name .. " (Mats)")
        end
      end
    end
  end

  return nil, firstHoneyLock, diamondEggStall, firstPendingLabel or ("P5 " .. tostring(filledBees) .. "B")
end

-- ==========================================
-- [3] AUTO-TREATS CONTROLLER (VICIOUS LV12 -> OVERFLOW 10/12/15, PURE REMOTE)
-- ==========================================
function P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotBracketCap, honeyLocked, lockedHoney)
  if not (CONFIG.AUTO_TREATS and itemEvent and hatchEvent) then return false end
  if honeyLocked then return false end

  local availHoney = math.max(0, honey - (lockedHoney or 0))
  local treats = P.getItemCount(eggs, "Treat")
  local treatCost = 10000 -- 1 Regular Treat = 10,000 Honey

  local function chooseTreatBatch(budgetHoney)
    local affordable = math.floor(budgetHoney / treatCost)
    if affordable < CONFIG.TREAT_BATCH_MIN then return 0 end
    if affordable >= CONFIG.TREAT_BATCH_MAX then return CONFIG.TREAT_BATCH_MAX end
    return math.floor(affordable / 1000) * 1000
  end

  local vicLevelKnown = hiveInfo.hasVicious and hiveInfo.viciousCell and (hiveInfo.viciousCell.levelKnown == true)

  -- PRIORITY 1: Vicious Bee Level 12 (Bees >= 35 AND server-verified Vicious Bee Level < 12)
  if hiveInfo.filledBees >= 35 and vicLevelKnown and hiveInfo.viciousLevel < 12 then
    if treats >= CONFIG.TREAT_BATCH_MIN then
      local feedQty = math.min(treats, CONFIG.TREAT_BATCH_MAX)
      return P.feedRegularTreatsRemote(hatchEvent, statsEvent, hiveInfo.viciousCell, feedQty, treats, "Vicious Lv" .. tostring(hiveInfo.viciousLevel))
    end
    local buyBatch = chooseTreatBatch(availHoney)
    if buyBatch >= CONFIG.TREAT_BATCH_MIN then
      return P.buyRegularTreatsRemote(itemEvent, statsEvent, buyBatch, treats)
    end
    return false
  end

  -- PRIORITY 2 (Overflow): ONLY after server-verified Vicious Lv 12+, current Slot bracket capped, & no Honey-Lock
  if vicLevelKnown and hiveInfo.viciousLevel >= 12 and hiveInfo.filledBees >= slotBracketCap
    and hiveInfo.lowestCell and (hiveInfo.lowestCell.levelKnown == true) then
    local targetLv = 10
    if hiveInfo.minBeeLevel >= 10 then targetLv = 12 end
    if hiveInfo.minBeeLevel >= 12 then targetLv = 15 end
    if hiveInfo.lowestCell.level < targetLv then
      if treats >= CONFIG.TREAT_BATCH_MIN then
        local feedQty = math.min(treats, CONFIG.TREAT_BATCH_MAX)
        return P.feedRegularTreatsRemote(hatchEvent, statsEvent, hiveInfo.lowestCell, feedQty, treats, hiveInfo.lowestCell.beeType .. " Lv" .. tostring(hiveInfo.lowestCell.level) .. "->" .. tostring(targetLv))
      end
      local buyBatch = chooseTreatBatch(availHoney)
      if buyBatch >= CONFIG.TREAT_BATCH_MIN then
        return P.buyRegularTreatsRemote(itemEvent, statsEvent, buyBatch, treats)
      end
    end
  end

  return false
end

-- ==========================================
-- [4] PHASE-GATED BLENDER & BEESMAS RESERVES (ZERO TICKET SPEEDUP)
-- ==========================================
function P.getBlenderPhase(stats, eggs)
  local hasBubble   = P.hasOwned(stats, "Bubble Mask", "Hat")
  local hasDiamond  = P.hasOwned(stats, "Diamond Mask", "Hat")
  local hasCobalt   = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
  local hasPetalB   = P.hasOwned(stats, "Petal Belt", "Belt")
  local hasCocoClog = P.hasOwned(stats, "Coconut Clogs", "Boots")
  local hasCocoCan  = P.hasOwned(stats, "Coconut Canister", "Container")

  -- Phase 1: Bubble -> Diamond Mask (block higher crafts until Diamond Mask owned OR its 3 craftable mats are full during Diamond Egg stall)
  if not hasBubble then return 1 end
  if not hasDiamond then
    local dEggStall = P.getItemCount(eggs, "Diamond") < 5
    local dMatsFull = P.getItemCount(eggs, "Oil") >= 150
      and P.getItemCount(eggs, "Glitter") >= 100
      and P.getItemCount(eggs, "BlueExtract") >= 250
    if not (dEggStall and dMatsFull) then
      return 1
    end
  end

  -- Phase 2: Cobalt -> Petal Belt
  if (not hasCobalt) or (not hasPetalB) then
    return 2
  end

  -- Phase 3: Crimson -> Coco Set
  if (not hasCocoClog) or (not hasCocoCan) then
    return 3
  end

  -- Phase 4: Saturator -> Tide Popper
  return 4
end

function P.getMandatoryReserve(stats, bPhase, ing, recipeKey, diamondLockActive)
  local hasBubble   = P.hasOwned(stats, "Bubble Mask", "Hat")
  local hasCobalt   = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
  local hasCocoBoth = P.hasOwned(stats, "Coconut Clogs", "Boots") and P.hasOwned(stats, "Coconut Canister", "Container")

  local res = 0
  if ing == "Blueberry" then
    res = hasBubble and 100 or 550
  elseif ing == "Strawberry" or ing == "SunflowerSeed" or ing == "Pineapple" then
    res = 100
  elseif ing == "Coconut" then
    res = hasCocoBoth and 25 or 160
  elseif ing == "MagicBean" then
    res = 15
  elseif ing == "Gumdrops" then
    res = 100
  elseif ing == "RoyalJelly" then
    res = (bPhase >= 4) and 5000 or 500
  elseif ing == "Neonberry" or ing == "SoftWax" then
    res = (bPhase >= 4) and 0 or 10
  elseif ing == "Glitter" and recipeKey == "StarJelly" then
    -- Protect 50 Glitter for Petal Belt (+25 if Cobalt Guard still unowned)!
    res = hasCobalt and 50 or 75
  end

  -- Surplus-Only Lock protection for Diamond Mask whenever unowned
  if diamondLockActive and P.DIAMOND_LOCK[ing] then
    if recipeKey == "StarJelly" and ing == "Glitter" then
      res = math.max(res, P.DIAMOND_LOCK.Glitter + (hasCobalt and 50 or 75))
    else
      res = math.max(res, P.DIAMOND_LOCK[ing])
    end
  end

  return res
end

function P.getCraftableCount(stats, eggs, bPhase, recipeKey, diamondLockActive)
  local rec = P.RECIPES[recipeKey]
  if not rec then return 0 end
  local maxMake = math.huge
  for ing, cost in pairs(rec.mats) do
    local owned = P.getItemCount(eggs, ing)
    local reserve = P.getMandatoryReserve(stats, bPhase, ing, recipeKey, diamondLockActive)
    local canMake = math.floor(math.max(0, owned - reserve) / cost)
    if canMake < maxMake then maxMake = canMake end
  end
  return (maxMake == math.huge) and 0 or maxMake
end

function P.getBlenderQueueForPhase(stats, eggs, bPhase)
  local hasBubble   = P.hasOwned(stats, "Bubble Mask", "Hat")
  local hasDiamond  = P.hasOwned(stats, "Diamond Mask", "Hat")
  local hasCobalt   = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
  local hasCrimson  = P.hasOwned(stats, "Crimson Guard", "RightGuard")
  local hasCocoClog = P.hasOwned(stats, "Coconut Clogs", "Boots")
  local hasCocoCan  = P.hasOwned(stats, "Coconut Canister", "Container")
  local dLockAdd    = (not hasDiamond) and 1 or 0

  if bPhase == 1 then
    -- Phase 1 (Bubble -> Diamond Mask): Oil -> Glitter -> Blue Ext (blocks higher crafts)
    if not hasBubble then
      return {
        { key = "Oil",         target = 25  },
        { key = "Glitter",     target = 15  },
        { key = "BlueExtract", target = 50  },
      }
    end
    return {
      { key = "Oil",         target = 150 },
      { key = "Glitter",     target = 100 },
      { key = "BlueExtract", target = 250 },
    }
  elseif bPhase == 2 then
    -- Phase 2 (Cobalt -> Petal Belt): Exact goals!
    -- Glitter: 75 (Cobalt 25 + Petal Belt 50) if Cobalt unowned, else 50; StarJelly: 25 (Petal Belt exact!)
    local glitterGoal = (hasCobalt and 50 or 75) + (dLockAdd * 100)
    local blueExtGoal = (hasCobalt and 0 or 100) + (dLockAdd * 250)
    local enzGoal     = hasCobalt and 0 or 50
    local glueGoal    = hasCobalt and 100 or 50
    return {
      { key = "Glitter",     target = glitterGoal },
      { key = "BlueExtract", target = blueExtGoal },
      { key = "Enzymes",     target = enzGoal },
      { key = "Glue",        target = glueGoal },
      { key = "StarJelly",   target = 25, needGlitterReserve = glitterGoal },
    }
  elseif bPhase == 3 then
    -- Phase 3 (Crimson -> Coco Set): dynamic exact goals based on owned Crimson / Coco Clogs / Coco Canister
    local glitterGoal = (hasCrimson and 0 or 25) + (dLockAdd * 100)
    local oilGoal     = ((hasCrimson and 0 or 50) + (hasCocoClog and 0 or 100)) + (dLockAdd * 150)
    local redExtGoal  = (hasCrimson and 0 or 100) + (hasCocoCan and 0 or 150)
    local glueGoal    = hasCocoClog and 0 or 100
    local blueExtGoal = (hasCocoCan and 0 or 150) + (dLockAdd * 250)
    local tdGoal      = (hasCocoClog and 0 or 50) + (hasCocoCan and 0 or 150)
    return {
      { key = "Glitter",       target = glitterGoal },
      { key = "Oil",           target = oilGoal },
      { key = "RedExtract",    target = redExtGoal },
      { key = "Glue",          target = glueGoal },
      { key = "BlueExtract",   target = blueExtGoal },
      { key = "TropicalDrink", target = tdGoal },
    }
  else
    -- Phase 4 (Saturator -> Tide Popper): Blue Ext (1500) -> Tropical Drink (150) -> Purple Potion -> Hard Wax -> Swirled Wax (75) -> Super Smoothie (50)
    local missSwirled  = math.max(0, 75 - P.getItemCount(eggs, "SwirledWax"))
    local missSmoothie = math.max(0, 50 - P.getItemCount(eggs, "SuperSmoothie"))
    local ppTarget     = (missSwirled * 6) + (missSmoothie * 3)
    local hwTarget     = missSwirled * 3
    return {
      { key = "BlueExtract",   target = 1500 + (dLockAdd * 250) },
      { key = "TropicalDrink", target = 150  },
      { key = "PurplePotion",  target = ppTarget },
      { key = "HardWax",       target = hwTarget },
      { key = "SwirledWax",    target = 75   },
      { key = "SuperSmoothie", target = 50   },
    }
  end
end

function P.runBlender(blenderEvent, statsEvent, stats)
  if not (CONFIG.AUTO_BLENDER and blenderEvent and type(stats) == "table") then return false end
  local nowClk = os.clock()
  if (nowClk - P.state.lastBlenderAt) < CONFIG.BLENDER_INTERVAL then return false end
  if not P.actionReady() then return false end
  P.state.lastBlenderAt = nowClk

  local b = stats.BlenderState or stats.Blender
  local activeCnt = (type(b) == "table") and (tonumber(b.Count or b.count) or 0) or 0

  -- Step A: Auto-claim completed Blender order FIRST -> 2s sync -> proceed to queue next!
  -- Uses workspace:GetServerTimeNow() for Unix startT so skewed Android/Redfinger clocks NEVER cancel orders early!
  if activeCnt > 0 then
    local startT = tonumber(b.StartTime or b.Time or b.time) or 0
    local duration = (activeCnt * 300) + 12
    if P.state.blenderTrack.startT ~= startT then
      P.state.blenderTrack.startT = startT
      P.state.blenderTrack.firstSeenClock = nowClk
    end
    local isDone = false
    if startT > 0 then
      if startT > 1000000000 then
        local okSrvT, srvNow = pcall(function() return workspace:GetServerTimeNow() end)
        if okSrvT and type(srvNow) == "number" and srvNow > 1000000000 then
          isDone = srvNow >= (startT + duration)
        end
      else
        local playT = P.getServerPlayTime(stats)
        if playT > 0 then
          isDone = playT >= (startT + duration)
        elseif (nowClk - P.state.blenderTrack.firstSeenClock) >= duration then
          isDone = true
        end
      end
    end
    if not isDone then return false end

    P.markAction()
    pcall(P.callRemote, blenderEvent, "StopOrder")
    P.state.blenderTrack.startT = 0
    task.wait(2.0) -- Mandatory 2s sync after claim
    local okAfter, freshStats = pcall(function() return statsEvent:InvokeServer() end)
    if not (okAfter and type(freshStats) == "table") then return true end
    stats = freshStats
    local b2 = stats.BlenderState or stats.Blender
    if type(b2) == "table" and (tonumber(b2.Count or b2.count) or 0) > 0 then
      return true
    end
  else
    P.state.blenderTrack.startT = 0
  end

  -- Step B: Queue next micro-batch for current Blender Phase
  local eggs = stats.Eggs or {}
  local bPhase = P.getBlenderPhase(stats, eggs)
  local diamondLockActive = (bPhase >= 2) and (not P.hasOwned(stats, "Diamond Mask", "Hat"))
  local queue = P.getBlenderQueueForPhase(stats, eggs, bPhase)

  local function placeMicroBatch(recipeKey, deficitAmt)
    if deficitAmt <= 0 or P.isBackedOff("Blend:" .. recipeKey) then return false end
    local canMake = P.getCraftableCount(stats, eggs, bPhase, recipeKey, diamondLockActive)
    if canMake <= 0 then return false end
    local rec = P.RECIPES[recipeKey]
    local batchCap = (rec and rec.heavy) and CONFIG.BLENDER_HEAVY_BATCH or CONFIG.BLENDER_FAST_BATCH
    local qty = math.min(deficitAmt, canMake, batchCap)
    if qty <= 0 then return false end

    P.markAction()
    pcall(P.callRemote, blenderEvent, "PlaceOrder", { Recipe = recipeKey, Count = qty })
    task.wait(CONFIG.VERIFY_WAIT)
    local okChk, fresh = pcall(function() return statsEvent:InvokeServer() end)
    local bChk = (okChk and type(fresh) == "table") and (fresh.BlenderState or fresh.Blender) or nil
    local placed = (type(bChk) == "table") and (tonumber(bChk.Count or bChk.count) or 0) or 0
    if placed <= 0 and P.BLENDER_DISPLAY[recipeKey] and P.BLENDER_DISPLAY[recipeKey] ~= recipeKey then
      pcall(P.callRemote, blenderEvent, "PlaceOrder", { Recipe = P.BLENDER_DISPLAY[recipeKey], Count = qty })
      task.wait(2.0)
      local okChk2, fresh2 = pcall(function() return statsEvent:InvokeServer() end)
      local bChk2 = (okChk2 and type(fresh2) == "table") and (fresh2.BlenderState or fresh2.Blender) or nil
      placed = (type(bChk2) == "table") and (tonumber(bChk2.Count or bChk2.count) or 0) or 0
    end
    if placed > 0 then
      P.recordSuccess("Blend:" .. recipeKey)
      P.setHUD("Blend P" .. tostring(bPhase) .. ": " .. tostring(placed) .. "x " .. (P.BLENDER_DISPLAY[recipeKey] or recipeKey), true)
    else
      P.recordFail("Blend:" .. recipeKey)
    end
    return true
  end

  for _, item in ipairs(queue) do
    local key = item.key
    local owned = P.getItemCount(eggs, key)
    local deficit = (item.target or 0) - owned
    if deficit > 0 then
      local glitterGateOK = (not item.needGlitterReserve) or (P.getItemCount(eggs, "Glitter") >= item.needGlitterReserve)
      if glitterGateOK then
        if placeMicroBatch(key, deficit) then
          return true
        end
        -- Phase 4 exact-deficit sub-ingredient crafting (e.g. Oil/Enzymes/RedExt/Glue/StarJelly for Tide Popper crafts)
        if bPhase == 4 and P.RECIPES[key] then
          local subOrder = { "Oil", "Enzymes", "RedExtract", "Glue", "Glitter", "TropicalDrink", "StarJelly" }
          for _, subKey in ipairs(subOrder) do
            local perUnit = P.RECIPES[key].mats[subKey]
            if perUnit and perUnit > 0 then
              local subNeed = (deficit * perUnit) - P.getItemCount(eggs, subKey)
              if subNeed > 0 and placeMicroBatch(subKey, subNeed) then
                return true
              end
            end
          end
        end
      end
    end
  end

  return false
end

-- ==========================================
-- MAIN 15-SECOND PURE-REMOTE PROGRESSION LOOP
-- ==========================================
P.initHUD()

task.spawn(function()
  local events       = ReplicatedStorage:WaitForChild("Events", 30)
  local itemEvent    = events and events:WaitForChild("ItemPackageEvent", 30)
  local statsEvent   = events and events:WaitForChild("RetrievePlayerStats", 30)
  local hatchEvent   = events and (events:FindFirstChild("ConstructHiveCellFromEgg") or events:WaitForChild("ConstructHiveCellFromEgg", 10))
  local blenderEvent = events and events:FindFirstChild("BlenderCommand")

  if not (itemEvent and statsEvent) then
    P.setHUD("Error: BSS Events missing", true)
    return
  end

  -- Passive wait until player owns a claimed hive (ZERO movement)
  while env.BSS_CUSTOM_PROG_GEN == MY_GEN do
    local ok0, st0 = pcall(function() return statsEvent:InvokeServer() end)
    local hInfo0 = P.analyzeHive(ok0 and st0 or nil)
    if hInfo0 then break end
    P.setHUD("Waiting for Hive...", true)
    task.wait(5)
  end

  while env.BSS_CUSTOM_PROG_GEN == MY_GEN do
    local okLoop, errLoop = pcall(function()
      -- 1 SHARED INVENTORY SNAPSHOT PER 15s CYCLE
      local okS, stats = pcall(function() return statsEvent:InvokeServer() end)
      if not (okS and type(stats) == "table") then return end

      local hiveInfo = P.analyzeHive(stats)
      if not hiveInfo then
        P.setHUD("Waiting for Hive...")
        return
      end

      local honey = P.getHoney(stats)
      local eggs  = stats.Eggs or {}
      local filledBees = hiveInfo.filledBees

      -- Evaluate 5-Phase Gear Ladder + Diamond Surplus Lock + Honey-Lock
      local buyStep, honeyLockStep, diamondEggStall, activeLabel = P.evaluateLadder(stats, eggs, hiveInfo, honey)
      local honeyLocked = (honeyLockStep ~= nil)
      local lockedHoney = diamondEggStall and P.DIAMOND_LOCK.Honey or 0
      local slotCap     = P.getSlotBracketCap(stats, diamondEggStall)
      local bPhase      = P.getBlenderPhase(stats, eggs)

      -- Guard Vicious Lv12 check with levelKnown == true (prevents infinite Lv1 Treat loop or false Coco/Slot block!)
      local viciousNeedsLv12 = (filledBees >= 35) and hiveInfo.hasVicious
        and hiveInfo.viciousCell and (hiveInfo.viciousCell.levelKnown == true)
        and (hiveInfo.viciousLevel < 12)

      -- Build compact 1-line HUD summary
      local bState = stats.BlenderState or stats.Blender
      local bCnt = (type(bState) == "table") and (tonumber(bState.Count or bState.count) or 0) or 0
      local bTag = (bCnt > 0) and (" | B:" .. tostring(bCnt) .. "x" .. string.sub(tostring(bState.Recipe or ""), 1, 6)) or ""
      local vicTag = viciousNeedsLv12 and (" | Vic:Lv" .. tostring(hiveInfo.viciousLevel) .. "/12") or ""
      P.setHUD(tostring(filledBees) .. "/" .. tostring(slotCap) .. "B | P" .. tostring(bPhase) .. " " .. activeLabel .. vicTag .. bTag)

      -- ACTION PRIORITY 1: Buy ready Main Gear Ladder item (1 remote action)
      if buyStep then
        if P.buyGearRemote(itemEvent, statsEvent, buyStep.name, buyStep.cat, buyStep.slot, buyStep.cost) then
          P.setHUD("Bought " .. buyStep.name .. "!", true)
          return
        end
      end

      -- ACTION PRIORITY 2: Vicious Bee Lv 12 Priority Treats (passes lockedHoney so 5B Diamond Egg stall lock is NEVER spent!)
      if viciousNeedsLv12 and (not honeyLocked) then
        if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, lockedHoney) then
          return
        end
      end

      -- ACTION PRIORITY 3: Pure-Remote Hive Slots & Basic Egg Fill (paused on Honey-Lock; Slots 41-45 wait for Vicious Lv12 & preserve 5B Diamond lock)
      if CONFIG.AUTO_HIVE_SLOTS and (not honeyLocked) and filledBees < slotCap then
        local holdForVicious41 = viciousNeedsLv12 and (hiveInfo.totalSlots >= 40)
        if not holdForVicious41 then
          local slotLockedHoney = (hiveInfo.totalSlots >= 40) and lockedHoney or 0
          if hiveInfo.emptyCell and filledBees < hiveInfo.totalSlots then
            local basicEggs = P.getItemCount(eggs, "Basic")
            if basicEggs > 0 then
              if P.hatchBasicEggRemote(hatchEvent, statsEvent, hiveInfo.emptyCell, filledBees) then
                return
              end
            else
              local eggCost = P.getBasicEggCost(filledBees)
              if honey >= (eggCost + slotLockedHoney) then
                if P.buyBasicEggRemote(itemEvent, statsEvent, basicEggs, filledBees) then
                  return
                end
              end
            end
          elseif hiveInfo.totalSlots < slotCap then
            local nextSlot = hiveInfo.totalSlots + 1
            local slotCost = P.getSlotCost(nextSlot)
            if honey >= (slotCost + slotLockedHoney) then
              if P.buyHiveSlotRemote(itemEvent, statsEvent, hiveInfo.totalSlots) then
                return
              end
            end
          end
        end
      end

      -- ACTION PRIORITY 4: Side-Track Sprinklers (Basic -> Silver -> Golden -> Diamond; Badge-gated & paused on Honey-Lock)
      if CONFIG.BUY_SPRINKLERS and (not honeyLocked) then
        for _, sp in ipairs(P.SIDE_SPRINKLERS) do
          if not P.hasOwned(stats, sp.name, sp.slot) then
            local cnt, readable = P.countBadgesAtLeast(stats, sp.minBadgeRank)
            local badgeOK = (not readable) or (cnt >= sp.minBadgeCount)
            if badgeOK and (not P.isBackedOff(sp.name)) and honey >= (sp.cost + lockedHoney) then
              if P.buyGearRemote(itemEvent, statsEvent, sp.name, sp.cat, sp.slot, sp.cost) then
                P.setHUD("Bought " .. sp.name .. "!", true)
                return
              end
            end
            break -- Higher sprinklers require higher badges anyway
          end
        end
      end

      -- ACTION PRIORITY 5: Overflow Auto-Treats (ONLY after server-verified Vicious Lv12+, Slot bracket capped, & no Honey-Lock)
      if (not viciousNeedsLv12) and (not honeyLocked) then
        if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, lockedHoney) then
          return
        end
      end

      -- ACTION PRIORITY 6: Phase-Gated Auto-Blender (every 30-60s, auto-claim -> 2s sync -> queue micro-batch)
      if P.runBlender(blenderEvent, statsEvent, stats) then
        return
      end
    end)

    if not okLoop and errLoop then
      P.setHUD("Err: " .. string.sub(tostring(errLoop), 1, 26), true)
    end

    task.wait(CONFIG.CYCLE_INTERVAL)
  end
end)
