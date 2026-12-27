--====================================================================
-- CUSTOM_PROG.lua v10.5 | Full Audit Pass (Slot-Safe Surplus RJ + Egg/Filler/Treat Polish)
-- Zero Movement | Zero File I/O | Zero Tickets | Synced via env.BSS_BUS
-- Fixes in v10:
--   + Strict Priority Equipment Honey Reserve (protects Diamond Mask 5B,
--     Bubble Mask 100M, Cobalt 200M, & Coco Set 10B/25B from ALL Hive Slots,
--     Sprinklers & Treats — fixes Hive Slots draining Diamond Mask Honey!)
--   + Removed ALL expired & BSS-Club group-locked promo codes (only 5 clean
--     no-group starter Honey codes on <15B bots; optional 6 pure Ticket codes)
--   + Full env.BSS_BUS Zero-Override sync with atlas_master.lua v6.1
--     (pauses on reconnect, locks Anti-Stuck during Hive bursts, shows ETA)
--   + Unified useHiveItem() helper, diff-cached Basic-only Gifted check,
--     adaptive idle polling, & optional FAST_TRACK_COCO Blender mode
-- Set "prog": false and "progblender": false in Atlas JSON
--====================================================================

local P = {}

P.CFG = {
    CYCLE_INTERVAL           = 15,    -- Base server snapshot interval (s)
    IDLE_CYCLE_INTERVAL      = 35,    -- Extended sleep when strictly saving Honey & idle
    ACTION_COOLDOWN          = 4,     -- Min seconds between remote actions
    VERIFY_WAIT              = 2.5,   -- Post-action server sync wait
    BLENDER_INTERVAL         = 40,    -- Blender check cadence (s)
    BLENDER_FAST_BATCH       = 8,     -- Standard 5m craft batch cap
    BLENDER_HEAVY_BATCH      = 2,     -- Heavy/endgame craft batch cap
    HUD_REFRESH_INTERVAL     = 10,    -- Compact HUD update interval (s)
    HUD_Y_OFFSET             = 88,    -- Top-right Y (cleanly above AtlasV6Status @ Y=114)
    FAIL_MAX_STREAK          = 2,     -- Consecutive fails before backoff
    BACKOFF_MIN_SEC          = 300,
    BACKOFF_MAX_SEC          = 600,
    BOOT_STAGGER_MIN         = 3,
    BOOT_STAGGER_MAX         = 7,
    AUTO_REDEEM_HONEY_CODES  = true,  -- 4 verified no-group starter Honey codes (<15B bots)
    AUTO_REDEEM_TICKET_CODES = true,  -- 6 evergreen no-group Ticket codes + 3 no-group mat codes
    PROMO_CODE_DELAY         = 3.6,   -- Safe server debounce spacing (prevents dropped codes)
    BUY_STARTER_GEAR         = true,  -- Starts strictly at Magnet (0 blacklisted items, no Bubble Wand)
    BUY_SPRINKLERS           = true,  -- Side-track Basic -> Silver -> Golden -> Diamond
    AUTO_HIVE_SLOTS          = true,  -- Pure-remote Hive Slots (1-50) & Egg fill
    USE_SILVER_GOLD_EGGS     = true,  -- Hatch Gold/Silver Eggs first before buying Basic Eggs (NEVER Diamond Egg!)
    AUTO_RJ_BASIC_BEES       = true,  -- Safe Auto-RJ ONLY on confirmed ungifted Basic Bees
    AUTO_RJ_FILLER_BEES      = true,  -- Safe Hybrid-Blue Roller (25B+): replaces ONLY ungifted Stubborn/Brave/Fire/Demon (keeps Riley/Rad/Rascal + 2 Hasty/Ninja!)
    RJ_ROLL_RESERVE          = 550,   -- Minimum RJ kept untouched for Blender (500 floor + 50 buffer)
    AUTO_BUY_SURPLUS_RJ      = true,  -- Surplus-only RJ buyer (25B+, strictly above reservedHoney)
    RJ_TARGET_STOCK          = 600,   -- Keep RJ topped up for Blender + Hybrid-Blue rolling
    AUTO_TREATS              = true,  -- Regular Treats ONLY (Vicious Lv12 -> Overflow 10/12/15)
    TREAT_BATCH_MIN          = 1000,
    TREAT_BATCH_MAX          = 5000,
    AUTO_BLENDER             = true,  -- Phase-gated Blender with mandatory reserves
    FAST_TRACK_COCO          = true,  -- Prioritize Coco Set Blender mats when SpiritPetal == 0
    HIVE_PROXIMITY_STUDS     = 22,    -- Tight XZ distance at claimed Hive pad
    HIVE_WINDOW_POLL         = 0.50,  -- Local-only proximity/pollen poll (0 remotes) when Hive work queued
    HIVE_BURST_MAX           = 2,     -- Max rapid Egg/RJ actions per post-convert Hive stop (never delays next trip)
    SHOW_STATUS_HUD          = true,
}

-- Single-instance reload guard + shared Zero-Override BUS
local env = (type(getgenv) == "function" and getgenv()) or _G
env.BSS_CUSTOM_PROG_GEN = (tonumber(env.BSS_CUSTOM_PROG_GEN) or 0) + 1
local MY_GEN = env.BSS_CUSTOM_PROG_GEN

env.BSS_BUS = env.BSS_BUS or {}
local BUS = env.BSS_BUS
if BUS.atlasReady == nil then BUS.atlasReady = (env.ATLAS_BOOT_READY == true) end
if BUS.isReconnecting == nil then BUS.isReconnecting = false end
if BUS.hiveBurstActive == nil then BUS.hiveBurstActive = false end
if BUS.isConverting == nil then BUS.isConverting = false end
if BUS.honeyPerHr == nil then BUS.honeyPerHr = 0 end
if BUS.progSummary == nil then BUS.progSummary = "" end
if BUS.milestoneMsg == nil then BUS.milestoneMsg = nil end

-- Boot Guard: wait for game, LocalPlayer, CoreStats.Honey, and optional Atlas handshake
repeat task.wait(0.5) until game:IsLoaded()

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui           = game:GetService("CoreGui")

local LP = Players.LocalPlayer
while not LP do
    task.wait(0.3)
    LP = Players.LocalPlayer
end

local CoreStats = LP:WaitForChild("CoreStats", 60)
if CoreStats then CoreStats:WaitForChild("Honey", 30) end

if env.__ATLAS_MASTER_ACTIVE and not BUS.atlasReady then
    local waitEnd = os.clock() + 20
    while not BUS.atlasReady and os.clock() < waitEnd do
        if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end
        task.wait(0.5)
    end
end

math.randomseed(os.time() + (tonumber(LP.UserId) or 0) % 100000)
task.wait(math.random(P.CFG.BOOT_STAGGER_MIN * 10, P.CFG.BOOT_STAGGER_MAX * 10) / 10)
if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end

-- Runtime State
P.ST = {
    lastActionAt        = 0,
    lastBlenderAt       = 0,
    lastHudAt           = 0,
    lastHudText         = "Booting...",
    fails               = {},
    backoffUntil        = {},
    sessionOwned        = {},
    dynamicSlotCost     = {},
    dynamicEggCost      = 0,
    dynamicEggBees      = -1,
    workingSprinklerCat = nil,
    payloadCursor       = {},
    blenderTrack        = { key = "", seenAt = 0 },
    blenderDoneAt       = 0,
    giftedCache         = {}, -- Diff cache: [cellKey] = { rawCt, gifted }
    invalidEmptyCells   = {},
    rjSkipCells         = {},
    pendingHiveWork     = false,
    idleWakeHoney       = 0,
    lastHiveRef         = nil,
    lastFilledBees      = 0,
    lastPollen          = -1,
    sawFullBag          = false,
    pollenZeroAt        = 0,
    triedCodes          = {},
    honeyCodesDone      = false,
    ticketCodesDone     = false,
    lastPromoAt         = 0,
    hudLabel            = nil,
}

--====================================================================
-- 1. STATIC TABLES: BLACKLIST, TIERS, LADDER, COSTS, RECIPES & CODES
--====================================================================
P.HARD_BLACKLIST = {
    ["Golden Rake"] = true, ["Spark Staff"] = true, ["Honeycomb Belt"] = true,
    ["Petal Wand"]  = true, ["Honey Mask"]  = true, ["Fire Mask"]      = true,
    ["Gummy Mask"]  = true, ["Demon Mask"]  = true, ["Tickets"]        = true,
    ["Ticket"]      = true,
}

P.HARD_BLACKLIST_NORM = {}
for k in pairs(P.HARD_BLACKLIST) do
    P.HARD_BLACKLIST_NORM[string.gsub(string.lower(k), "%s+", "")] = true
end

-- Safe Hybrid-Blue Roller (25B+): ONLY ungifted Stubborn/Brave/Fire/Demon are ever replaced!
-- Keeps Riley, Rad, Rascal (red quests), all Gifted, Event, Mythic, Vicious, Blue core, & Hasty/Ninja!
P.FILLER_BEES = { Stubborn = true, Brave = true, Fire = true, Demon = true }
P.SPEED_BEES  = { Hasty = true, Ninja = true }

-- STRICT Hatch Whitelist: ONLY Gold, Silver, and Basic Eggs may EVER be hatched!
-- Diamond, Mythic, Star, Gifted, and Event Eggs are 100% hard-blocked from hatching!
P.ALLOWED_HATCH_EGGS = { Gold = true, Silver = true, Basic = true }

P.MILESTONE_GEAR = {
    ["Porcelain Dipper"] = true, ["Porcelain Port-O-Hive"] = true,
    ["Bubble Mask"] = true, ["Diamond Mask"] = true,
    ["Cobalt Guard"] = true, ["Petal Belt"] = true, ["Crimson Guard"] = true,
    ["Coconut Clogs"] = true, ["Coconut Canister"] = true,
    ["The Supreme Saturator"] = true, ["Tide Popper"] = true,
}

P.MAT_SHORT = {
    BlueExtract = "BExt", RedExtract = "RExt", TropicalDrink = "TD",
    StarJelly = "SJ", SpiritPetal = "Petal", Diamond = "DiaEgg",
    SwirledWax = "SWax", SuperSmoothie = "Smoothie", Blueberry = "Bberry",
    Coconut = "Coco", Stinger = "Sting", Enzymes = "Enz", Glitter = "Glit",
}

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
    LeftGuard  = { ["Blue Guard"] = 1, ["Elite Blue Guard"] = 2, ["Bucko Guard"] = 3, ["Cobalt Guard"] = 4 },
    RightGuard = { ["Red Guard"]  = 1, ["Elite Red Guard"]  = 2, ["Riley Guard"] = 3, ["Crimson Guard"] = 4 },
    Parachute  = { ["Parachute"]  = 1, ["Glider"] = 2 },
    Sprinkler  = {
        ["Basic Sprinkler"] = 1, ["Silver Soakers"] = 2, ["Golden Gushers"] = 3,
        ["Diamond Drenchers"] = 4, ["The Supreme Saturator"] = 5, ["Supreme Saturator"] = 5,
    },
}

-- Pure-Honey Starter Gear (MUST start strictly at Magnet; zero Bubble Wand / Jar / Rake / Clippers)
P.STARTER_GEAR = {
    { name = "Magnet",         cat = "Collector", slot = "Collector", cost = 5500,    minBees = 0  },
    { name = "Backpack",       cat = "Container", slot = "Container", cost = 5500,    minBees = 0  },
    { name = "Vacuum",         cat = "Collector", slot = "Collector", cost = 14000,   minBees = 5  },
    { name = "Mega-Jug",       cat = "Container", slot = "Container", cost = 50000,   minBees = 10 },
    { name = "Pulsar",         cat = "Collector", slot = "Collector", cost = 125000,  minBees = 10 },
    { name = "Compressor",     cat = "Container", slot = "Container", cost = 160000,  minBees = 10 },
    { name = "Electro-Magnet", cat = "Collector", slot = "Collector", cost = 300000,  minBees = 15 },
    { name = "Port-O-Hive",    cat = "Container", slot = "Container", cost = 1250000, minBees = 15 },
    { name = "Honey Dipper",   cat = "Collector", slot = "Collector", cost = 1500000, minBees = 15 },
}

-- Verified NO-GROUP evergreen codes ONLY (zero expired or BSS-Club group-join codes!)
P.PROMO_HONEY_CODES  = { "Buzz", "Nectar", "Wax", "Wink" }
P.PROMO_TICKET_CODES = {
    "38217", "Bopmaster", "Cog", "Connoisseur", "Crawlers", "Roof",
    "SecretProfileCode", "BeesBuzz123", "GumdropsForScience",
}

-- 5-Phase Main Gear Ladder (Exact Live BSS Recipes)
P.GEAR_LADDER = {
    -- Phase 1: Full Mountain Top / Mondo Set (Honey-only, 25B)
    { phase = 1, name = "Glider",                cat = "Accessory", slot = "Parachute",  cost = 5000000,       minBees = 25 },
    { phase = 1, name = "Mondo Belt Bag",        cat = "Accessory", slot = "Belt",       cost = 12400000,      minBees = 25 },
    { phase = 1, name = "Beekeeper's Boots",     cat = "Accessory", slot = "Boots",      cost = 15000000,      minBees = 25 },
    { phase = 1, name = "Beekeeper's Mask",      cat = "Accessory", slot = "Hat",        cost = 20000000,      minBees = 25 },
    { phase = 1, name = "Porcelain Dipper",      cat = "Collector", slot = "Collector",  cost = 150000000,     minBees = 25 },
    { phase = 1, name = "Porcelain Port-O-Hive", cat = "Container", slot = "Container",  cost = 250000000,     minBees = 25 },

    -- Phase 2: Blue Core
    { phase = 2, name = "Bubble Mask",           cat = "Accessory", slot = "Hat",        cost = 100000000,     minBees = 25,
      reserveFromBees = 28, mats = { Blueberry = 500, Oil = 25, Glitter = 15 } },
    { phase = 2, name = "Diamond Mask",          cat = "Accessory", slot = "Hat",        cost = 5000000000,    minBees = 35,
      isDiamondMask = true, reserveFromBees = 35,
      mats = { BlueExtract = 250, Oil = 150, Glitter = 100, Diamond = 5 } },

    -- Phase 3: Blue Guard & Petal Belt (skips Honeycomb Belt directly from Mondo Belt Bag)
    { phase = 3, name = "Cobalt Guard",          cat = "Accessory", slot = "LeftGuard",  cost = 200000000,     minBees = 35,
      reserveFromBees = 35, mats = { BlueExtract = 100, Stinger = 100, Enzymes = 50, Glitter = 25 } },
    { phase = 3, name = "Petal Belt",            cat = "Accessory", slot = "Belt",       cost = 15000000000,   minBees = 35,
      needsSpiritPetal = true, reserveFromBees = 35,
      mats = { SpiritPetal = 1, StarJelly = 25, Glitter = 50, Glue = 100 } },

    -- Phase 4: Crimson Guard & Coco Set
    { phase = 4, name = "Crimson Guard",         cat = "Accessory", slot = "RightGuard", cost = 200000000,     minBees = 35,
      bypassOnLowStingers = true, reserveFromBees = 35,
      mats = { RedExtract = 100, Stinger = 100, Oil = 50, Glitter = 25 } },
    { phase = 4, name = "Coconut Clogs",         cat = "Accessory", slot = "Boots",      cost = 10000000000,   minBees = 35,
      isCocoGear = true, reserveFromBees = 40,
      mats = { Coconut = 150, TropicalDrink = 50, Glue = 100, Oil = 100 } },
    { phase = 4, name = "Coconut Canister",      cat = "Container", slot = "Container",  cost = 25000000000,   minBees = 35,
      isCocoGear = true, reserveFromBees = 40,
      mats = { Coconut = 250, TropicalDrink = 150, RedExtract = 150, BlueExtract = 150 } },

    -- Phase 5: Endgame
    { phase = 5, name = "The Supreme Saturator", cat = "Accessory", slot = "Sprinkler",  cost = 55555555555,   minBees = 40,
      minBadgeRank = 5, minBadgeCount = 10, reserveFromBees = 45 },
    { phase = 5, name = "Tide Popper",           cat = "Collector", slot = "Collector",  cost = 2500000000000, minBees = 45,
      minBuckoQuests = 250, reserveFromBees = 50,
      mats = { BlueExtract = 1500, Stinger = 150, TropicalDrink = 150, SwirledWax = 75, SuperSmoothie = 50 } },
}

P.SIDE_SPRINKLERS = {
    { name = "Basic Sprinkler",   cat = "Accessory", slot = "Sprinkler", cost = 1111111,    minBadgeRank = 1, minBadgeCount = 10 },
    { name = "Silver Soakers",    cat = "Accessory", slot = "Sprinkler", cost = 22222222,   minBadgeRank = 2, minBadgeCount = 10 },
    { name = "Golden Gushers",    cat = "Accessory", slot = "Sprinkler", cost = 333333333,  minBadgeRank = 3, minBadgeCount = 10 },
    { name = "Diamond Drenchers", cat = "Accessory", slot = "Sprinkler", cost = 4444444444, minBadgeRank = 4, minBadgeCount = 10 },
}

P.DIAMOND_LOCK = { Honey = 5000000000, BlueExtract = 250, Oil = 150, Glitter = 100 }

P.SLOT_COSTS = {
    [26] = 3000000,        [27] = 7750000,        [28] = 14562500,       [29] = 24057292,       [30] = 37085938,
    [31] = 54774609,       [32] = 78597363,       [33] = 110474899,      [34] = 152902986,      [35] = 209117953,
    [36] = 283309237,      [37] = 380891931,      [38] = 508855908,      [39] = 676212647,      [40] = 894566712,
    [41] = 1327768458,     [42] = 2375844017,     [43] = 4554611273,     [44] = 9296140310,     [45] = 20132877003,
    [46] = 46154052716,    [47] = 111775127496,   [48] = 285456003884,   [49] = 767503162196,   [50] = 2169203229760,
}

P.BASIC_EGG_COSTS = {
    [0] = 1000,    [1] = 1100,    [2] = 1300,    [3] = 1600,    [4] = 2000,
    [5] = 2600,    [6] = 3400,    [7] = 4500,    [8] = 6000,    [9] = 8100,
    [10] = 11000,  [11] = 15000,  [12] = 20000,  [13] = 28000,  [14] = 39000,
    [15] = 54000,  [16] = 75000,  [17] = 105000, [18] = 150000, [19] = 215000,
    [20] = 310000, [21] = 450000, [22] = 660000, [23] = 980000, [24] = 1450000,
    [25] = 2150000,[26] = 3200000,[27] = 4800000,[28] = 7200000,[29] = 10000000,
}

P.RECIPES = {
    BlueExtract   = { disp = "Blue Extract",   heavy = false, mats = { Blueberry = 50, RoyalJelly = 10 } },
    RedExtract    = { disp = "Red Extract",    heavy = false, mats = { Strawberry = 50, RoyalJelly = 10 } },
    Oil           = { disp = "Oil",            heavy = false, mats = { SunflowerSeed = 50, RoyalJelly = 10 } },
    Enzymes       = { disp = "Enzymes",        heavy = false, mats = { Pineapple = 50, RoyalJelly = 10 } },
    Glue          = { disp = "Glue",           heavy = false, mats = { Gumdrops = 50, RoyalJelly = 10 } },
    Glitter       = { disp = "Glitter",        heavy = false, mats = { MoonCharm = 25, MagicBean = 1 } },
    TropicalDrink = { disp = "Tropical Drink", heavy = false, mats = { Coconut = 10, Enzymes = 2, Oil = 2 } },
    StarJelly     = { disp = "Star Jelly",     heavy = true,  mats = { RoyalJelly = 100, Glitter = 3 } },
    PurplePotion  = { disp = "Purple Potion",  heavy = true,  mats = { Neonberry = 3, RedExtract = 3, BlueExtract = 3, Glue = 3 } },
    HardWax       = { disp = "Hard Wax",       heavy = true,  mats = { SoftWax = 3, Enzymes = 3, Bitterberry = 33, RoyalJelly = 33 } },
    SwirledWax    = { disp = "Swirled Wax",    heavy = true,  mats = { HardWax = 3, SoftWax = 9, PurplePotion = 6, RoyalJelly = 3333 } },
    SuperSmoothie = { disp = "Super Smoothie", heavy = true,  mats = { Neonberry = 3, StarJelly = 3, PurplePotion = 3, TropicalDrink = 6 } },
}

P.ITEM_ALIASES = {
    Diamond = { "Diamond", "DiamondEgg" }, SpiritPetal = { "SpiritPetal", "SpiritPetals", "Spirit Petal" },
    RoyalJelly = { "RoyalJelly", "Royal Jelly" }, Gumdrops = { "Gumdrops", "Gumdrop" },
    Enzymes = { "Enzymes", "Enzyme" }, Stinger = { "Stinger", "Stingers" },
    Blueberry = { "Blueberry", "Blueberries" }, Strawberry = { "Strawberry", "Strawberries" },
    SunflowerSeed = { "SunflowerSeed", "SunflowerSeeds" }, Pineapple = { "Pineapple", "Pineapples" },
    Coconut = { "Coconut", "Coconuts" }, MoonCharm = { "MoonCharm", "MoonCharms" },
    MagicBean = { "MagicBean", "MagicBeans" }, Bitterberry = { "Bitterberry", "Bitterberries" },
    Neonberry = { "Neonberry", "Neonberries" }, SoftWax = { "SoftWax", "Soft Wax" },
    HardWax = { "HardWax", "Hard Wax" }, SwirledWax = { "SwirledWax", "Swirled Wax" },
    BlueExtract = { "BlueExtract", "Blue Extract" }, RedExtract = { "RedExtract", "Red Extract" },
    TropicalDrink = { "TropicalDrink", "Tropical Drink" }, StarJelly = { "StarJelly", "Star Jelly" },
    PurplePotion = { "PurplePotion", "Purple Potion" }, SuperSmoothie = { "SuperSmoothie", "Super Smoothie" },
    Oil = { "Oil", "Oils" }, Glue = { "Glue", "Glues" }, Glitter = { "Glitter", "Glitters" },
    Treat = { "Treat", "Treats" }, Basic = { "Basic", "BasicEgg", "Basic Egg" },
    Silver = { "Silver", "SilverEgg", "Silver Egg" },
    Gold = { "Gold", "GoldEgg", "Gold Egg", "GoldenEgg", "Golden Egg" },
}

P.EQUIP_BUCKETS = {
    "OwnedAccessories", "EquippedAccessories", "Accessories",
    "OwnedParachutes", "Parachutes", "EquippedParachutes",
    "OwnedSprinklers", "Sprinklers", "EquippedSprinklers",
    "OwnedCollectors", "Collectors", "OwnedContainers", "Containers",
    "Backpacks", "OwnedEquipment", "Equipment", "OwnedTools", "Tools",
}

--====================================================================
-- 2. UTILITIES, BACKOFF & COMPACT HUD (Y=88, ABOVE ATLAS PILL)
--====================================================================
function P.normStr(s) return string.gsub(string.lower(tostring(s or "")), "%s+", "") end

function P.fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e12 then return string.format("%.1fT", n / 1e12)
    elseif n >= 1e9 then return string.format("%.1fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.1fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n))
end

function P.fmtEta(needHoney)
    local rate = tonumber(BUS.honeyPerHr) or 0
    if needHoney <= 0 or rate < 10000 then return "" end
    local hrs = needHoney / rate
    if hrs < 1 then return string.format(" ~%dm", math.max(1, math.floor(hrs * 60))) end
    if hrs < 99 then return string.format(" ~%.1fh", hrs) end
    return ""
end

function P.isBlacklisted(name)
    return type(name) ~= "string" or P.HARD_BLACKLIST[name] == true or P.HARD_BLACKLIST_NORM[P.normStr(name)] == true
end

function P.callRemote(remote, ...)
    if not remote then return nil end
    if remote:IsA("RemoteFunction") then return remote:InvokeServer(...)
    elseif remote:IsA("RemoteEvent") then remote:FireServer(...) end
    return nil
end

function P.actionReady() return (os.clock() - P.ST.lastActionAt) >= P.CFG.ACTION_COOLDOWN end
function P.markAction() P.ST.lastActionAt = os.clock() end
function P.isBackedOff(key) return os.clock() < (P.ST.backoffUntil[key] or 0) end
function P.recordSuccess(key) P.ST.fails[key] = nil; P.ST.backoffUntil[key] = nil end

function P.recordFail(key, forceSec)
    if forceSec and forceSec > 0 then
        P.ST.fails[key] = 0
        P.ST.backoffUntil[key] = os.clock() + forceSec
        return
    end
    local f = (P.ST.fails[key] or 0) + 1
    if f >= P.CFG.FAIL_MAX_STREAK then
        P.ST.fails[key] = 0
        P.ST.backoffUntil[key] = os.clock() + math.random(P.CFG.BACKOFF_MIN_SEC, P.CFG.BACKOFF_MAX_SEC)
    else
        P.ST.fails[key] = f
    end
end

function P.initHUD()
    if not P.CFG.SHOW_STATUS_HUD then return end
    local root = nil
    if type(gethui) == "function" then
        local okH, hui = pcall(gethui)
        if okH and typeof(hui) == "Instance" then root = hui end
    end
    root = root or CoreGui or LP:FindFirstChild("PlayerGui")
    if not root then return end
    pcall(function()
        local old = root:FindFirstChild("CustomProgHUD")
        if old then old:Destroy() end
        local pg = LP:FindFirstChild("PlayerGui")
        if pg and pg ~= root then
            local oldP = pg:FindFirstChild("CustomProgHUD")
            if oldP then oldP:Destroy() end
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "CustomProgHUD"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 100
        gui.Parent = root

        local lbl = Instance.new("TextLabel")
        lbl.AnchorPoint = Vector2.new(1, 0)
        lbl.Size = UDim2.new(0, 326, 0, 22)
        lbl.Position = UDim2.new(1, -8, 0, P.CFG.HUD_Y_OFFSET)
        lbl.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
        lbl.BackgroundTransparency = 0.16
        lbl.TextColor3 = Color3.fromRGB(150, 240, 185)
        lbl.TextSize = 10
        lbl.Font = Enum.Font.Code
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Text = "PROG: Waiting for Hive..."
        lbl.Parent = gui

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 6)
        pad.Parent = lbl

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 5)
        corner.Parent = lbl

        P.ST.hudLabel = lbl
    end)
end

function P.setHUD(text, force)
    P.ST.lastHudText = tostring(text or "")
    local lbl = P.ST.hudLabel
    if not (lbl and lbl.Parent) then return end
    local now = os.clock()
    if force or (now - P.ST.lastHudAt) >= P.CFG.HUD_REFRESH_INTERVAL then
        P.ST.lastHudAt = now
        pcall(function() lbl.Text = "PROG: " .. P.ST.lastHudText end)
    end
end

--====================================================================
-- 3. STATS, OWNED GEAR & DIFF-CACHED HIVE READER (ZERO MOVEMENT)
--====================================================================
function P.getHoney(stats)
    local cs = LP:FindFirstChild("CoreStats")
    local hObj = cs and cs:FindFirstChild("Honey")
    if hObj and type(hObj.Value) == "number" then return hObj.Value end
    return (type(stats) == "table" and tonumber(stats.Honey)) or 0
end

function P.getPollenAndCap()
    local cs = LP:FindFirstChild("CoreStats")
    if not cs then return 0, 200 end
    local pObj = cs:FindFirstChild("Pollen")
    local cObj = cs:FindFirstChild("Capacity")
    local pol = (pObj and tonumber(pObj.Value)) or 0
    local cap = (cObj and tonumber(cObj.Value)) or 200
    if cap <= 0 then cap = 200 end
    return pol, cap
end

-- Tracks farm -> full bag -> convert -> empty bag locally (0 remotes!)
-- Prevents ConstructHiveCellFromEgg from EVER interrupting BSS Make Honey conversion!
function P.updatePollenTracker()
    local pol, cap = P.getPollenAndCap()
    local now = os.clock()
    if pol >= math.max(50, cap * 0.75) then
        P.ST.sawFullBag = true
    elseif P.ST.lastPollen > 0 and pol < P.ST.lastPollen then
        -- Pollen actively decreased -> bot was converting at Hive
        P.ST.sawFullBag = true
    end
    if pol <= 1 then
        if P.ST.pollenZeroAt == 0 then P.ST.pollenZeroAt = now end
    else
        P.ST.pollenZeroAt = 0
    end
    P.ST.lastPollen = pol
    return pol, cap
end

-- Safe Hive Window Rule:
--   * 0 bees: allow hatching 1st bee immediately so bot can farm & convert.
--   * >=1 bee: NEVER call ConstructHiveCellFromEgg while Pollen > 1 (full/converting)!
--     Wait until bot has filled bag & converted completely to 0 Pollen (+0.5s settle).
function P.isSafeHiveWindow(filledBees)
    local pol = P.updatePollenTracker()
    if (tonumber(filledBees) or 0) <= 0 then return true end
    if pol > 1 then return false end
    if not P.ST.sawFullBag then return false end
    return P.ST.pollenZeroAt > 0 and (os.clock() - P.ST.pollenZeroAt) >= 0.5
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

function P.countBadgesAtLeast(stats, minRank)
    if type(stats) ~= "table" or type(stats.Badges) ~= "table" then return 0, false end
    local count, total = 0, 0
    for _, v in pairs(stats.Badges) do
        total = total + 1
        local r = tonumber(v)
        if r then
            r = math.floor(r)
        elseif type(v) == "string" then
            local lv = string.lower(v)
            r = lv:find("grandmaster", 1, true) and 5 or lv:find("master", 1, true) and 4
                or lv:find("ace", 1, true) and 3 or lv:find("hotshot", 1, true) and 2
                or lv:find("cadet", 1, true) and 1 or 0
        elseif type(v) == "table" then
            r = math.floor(tonumber(v.Level or v.Tier or v.Rank) or 0)
        else
            r = 0
        end
        if r >= minRank then count = count + 1 end
    end
    return count, total > 0
end

function P.getBuckoQuests(stats)
    local done = 0
    if type(stats) ~= "table" then return 0 end
    local qTbl = stats.Quests or stats.QuestData
    if type(qTbl) == "table" then
        local comp = qTbl.Completed or qTbl.CompletedQuests
        if type(comp) == "table" then
            local c = 0
            for k, v in pairs(comp) do
                local nn = P.normStr(type(v) == "string" and v or (type(k) == "string" and k or ""))
                if nn:find("bucko", 1, true) or nn:find("bluehq", 1, true) then c = c + 1 end
            end
            if c > done then done = c end
        end
        for _, sk in ipairs({ "CompletedCount", "Counts", "NPCCounts", "Repeatable", "Pools" }) do
            local sub = qTbl[sk]
            if type(sub) == "table" then
                for k, v in pairs(sub) do
                    local nv = tonumber(v)
                    if nv and nv > done and P.normStr(k):find("bucko", 1, true) then done = math.floor(nv) end
                end
            end
        end
    end
    for _, tk in ipairs({ "Totals", "QuestTotals", "NPCQuests", "QuestCounts" }) do
        local t = stats[tk]
        if type(t) == "table" then
            for k, v in pairs(t) do
                local nk, nv = P.normStr(k), tonumber(v)
                if nv and nv > done and (nk:find("bucko", 1, true) or nk == "bluequests") then done = math.floor(nv) end
            end
        end
    end
    return done
end

function P.getEquippedRankInSlot(stats, slot)
    local tierMap = P.TIERS[slot]
    if not tierMap then return 0 end
    local best = 0
    local function chk(n)
        if type(n) == "string" and tierMap[n] and tierMap[n] > best then best = tierMap[n] end
    end
    if type(stats) == "table" then
        local ea = stats.EquippedAccessories or stats.Accessories
        if slot == "Collector" then chk(stats.Collector); chk(stats.EquippedCollector)
        elseif slot == "Container" then chk(stats.EquippedBackpack); chk(stats.Backpack); chk(stats.Container); chk(stats.EquippedContainer)
        elseif slot == "Parachute" then chk(stats.EquippedParachute); chk(stats.Parachute); chk(stats.Glider)
        elseif slot == "Sprinkler" then chk(stats.EquippedSprinkler); chk(stats.Sprinkler)
        elseif type(ea) == "table" then chk(ea[slot]) end
        if type(ea) == "table" then
            for _, v in pairs(ea) do if type(v) == "string" then chk(v) end end
        end
        for _, bk in ipairs(P.EQUIP_BUCKETS) do
            local b = stats[bk]
            if type(b) == "table" then
                for k, v in pairs(b) do
                    if v == true or (type(v) == "number" and v > 0) then chk(k)
                    elseif type(v) == "string" then chk(v)
                    elseif type(v) == "table" then
                        for sk, sv in pairs(v) do
                            if sv == true or (type(sv) == "number" and sv > 0) then chk(sk)
                            elseif type(sv) == "string" then chk(sv) end
                        end
                    end
                end
            end
        end
    end
    local char = LP.Character
    if char then for _, ch in ipairs(char:GetChildren()) do chk(ch.Name) end end
    local bp = LP:FindFirstChild("Backpack")
    if bp then for _, ch in ipairs(bp:GetChildren()) do chk(ch.Name) end end
    return best
end

function P.hasOwned(stats, itemName, slot)
    if P.ST.sessionOwned[itemName] then return true end
    if type(stats) ~= "table" then return false end
    local noSpace = string.gsub(itemName, "%s+", "")
    local altName = (itemName == "The Supreme Saturator") and "Supreme Saturator" or nil
    local altNS   = altName and string.gsub(altName, "%s+", "") or nil

    if stats.Collector == itemName or stats.EquippedCollector == itemName
        or stats.EquippedBackpack == itemName or stats.Backpack == itemName
        or stats.Container == itemName or stats.EquippedContainer == itemName
        or stats.Parachute == itemName or stats.EquippedParachute == itemName or stats.Glider == itemName
        or stats.Sprinkler == itemName or stats.EquippedSprinkler == itemName
        or (altName and (stats.Sprinkler == altName or stats.EquippedSprinkler == altName)) then
        return true
    end

    local char = LP.Character
    if char and (char:FindFirstChild(itemName) or char:FindFirstChild(noSpace)) then return true end
    local bp = LP:FindFirstChild("Backpack")
    if bp and (bp:FindFirstChild(itemName) or bp:FindFirstChild(noSpace)) then return true end

    if slot and P.TIERS[slot] then
        local tr = P.TIERS[slot][itemName]
        if tr and P.getEquippedRankInSlot(stats, slot) > tr then return true end
    end

    local function truthy(v) return v == true or (type(v) == "number" and v > 0) end
    for _, bk in ipairs(P.EQUIP_BUCKETS) do
        local tbl = stats[bk]
        if type(tbl) == "table" then
            if truthy(tbl[itemName]) or truthy(tbl[noSpace]) or (altName and (truthy(tbl[altName]) or truthy(tbl[altNS]))) then
                return true
            end
            for _, v in pairs(tbl) do
                if v == itemName or v == noSpace or (altName and (v == altName or v == altNS)) then return true
                elseif type(v) == "table" then
                    if truthy(v[itemName]) or truthy(v[noSpace]) or (altName and (truthy(v[altName]) or truthy(v[altNS]))) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

function P.getServerMaxSlots(stats, filledHint)
    if type(stats) ~= "table" then return nil end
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
    return nil
end

function P.normalizeBeeName(raw)
    local s = tostring(raw or "")
    s = string.gsub(s, "^%s*[Gg]ifted%s*", "")
    s = string.gsub(s, "%s*[Bb]ee$", "")
    return string.match(s, "^%s*(.-)%s*$") or s
end

function P.readStatsCell(stats, x, y, cellName)
    local hc = type(stats) == "table" and (stats.Honeycomb or stats.Hive)
    local grid = type(hc) == "table" and (hc.Grid or hc.Cells or hc)
    if type(grid) ~= "table" then return nil end
    local xc = grid["x" .. x] or grid["X" .. x]
    if type(xc) == "table" then
        local e = xc["y" .. y] or xc["Y" .. y] or xc[y] or xc[tostring(y)]
        if type(e) == "table" or type(e) == "string" then return e end
    end
    local col = grid[x] or grid[tostring(x)]
    if type(col) == "table" then
        local e = col[y] or col[tostring(y)]
        if type(e) == "table" or type(e) == "string" then return e end
    end
    return (cellName and grid[cellName]) or grid["C" .. x .. "," .. y] or grid[(y - 1) * 5 + x]
end

-- Diff-cached Gifted Detector with 60s TTL + live bypass before RJ (100% protects newly Gifted Basic Bees!)
function P.isBasicCellGifted(cellKey, sEntry, cell, rawCt, bypassCache)
    if tostring(rawCt or ""):lower():find("gifted", 1, true) then return true end
    if type(sEntry) == "string" and sEntry:lower():find("gifted", 1, true) then return true end
    if type(sEntry) == "table" then
        if sEntry.G == true or sEntry.Gifted == true or sEntry.gifted == true
            or (tonumber(sEntry.G) or 0) > 0 or (tonumber(sEntry.Gifted) or 0) > 0 then
            return true
        end
        local ts = tostring(sEntry.T or sEntry.t or sEntry.Type or sEntry.BeeType or sEntry.CellType or ""):lower()
        if ts:find("gifted", 1, true) then return true end
    end

    local nowClk = os.clock()
    local cached = (not bypassCache) and cellKey and P.ST.giftedCache[cellKey]
    if cached and cached.rawCt == rawCt and cached.cell == cell and (cached.gifted or (nowClk - (cached.at or 0)) < 60) then
        return cached.gifted
    end

    local gifted = false
    if cell then
        if cell:GetAttribute("Gifted") == true or cell:GetAttribute("IsGifted") == true then
            gifted = true
        else
            local gv = cell:FindFirstChild("Gifted") or cell:FindFirstChild("IsGifted")
            if gv then
                if (gv:IsA("BoolValue") and gv.Value)
                    or ((gv:IsA("NumberValue") or gv:IsA("IntValue")) and (tonumber(gv.Value) or 0) > 0)
                    or ((gv:IsA("BasePart") or gv:IsA("Decal") or gv:IsA("Texture")) and gv.Transparency < 0.9)
                    or (gv:IsA("SurfaceGui") and gv.Enabled)
                    or (gv:IsA("GuiObject") and gv.Visible) then
                    gifted = true
                end
            end
        end
        if not gifted then
            for _, d in ipairs(cell:GetDescendants()) do
                local dn = d.Name:lower()
                if dn:find("gifted", 1, true) or dn:find("staroutline", 1, true) then
                    if (d:IsA("SurfaceGui") and d.Enabled)
                        or (d:IsA("UIStroke") and d.Enabled and d.Transparency < 0.9)
                        or ((d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Visible and d.ImageTransparency < 0.9)
                        or (d:IsA("GuiObject") and d.Visible and d.BackgroundTransparency < 0.95)
                        or ((d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture")) and d.Transparency < 0.9) then
                        gifted = true
                        break
                    end
                end
            end
        end
    end

    if cellKey then
        P.ST.giftedCache[cellKey] = { rawCt = rawCt, cell = cell, gifted = gifted, at = nowClk }
    end
    return gifted
end

function P.isCellVisuallyUnlocked(cell)
    if not cell then return false end
    if cell:GetAttribute("Locked") == true or cell:GetAttribute("CellLocked") == true then return false end
    local lv = cell:FindFirstChild("CellLocked") or cell:FindFirstChild("Locked")
    if lv and lv:IsA("BoolValue") and lv.Value then return false end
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

function P.analyzeHive(stats)
    local hive = nil
    local hcRef = LP:FindFirstChild("Honeycomb")
    if hcRef and hcRef:IsA("ObjectValue") and hcRef.Value then hive = hcRef.Value end
    if not hive then
        local hcs = workspace:FindFirstChild("Honeycombs")
        if hcs then
            for _, h in ipairs(hcs:GetChildren()) do
                local owner = h:FindFirstChild("Owner")
                if owner and (owner.Value == LP or tostring(owner.Value) == LP.Name) then
                    hive = h
                    break
                end
            end
        end
    end
    local cellsFolder = hive and hive:FindFirstChild("Cells")
    if not cellsFolder then return nil end

    local quickFilled = 0
    for _, c0 in ipairs(cellsFolder:GetChildren()) do
        local ct0 = c0:FindFirstChild("CellType")
        local s0 = ct0 and tostring(ct0.Value or "") or ""
        if s0 ~= "" and s0 ~= "Empty" and s0 ~= "Locked" and s0 ~= "None" then quickFilled = quickFilled + 1 end
    end

    local serverMax = P.getServerMaxSlots(stats, quickFilled)
    local nowClk = os.clock()
    local info = {
        hive = hive, cellsFolder = cellsFolder, totalSlots = 25, filledBees = 0,
        emptyCell = nil, emptyCells = {}, ungiftedBasicCells = {}, ungiftedFillerCells = {},
        speedBees = 0, hasVicious = false, viciousLevel = 0, viciousCell = nil,
        minBeeLevel = 999, lowestCell = nil,
    }
    local occupied, visUnlocked = {}, 0

    for _, cell in ipairs(cellsFolder:GetChildren()) do
        local ctObj = cell:FindFirstChild("CellType")
        if ctObj then
            local cx, cy = cell:FindFirstChild("CellX"), cell:FindFirstChild("CellY")
            local x = (cx and tonumber(cx.Value)) or tonumber(cell:GetAttribute("CellX"))
            local y = (cy and tonumber(cy.Value)) or tonumber(cell:GetAttribute("CellY"))
            if not (x and y) then
                local sx, sy = string.match(cell.Name, "(%d+)[,_](%d+)")
                x, y = tonumber(sx), tonumber(sy)
            end
            local rawCt = tostring(ctObj.Value or "")
            local isLocked = (rawCt == "Locked" or rawCt == "None")
            local isFilled = (rawCt ~= "" and rawCt ~= "Empty" and not isLocked)

            if x and y then
                local cKey = x .. "," .. y
                if isFilled then
                    info.filledBees = info.filledBees + 1
                    occupied[cKey] = true
                    visUnlocked = visUnlocked + 1
                    local sEntry = P.readStatsCell(stats, x, y, cell.Name)
                    local beeName = P.normalizeBeeName(rawCt)
                    if beeName == "" and type(sEntry) == "table" then
                        beeName = P.normalizeBeeName(sEntry.T or sEntry.t or sEntry.Type or sEntry.BeeType or sEntry.CellType)
                    end
                    local lvl, lvlKnown = 1, false
                    if type(sEntry) == "table" then
                        local rl = tonumber(sEntry.L or sEntry.Lvl or sEntry.Level)
                        if rl and rl >= 1 then lvl, lvlKnown = math.floor(rl), true end
                    end
                    local checkGifted = (beeName == "Basic") or (P.FILLER_BEES[beeName] == true)
                    local gifted = checkGifted and P.isBasicCellGifted(cKey, sEntry, cell, rawCt) or false
                    local rec = { x = x, y = y, beeType = beeName, level = lvl, levelKnown = lvlKnown, gifted = gifted, cellObj = cell }

                    if P.SPEED_BEES[beeName] then info.speedBees = info.speedBees + 1 end
                    if beeName == "Basic" and not gifted and (P.ST.rjSkipCells[cKey] or 0) <= nowClk then
                        info.ungiftedBasicCells[#info.ungiftedBasicCells + 1] = rec
                    elseif P.FILLER_BEES[beeName] and not gifted and (P.ST.rjSkipCells[cKey] or 0) <= nowClk then
                        info.ungiftedFillerCells[#info.ungiftedFillerCells + 1] = rec
                    end
                    if beeName == "Vicious" then
                        info.hasVicious = true
                        local cv = info.viciousCell
                        if (not cv) or (lvlKnown and not cv.levelKnown) or (lvlKnown and cv.levelKnown and lvl > info.viciousLevel) then
                            info.viciousLevel, info.viciousCell = lvl, rec
                        end
                    end
                    if lvlKnown and lvl < info.minBeeLevel then
                        info.minBeeLevel, info.lowestCell = lvl, rec
                    end
                elseif not isLocked then
                    if y <= 5 or P.isCellVisuallyUnlocked(cell) then
                        visUnlocked = visUnlocked + 1
                        if (P.ST.invalidEmptyCells[cKey] or 0) <= nowClk then
                            info.emptyCells[#info.emptyCells + 1] = { x = x, y = y, cellObj = cell }
                        end
                    end
                end
            end
        end
    end

    info.totalSlots = math.min(50, math.max(25, serverMax and math.max(info.filledBees, serverMax) or math.max(info.filledBees, visUnlocked)))
    if info.filledBees < info.totalSlots and #info.emptyCells == 0 then
        local maxY = math.ceil(info.totalSlots / 5)
        for sy = 1, maxY do
            for sx = 1, 5 do
                if ((sy - 1) * 5 + sx) <= info.totalSlots then
                    local cKey = sx .. "," .. sy
                    if not occupied[cKey] and (P.ST.invalidEmptyCells[cKey] or 0) <= nowClk then
                        info.emptyCells[#info.emptyCells + 1] = { x = sx, y = sy }
                    end
                end
            end
        end
    end
    local function byRowCol(a, b) return (a.y == b.y) and (a.x < b.x) or (a.y < b.y) end
    if info.filledBees < info.totalSlots and #info.emptyCells > 0 then
        table.sort(info.emptyCells, byRowCol)
        info.emptyCell = info.emptyCells[1]
    end
    if #info.ungiftedBasicCells > 1 then table.sort(info.ungiftedBasicCells, byRowCol) end
    if #info.ungiftedFillerCells > 1 then table.sort(info.ungiftedFillerCells, byRowCol) end
    if info.minBeeLevel == 999 then info.minBeeLevel = 1 end
    P.ST.lastHiveRef = hive
    return info
end

function P.getDistToHive(hive)
    local char = LP.Character
    local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
    if not (hrp and hrp:IsA("BasePart") and hive) then return math.huge end

    local hPos = nil
    local function okVec(v) return typeof(v) == "Vector3" and v.Magnitude > 5 end
    local sp = hive:FindFirstChild("SpawnPos") or LP:FindFirstChild("SpawnPos")
    if sp then
        if sp:IsA("BasePart") and okVec(sp.Position) then hPos = sp.Position
        else
            local okP, pos = pcall(function() return sp.Value.Position end)
            if okP and okVec(pos) then hPos = pos end
        end
    end
    if not hPos then
        local pad = hive:FindFirstChild("Platform") or hive:FindFirstChild("Base")
            or hive:FindFirstChild("patharrow") or hive:FindFirstChild("PathArrow")
        if pad and pad:IsA("BasePart") and okVec(pad.Position) then hPos = pad.Position end
    end
    if not hPos then
        local cells = hive:FindFirstChild("Cells")
        local cBot = cells and (cells:FindFirstChild("C3,1") or cells:FindFirstChild("C1,1") or cells:FindFirstChildWhichIsA("BasePart", true))
        if cBot then
            local bp = cBot:IsA("BasePart") and cBot or cBot:FindFirstChildWhichIsA("BasePart", true)
            if bp and okVec(bp.Position) then hPos = bp.Position end
        end
    end
    if not hPos then
        local bp = hive:FindFirstChildWhichIsA("BasePart", true)
        if bp and okVec(bp.Position) then hPos = bp.Position end
    end
    if not hPos then return math.huge end
    if math.abs(hrp.Position.Y - hPos.Y) > 16 then return math.huge end
    local dx, dz = hrp.Position.X - hPos.X, hrp.Position.Z - hPos.Z
    return math.sqrt(dx * dx + dz * dz)
end

function P.isNearHive(hiveOrInfo)
    local hive = (type(hiveOrInfo) == "table" and hiveOrInfo.hive) or hiveOrInfo or P.ST.lastHiveRef
    return P.getDistToHive(hive) <= P.CFG.HIVE_PROXIMITY_STUDS
end

function P.readCellTypeNow(hiveInfo, x, y, cellObj)
    local c = cellObj or (hiveInfo and hiveInfo.cellsFolder and hiveInfo.cellsFolder:FindFirstChild("C" .. x .. "," .. y))
    local ct = c and c:FindFirstChild("CellType")
    return ct and tostring(ct.Value or "") or nil
end

--====================================================================
-- 4. PURE-REMOTE PURCHASING & UNIFIED HIVE-ITEM HELPER
--====================================================================
function P.getSlotCost(nextSlot)
    return math.max(P.SLOT_COSTS[nextSlot] or 2169203229760, P.ST.dynamicSlotCost[nextSlot] or 0)
end

function P.getBasicEggCost(stats, filledBees)
    local bought = nil
    if type(stats) == "table" then
        bought = tonumber(stats.BasicEggsPurchased or stats.BasicEggsBought)
        if not bought and type(stats.Totals) == "table" then
            bought = tonumber(stats.Totals.BasicEggsPurchased or stats.Totals.BasicEggsBought or stats.Totals.EggsPurchased)
        end
        if not bought and type(stats.EggShop) == "table" then
            bought = tonumber(stats.EggShop.Basic or stats.EggShop.Purchased)
        end
    end
    if bought and bought >= 0 then
        bought = math.floor(bought)
    else
        local inBag = (type(stats) == "table" and P.getItemCount(stats.Eggs, "Basic")) or 0
        bought = math.max(0, math.floor(tonumber(filledBees) or 0) + inBag - 1)
    end
    if P.ST.dynamicEggBees ~= bought then
        P.ST.dynamicEggBees, P.ST.dynamicEggCost = bought, 0
    end
    local base = (bought >= 29) and 10000000 or (P.BASIC_EGG_COSTS[bought] or 1000)
    return math.min(10000000, math.max(base, P.ST.dynamicEggCost or 0))
end

function P.nextEggTier(cur)
    cur = tonumber(cur) or 1000
    for i = 0, 29 do
        if P.BASIC_EGG_COSTS[i] and P.BASIC_EGG_COSTS[i] > cur then return P.BASIC_EGG_COSTS[i] end
    end
    return 10000000
end

function P.buyGearRemote(itemEvent, statsEvent, itemName, cat, slot, expectedCost)
    if BUS.isReconnecting or P.isBlacklisted(itemName) or P.isBackedOff(itemName) or not P.actionReady() then
        return false
    end
    local beforeHoney = P.getHoney(nil)
    local noSpace = string.gsub(itemName, "%s+", "")
    local attempts = {}

    if slot == "Sprinkler" then
        local c1 = P.ST.workingSprinklerCat or "Accessory"
        local c2 = (c1 == "Sprinkler") and "Accessory" or "Sprinkler"
        local pool = {
            { Category = c1, Type = itemName, Amount = 1 },
            { Category = c2, Type = itemName, Amount = 1 },
            { Category = "Sprinklers", Type = itemName, Amount = 1 },
            { Category = "Tool", Type = itemName, Amount = 1 },
        }
        if itemName == "The Supreme Saturator" then
            pool[#pool + 1] = { Category = c1, Type = "Supreme Saturator", Amount = 1 }
            pool[#pool + 1] = { Category = c2, Type = "Supreme Saturator", Amount = 1 }
        end
        local idx = P.ST.payloadCursor[itemName] or 1
        attempts[1] = pool[((idx - 1) % #pool) + 1]
        attempts[2] = pool[(idx % #pool) + 1]
        P.ST.payloadCursor[itemName] = ((idx + 1) % #pool) + 1
    elseif slot == "Parachute" then
        attempts = { { Category = "Accessory", Type = itemName }, { Category = "Parachute", Type = itemName } }
    elseif cat == "Container" then
        attempts = { { Category = "Accessory", Type = itemName }, { Category = "Container", Type = itemName } }
    elseif cat == "Collector" then
        attempts = { { Category = "Collector", Type = itemName }, { Category = "Accessory", Type = itemName } }
    else
        attempts = { { Category = cat, Type = itemName }, { Category = cat, Type = (noSpace ~= itemName) and noSpace or itemName, Amount = 1 } }
    end

    P.markAction()
    local locked, poor, lastCat = false, false, nil
    for i = 1, math.min(2, #attempts) do
        local pl = attempts[i]
        if slot ~= "Sprinkler" or P.normStr(pl.Category) ~= "eggs" then
            lastCat = pl.Category
            local ok, res = pcall(function() return itemEvent:InvokeServer("Purchase", pl) end)
            if ok and res ~= nil then
                local lr = tostring(res):lower()
                if res == true or lr:find("already", 1, true) or lr:find("owned", 1, true)
                    or lr:find("you have", 1, true) or lr:find("purchased", 1, true)
                    or lr:find("bought", 1, true) or lr:find("equipped", 1, true) then
                    if slot == "Sprinkler" then P.ST.workingSprinklerCat = pl.Category end
                    P.ST.sessionOwned[itemName] = true
                    P.ST.payloadCursor[itemName] = nil
                    P.recordSuccess(itemName)
                    return true
                elseif lr:find("badge", 1, true) or lr:find("quest", 1, true) or lr:find("master", 1, true) then
                    locked = true; break
                elseif lr:find("not enough", 1, true) or lr:find("afford", 1, true) then
                    poor = true; break
                end
            end
            if i == 1 and #attempts > 1 then
                task.wait(0.45)
                if expectedCost and expectedCost > 0 and (beforeHoney - P.getHoney(nil)) >= (expectedCost * 0.75) then break end
            end
        end
    end

    task.wait(P.CFG.VERIFY_WAIT)
    local okV, fresh = pcall(function() return statsEvent:InvokeServer() end)
    if okV and type(fresh) == "table" and P.hasOwned(fresh, itemName, slot) then
        if slot == "Sprinkler" and lastCat then P.ST.workingSprinklerCat = lastCat end
        P.ST.payloadCursor[itemName] = nil
        P.recordSuccess(itemName)
        return true
    end
    if (slot == "Sprinkler" or slot == "Parachute") and expectedCost and expectedCost >= 250000 and beforeHoney >= expectedCost then
        if (beforeHoney - P.getHoney(okV and fresh or nil)) >= (expectedCost * 0.75) then
            if slot == "Sprinkler" and lastCat then P.ST.workingSprinklerCat = lastCat end
            P.ST.sessionOwned[itemName] = true
            P.recordSuccess(itemName)
            return true
        end
    end
    P.recordFail(itemName, locked and P.CFG.BACKOFF_MAX_SEC or (poor and 60 or nil))
    return false
end

function P.buyHiveSlotRemote(itemEvent, statsEvent, currentSlots)
    local nextSlot = currentSlots + 1
    if BUS.isReconnecting or nextSlot > 50 or P.isBackedOff("HiveSlot") or not P.actionReady() then return false end
    local beforeH = P.getHoney(nil)
    P.markAction()
    local ok, res = pcall(function()
        return itemEvent:InvokeServer("Purchase", { Category = "HiveSlot", Type = "Hive Slot", Amount = 1 })
    end)
    if ok and type(res) == "string" and (res:lower():find("not enough", 1, true) or res:lower():find("afford", 1, true)) then
        local d = tonumber(string.gsub(res, "[^%d]", ""))
        if d and d > beforeH then P.ST.dynamicSlotCost[nextSlot] = d end
        P.recordFail("HiveSlot", 60)
        return false
    end
    task.wait(P.CFG.VERIFY_WAIT)
    local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
    if okF and type(fresh) == "table" then
        local srvMax = P.getServerMaxSlots(fresh, currentSlots)
        if (srvMax and srvMax > currentSlots) or (beforeH - P.getHoney(fresh) >= 2500000) then
            P.ST.dynamicSlotCost[nextSlot] = nil
            P.recordSuccess("HiveSlot")
            P.setHUD("Bought Hive Slot #" .. nextSlot, true)
            return true
        end
    end
    P.recordFail("HiveSlot")
    return false
end

function P.buyBasicEggRemote(itemEvent, statsEvent, beforeEggs, filledBees, expectedCost)
    if BUS.isReconnecting or P.isBackedOff("BasicEgg") or not P.actionReady() then return false end
    local beforeH = P.getHoney(nil)
    P.markAction()
    local ok, res = pcall(function()
        return itemEvent:InvokeServer("Purchase", { Category = "Eggs", Type = "Basic", Amount = 1 })
    end)
    if ok and type(res) == "string" and (res:lower():find("not enough", 1, true) or res:lower():find("afford", 1, true)) then
        local d = tonumber(string.gsub(res, "[^%d]", ""))
        P.ST.dynamicEggCost = (d and d > beforeH and d <= 10000000) and d or P.nextEggTier(math.max(expectedCost or 1000, P.ST.dynamicEggCost or 0))
        P.recordFail("BasicEgg", 20)
        return false
    end
    task.wait(1.5)
    local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
    if okF and type(fresh) == "table" and P.getItemCount(fresh.Eggs, "Basic") > beforeEggs then
        P.ST.dynamicEggCost = 0
        P.recordSuccess("BasicEgg")
        P.ST.pendingHiveWork = true
        P.setHUD("Bought Basic Egg (" .. filledBees .. "B)", true)
        return true
    end
    if P.getHoney(okF and fresh or nil) >= beforeH and (expectedCost or 1000) < 10000000 then
        P.ST.dynamicEggCost = P.nextEggTier(math.max(expectedCost or 1000, P.ST.dynamicEggCost or 0))
    end
    P.recordFail("BasicEgg", 25)
    return false
end

function P.buyRegularTreatsRemote(itemEvent, statsEvent, qty, beforeTreats)
    qty = math.floor(tonumber(qty) or 0)
    if BUS.isReconnecting or qty <= 0 or P.isBackedOff("BuyTreat") or not P.actionReady() then return false end
    P.markAction()
    pcall(function() itemEvent:InvokeServer("Purchase", { Category = "Eggs", Type = "Treat", Amount = qty }) end)
    task.wait(P.CFG.VERIFY_WAIT)
    local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
    if okF and type(fresh) == "table" then
        local afterT = P.getItemCount(fresh.Eggs, "Treat")
        if afterT > beforeTreats then
            P.recordSuccess("BuyTreat")
            P.ST.pendingHiveWork = true
            P.setHUD("Bought " .. (afterT - beforeTreats) .. " Treats", true)
            return true
        end
    end
    P.recordFail("BuyTreat")
    return false
end

-- Unified Hive-Item Helper (Hatch Basic Egg | Safe Ungifted Basic-Bee RJ | Regular Treat Feed)
-- Supports 5-arg + 4-arg fallback, checks Hive proximity, & never penalizes walk-away!
function P.useHiveItem(hatchEvent, statsEvent, hiveInfo, cell, itemType, qty, verifyFn, failKey, inBurst)
    if BUS.isReconnecting or not (hatchEvent and cell) or P.isBackedOff(failKey) then return false end
    if not inBurst and not P.actionReady() then return false end
    if not P.isNearHive(hiveInfo) then return false end
    local curBees = (type(hiveInfo) == "table" and tonumber(hiveInfo.filledBees)) or P.ST.lastFilledBees or 0
    if not P.isSafeHiveWindow(curBees) then return false end

    local function tooFar(res)
        if type(res) ~= "string" then return false end
        local lr = res:lower()
        return lr:find("too far", 1, true) or lr:find("closer", 1, true) or lr:find("distance", 1, true)
            or (lr:find("far", 1, true) and lr:find("hive", 1, true))
    end

    P.markAction()
    local ok1, res1 = pcall(P.callRemote, hatchEvent, cell.x, cell.y, itemType, qty, false)
    if ok1 and tooFar(res1) then return false end
    task.wait((itemType == "Treat") and 0.95 or 0.75)

    local okVerify, msg = verifyFn(false)
    if okVerify then
        P.recordSuccess(failKey)
        if msg then P.setHUD(msg, true) end
        return true
    end

    if P.isNearHive(hiveInfo) and not BUS.isReconnecting then
        local ok2, res2 = pcall(P.callRemote, hatchEvent, cell.x, cell.y, itemType, qty)
        if ok2 and tooFar(res2) then return false end
        task.wait((itemType == "Treat") and 1.0 or 0.85)
        local okVerify2, msg2 = verifyFn(true)
        if okVerify2 then
            P.recordSuccess(failKey)
            if msg2 then P.setHUD(msg2, true) end
            return true
        end
    end

    if P.isNearHive(hiveInfo) then
        local cKey = cell.x .. "," .. cell.y
        if P.ALLOWED_HATCH_EGGS[itemType] then P.ST.invalidEmptyCells[cKey] = os.clock() + 60
        elseif itemType == "RoyalJelly" then P.ST.rjSkipCells[cKey] = os.clock() + 60 end
        P.recordFail(failKey)
    end
    return false
end

function P.hatchEgg(hatchEvent, statsEvent, hiveInfo, emptyCell, eggType, beforeBees, inBurst)
    -- Hard safety lock: NEVER hatch Diamond, Mythic, Gifted, Star, or Event eggs!
    if not P.ALLOWED_HATCH_EGGS[eggType] then return false end
    local tag = (eggType == "Basic") and "" or ("[" .. eggType .. "] ")
    return P.useHiveItem(hatchEvent, statsEvent, hiveInfo, emptyCell, eggType, 1, function(checkStats)
        local ct = P.readCellTypeNow(hiveInfo, emptyCell.x, emptyCell.y, emptyCell.cellObj)
        if ct and ct ~= "" and ct ~= "Empty" and ct ~= "Locked" and ct ~= "None" then
            return true, "Hatched " .. tag .. P.normalizeBeeName(ct) .. " (#" .. (beforeBees + 1) .. ")"
        end
        if checkStats then
            local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
            local after = P.analyzeHive(okF and fresh or nil)
            if after and after.filledBees > beforeBees then
                return true, "Hatched " .. tag .. "Bee #" .. after.filledBees
            end
        end
        return false
    end, "Hatch" .. eggType, inBurst)
end

function P.rjUngiftedBasic(hatchEvent, statsEvent, hiveInfo, basicCell, inBurst)
    if not P.CFG.AUTO_RJ_BASIC_BEES then return false end
    -- Final live safety check right before invoking: MUST be ungifted Basic Bee!
    local preCt = P.readCellTypeNow(hiveInfo, basicCell.x, basicCell.y, basicCell.cellObj)
    if preCt and (preCt:lower():find("gifted", 1, true) or P.normalizeBeeName(preCt) ~= "Basic") then return false end
    local cKey = basicCell.x .. "," .. basicCell.y
    if basicCell.gifted or P.isBasicCellGifted(cKey, nil, basicCell.cellObj, preCt, true) then return false end

    return P.useHiveItem(hatchEvent, statsEvent, hiveInfo, basicCell, "RoyalJelly", 1, function()
        local post = P.readCellTypeNow(hiveInfo, basicCell.x, basicCell.y, basicCell.cellObj)
        if post and post ~= "" and post ~= "Empty" and P.normalizeBeeName(post) ~= "Basic" then
            P.ST.giftedCache[cKey] = nil
            return true, "RJ Basic -> " .. P.normalizeBeeName(post)
        end
        return false
    end, "RJBasic", inBurst)
end

-- Safe Hybrid-Blue Filler Roller (25B+): replaces ONLY ungifted Stubborn/Brave/Fire/Demon
function P.rjUngiftedFiller(hatchEvent, statsEvent, hiveInfo, fillerCell, inBurst)
    if not P.CFG.AUTO_RJ_FILLER_BEES then return false end
    local preCt = P.readCellTypeNow(hiveInfo, fillerCell.x, fillerCell.y, fillerCell.cellObj)
    local origName = preCt and P.normalizeBeeName(preCt) or fillerCell.beeType
    if (preCt and preCt:lower():find("gifted", 1, true)) or not P.FILLER_BEES[origName] then return false end
    local cKey = fillerCell.x .. "," .. fillerCell.y
    if fillerCell.gifted or P.isBasicCellGifted(cKey, nil, fillerCell.cellObj, preCt, true) then return false end

    return P.useHiveItem(hatchEvent, statsEvent, hiveInfo, fillerCell, "RoyalJelly", 1, function()
        local post = P.readCellTypeNow(hiveInfo, fillerCell.x, fillerCell.y, fillerCell.cellObj)
        if post and post ~= "" and post ~= "Empty" then
            local newName = P.normalizeBeeName(post)
            if newName ~= origName then
                P.ST.giftedCache[cKey] = nil
                return true, "RJ " .. origName .. " -> " .. newName
            end
        end
        return false
    end, "RJFiller", inBurst)
end

-- Surplus-Only Royal Jelly Buyer (1M Honey each; strictly uses true surplus above Gear + Hive Slot!)
function P.buySurplusRJRemote(itemEvent, statsEvent, qty, beforeRJ)
    qty = math.floor(tonumber(qty) or 0)
    if BUS.isReconnecting or qty <= 0 or P.isBackedOff("BuyRJ") or not P.actionReady() then return false end
    P.markAction()
    pcall(function() itemEvent:InvokeServer("Purchase", { Category = "Eggs", Type = "RoyalJelly", Amount = qty }) end)
    task.wait(P.CFG.VERIFY_WAIT)
    local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
    local afterRJ = (okF and type(fresh) == "table") and P.getItemCount(fresh.Eggs, "RoyalJelly") or beforeRJ
    if afterRJ <= beforeRJ and not BUS.isReconnecting then
        pcall(function() itemEvent:InvokeServer("Purchase", { Category = "Eggs", Type = "Royal Jelly", Amount = qty }) end)
        task.wait(2.0)
        local okF2, fresh2 = pcall(function() return statsEvent:InvokeServer() end)
        afterRJ = (okF2 and type(fresh2) == "table") and P.getItemCount(fresh2.Eggs, "RoyalJelly") or beforeRJ
    end
    if afterRJ > beforeRJ then
        P.recordSuccess("BuyRJ")
        P.setHUD("Bought " .. (afterRJ - beforeRJ) .. " RJ (Surplus)", true)
        return true
    end
    P.recordFail("BuyRJ")
    return false
end

function P.feedRegularTreats(hatchEvent, statsEvent, hiveInfo, cell, qty, beforeTreats, label, inBurst)
    return P.useHiveItem(hatchEvent, statsEvent, hiveInfo, cell, "Treat", qty, function()
        local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
        if okF and type(fresh) == "table" then
            local afterT = P.getItemCount(fresh.Eggs, "Treat")
            if afterT < beforeTreats then
                return true, "Fed " .. (beforeTreats - afterT) .. "T -> " .. label
            end
        end
        return false
    end, "FeedTreat", inBurst)
end

--====================================================================
-- 5. LADDER EVALUATOR + STRICT PRIORITY EQUIPMENT HONEY RESERVE
--====================================================================
function P.hasAllMats(eggs, mats, extraLock)
    if not mats then return true end
    for mat, req in pairs(mats) do
        if P.getItemCount(eggs, mat) < (req + ((extraLock and extraLock[mat]) or 0)) then return false end
    end
    return true
end

function P.getMatsProgress(eggs, mats, extraLock)
    if not mats then return 1.0 end
    local sum, cnt = 0, 0
    for mat, req in pairs(mats) do
        local need = req + ((extraLock and extraLock[mat]) or 0)
        if need > 0 then
            sum = sum + math.min(1.0, P.getItemCount(eggs, mat) / need)
            cnt = cnt + 1
        end
    end
    return (cnt > 0) and (sum / cnt) or 1.0
end

function P.getTopBottleneck(eggs, mats, extraLock)
    if not mats then return "Mats" end
    local worstMat, worstHave, worstNeed, worstRatio = nil, 0, 0, 2.0
    for mat, req in pairs(mats) do
        local need = req + ((extraLock and extraLock[mat]) or 0)
        local have = P.getItemCount(eggs, mat)
        if need > 0 and have < need then
            local ratio = have / need
            if ratio < worstRatio then
                worstMat, worstHave, worstNeed, worstRatio = mat, have, need, ratio
            end
        end
    end
    if not worstMat then return "Req" end
    local short = P.MAT_SHORT[worstMat] or worstMat
    return short .. " " .. math.floor(worstHave) .. "/" .. math.floor(worstNeed)
end

function P.getSlotBracketCap(stats, diamondEggStall)
    local hasPorc = P.hasOwned(stats, "Porcelain Dipper", "Collector") and P.hasOwned(stats, "Porcelain Port-O-Hive", "Container")
    local hasBubble = P.hasOwned(stats, "Bubble Mask", "Hat")
    local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
    if P.hasOwned(stats, "Coconut Canister", "Container") and P.hasOwned(stats, "The Supreme Saturator", "Sprinkler") then return 50 end
    if hasDiamond or (hasBubble and diamondEggStall) then return 45 end
    if hasBubble then return 40 end
    if hasPorc then return 35 end
    return 25
end

-- Returns: buyStep, honeyLockStep, diamondEggStall, reservedHoney, activeLabel
-- CRITICAL FIX: reservedHoney protects priority gear Honey (esp. Diamond Mask 5B & Coco Set 10B/25B)
-- from ALL Hive Slots (including 36-40!), Sprinklers, and Treats even while mats/eggs are still accumulating!
function P.evaluateLadder(stats, eggs, hiveInfo, honey)
    local filledBees = hiveInfo.filledBees
    local hasBubble  = P.hasOwned(stats, "Bubble Mask", "Hat")
    local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
    local hasPorc    = P.hasOwned(stats, "Porcelain Dipper", "Collector") and P.hasOwned(stats, "Porcelain Port-O-Hive", "Container")
    local diamondEggs = P.getItemCount(eggs, "Diamond")
    local diamondEggStall = hasBubble and (filledBees >= 35) and (not hasDiamond) and (diamondEggs < 5)
    local buckoQuests = P.getBuckoQuests(stats)

    -- 1. Pure-Honey Starter Gear (strictly starts at Magnet)
    local starterDone = P.hasOwned(stats, "Honey Dipper", "Collector") and P.hasOwned(stats, "Port-O-Hive", "Container")
    if P.CFG.BUY_STARTER_GEAR and ((filledBees < 25) or not starterDone) then
        local firstUnowned = nil
        for _, st in ipairs(P.STARTER_GEAR) do
            if not P.isBlacklisted(st.name) and filledBees >= (st.minBees or 0)
                and not P.hasOwned(stats, st.name, st.slot) and not P.isBackedOff(st.name) then
                if honey >= st.cost then return st, nil, diamondEggStall, 0, st.name
                elseif not firstUnowned then firstUnowned = st end
            end
        end
        if firstUnowned and filledBees < 25 then
            local nextEgg = P.getBasicEggCost(stats, filledBees)
            local lockStarter = (filledBees >= 5) and (nextEgg > firstUnowned.cost)
            return nil, (lockStarter and firstUnowned or nil), diamondEggStall,
                (lockStarter and firstUnowned.cost or 0),
                firstUnowned.name .. " " .. P.fmtNum(honey) .. "/" .. P.fmtNum(firstUnowned.cost)
        end
    end

    -- 2. Always lock 5B Honey for Diamond Mask at 35B+ (ALL slots 35-50, Sprinklers & Treats!)
    local reservedHoney = (hasBubble and filledBees >= 35 and not hasDiamond) and P.DIAMOND_LOCK.Honey or 0
    local primaryReserved = false
    local firstLabel, firstHoneyLock = nil, nil
    local viciousPending = (filledBees >= 35) and hiveInfo.hasVicious
        and hiveInfo.viciousCell and hiveInfo.viciousCell.levelKnown and (hiveInfo.viciousLevel < 12)

    for _, step in ipairs(P.GEAR_LADDER) do
        if not P.isBlacklisted(step.name) and not P.hasOwned(stats, step.name, step.slot) then
            local bypassed = false
            if P.isBackedOff(step.name) or filledBees < (step.minBees or 0) then
                bypassed = true
            elseif step.isDiamondMask and diamondEggStall then
                bypassed = true
                firstLabel = firstLabel or ("DiaMask(" .. diamondEggs .. "/5E)")
            elseif step.needsSpiritPetal and P.getItemCount(eggs, "SpiritPetal") < 1 then
                bypassed = true
            elseif step.bypassOnLowStingers and P.getItemCount(eggs, "Stinger") < 100 then
                bypassed = true
            elseif step.isCocoGear and viciousPending then
                bypassed = true
            end

            if not bypassed then
                -- ALWAYS protect Diamond Mask mats & 5B Honey from ALL Phase 3-5 gear whenever Diamond Mask is unowned!
                local protectDiamond = (not hasDiamond) and ((step.phase or 0) >= 3)
                local extraLock = protectDiamond and P.DIAMOND_LOCK or nil
                local lockedBase = extraLock and extraLock.Honey or 0
                local reqHoney = (step.cost or 0) + lockedBase

                local matsOK = P.hasAllMats(eggs, step.mats, extraLock)
                local badgeOK = true
                if step.minBadgeRank then
                    local cnt, readable = P.countBadgesAtLeast(stats, step.minBadgeRank)
                    if readable and cnt < (step.minBadgeCount or 10) then badgeOK = false end
                end
                local questOK = (not step.minBuckoQuests) or (buckoQuests >= step.minBuckoQuests)

                -- Protect active priority gear Honey from Hive Slots/Sprinklers/Treats:
                -- Diamond Mask 5B is ALWAYS locked at 35B+; Bubble Mask/Cobalt lock immediately; heavy P3-P5 gear locks once >=70% mats ready!
                if not primaryReserved then
                    local minRsvBees = step.reserveFromBees or (step.minBees or 25)
                    local canReserve = (filledBees >= minRsvBees) and (step.phase == 1 or hasPorc)
                    local matsClose = (step.cost <= 500000000) or (P.getMatsProgress(eggs, step.mats, extraLock) >= 0.70 and badgeOK and questOK)
                    if canReserve and matsClose and not step.isDiamondMask then
                        reservedHoney = math.max(reservedHoney, reqHoney)
                        primaryReserved = true
                    end
                end

                if matsOK and badgeOK and questOK then
                    if honey >= reqHoney then
                        return step, nil, diamondEggStall, reservedHoney, step.name
                    else
                        -- HARD HONEY-LOCK: all mats/badges/quests ready -> pause ALL lower-priority spending!
                        firstHoneyLock = step
                        reservedHoney = math.max(reservedHoney, reqHoney)
                        firstLabel = "LOCK:" .. step.name .. " " .. P.fmtNum(honey) .. "/" .. P.fmtNum(reqHoney) .. P.fmtEta(reqHoney - honey)
                        break
                    end
                else
                    firstLabel = firstLabel or (step.name .. ": " .. P.getTopBottleneck(eggs, step.mats, extraLock))
                    -- If bot has 5/5 Diamond Eggs (not stalled on eggs) and is waiting on Diamond Mask mats, do NOT fall through to Phase 3-5!
                    if step.isDiamondMask and not diamondEggStall then
                        break
                    end
                end
            end
        end
    end

    local fallback = (filledBees < 25) and ("Hive " .. filledBees .. "/25B") or ("P5 " .. filledBees .. "B")
    return nil, firstHoneyLock, diamondEggStall, reservedHoney, firstLabel or fallback
end

--====================================================================
-- 6. AUTO-TREATS (VICIOUS LV12 -> OVERFLOW 10/12/15, RESPECTS RESERVE)
--====================================================================
function P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, inBurst)
    if not (P.CFG.AUTO_TREATS and itemEvent and hatchEvent) or honeyLocked then return false end
    local availHoney = math.max(0, honey - (reservedHoney or 0))
    local treats = P.getItemCount(eggs, "Treat")
    local nearHive = P.isNearHive(hiveInfo)
    local vicKnown = hiveInfo.hasVicious and hiveInfo.viciousCell and hiveInfo.viciousCell.levelKnown

    local function pickBatch(budget)
        local aff = math.floor(budget / 10000)
        if aff < P.CFG.TREAT_BATCH_MIN then return 0 end
        if aff >= P.CFG.TREAT_BATCH_MAX then return P.CFG.TREAT_BATCH_MAX end
        return math.floor(aff / 1000) * 1000
    end

    local targetCell, label = nil, nil
    if hiveInfo.filledBees >= 35 and vicKnown and hiveInfo.viciousLevel < 12 then
        targetCell, label = hiveInfo.viciousCell, "Vic Lv" .. hiveInfo.viciousLevel
    elseif vicKnown and hiveInfo.viciousLevel >= 12 and hiveInfo.filledBees >= slotCap
        and hiveInfo.lowestCell and hiveInfo.lowestCell.levelKnown then
        local goal = (hiveInfo.minBeeLevel >= 12) and 15 or ((hiveInfo.minBeeLevel >= 10) and 12 or 10)
        if hiveInfo.lowestCell.level < goal then
            targetCell = hiveInfo.lowestCell
            label = targetCell.beeType .. " Lv" .. targetCell.level .. "->" .. goal
        end
    end
    if not targetCell then return false end

    if treats >= P.CFG.TREAT_BATCH_MIN then
        if nearHive then
            return P.feedRegularTreats(hatchEvent, statsEvent, hiveInfo, targetCell, math.min(treats, P.CFG.TREAT_BATCH_MAX), treats, label, inBurst)
        end
        return false
    end

    local buyQty = pickBatch(availHoney)
    if buyQty >= P.CFG.TREAT_BATCH_MIN and P.buyRegularTreatsRemote(itemEvent, statsEvent, buyQty, treats) then
        if P.isNearHive(hiveInfo) and P.isSafeHiveWindow(hiveInfo.filledBees) then
            BUS.hiveBurstActive = true
            task.wait(0.4)
            if pcall(P.feedRegularTreats, hatchEvent, statsEvent, hiveInfo, targetCell, buyQty, treats + buyQty, label, true) then
                P.ST.sawFullBag = false
            end
            BUS.hiveBurstActive = false
        end
        return true
    end
    return false
end

--====================================================================
-- 7. PHASE-GATED BLENDER (SERVER-TIME CLAIM, RESERVES & COCO FAST-TRACK)
--====================================================================
function P.getBlenderPhase(stats, eggs)
    local hasBubble  = P.hasOwned(stats, "Bubble Mask", "Hat")
    local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
    local hasCobalt  = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
    local hasPetalB  = P.hasOwned(stats, "Petal Belt", "Belt")
    local hasCoco    = P.hasOwned(stats, "Coconut Clogs", "Boots") and P.hasOwned(stats, "Coconut Canister", "Container")

    if not hasBubble then return 1 end
    if not hasDiamond then
        local dStall = P.getItemCount(eggs, "Diamond") < 5
        local dFull  = P.getItemCount(eggs, "Oil") >= 150 and P.getItemCount(eggs, "Glitter") >= 100 and P.getItemCount(eggs, "BlueExtract") >= 250
        if not (dStall and dFull) then return 1 end
    end
    -- FAST_TRACK_COCO: if Cobalt owned and SpiritPetal == 0, skip premature StarJelly crafting -> jump to Coco mats!
    if not hasCobalt then return 2 end
    if not hasPetalB and not (P.CFG.FAST_TRACK_COCO and P.getItemCount(eggs, "SpiritPetal") < 1) then return 2 end
    if not hasCoco or (not P.hasOwned(stats, "Crimson Guard", "RightGuard") and P.getItemCount(eggs, "Stinger") >= 80) then return 3 end
    return 4
end

function P.getBlenderReserve(stats, bPhase, ing, recipeKey, dLock)
    local hasBubble = P.hasOwned(stats, "Bubble Mask", "Hat")
    local hasCobalt = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
    local hasCoco   = P.hasOwned(stats, "Coconut Clogs", "Boots") and P.hasOwned(stats, "Coconut Canister", "Container")
    local res = 0
    if ing == "Blueberry" then res = hasBubble and 100 or 550
    elseif ing == "Strawberry" or ing == "SunflowerSeed" or ing == "Pineapple" then res = 100
    elseif ing == "Coconut" then res = hasCoco and 25 or 160
    elseif ing == "MagicBean" then res = 15
    elseif ing == "Gumdrops" then res = 100
    elseif ing == "RoyalJelly" then res = (bPhase >= 4) and 5000 or 500
    elseif ing == "Neonberry" or ing == "SoftWax" then res = (bPhase >= 4) and 0 or 10
    elseif ing == "Glitter" and recipeKey == "StarJelly" then res = hasCobalt and 50 or 75 end

    if dLock and P.DIAMOND_LOCK[ing] then
        res = (recipeKey == "StarJelly" and ing == "Glitter")
            and math.max(res, P.DIAMOND_LOCK.Glitter + (hasCobalt and 50 or 75))
            or math.max(res, P.DIAMOND_LOCK[ing])
    end
    return res
end

function P.runBlender(blenderEvent, statsEvent, stats)
    if BUS.isReconnecting or not (P.CFG.AUTO_BLENDER and blenderEvent and type(stats) == "table") then return false end
    local now = os.clock()
    if (now - P.ST.lastBlenderAt) < P.CFG.BLENDER_INTERVAL or not P.actionReady() then return false end
    P.ST.lastBlenderAt = now

    local b = stats.BlenderState or stats.Blender
    local activeCnt = (type(b) == "table") and (tonumber(b.Count or b.count) or 0) or 0

    if activeCnt > 0 then
        local startT = tonumber(b.StartTime or b.Time or b.time) or 0
        local dur = (activeCnt * 300) + 15
        local tk = startT .. "|" .. activeCnt .. "|" .. tostring(b.Recipe or "")
        if P.ST.blenderTrack.key ~= tk then P.ST.blenderTrack.key, P.ST.blenderTrack.seenAt = tk, now end

        local done, remSec = false, dur
        if startT > 1000000000 then
            local okT, srvNow = pcall(function() return workspace:GetServerTimeNow() end)
            if okT and type(srvNow) == "number" and srvNow > 1000000000 then
                remSec = (startT + dur) - srvNow
                done = remSec <= 0
            end
        elseif startT > 0 then
            local pt = tonumber(stats.PlayTime or stats.Playtime or (type(stats.Totals) == "table" and (stats.Totals.Playtime or stats.Totals.PlayTime))) or 0
            if pt > 0 then
                remSec = (startT + dur) - pt
                done = remSec <= 0
            else
                remSec = dur - (now - P.ST.blenderTrack.seenAt)
                done = remSec <= 0
            end
        else
            remSec = dur - (now - P.ST.blenderTrack.seenAt)
            done = remSec <= 0
        end
        if not done then
            P.ST.blenderDoneAt = now + math.max(5, remSec)
            return false
        end
        P.ST.blenderDoneAt = 0

        P.markAction()
        pcall(P.callRemote, blenderEvent, "StopOrder")
        P.ST.blenderTrack.key = ""
        task.wait(2.0)
        local okA, fresh = pcall(function() return statsEvent:InvokeServer() end)
        if not (okA and type(fresh) == "table") then return true end
        stats = fresh
        local b2 = stats.BlenderState or stats.Blender
        if type(b2) == "table" and (tonumber(b2.Count or b2.count) or 0) > 0 then return true end
    else
        P.ST.blenderTrack.key = ""
    end

    local eggs = stats.Eggs or {}
    local bPhase = P.getBlenderPhase(stats, eggs)
    local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
    local hasCobalt  = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
    local hasCrimson = P.hasOwned(stats, "Crimson Guard", "RightGuard")
    local hasClog    = P.hasOwned(stats, "Coconut Clogs", "Boots")
    local hasCan     = P.hasOwned(stats, "Coconut Canister", "Container")
    local dAdd       = hasDiamond and 0 or 1
    local dLock      = (bPhase >= 2) and (not hasDiamond)

    local queue
    if bPhase == 1 then
        queue = P.hasOwned(stats, "Bubble Mask", "Hat")
            and { { key = "Oil", target = 150 }, { key = "Glitter", target = 100 }, { key = "BlueExtract", target = 250 } }
            or  { { key = "Oil", target = 25 },  { key = "Glitter", target = 15 } }
    elseif bPhase == 2 then
        local glGoal = (hasCobalt and 50 or 75) + (dAdd * 100)
        queue = {
            { key = "Glitter", target = glGoal },
            { key = "BlueExtract", target = (hasCobalt and 0 or 100) + (dAdd * 250) },
            { key = "Enzymes", target = hasCobalt and 0 or 50 },
            { key = "Glue", target = hasCobalt and 100 or 50 },
            { key = "StarJelly", target = 25, needGlitter = glGoal },
        }
    elseif bPhase == 3 then
        queue = {
            { key = "TropicalDrink", target = (hasClog and 0 or 50) + (hasCan and 0 or 150) },
            { key = "Oil",           target = (hasCrimson and 0 or 50) + (hasClog and 0 or 100) + (dAdd * 150) },
            { key = "Glue",          target = hasClog and 0 or 100 },
            { key = "BlueExtract",   target = (hasCan and 0 or 150) + (dAdd * 250) },
            { key = "RedExtract",    target = (hasCrimson and 0 or 100) + (hasCan and 0 or 150) },
            { key = "Glitter",       target = (hasCrimson and 0 or 25) + (dAdd * 100) },
        }
    else
        local mSw = math.max(0, 75 - P.getItemCount(eggs, "SwirledWax"))
        local mSm = math.max(0, 50 - P.getItemCount(eggs, "SuperSmoothie"))
        queue = {
            { key = "BlueExtract", target = 1500 + (dAdd * 250) },
            { key = "TropicalDrink", target = 150 },
            { key = "PurplePotion", target = (mSw * 6) + (mSm * 3) },
            { key = "HardWax", target = mSw * 3 },
            { key = "SwirledWax", target = 75 },
            { key = "SuperSmoothie", target = 50 },
        }
    end

    local function placeBatch(rKey, deficit)
        if deficit <= 0 or P.isBackedOff("Blend:" .. rKey) then return false end
        local rec = P.RECIPES[rKey]
        if not rec then return false end
        local canMake = math.huge
        for ing, cost in pairs(rec.mats) do
            local avail = math.max(0, P.getItemCount(eggs, ing) - P.getBlenderReserve(stats, bPhase, ing, rKey, dLock))
            canMake = math.min(canMake, math.floor(avail / cost))
        end
        local cap = rec.heavy and P.CFG.BLENDER_HEAVY_BATCH or P.CFG.BLENDER_FAST_BATCH
        local qty = math.min(deficit, (canMake == math.huge) and 0 or canMake, cap)
        if qty <= 0 then return false end

        P.markAction()
        pcall(P.callRemote, blenderEvent, "PlaceOrder", { Recipe = rec.disp, Count = qty })
        task.wait(P.CFG.VERIFY_WAIT)
        local okC, f1 = pcall(function() return statsEvent:InvokeServer() end)
        local bc = (okC and type(f1) == "table") and (f1.BlenderState or f1.Blender) or nil
        local placed = (type(bc) == "table") and (tonumber(bc.Count or bc.count) or 0) or 0
        if placed <= 0 and rec.disp ~= rKey then
            pcall(P.callRemote, blenderEvent, "PlaceOrder", { Recipe = rKey, Count = qty })
            task.wait(2.0)
            local okC2, f2 = pcall(function() return statsEvent:InvokeServer() end)
            local bc2 = (okC2 and type(f2) == "table") and (f2.BlenderState or f2.Blender) or nil
            placed = (type(bc2) == "table") and (tonumber(bc2.Count or bc2.count) or 0) or 0
        end
        if placed > 0 then
            P.recordSuccess("Blend:" .. rKey)
            P.setHUD("Blend P" .. bPhase .. ": " .. placed .. "x " .. rec.disp, true)
        else
            P.recordFail("Blend:" .. rKey)
        end
        return true
    end

    for _, item in ipairs(queue) do
        local deficit = (item.target or 0) - P.getItemCount(eggs, item.key)
        if deficit > 0 and ((not item.needGlitter) or P.getItemCount(eggs, "Glitter") >= item.needGlitter) then
            if placeBatch(item.key, deficit) then return true end
            if bPhase == 4 and P.RECIPES[item.key] then
                for _, sub in ipairs({ "Oil", "Enzymes", "RedExtract", "Glue", "Glitter", "TropicalDrink", "StarJelly" }) do
                    local per = P.RECIPES[item.key].mats[sub]
                    if per and per > 0 then
                        local subNeed = (deficit * per) - P.getItemCount(eggs, sub)
                        if subNeed > 0 and placeBatch(sub, subNeed) then return true end
                    end
                end
            end
        end
    end
    return false
end

--====================================================================
-- 8. CLEAN PROMO CODE REDEEMER (NO-GROUP, NO-EXPIRED CODES ONLY)
--====================================================================
function P.isCodeRedeemed(stats, code)
    local target = P.normStr(code)
    if P.ST.triedCodes[target] then return true end
    if type(stats) ~= "table" then return false end
    for _, bk in ipairs({ "Codes", "PromoCodes", "RedeemedCodes", "UsedCodes", "ClaimedCodes" }) do
        local tbl = stats[bk]
        if type(tbl) == "table" then
            for k, v in pairs(tbl) do
                if ((v == true or (type(v) == "number" and v > 0)) and P.normStr(k) == target)
                    or (type(v) == "string" and P.normStr(v) == target) then
                    P.ST.triedCodes[target] = true
                    return true
                end
            end
        end
    end
    return false
end

function P.firePromoCodeSafe(promoEvent, code)
    local ok, res = pcall(P.callRemote, promoEvent, code)
    P.ST.lastPromoAt = os.clock()
    if ok and type(res) == "string" then
        local lr = res:lower()
        if lr:find("wait", 1, true) or lr:find("cooldown", 1, true) or lr:find("slow", 1, true) then
            task.wait(4.0)
            pcall(P.callRemote, promoEvent, code)
            P.ST.lastPromoAt = os.clock()
        end
    end
end

function P.redeemStarterHoneyCodes(promoEvent, statsEvent, stats)
    if not (P.CFG.AUTO_REDEEM_HONEY_CODES and promoEvent) or P.ST.honeyCodesDone or BUS.isReconnecting then return end
    local pending = {}
    for _, code in ipairs(P.PROMO_HONEY_CODES) do
        if not P.isCodeRedeemed(stats, code) then pending[#pending + 1] = code end
    end
    if #pending == 0 then P.ST.honeyCodesDone = true; return end

    for i, code in ipairs(pending) do
        if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN or BUS.isReconnecting then return end
        P.setHUD("Code " .. code .. " (" .. i .. "/" .. #pending .. ")", true)
        P.firePromoCodeSafe(promoEvent, code)
        P.ST.triedCodes[P.normStr(code)] = true
        task.wait(P.CFG.PROMO_CODE_DELAY)
    end

    -- Verify via server stats and retry any starter Honey code that debounce dropped (max 1 retry!)
    if not BUS.isReconnecting then
        task.wait(1.5)
        local okR, fresh = pcall(function() return statsEvent:InvokeServer() end)
        if okR and type(fresh) == "table" then
            for _, code in ipairs(pending) do
                if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN or BUS.isReconnecting then return end
                local key = P.normStr(code)
                P.ST.triedCodes[key] = nil
                if not P.isCodeRedeemed(fresh, code) then
                    P.setHUD("Retry code " .. code, true)
                    P.firePromoCodeSafe(promoEvent, code)
                    P.ST.triedCodes[key] = true
                    task.wait(P.CFG.PROMO_CODE_DELAY)
                end
            end
        end
    end
    P.ST.honeyCodesDone = true
end

function P.redeemNextTicketCode(promoEvent, stats)
    if not (P.CFG.AUTO_REDEEM_TICKET_CODES and promoEvent) or P.ST.ticketCodesDone or BUS.isReconnecting then return false end
    if (os.clock() - P.ST.lastPromoAt) < P.CFG.PROMO_CODE_DELAY then return false end
    for _, code in ipairs(P.PROMO_TICKET_CODES) do
        if not P.isCodeRedeemed(stats, code) then
            P.setHUD("Code: " .. code, true)
            P.firePromoCodeSafe(promoEvent, code)
            P.ST.triedCodes[P.normStr(code)] = true
            return true
        end
    end
    P.ST.ticketCodesDone = true
    return false
end

--====================================================================
-- 9. SINGLE MAIN PROGRESSION LOOP (ADAPTIVE POLLING + BUS SYNC)
--====================================================================
P.initHUD()

task.spawn(function()
    local events       = ReplicatedStorage:WaitForChild("Events", 30)
    local itemEvent    = events and events:WaitForChild("ItemPackageEvent", 30)
    local statsEvent   = events and events:WaitForChild("RetrievePlayerStats", 30)
    local hatchEvent   = events and (events:FindFirstChild("ConstructHiveCellFromEgg") or events:WaitForChild("ConstructHiveCellFromEgg", 10))
    local blenderEvent = events and events:FindFirstChild("BlenderCommand")
    local promoEvent   = events and (events:FindFirstChild("PromoCodeEvent") or events:WaitForChild("PromoCodeEvent", 5))

    if not (itemEvent and statsEvent) then
        P.setHUD("Error: BSS Events missing", true)
        return
    end

    -- Wait passively until Hive is claimed
    local bootStats = nil
    while env.BSS_CUSTOM_PROG_GEN == MY_GEN do
        if not BUS.isReconnecting then
            local ok0, st0 = pcall(function() return statsEvent:InvokeServer() end)
            if P.analyzeHive(ok0 and st0 or nil) then
                bootStats = (ok0 and type(st0) == "table") and st0 or nil
                break
            end
            P.setHUD("Waiting for Hive...", true)
        end
        task.wait(5)
    end

    -- One-time starter Honey codes ONLY on fresh <15B bots
    if P.CFG.AUTO_REDEEM_HONEY_CODES and promoEvent and bootStats then
        local bh = P.analyzeHive(bootStats)
        if not bh or bh.filledBees < 15 then
            task.wait(1.5)
            pcall(P.redeemStarterHoneyCodes, promoEvent, statsEvent, bootStats)
        else
            P.ST.honeyCodesDone = true
        end
    end

    while env.BSS_CUSTOM_PROG_GEN == MY_GEN do
        if BUS.isReconnecting then
            BUS.hiveBurstActive = false
            P.setHUD("Paused (Reconnecting)...", true)
            task.wait(3)
        else
            local okLoop, errLoop = pcall(function()
                local okS, stats = pcall(function() return statsEvent:InvokeServer() end)
                if not (okS and type(stats) == "table") then return end

                local hiveInfo = P.analyzeHive(stats)
                if not hiveInfo then P.setHUD("Waiting for Hive..."); return end

                local honey      = P.getHoney(stats)
                local eggs       = stats.Eggs or {}
                local filledBees = hiveInfo.filledBees
                P.ST.lastFilledBees = filledBees
                local safeHiveWin = P.isSafeHiveWindow(filledBees)

                local buyStep, honeyLockStep, diamondEggStall, reservedHoney, activeLabel = P.evaluateLadder(stats, eggs, hiveInfo, honey)
                local honeyLocked = (honeyLockStep ~= nil)
                local slotCap     = P.getSlotBracketCap(stats, diamondEggStall)
                local bPhase      = P.getBlenderPhase(stats, eggs)

                local vicNeeds12 = (filledBees >= 35) and hiveInfo.hasVicious
                    and hiveInfo.viciousCell and hiveInfo.viciousCell.levelKnown and (hiveInfo.viciousLevel < 12)

                local hiveDist = P.getDistToHive(hiveInfo.hive)
                local nearHive = (hiveDist <= P.CFG.HIVE_PROXIMITY_STUDS)
                local ownedBasic  = P.getItemCount(eggs, "Basic")
                local ownedSilver = P.CFG.USE_SILVER_GOLD_EGGS and P.getItemCount(eggs, "Silver") or 0
                local ownedGold   = P.CFG.USE_SILVER_GOLD_EGGS and P.getItemCount(eggs, "Gold") or 0
                local usableGold   = (ownedGold > 0 and not P.isBackedOff("HatchGold")) and ownedGold or 0
                local usableSilver = (ownedSilver > 0 and not P.isBackedOff("HatchSilver")) and ownedSilver or 0
                local usableFreeEggs = usableGold + usableSilver
                local totalHatchEggs = ownedBasic + usableFreeEggs
                local ownedRJ     = P.getItemCount(eggs, "RoyalJelly")
                local ownedTreats = P.getItemCount(eggs, "Treat")
                local rjReserve   = (filledBees < 35) and 0 or 10

                local wantHatch    = P.CFG.AUTO_HIVE_SLOTS and filledBees < slotCap
                    and hiveInfo.emptyCell ~= nil and filledBees < hiveInfo.totalSlots and totalHatchEggs > 0
                local wantRJ       = P.CFG.AUTO_RJ_BASIC_BEES and (#hiveInfo.ungiftedBasicCells > 0) and (ownedRJ > rjReserve)
                local wantFillerRJ = P.CFG.AUTO_RJ_FILLER_BEES and (filledBees >= 25)
                    and (#hiveInfo.ungiftedFillerCells > 0) and (ownedRJ > P.CFG.RJ_ROLL_RESERVE)
                local wantFeed     = P.CFG.AUTO_TREATS and (not honeyLocked) and (ownedTreats >= P.CFG.TREAT_BATCH_MIN)
                    and (vicNeeds12 or (hiveInfo.hasVicious and hiveInfo.viciousCell and hiveInfo.viciousCell.levelKnown
                        and hiveInfo.viciousLevel >= 12 and filledBees >= slotCap and hiveInfo.lowestCell
                        and hiveInfo.lowestCell.levelKnown and hiveInfo.lowestCell.level < 15))
                P.ST.pendingHiveWork = wantHatch or wantRJ or wantFillerRJ or wantFeed

                -- Compute exact wake threshold for adaptive idle polling
                if honeyLocked and honeyLockStep.cost then
                    P.ST.idleWakeHoney = math.max(reservedHoney, honeyLockStep.cost)
                elseif reservedHoney > honey then
                    P.ST.idleWakeHoney = reservedHoney
                else
                    P.ST.idleWakeHoney = 0
                end

                local bState = stats.BlenderState or stats.Blender
                local bCnt = (type(bState) == "table") and (tonumber(bState.Count or bState.count) or 0) or 0
                local bTag = (bCnt > 0) and (" | B:" .. bCnt .. "x" .. tostring(bState.Recipe or ""):sub(1, 5)) or ""
                local rsvTag = (reservedHoney > 0 and not honeyLocked) and (" | RSV:" .. P.fmtNum(reservedHoney)) or ""
                local vicTag = vicNeeds12 and (" | Vic:" .. hiveInfo.viciousLevel .. "/12") or ""
                local hTag = ""
                if P.ST.pendingHiveWork and (not nearHive or not safeHiveWin) then
                    local ds = (hiveDist < 9999) and ("(" .. math.floor(hiveDist) .. ")") or ""
                    if nearHive and not safeHiveWin then
                        hTag = " | WaitConv"
                    else
                        local eggTag = (usableGold > 0 and "Gold") or (usableSilver > 0 and "Slv") or "Egg"
                        hTag = wantHatch and (" | Hive:" .. eggTag .. ds) or ((wantRJ or wantFillerRJ) and (" | Hive:RJ" .. ds) or (" | Hive:Feed" .. ds))
                    end
                end
                local spdTag = (filledBees >= 25 and hiveInfo.speedBees < 2) and (" | Spd:" .. hiveInfo.speedBees .. "/2") or ""
                local summaryStr = filledBees .. "/" .. slotCap .. "B | " .. activeLabel .. rsvTag .. vicTag .. spdTag .. hTag .. bTag
                BUS.progSummary = summaryStr
                P.setHUD(summaryStr)

                -- PRIORITY 0: Post-Convert Passive Hive Burst (ONLY runs when bag is empty after convert, or 0 bees!)
                if nearHive and safeHiveWin and P.ST.pendingHiveWork then
                    BUS.hiveBurstActive = true
                    local burstDone, rjDone, fillerDone = 0, 0, 0
                    local curBees, curGold, curSilver, curBasic, curRJ = filledBees, usableGold, usableSilver, ownedBasic, ownedRJ
                    local okB = pcall(function()
                        if wantHatch and hiveInfo.emptyCells then
                            for _, ec in ipairs(hiveInfo.emptyCells) do
                                local pickEgg = (curGold > 0 and not P.isBackedOff("HatchGold")) and "Gold"
                                    or ((curSilver > 0 and not P.isBackedOff("HatchSilver")) and "Silver"
                                    or ((curBasic > 0 and not P.isBackedOff("HatchBasic")) and "Basic" or nil))
                                if burstDone >= P.CFG.HIVE_BURST_MAX or not pickEgg or curBees >= slotCap or not P.isNearHive(hiveInfo) then break end
                                if P.hatchEgg(hatchEvent, statsEvent, hiveInfo, ec, pickEgg, curBees, true) then
                                    burstDone, curBees = burstDone + 1, curBees + 1
                                    if pickEgg == "Gold" then curGold = curGold - 1
                                    elseif pickEgg == "Silver" then curSilver = curSilver - 1
                                    else curBasic = curBasic - 1 end
                                    local nct = P.readCellTypeNow(hiveInfo, ec.x, ec.y, ec.cellObj)
                                    if nct and P.normalizeBeeName(nct) == "Basic" and not P.isBasicCellGifted(ec.x .. "," .. ec.y, nil, ec.cellObj, nct) then
                                        table.insert(hiveInfo.ungiftedBasicCells, 1, { x = ec.x, y = ec.y, beeType = "Basic", gifted = false, cellObj = ec.cellObj })
                                    end
                                else break end
                            end
                        end
                        if P.CFG.AUTO_RJ_BASIC_BEES and (#hiveInfo.ungiftedBasicCells > 0) and (curRJ > rjReserve) then
                            for _, bc in ipairs(hiveInfo.ungiftedBasicCells) do
                                if burstDone >= P.CFG.HIVE_BURST_MAX or curRJ <= rjReserve or not P.isNearHive(hiveInfo) then break end
                                if P.rjUngiftedBasic(hatchEvent, statsEvent, hiveInfo, bc, true) then
                                    burstDone, rjDone, curRJ = burstDone + 1, rjDone + 1, curRJ - 1
                                else break end
                            end
                        end
                        if wantFillerRJ and burstDone < P.CFG.HIVE_BURST_MAX and (curRJ > P.CFG.RJ_ROLL_RESERVE) then
                            for _, fc in ipairs(hiveInfo.ungiftedFillerCells) do
                                if burstDone >= P.CFG.HIVE_BURST_MAX or curRJ <= P.CFG.RJ_ROLL_RESERVE or not P.isNearHive(hiveInfo) then break end
                                if P.rjUngiftedFiller(hatchEvent, statsEvent, hiveInfo, fc, true) then
                                    burstDone, fillerDone, curRJ = burstDone + 1, fillerDone + 1, curRJ - 1
                                else break end
                            end
                        end
                        if burstDone == 0 and wantFeed and P.isNearHive(hiveInfo) then
                            if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, true) then
                                burstDone = 1
                            end
                        end
                    end)
                    BUS.hiveBurstActive = false
                    if okB and burstDone > 0 then
                        -- Require a fresh farm+convert cycle before next burst so Atlas immediately leaves Hive to farm!
                        P.ST.sawFullBag = false
                        local remEggs = curGold + curSilver + curBasic
                        P.ST.pendingHiveWork = (remEggs > 0 and curBees < slotCap and curBees < hiveInfo.totalSlots)
                            or (P.CFG.AUTO_RJ_BASIC_BEES and curRJ > rjReserve and (#hiveInfo.ungiftedBasicCells > rjDone))
                            or (wantFillerRJ and curRJ > P.CFG.RJ_ROLL_RESERVE and (#hiveInfo.ungiftedFillerCells > fillerDone))
                            or wantFeed
                        return
                    end
                end

                -- PRIORITY 1: Buy Ready Priority Gear
                if buyStep then
                    if P.buyGearRemote(itemEvent, statsEvent, buyStep.name, buyStep.cat, buyStep.slot, buyStep.cost) then
                        if P.MILESTONE_GEAR[buyStep.name] then
                            local m = "Bought " .. buyStep.name .. "!"
                            BUS.milestoneMsg = (type(BUS.milestoneMsg) == "string" and #BUS.milestoneMsg > 0) and (BUS.milestoneMsg .. " + " .. m) or m
                        end
                        P.setHUD("Bought " .. buyStep.name .. "!", true)
                        return
                    end
                end

                -- PRIORITY 2: Vicious Lv12 Treats (strictly respects reservedHoney!)
                if vicNeeds12 and not honeyLocked then
                    if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, false) then
                        return
                    end
                end

                -- PRIORITY 3: Hive Slots & Basic Eggs (strictly respects honeyLocked AND reservedHoney for ALL slots!)
                if P.CFG.AUTO_HIVE_SLOTS and not honeyLocked and filledBees < slotCap then
                    if not (vicNeeds12 and hiveInfo.totalSlots >= 40) then
                        local availHoney = math.max(0, honey - reservedHoney)
                        local openEmpty = math.max(0, math.min(slotCap, hiveInfo.totalSlots) - filledBees)
                        if hiveInfo.emptyCell and openEmpty > 0 then
                            -- Skip buying Basic Eggs while Silver/Gold Eggs are available to hatch (saves Honey!)
                            local maxStock = (filledBees < 25) and math.min(3, openEmpty) or 1
                            if usableFreeEggs == 0 and totalHatchEggs < maxStock then
                                local eggCost = P.getBasicEggCost(stats, filledBees)
                                if availHoney >= eggCost then
                                    if P.buyBasicEggRemote(itemEvent, statsEvent, ownedBasic, filledBees, eggCost) then
                                        if P.isNearHive(hiveInfo) and P.isSafeHiveWindow(filledBees) then
                                            BUS.hiveBurstActive = true
                                            task.wait(0.45)
                                            if pcall(P.hatchEgg, hatchEvent, statsEvent, hiveInfo, hiveInfo.emptyCell, "Basic", filledBees, true) then
                                                P.ST.sawFullBag = false
                                            end
                                            BUS.hiveBurstActive = false
                                        end
                                        return
                                    end
                                end
                            end
                        elseif hiveInfo.totalSlots < slotCap then
                            local slotCost = P.getSlotCost(hiveInfo.totalSlots + 1)
                            if availHoney >= slotCost then
                                if P.buyHiveSlotRemote(itemEvent, statsEvent, hiveInfo.totalSlots) then
                                    if totalHatchEggs > 0 then P.ST.pendingHiveWork = true end
                                    return
                                end
                            end
                        end
                    end
                end

                -- PRIORITY 4: Side-Track Sprinklers (strictly respects honeyLocked AND reservedHoney!)
                if P.CFG.BUY_SPRINKLERS and not honeyLocked then
                    local availHoney = math.max(0, honey - reservedHoney)
                    for _, sp in ipairs(P.SIDE_SPRINKLERS) do
                        if not P.hasOwned(stats, sp.name, sp.slot) then
                            local cnt, readable = P.countBadgesAtLeast(stats, sp.minBadgeRank)
                            if ((not readable) or cnt >= sp.minBadgeCount) and not P.isBackedOff(sp.name) and availHoney >= sp.cost then
                                if P.buyGearRemote(itemEvent, statsEvent, sp.name, sp.cat, sp.slot, sp.cost) then
                                    P.setHUD("Bought " .. sp.name .. "!", true)
                                    return
                                end
                            end
                            break
                        end
                    end
                end

                -- PRIORITY 5: Overflow Auto-Treats (respects reservedHoney)
                if not vicNeeds12 and not honeyLocked then
                    if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, false) then
                        return
                    end
                end

                -- PRIORITY 5B: True Surplus-Only Royal Jelly Buyer (strictly above reservedHoney AND next Hive Slot cost!)
                if P.CFG.AUTO_BUY_SURPLUS_RJ and not honeyLocked and filledBees >= 25 and ownedRJ < P.CFG.RJ_TARGET_STOCK then
                    local slotReserve = (hiveInfo.totalSlots < slotCap) and P.getSlotCost(hiveInfo.totalSlots + 1) or 0
                    local availRJ = math.max(0, honey - reservedHoney - slotReserve)
                    if availRJ >= 10000000 then
                        local needRJ = P.CFG.RJ_TARGET_STOCK - ownedRJ
                        local affRJ = math.floor(availRJ / 1000000)
                        local buyRJ = math.min(needRJ, affRJ, 50)
                        if buyRJ >= 10 and P.buySurplusRJRemote(itemEvent, statsEvent, buyRJ, ownedRJ) then
                            return
                        end
                    end
                end

                -- PRIORITY 6: Phase-Gated Auto-Blender
                if P.runBlender(blenderEvent, statsEvent, stats) then return end

                -- PRIORITY 7: Evergreen No-Group Ticket & Material Codes (Connoisseur, 38217, Bopmaster, Cog, Crawlers, Roof, etc.)
                if P.CFG.AUTO_REDEEM_TICKET_CODES and promoEvent then
                    P.redeemNextTicketCode(promoEvent, stats)
                end
            end)

            BUS.hiveBurstActive = false
            if not okLoop and errLoop then
                P.setHUD("Err: " .. tostring(errLoop):sub(1, 26), true)
            end

            -- Adaptive Zero-Remote Sleep (Hive proximity wakeup | Idle Honey wakeup)
            if P.ST.pendingHiveWork then
                local dl = os.clock() + P.CFG.CYCLE_INTERVAL
                while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting and os.clock() < dl do
                    task.wait(P.CFG.HIVE_WINDOW_POLL)
                    -- Update local pollen tracker every 0.5s; wake the instant post-convert window opens at Hive!
                    if P.isSafeHiveWindow(P.ST.lastFilledBees) and (os.clock() - P.ST.lastActionAt) >= 1.0 and P.isNearHive(P.ST.lastHiveRef) then
                        break
                    end
                end
            elseif P.ST.idleWakeHoney > 0 and (os.clock() - P.ST.lastBlenderAt) < (P.CFG.BLENDER_INTERVAL - 10) then
                local dl = os.clock() + P.CFG.IDLE_CYCLE_INTERVAL
                if P.ST.blenderDoneAt > 0 and P.ST.blenderDoneAt < dl then dl = P.ST.blenderDoneAt end
                while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting and os.clock() < dl do
                    task.wait(1.5)
                    P.updatePollenTracker()
                    if P.getHoney(nil) >= P.ST.idleWakeHoney then break end
                end
            else
                local dl = os.clock() + P.CFG.CYCLE_INTERVAL
                while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting and os.clock() < dl do
                    task.wait(2.5)
                    P.updatePollenTracker()
                end
            end
        end
    end
end)
