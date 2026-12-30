--====================================================================
-- CUSTOM_PROG.lua v12.9.7 | Exact Blender RJ | Zero Blender RJ + Blueberry floors | TicketShop + Vicious Claimer + CVial | atlas_master | Basic-only Royal Jelly
-- Only non-gifted Basic bees may be replaced, including full-hive Event egg placement.
-- No movement, files, HTTP or FPS calls. Keep Atlas prog/progblender/autorejoin disabled.

--====================================================================

local P = {}

P.CFG = {
    AUTO_PRO_SHOP_GEAR       = true, -- Hiking Boots and optional Belt Bag
    AUTO_PROPELLER_HAT       = true, -- Optional after Honey Dipper
    AUTO_GUARDS              = true, -- Optional early guards and catch-up
    CYCLE_INTERVAL           = 15,    -- Base server snapshot interval (s)
    IDLE_CYCLE_INTERVAL      = 35,    -- Extended sleep when strictly saving Honey & idle
    ACTION_COOLDOWN          = 4,     -- Min seconds between remote actions
    VERIFY_WAIT              = 2.5,   -- Post-action server sync wait
    AUTO_WEALTH_CLOCK        = true,
    WEALTH_CLOCK_COOLDOWN    = 3615,
    BSS_CLUB_GROUP_ID        = 3982592,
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
    BUY_STARTER_GEAR         = true,  -- Starts strictly at Magnet (Blue HQ follows the starter set)
    BUY_SPRINKLERS           = true,  -- Side-track Basic -> Silver -> Golden -> Diamond
    AUTO_HIVE_SLOTS          = true,  -- Pure-remote Hive Slots (1-50) & Egg fill
    USE_SILVER_GOLD_EGGS     = true,  -- Hatch Gold/Silver Eggs first before buying Basic Eggs (NEVER Diamond Egg!)
    AUTO_EVENT_BEES          = true,  -- Sequential Ticket Tent (Tabby -> Cobalt -> Festive) + Vicious (250 Stingers)
    RESERVE_STINGERS_FOR_VICIOUS = true, -- Protect 250 Stingers from Cobalt/Crimson while Vicious Bee is unowned
    AUTO_EQUIP_BEST_GEAR     = true,  -- Re-equip higher-tier owned gear if respawn/lag left old gear equipped
    AUTO_RJ_BASIC_BEES       = true,  -- Safe Auto-RJ ONLY on confirmed ungifted Basic Bees
    AUTO_BUY_BLENDER_RJ      = true,  -- Only the missing jelly for one eligible craft
    AUTO_BUY_SURPLUS_RJ      = false,  -- Surplus-only RJ buyer (25B+, strictly above reservedHoney)
    RJ_TARGET_STOCK          = 600,   -- Keep RJ topped up for Blender + Basic-only rolling
    AUTO_BASELINE_BEE_LEVEL = true,
    AUTO_TREATS              = true,  -- Regular Treats ONLY (Vicious Lv12 -> Overflow 10/12/15)
    TREAT_BATCH_MIN          = 1000,
    TREAT_BATCH_MAX          = 5000,
    AUTO_BLENDER             = true,  -- Phase-gated Blender with mandatory reserves
    FAST_TRACK_COCO          = true,  -- Prioritize Coco Set Blender mats when SpiritPetal == 0
    HIVE_PROXIMITY_STUDS     = 22,    -- Tight 3D distance at claimed Hive pad
    HIVE_WINDOW_POLL         = 0.50,  -- Local-only proximity/pollen poll (0 remotes) when Hive work queued
    PROGRESS_WARN_SEC        = 1800, -- Active time without new bees, slots or gear. Advisory only.
    HIVE_BURST_MAX           = 2,     -- Max rapid Egg/RJ actions per post-convert Hive stop (never delays next trip)
    SHOW_STATUS_HUD          = true,
}

-- Single-instance reload guard + shared Zero-Override BUS
local env = (type(getgenv) == "function" and getgenv()) or _G
env.BSS_CUSTOM_PROG_GEN = (tonumber(env.BSS_CUSTOM_PROG_GEN) or 0) + 1
local MY_GEN = env.BSS_CUSTOM_PROG_GEN

if type(env.BSS_BUS) ~= "table" then env.BSS_BUS = {} end
local BUS = env.BSS_BUS
if BUS.atlasReady == nil then BUS.atlasReady = false end

if BUS.isReconnecting == nil then BUS.isReconnecting = false end
BUS.hiveBurstActive = false
if BUS.isConverting == nil then BUS.isConverting = false end
if BUS.honeyPerHr == nil then BUS.honeyPerHr = 0 end
if BUS.progSummary == nil then BUS.progSummary = "" end
if BUS.milestoneMsg == nil then BUS.milestoneMsg = nil end

function P.ready()
    return env.BSS_CUSTOM_PROG_GEN == MY_GEN and env.BSS_BUS == BUS
        and BUS.atlasReady == true and BUS.isReconnecting == false
end

function P.service(name)
    local ok, obj = pcall(function() return game:GetService(name) end)
    if ok then return obj end
    return nil
end

function P.child(parent, name, timeout)
    if not parent then return nil end
    local ok, result = pcall(function()
        if timeout then return parent:WaitForChild(name,timeout) end
        return parent:FindFirstChild(name)
    end)
    if ok then return result end
    return nil
end

while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting do
    local ok, loaded = pcall(function() return game:IsLoaded() end)
    if ok and loaded then break end
    task.wait(0.5)
end
if game.PlaceId ~= 1537690962 or BUS.isReconnecting or env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end
local Players = P.service("Players")
local ReplicatedStorage = P.service("ReplicatedStorage")
local CoreGui = P.service("CoreGui")
if not Players or not ReplicatedStorage then return end
local LP = Players.LocalPlayer
while not LP do
    if BUS.isReconnecting or env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end
    task.wait(0.3)
    LP = Players.LocalPlayer
end
local CoreStats = P.child(LP,"CoreStats",60)
if CoreStats then P.child(CoreStats,"Honey",30) end

-- Paired mode. Only the master can release this gate.
while BUS.atlasReady ~= true do
    if BUS.isReconnecting or env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end
    task.wait(0.5)
end
if BUS.isReconnecting or env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end

math.randomseed(os.time() + (tonumber(LP.UserId) or 0) % 100000)
task.wait(math.random(P.CFG.BOOT_STAGGER_MIN * 10, P.CFG.BOOT_STAGGER_MAX * 10) / 10)
if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN or BUS.isReconnecting or BUS.atlasReady ~= true then return end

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
    eventChecks         = {},
    blenderTrack        = { key = "", seenAt = 0 },
    blenderDoneAt       = 0,
    nextWealthClockAt   = 0,
    nextClubCheckAt     = 0,
    clubMember          = false,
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
    lastPruneAt         = 0,
    hudFrame            = nil,
    hudBtn              = nil,
    hudLabel            = nil,
    hudCollapsed        = false,
}

--====================================================================
-- 1. STATIC TABLES: BLACKLIST, TIERS, LADDER, COSTS, RECIPES & CODES
--====================================================================
-- Purchase only. Already owned higher guards remain eligible for equip.
P.SKIP_GUARD = { braveguard=true, bomberguard=true, blueguard=true, redguard=true,
    buckoguard=true, rileyguard=true }
P.PROPELLER = {name="Propeller Hat",slot="Hat",minBees=15,cost=2500000,
    mats={Gumdrops=25,Pineapple=100,MoonCharm=5}}
P.PRO_SHOP = {
    {name="Hiking Boots",slot="Boots",cost=2200000,mats={Blueberry=50,Strawberry=50}},
    {name="Belt Bag",slot="Belt",cost=440000,earlyStingers=true,mats={Pineapple=50,SunflowerSeed=50,Stinger=3}},
}
P.GUARDS = {
    {name="Elite Blue Guard",slot="LeftGuard",minBees=20,cost=5000000,requires="Honey Dipper",
        mats={BlueExtract=3,Blueberry=50,RoyalJelly=5,MoonCharm=15}},
    {name="Elite Red Guard",slot="RightGuard",minBees=22,cost=5000000,requires="Honey Dipper",
        earlyStingers=true, mats={RedExtract=3,Strawberry=50,RoyalJelly=5,Stinger=5}},
    {name="Hasty Guard",slot="LeftGuard",minBees=10,maxBees=19,cost=300000,requires="Compressor",mats={MoonCharm=5}},
    {name="Looker Guard",slot="RightGuard",minBees=15,maxBees=21,cost=300000,requires="Electro-Magnet",mats={SunflowerSeed=25}},
}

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

P.SPEED_BEES  = { Hasty = true, Ninja = true }

-- STRICT Hatch Whitelist: ONLY Gold, Silver, Basic, and the 4 owned Priority Event Eggs may EVER be hatched!
-- Diamond, Mythic, Star, Gifted, and all other special eggs remain 100% HARD-BLOCKED from hatching!
P.EVENT_HATCH_EGGS = { Tabby = true, Cobalt = true, Festive = true, Vicious = true }
P.EVENT_HATCH_ORDER = { "Tabby", "Cobalt", "Festive", "Vicious" }
P.ALLOWED_HATCH_EGGS = { Tabby = true, Cobalt = true, Festive = true, Vicious = true, Gold = true, Silver = true, Basic = true }

-- Sequential Ticket Tent Priority (Earned Tickets ONLY; buying Tickets with Honey remains HARD-BLACKLISTED!)
P.EVENT_TICKET_LADDER = {
    { bee = "Tabby",   cost = 500, payloads = { "TabbyBee" } },
    { bee = "Cobalt",  cost = 250, payloads = { "CobaltBee" } },
    { bee = "Festive", cost = 500, payloads = { "FestiveBee" } },
}
P.EVENT_VICIOUS = { bee = "Vicious", cost = 250, toy = "Vicious Bee Claimer" }

P.EQUIP_SLOT_CATS = {
    Hat = "Accessory", Collector = "Collector", Container = "Container",
    Belt = "Accessory", Boots = "Accessory", LeftGuard = "Accessory",
    RightGuard = "Accessory", Parachute = "Accessory",
}

P.MILESTONE_GEAR = {
    ["Porcelain Dipper"] = true, ["Porcelain Port-O-Hive"] = true,
    ["Bubble Mask"] = true, ["Diamond Mask"] = true,
    ["Cobalt Guard"] = true, ["Petal Belt"] = true, ["Crimson Guard"] = true,
    ["Coconut Clogs"] = true, ["Coconut Canister"] = true,
    ["The Supreme Saturator"] = true, ["Tide Popper"] = true,
}

P.MAT_SHORT = {
    ComfortingVial = "CVial",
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
    -- Internal progression groups. Identify both shoulders by item name.
    LeftGuard  = { ["Hasty Guard"] = 0.5, ["Blue Guard"] = 1, ["Elite Blue Guard"] = 2, ["Bucko Guard"] = 3, ["Cobalt Guard"] = 4 },
    RightGuard = { ["Looker Guard"] = 0.5, ["Red Guard"]  = 1, ["Elite Red Guard"]  = 2, ["Riley Guard"] = 3, ["Crimson Guard"] = 4 },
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
    { name = "Electro-Magnet", cat = "Collector", slot = "Collector", cost = 300000,  minBees = 10 },
    { name = "Port-O-Hive",    cat = "Container", slot = "Container", cost = 1250000, minBees = 10 },
    { name = "Honey Dipper",   cat = "Collector", slot = "Collector", cost = 1500000, minBees = 10 },
}

-- Verified NO-GROUP evergreen codes ONLY (zero expired or BSS-Club group-join codes!)
P.PROMO_HONEY_CODES  = { "Buzz", "Nectar", "Wax", "Wink" }
P.PROMO_TICKET_CODES = {
    "38217", "Bopmaster", "Cog", "Connoisseur", "Crawlers", "Roof",
    "SecretProfileCode", "BeesBuzz123", "GumdropsForScience",
}

-- Blue HQ catch-up starts at the Elite Red threshold. No downgrade after Porcelain.
P.BLUE = {
    {phase=1, name="Bubble Wand", cat="Collector", slot="Collector", cost=3500000, minBees=22},
    {phase=1, name="Blue Port-O-Hive", cat="Container", slot="Container", cost=12500000, minBees=22,
        mats={BlueExtract=2,SoftWax=2}},
}

-- Ordered equipment and spending gates
P.GEAR_LADDER = {
    -- Mondo at 25, Porcelain collector at 32 and container at 33.
    { phase = 1, name = "Glider",                cat = "Accessory", slot = "Parachute",  cost = 5000000,       minBees = 25 },
    { phase = 1, name = "Mondo Belt Bag",        cat = "Accessory", slot = "Belt",       cost = 12400000,      minBees = 25,
      earlyStingers=true, mats = { SoftWax=1, Pineapple=150, SunflowerSeed=150, Stinger=10 } },
    { phase = 1, name = "Beekeeper's Boots",     cat = "Accessory", slot = "Boots",      cost = 15000000,      minBees = 25,
      mats = { Oil=5, RedExtract=3, BlueExtract=3 } },
    { phase = 1, name = "Beekeeper's Mask",      cat = "Accessory", slot = "Hat",        cost = 20000000,      minBees = 25,
      mats = { Enzymes=5, Glue=3, Glitter=1 } },
    { phase = 1, name = "Porcelain Dipper",      cat = "Collector", slot = "Collector",  cost = 150000000,     minBees = 32 },
    { phase = 1, name = "Porcelain Port-O-Hive", cat = "Container", slot = "Container",  cost = 250000000,     minBees = 33,
      mats = { Glitter=3, SoftWax=3, MoonCharm=10 } },

    -- Phase 2: Blue Core
    { phase = 2, name = "Bubble Mask",           cat = "Accessory", slot = "Hat",        cost = 100000000,     minBees = 34,
      reserveFromBees = 28, mats = { Blueberry = 500, BlueExtract = 50, Oil = 25, Glitter = 15 } },
    { phase = 2, name = "Diamond Mask",          cat = "Accessory", slot = "Hat",        cost = 5000000000,    minBees = 36,
      isDiamondMask = true, reserveFromBees = 35,
      mats = { BlueExtract = 250, Oil = 150, Glitter = 100, Diamond = 5, ComfortingVial = 1 } },

    -- Phase 3: Blue Guard & Petal Belt (skips Honeycomb Belt directly from Mondo Belt Bag)
    { phase = 3, name = "Cobalt Guard",          cat = "Accessory", slot = "LeftGuard",  cost = 200000000,     minBees = 38,
      reserveFromBees = 35, mats = { BlueExtract = 100, Stinger = 100, Enzymes = 50, Glitter = 25 } },
    { phase = 3, name = "Petal Belt",            cat = "Accessory", slot = "Belt",       cost = 15000000000,   minBees = 40,
      needsSpiritPetal = true, reserveFromBees = 35,
      mats = { SpiritPetal = 1, StarJelly = 25, Glitter = 50, Glue = 100 } },

    -- Phase 4: Crimson Guard & Coco Set
    { phase = 4, name = "Crimson Guard",         cat = "Accessory", slot = "RightGuard", cost = 200000000,     minBees = 40,
      bypassOnLowStingers = true, reserveFromBees = 35,
      mats = { RedExtract = 100, Stinger = 100, Oil = 50, Glitter = 25 } },
    { phase = 4, name = "Coconut Clogs",         cat = "Accessory", slot = "Boots",      cost = 10000000000,   minBees = 40, vial="Refreshing", vialCount=1,
      isCocoGear = true, reserveFromBees = 40,
      mats = { Coconut = 150, TropicalDrink = 50, Glue = 100, Oil = 100 } },
    { phase = 4, name = "Coconut Canister",      cat = "Container", slot = "Container",  cost = 25000000000,   minBees = 40, vial="Refreshing", vialCount=2,
      isCocoGear = true, reserveFromBees = 40,
      mats = { Coconut = 250, TropicalDrink = 150, RedExtract = 150, BlueExtract = 150 } },

    -- Phase 5: Endgame
    { phase = 5, name = "The Supreme Saturator", cat = "Accessory", slot = "Sprinkler",  cost = 55555555555,   minBees = 45,
      minBadgeRank = 5, minBadgeCount = 10, reserveFromBees = 45 },
    { phase = 5, name = "Tide Popper",           cat = "Collector", slot = "Collector",  cost = 2500000000000, minBees = 50, vial="Comforting", vialCount=3,
      minBuckoQuests = 250, reserveFromBees = 50,
      mats = { BlueExtract = 1500, Stinger = 150, TropicalDrink = 150, SwirledWax = 75, SuperSmoothie = 50 } },
}

P.SIDE_SPRINKLERS = {
    { name = "Basic Sprinkler",   cat = "Accessory", slot = "Sprinkler", cost = 1111111,    minBadgeRank = 1, minBadgeCount = 10 },
    { name = "Silver Soakers",    cat = "Accessory", slot = "Sprinkler", cost = 22222222,   minBadgeRank = 2, minBadgeCount = 10 },
    { name = "Golden Gushers",    cat = "Accessory", slot = "Sprinkler", cost = 333333333,  minBadgeRank = 3, minBadgeCount = 10 },
    { name = "Diamond Drenchers", cat = "Accessory", slot = "Sprinkler", cost = 4444444444, minBadgeRank = 4, minBadgeCount = 10 },
}

P.DIAMOND_LOCK = { ComfortingVial = 1, Honey = 5000000000, BlueExtract = 250, Oil = 150, Glitter = 100 }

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
    SoftWax       = { disp = "Soft Wax",       heavy = false, mats = { Honeysuckle=5, Oil=1, Enzymes=1, RoyalJelly=10 } },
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
    ComfortingVial = { "ComfortingVial", "Comforting Vial", "ComfortingVials" },
    Honeysuckle = { "Honeysuckle", "Honeysuckles" },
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
    Ticket = { "Ticket", "Tickets" },
    Tabby = { "TabbyBee", "Tabby", "TabbyEgg", "Tabby Egg", "TabbyBeeEgg", "Tabby Bee Egg" },
    Cobalt = { "CobaltBee", "Cobalt", "CobaltEgg", "Cobalt Egg", "CobaltBeeEgg", "Cobalt Bee Egg" },
    Festive = { "FestiveBee", "Festive", "FestiveEgg", "Festive Egg", "FestiveBeeEgg", "Festive Bee Egg" },
    Vicious = { "ViciousBee", "Vicious", "ViciousEgg", "Vicious Egg", "ViciousBeeEgg", "Vicious Bee Egg" },
    TabbyBeeJelly = { "TabbyBeeJelly", "Tabby Bee Jelly" },
    CobaltBeeJelly = { "CobaltBeeJelly", "Cobalt Bee Jelly" },
    FestiveBeeJelly = { "FestiveBeeJelly", "Festive Bee Jelly" },
    ViciousBeeJelly = { "ViciousBeeJelly", "Vicious Bee Jelly" },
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
function P.normStr(s) return (string.gsub(string.lower(tostring(s or "")), "%s+", "")) end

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

-- All callers use protected calls. Reject stale coroutines after any yield.
function P.callRemote(remote, ...)
    if not P.ready() or not remote or not remote.Parent then return nil end
    local action, payload = ...
    if action == "Purchase" and (type(payload) ~= "table"
        or P.isBlacklisted(payload.Type) or P.isBlacklisted(payload.Category) or P.SKIP_GUARD[P.normStr(payload.Type)]) then return nil end
    if remote:IsA("RemoteFunction") then
        local reply = remote:InvokeServer(...)
        if P.ready() and remote.Parent then return reply end
        return nil
    end
    if remote:IsA("RemoteEvent") then remote:FireServer(...) end
    return nil
end

function P.actionReady() return P.ready() and (os.clock() - P.ST.lastActionAt) >= P.CFG.ACTION_COOLDOWN end
function P.markAction()
    P.ST.lastActionAt = os.clock()
    P.ST.actionSeq = (P.ST.actionSeq or 0) + 1
end
function P.isBackedOff(key) return os.clock() < (P.ST.backoffUntil[key] or 0) end
function P.recordSuccess(key) P.ST.fails[key] = nil; P.ST.backoffUntil[key] = nil end

function P.recordFail(key, forceSec)
    P.ST.lastFailKey=key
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

function P.fullHoney(n)
    local digits=string.format("%.0f",math.floor(n))
    return (digits:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end

function P.showHoney(value)
    local st=P.ST
    local label=st.honeyLabel
    if not label or not label.Parent or st.hudCollapsed or st.drawnHoney==value then return end
    label.Text=value and ("Honey  "..P.fullHoney(value)) or "Honey  --"
    st.drawnHoney=value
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

        local frame = Instance.new("Frame")
        frame.Name = "Bar"
        frame.AnchorPoint = Vector2.new(1,0)
        frame.Position = UDim2.new(1,-8,0,P.CFG.HUD_Y_OFFSET)
        frame.Size = UDim2.new(1,-16,0,22)
        frame.BackgroundColor3 = Color3.fromRGB(15,23,36)
        frame.BorderSizePixel = 0
        frame.Parent = gui
        local limit = Instance.new("UISizeConstraint")
        limit.MaxSize = Vector2.new(326,22)
        limit.Parent = frame
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0,7)
        corner.Parent = frame

        local lbl = Instance.new("TextButton")
        lbl.Name = "Txt"
        lbl.BackgroundTransparency = 1
        lbl.AutoButtonColor = false
        lbl.Size = UDim2.new(1,-42,1,0)
        lbl.Font = Enum.Font.SourceSansSemibold
        lbl.TextSize = 14
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.TextColor3 = Color3.fromRGB(240,245,255)
        lbl.Text = "Starting..."
        lbl.Parent = frame
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0,63)
        pad.Parent = lbl

        local badge = Instance.new("TextLabel")
        badge.Name = "Page"
        badge.Active = false
        badge.Position = UDim2.new(0,3,0,3)
        badge.Size = UDim2.new(0,53,0,16)
        badge.BackgroundColor3 = Color3.fromRGB(255,199,83)
        badge.BorderSizePixel = 0
        badge.TextColor3 = Color3.fromRGB(15,23,36)
        badge.Font = Enum.Font.GothamBold
        badge.TextSize = 10
        badge.Text = "PROG"
        badge.Parent = frame
        local tagCorner = Instance.new("UICorner")
        tagCorner.CornerRadius = UDim.new(0,4)
        tagCorner.Parent = badge

        local btn = Instance.new("TextButton")
        btn.Name = "ToggleMin"
        btn.AnchorPoint = Vector2.new(1,0.5)
        btn.Position = UDim2.new(1,-3,0.5,0)
        btn.Size = UDim2.new(0,36,0,16)
        btn.BackgroundColor3 = Color3.fromRGB(40,55,77)
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 15
        btn.TextColor3 = Color3.fromRGB(255,199,83)
        btn.Text = "−"
        btn.AutoButtonColor = false
        btn.Parent = frame
        local bCorner = Instance.new("UICorner")
        bCorner.CornerRadius = UDim.new(0,4)
        bCorner.Parent = btn

        pcall(function()
            btn.Activated:Connect(function()
                if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end
                P.ST.hudCollapsed = not P.ST.hudCollapsed
                pcall(P.refreshHUDVisual)
            end)
        end)

        pcall(function()
            lbl.Activated:Connect(function()
                if env.BSS_CUSTOM_PROG_GEN ~= MY_GEN then return end
                if P.ST.hudCollapsed then return end
                P.ST.view = ((P.ST.view or 0)+1)%6
                pcall(P.refreshHUDVisual)
            end)
        end)
        -- Screen-space balance clear of the top-left menu and right settings button.
        local honey=Instance.new("TextLabel")
        honey.Name="HoneyBalance"
        honey.AnchorPoint=Vector2.new(1,0)
        honey.Position=UDim2.new(1,-74,0,P.CFG.HUD_Y_OFFSET-27)
        honey.Size=UDim2.new(0,184,0,22)
        honey.BackgroundColor3=frame.BackgroundColor3
        honey.BorderSizePixel=0
        honey.TextColor3=badge.BackgroundColor3
        honey.Font=Enum.Font.SourceSansSemibold
        honey.TextSize=14
        honey.Text="Honey  --"
        honey.Visible=not P.ST.hudCollapsed
        honey.Parent=gui
        local hc=Instance.new("UICorner")
        hc.CornerRadius=UDim.new(0,7)
        hc.Parent=honey
        P.ST.honeyLabel,P.ST.drawnHoney=honey,nil
        P.showHoney(P.readLocal("Honey"))
        P.ST.hudBadge = badge
        P.ST.drawnPage,P.ST.drawnText,P.ST.drawnMini,P.ST.drawnWarn=nil,nil,nil,nil
        P.ST.hudFrame = frame
        P.ST.hudBtn = btn
        P.ST.hudLabel = lbl
        P.refreshHUDVisual()
    end)
end

P.hudPages = {"PROG","ETA","JELLY","WATCH","BLEND","GUARD"}
function P.refreshHUDVisual()
    local st=P.ST
    local mini=st.hudCollapsed
    local page=mini and 0 or (st.view or 0)
    local warning=st.blocked==true
    local text=""
    if not mini then
        if page==1 then text=st.eta or "Waiting..."
        elseif page==2 then text=st.rjStatus or "Waiting for hive"
        elseif page==3 then text=st.watchText or "Waiting for progress"
        elseif page==4 then text=st.blendText or "Waiting for Blender"
        elseif page==5 then text=st.guardText or "Waiting for guard data"
        else text=st.lastHudText or "Starting..." end
    end
    if st.drawnPage==page and st.drawnMini==mini and st.drawnText==text and st.drawnWarn==warning then return end
    local frame,lbl,btn,badge=st.hudFrame,st.hudLabel,st.hudBtn,st.hudBadge
    if not (frame and frame.Parent and lbl and lbl.Parent and btn and btn.Parent and badge and badge.Parent) then return end
    if st.drawnMini~=mini then
        frame.Size=mini and UDim2.new(0,98,0,22) or UDim2.new(1,-16,0,22)
        lbl.Visible=not mini
        if st.honeyLabel and st.honeyLabel.Parent then
            st.honeyLabel.Visible=not mini
            if not mini then P.showHoney(P.readLocal("Honey")) end
        end
        btn.Text=mini and "+" or "−"
    end
    if st.drawnWarn~=warning then
        badge.BackgroundColor3=warning and Color3.fromRGB(255,132,124) or Color3.fromRGB(255,199,83)
    end
    if st.drawnPage~=page or st.drawnWarn~=warning then
        badge.Text=(warning and "! " or "")..P.hudPages[page+1]
    end
    if not mini and (st.drawnText~=text or st.drawnPage~=page or st.drawnMini) then
        if page==4 and text:sub(1,8)=="Blend | " then lbl.Text=text:sub(9)
        else lbl.Text=text end
    end
    st.drawnPage,st.drawnMini,st.drawnText,st.drawnWarn=page,mini,text,warning
end

function P.setHUD(text, force)
    P.ST.lastHudText = tostring(text or "")
    local lbl = P.ST.hudLabel
    if not lbl then return end
    local now = os.clock()
    if force or (now - P.ST.lastHudAt) >= P.CFG.HUD_REFRESH_INTERVAL then
        P.ST.lastHudAt = now
        pcall(P.refreshHUDVisual)
    end
end

--====================================================================
-- 3. STATS, OWNED GEAR & DIFF-CACHED HIVE READER (ZERO MOVEMENT)
--====================================================================
function P.readLocal(name)
    local obj = P.child(P.child(LP,"CoreStats"),name)
    if not obj then return nil end
    local ok, n = pcall(function() return obj.Value end)
    if ok and type(n) == "number" and n >= 0 and n < math.huge then return n end
    return nil
end

function P.getHoney(stats)
    return P.readLocal("Honey") or (type(stats) == "table" and tonumber(stats.Honey)) or 0
end

function P.getPollenAndCap()
    local pol, cap = P.readLocal("Pollen"), P.readLocal("Capacity")
    if not pol or not cap or cap <= 1 then return nil,nil end
    return pol,cap
end

function P.clearCycle()
    local st = P.ST
    st.sawFullBag, st.sawDrain, st.pollenZeroAt, st.lastPollen = false,false,0,nil
end

function P.updatePollenTracker()
    local st, now = P.ST, os.clock()
    local pol, cap = P.getPollenAndCap()
    local char = LP.Character
    if not pol or not char or not P.ready() then
        P.clearCycle()
        return nil,nil
    end
    local wall=os.time()
    if st.cycleChar ~= char or (st.polledAt and (now<st.polledAt or now-st.polledAt>P.CFG.IDLE_CYCLE_INTERVAL))
        or (st.pollenWall and (wall<st.pollenWall or wall-st.pollenWall>P.CFG.IDLE_CYCLE_INTERVAL+1)) then
        P.clearCycle()
    end
    st.cycleChar, st.polledAt, st.pollenWall = char, now, wall
    if pol >= math.max(50, cap * 0.75) then
        if not st.sawFullBag or st.sawDrain then st.hiveAttempts,st.awaitHiveConfirm = 0,false end
        st.sawFullBag, st.sawDrain = true,false
    elseif st.sawFullBag and st.lastPollen and pol < st.lastPollen then
        local ok, near = pcall(P.isNearHive,st.lastHiveRef)
        if ok and near and st.lastHiveRef then
            st.sawDrain = true
        elseif pol <= 1 then
            P.clearCycle()
        end
    elseif st.sawDrain and st.lastPollen and pol > st.lastPollen and pol > 1 then
        P.clearCycle()
    end
    if pol > 1 then st.pollenZeroAt = 0
    elseif st.pollenZeroAt == 0 then st.pollenZeroAt = now end
    st.lastPollen = pol
    return pol,cap
end

function P.isSafeHiveWindow(filledBees)
    if not P.ready() or type(filledBees) ~= "number" or filledBees < 0 then return false end
    local pol = P.updatePollenTracker()
    if filledBees == 0 then
        return P.ST.firstHatchSent == nil or os.clock() - (P.ST.firstHatchSent or 0) >= 10
    end
    if P.ST.awaitHiveConfirm or (P.ST.hiveAttempts or 0) >= math.min(2,P.CFG.HIVE_BURST_MAX) then return false end
    if not pol or pol > 1 or not P.ST.sawFullBag or not P.ST.sawDrain then return false end
    return P.ST.pollenZeroAt > 0 and os.clock() >= P.ST.pollenZeroAt + 0.5
end

-- Safety checks and cooldowns use canonical identities. Only the wire key varies.
function P.eventEggKey(eggs,name)
    if type(eggs)~="table" or not P.EVENT_HATCH_EGGS[name] or not P.ALLOWED_HATCH_EGGS[name] then return nil end
    for _,alias in ipairs(P.ITEM_ALIASES[name] or {}) do
        if (tonumber(eggs[alias]) or 0)>0 then return alias end
    end
    return nil
end

function P.readyEventEggs(eggs,info)
    local queue={}
    if P.CFG.AUTO_EVENT_BEES then
        for _,name in ipairs(P.EVENT_HATCH_ORDER) do
            if not info.ownedBees[name] and not P.isBackedOff("Hatch"..name)
                and P.eventEggKey(eggs,name) then queue[#queue+1]=name end
        end
    end
    return queue
end

-- Resolve a positive material alias even when the canonical key is zero.
-- Do not add counters together or change egg identity / ticket precedence.
P.blendMaterials={}
for key,recipe in pairs(P.RECIPES) do
    P.blendMaterials[key]=true
    for ingredient in pairs(recipe.mats) do P.blendMaterials[ingredient]=true end
end

function P.getItemCount(eggs, name)
    if type(eggs) ~= "table" or not name then return 0 end
    if P.EVENT_HATCH_EGGS[name] then
        local key=P.eventEggKey(eggs,name)
        if key then return tonumber(eggs[key]) end
    end
    -- A zero canonical counter can coexist with a populated alias.
    if name=="RoyalJelly" or name=="ComfortingVial" or (type(name)=="string" and name:match("BeeJelly$")) then
        local best=tonumber(eggs[name]) or 0
        for _,key in ipairs(P.ITEM_ALIASES[name] or {}) do best=math.max(best,tonumber(eggs[key]) or 0) end
        if best>0 then return best end
    end
    local direct = tonumber(eggs[name])
    if direct and (direct~=0 or not P.blendMaterials[name]) then return direct end
    local aliases = P.ITEM_ALIASES[name]
    if aliases then
        for _, ak in ipairs(aliases) do
            local av = tonumber(eggs[ak])
            if av and (av~=0 or not P.blendMaterials[name]) then return av end
        end
    end
    if direct==0 then return 0 end
    local target = P.normStr(name)
    -- Build the fallback index lazily, once per read-only planning pass.
    -- Preserve exact-key and alias precedence, including the first normalized match.
    local plan = P.ST.gearPlan
    if plan and plan.stats.Eggs == eggs then
        local index = plan.itemIndex
        if not index then
            index = {}
            local order = 0
            for key, value in pairs(eggs) do
                local normalized = P.normStr(key)
                if not index[normalized] then
                    order = order + 1
                    index[normalized], index[order] = order, tonumber(value) or 0
                end
            end
            plan.itemIndex = index
        end
        local hit = index[target]
        if aliases then
            for _, alias in ipairs(aliases) do
                local other = index[P.normStr(alias)]
                if other and (not hit or other < hit) then hit = other end
            end
        end
        return hit and index[hit] or 0
    end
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

-- Only static tier names persist. No live character, inventory or hive data here.
P.tierNames = {}
for slot, tiers in pairs(P.TIERS) do
    local lookup = {}
    for name in pairs(tiers) do
        local key = string.gsub(string.lower(name), "[^%w]", "")
        lookup[key] = lookup[key] or name
    end
    P.tierNames[slot] = lookup
end

function P.getCurrentlyEquippedInSlot(stats, slot)
    local tierMap = P.TIERS[slot]
    if not tierMap then return 0, nil end
    local best, bestName = 0, nil
    local function chk(n)
        if type(n) ~= "string" then return end
        local r = tierMap[n]
        if not r then
            local name = P.tierNames[slot][string.gsub(string.lower(n), "[^%w]", "")]
            if name then r, n = tierMap[name], name end
        end
        if r and r > best then best, bestName = r, n end
    end
    local function scanTbl(tbl)
        if type(tbl) ~= "table" then return end
        chk(tbl[slot])
        for k, v in pairs(tbl) do
            if type(v) == "string" then chk(v)
            elseif v == true or (type(v) == "number" and v > 0) then chk(k) end
        end
    end
    if type(stats) == "table" then
        if slot == "Collector" then chk(stats.EquippedCollector); chk(stats.Collector)
        elseif slot == "Container" then chk(stats.EquippedBackpack); chk(stats.EquippedContainer); chk(stats.Backpack); chk(stats.Container)
        elseif slot == "Parachute" then chk(stats.EquippedParachute); chk(stats.Parachute); chk(stats.Glider); scanTbl(stats.EquippedParachutes)
        elseif slot == "Sprinkler" then chk(stats.EquippedSprinkler); chk(stats.Sprinkler); scanTbl(stats.EquippedSprinklers)
        else
            if slot=="LeftGuard" or slot=="RightGuard" then
                chk(stats.LeftGuard); chk(stats.RightGuard); chk(stats.EquippedLeftGuard); chk(stats.EquippedRightGuard)
            end
            if slot=="Hat" or slot=="Belt" or slot=="Boots" then
                chk(stats[slot]); chk(stats["Equipped"..slot])
            end
            scanTbl(stats.EquippedAccessories)
            if type(stats.EquippedAccessories)=="table" then
                for _,group in pairs(stats.EquippedAccessories) do
                    if type(group)=="table" then scanTbl(group) end
                end
            end
        end
    end
    local char = LP.Character
    if char then for _, ch in ipairs(char:GetChildren()) do chk(ch.Name) end end
    if slot == "Collector" then
        local bp = LP:FindFirstChild("Backpack")
        if bp then for _, ch in ipairs(bp:GetChildren()) do chk(ch.Name) end end
    end
    return best, bestName
end

function P.getEquippedRankInSlot(stats, slot)
    local tierMap = P.TIERS[slot]
    if not tierMap then return 0 end
    local best = 0
    local function chk(n)
        if type(n) ~= "string" then return end
        local name = tierMap[n] and n or P.tierNames[slot][string.gsub(string.lower(n),"[^%w]","")]
        if name and tierMap[name] > best then best = tierMap[name] end
    end
    if type(stats) == "table" then
        if slot=="LeftGuard" or slot=="RightGuard" then
            chk(stats.LeftGuard); chk(stats.RightGuard); chk(stats.EquippedLeftGuard); chk(stats.EquippedRightGuard)
        end
        if slot=="Hat" or slot=="Belt" or slot=="Boots" then
            chk(stats[slot]); chk(stats["Equipped"..slot])
        end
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

-- Scope results to a single non-yielding plan. Verification and purchases always read live.
function P.hasOwned(stats, itemName, slot)
    local plan = P.ST.gearPlan
    if not plan or stats ~= plan.stats then return P.readOwned(stats,itemName,slot) end
    local byName = plan[slot or false]
    if not byName then
        byName = {}
        plan[slot or false] = byName
    end
    if byName[itemName] == nil then byName[itemName] = P.readOwned(stats,itemName,slot) end
    return byName[itemName]
end

function P.readOwned(stats, itemName, slot)
    if P.ST.sessionOwned[itemName] then return true end
    if slot=="LeftGuard" or slot=="RightGuard" then
        local tiers=P.TIERS[slot]
        for name,rank in pairs(tiers) do
            if P.ST.sessionOwned[name] and rank>(tiers[itemName] or math.huge) then return true end
        end
    end
    if type(stats) ~= "table" then return false end
    if not slot and (P.TIERS.LeftGuard[itemName] or P.TIERS.RightGuard[itemName]) then
        for _,key in ipairs({"LeftGuard","RightGuard","EquippedLeftGuard","EquippedRightGuard"}) do
            if type(stats[key])=="string" and P.normStr(stats[key])==P.normStr(itemName) then return true end
        end
    end
    -- The inventory and the active outfit may encode a slot as {Gear={Belt="PetalBelt"}}.
    -- Only accept explicit item names in known slots, never an inferred upgrade for exact ownership.
    local accessory=P.TIERS.Belt[itemName] and "Belt" or P.TIERS.Hat[itemName] and "Hat"
        or P.TIERS.Boots[itemName] and "Boots"
    local wanted=accessory and P.normStr(itemName)
    if accessory and ((type(stats[accessory])=="string" and P.normStr(stats[accessory])==wanted)
        or (type(stats["Equipped"..accessory])=="string" and P.normStr(stats["Equipped"..accessory])==wanted)) then
        return true
    end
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
        if tr then
            local plan = P.ST.gearPlan
            local ranks = plan and plan.stats == stats and plan.ranks
            local rank = ranks and ranks[slot]
            if not rank then
                rank = P.getEquippedRankInSlot(stats, slot)
                if ranks then ranks[slot] = rank end
            end
            if rank > tr or ((slot=="LeftGuard" or slot=="RightGuard" or slot=="Parachute") and rank==tr) then return true end
            if rank==tr and (slot=="Collector" or slot=="Container") then
                local equipped=slot=="Collector" and (stats.EquippedCollector or stats.Collector)
                    or (slot=="Container" and (stats.EquippedBackpack or stats.Backpack or stats.EquippedContainer or stats.Container))
                if type(equipped)=="string" and P.normStr(equipped)==P.normStr(itemName) then return true end
            end
        end
    end

    local function truthy(v) return v == true or (type(v) == "number" and v > 0) end
    for _, bk in ipairs(P.EQUIP_BUCKETS) do
        local tbl = stats[bk]
        if type(tbl) == "table" then
            if truthy(tbl[itemName]) or truthy(tbl[noSpace]) or (altName and (truthy(tbl[altName]) or truthy(tbl[altNS]))) then
                return true
            end
            local outfit=accessory and (bk=="EquippedAccessories" or bk=="OwnedAccessories" or bk=="Accessories")
            if outfit and type(tbl[accessory])=="string" and P.normStr(tbl[accessory])==wanted then return true end
            for _, v in pairs(tbl) do
                if v == itemName or v == noSpace or (altName and (v == altName or v == altNS)) then return true
                elseif type(v) == "table" then
                    if outfit and type(v[accessory])=="string" and P.normStr(v[accessory])==wanted then return true end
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
    for _, k in ipairs({ "MaxBees", "HiveSlots", "MaxHiveSlots", "MaxSlots", "HiveSlotCount" }) do
        local v = tonumber(stats[k])
        if v and v >= 25 and v <= 50 and v%1==0 and v >= (filledHint or 0) then return v end
    end
    local uc = tonumber(stats.UnlockedCells)
    if uc and uc>=0 and uc<=50 and uc%1==0 then
        if uc==25 and (filledHint or 0)>25 then return 50 end
        local total=uc<25 and 25+uc or uc
        if total >= (filledHint or 0) then return total end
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
    local direct = (cellName and grid[cellName]) or grid["C" .. x .. "," .. y]
    if direct then return direct end
    local flat = grid[(y - 1) * 5 + x]
    if type(flat) == "table" and (flat[1] or flat.y1 or flat.Y1) then return nil end
    return flat
end

-- Diff-cached Gifted Detector with 60s TTL + live bypass before RJ (100% protects newly Gifted Basic Bees!)
function P.isBasicCellGifted(cellKey, sEntry, cell, rawCt, bypassCache)
    if tostring(rawCt or ""):lower():find("gifted", 1, true) then return true end
    if type(sEntry) == "string" and sEntry:lower():find("gifted", 1, true) then return true end
    if type(sEntry) == "table" then
        if sEntry.G == true or sEntry.Gifted == true or sEntry.gifted == true
            or (tonumber(sEntry.gifted) or 0) > 0 or sEntry.isGifted == true
            or P.normStr(sEntry.Gifted) == "true" or P.normStr(sEntry.IsGifted) == "true"
            or sEntry.IsGifted == true or (tonumber(sEntry.IsGifted) or 0) > 0
            or (tonumber(sEntry.G) or 0) > 0 or (tonumber(sEntry.Gifted) or 0) > 0 then
            return true
        end
        local ts = tostring(sEntry.T or sEntry.t or sEntry.Type or sEntry.BeeType or sEntry.CellType or ""):lower()
        if ts:find("gifted", 1, true) then return true end
    end

    if cell then
        for _,k in ipairs({"Gifted","IsGifted","gifted","isGifted","G"}) do
            if not P.clearMarker(cell:GetAttribute(k)) then return true end
            local marker=cell:FindFirstChild(k)
            if marker and marker:IsA("ValueBase") and not P.clearMarker(marker.Value) then return true end
        end
    end
    local nowClk = os.clock()
    local cached = (not bypassCache) and cellKey and P.ST.giftedCache[cellKey]
    if cached and cached.rawCt == rawCt and cached.cell == cell and nowClk - (cached.at or 0) < 60 then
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
                    if ((dn=="gifted" or dn=="isgifted") and d:IsA("ValueBase") and not P.clearMarker(d.Value))
                        or (d:IsA("SurfaceGui") and d.Enabled)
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

-- Neither inventory planning nor final dispatch may infer Basic from a missing live type.
function P.basicType(raw)
    if type(raw) ~= "string" then return false end
    local s = raw:lower():match("^%s*(.-)%s*$")
    return s == "basic" or s:match("^basic%s*bee$") ~= nil
end

function P.clearMarker(v)
    return v == nil or v == false or v == 0 or v == "0"
        or (type(v) == "string" and v:lower() == "false")
end

function P.emptyStatsOK(entry)
    if entry == nil or entry == false then return true end
    if type(entry) == "string" then return entry == "" or entry == "Empty" or entry == "None" end
    if type(entry) ~= "table" then return false end
    for _,k in ipairs({"T","t","Type","BeeType","CellType"}) do
        local v=entry[k]
        if v ~= nil and v ~= "" and v ~= "Empty" and v ~= "None" then return false end
    end
    for _,k in ipairs({"Gifted","IsGifted","gifted","isGifted","G"}) do
        if not P.clearMarker(entry[k]) then return false end
    end
    return true
end

function P.basicStatsOK(entry)
    if entry == nil then return true end -- Some snapshots expose only the live cell.
    if type(entry) == "string" then return P.basicType(entry) end
    if type(entry) ~= "table" then return false end
    for _,k in ipairs({"T","t","Type","BeeType","CellType"}) do
        if entry[k] ~= nil and not P.basicType(entry[k]) then return false end
    end
    for _,k in ipairs({"Gifted","IsGifted","gifted","isGifted","G"}) do
        local v = entry[k]
        if not P.clearMarker(v) then return false end
    end
    return true
end

function P.canRollBasic(count, stock, guardNeed)
    return P.CFG.AUTO_RJ_BASIC_BEES and count >= 1 and type(stock) == "number"
        and stock >= 1 and stock % 1 == 0 and stock > (guardNeed or 0)
end

-- Both independent ownership signals must agree when present.
function P.ownsHive(hive)
    if not hive or not hive.Parent then return false end
    local ref = LP:FindFirstChild("Honeycomb")
    local owner = hive:FindFirstChild("Owner")
    local linked = ref and ref:IsA("ObjectValue") and ref.Value
    if linked and linked ~= hive then return false end
    if owner and owner.Value ~= LP and tostring(owner.Value) ~= LP.Name
        and tostring(owner.Value) ~= tostring(LP.UserId) then return false end
    return linked == hive or owner ~= nil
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
                if owner and P.ownsHive(h) then
                    hive = h
                    break
                end
            end
        end
    end
    if not P.ownsHive(hive) then return nil end
    local cellsFolder = hive:FindFirstChild("Cells")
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
        eggInventory=stats and stats.Eggs,
        emptyCell = nil, emptyCells = {}, ungiftedBasicCells = {}, protectedBasic=0, coolingBasic=0,
        eventOverwriteCells = {}, ownedBees = {}, rjLeft = P.getItemCount(stats and stats.Eggs,"RoyalJelly"),
        speedBees = 0, hasVicious = false, viciousLevel = 0, viciousCell = nil,
        minBeeLevel = 999, lowestCell = nil,
    }
    local visUnlocked, seenCells = 0, {}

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
                if seenCells[cKey] or x%1~=0 or y%1~=0 or x<1 or x>5 or y<1 or y>10 then return nil end
                seenCells[cKey] = true
                if isFilled then
                    info.filledBees = info.filledBees + 1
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
                    if beeName ~= "" then info.ownedBees[beeName] = true end
                    local basic = P.basicType(rawCt) and P.basicStatsOK(sEntry)
                    if basic then beeName = "Basic" end
                    local gifted = basic and P.isBasicCellGifted(cKey, sEntry, cell, rawCt) or false
                    local rec = { x = x, y = y, beeType = beeName, level = lvl, levelKnown = lvlKnown, gifted = gifted, cellObj = cell }

                    if P.SPEED_BEES[beeName] then info.speedBees = info.speedBees + 1 end
                    if beeName=="Basic" and (not basic or gifted) then
                        info.protectedBasic=info.protectedBasic+1
                    elseif basic and (P.ST.rjSkipCells[cKey] or 0)>nowClk then
                        info.coolingBasic=info.coolingBasic+1
                    end
                    if basic and not gifted and (P.ST.rjSkipCells[cKey] or 0) <= nowClk then
                        rec.basicVerified, rec.statsEntry = true, sEntry
                        info.ungiftedBasicCells[#info.ungiftedBasicCells + 1] = rec
                        if (P.ST.invalidEmptyCells[cKey] or 0) <= nowClk then
                            info.eventOverwriteCells[#info.eventOverwriteCells + 1] = rec
                        end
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
                        local entry = P.readStatsCell(stats,x,y,cell.Name)
                        if (P.ST.invalidEmptyCells[cKey] or 0) <= nowClk and P.emptyStatsOK(entry) then
                            info.emptyCells[#info.emptyCells + 1] = { x=x, y=y, cellObj=cell, emptyVerified=true, statsEntry=entry }
                        end
                    end
                end
            end
        end
    end

    info.totalSlots = math.min(50, math.max(25, serverMax and math.max(info.filledBees, serverMax) or math.max(info.filledBees, visUnlocked)))
    -- Do not invent targets for locked, absent or partially replicated cells.
    local function byRowCol(a, b) return (a.y == b.y) and (a.x < b.x) or (a.y < b.y) end
    if info.filledBees < info.totalSlots and #info.emptyCells > 0 then
        table.sort(info.emptyCells, byRowCol)
        info.emptyCell = info.emptyCells[1]
    end
    if #info.ungiftedBasicCells > 1 then table.sort(info.ungiftedBasicCells, byRowCol) end
    if #info.eventOverwriteCells > 1 then table.sort(info.eventOverwriteCells, byRowCol) end
    if info.minBeeLevel == 999 then info.minBeeLevel = 1 end
    if quickFilled ~= info.filledBees or quickFilled > 50 or (quickFilled == 0 and visUnlocked < 25) then return nil end
    -- A partially replicated hive must not unlock obsolete starter guards.
    info.guardCountIncomplete = visUnlocked < 25
    if P.ST.lastHiveRef ~= hive then
        P.clearCycle()
        P.ST.firstHatchSent = nil
    end
    if info.filledBees > 0 then
        P.ST.firstHatchSent = nil
    end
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
    local dy=hrp.Position.Y-hPos.Y
    return math.sqrt(dx * dx + dz * dz + dy * dy)
end

function P.nearHiveChecked(hiveOrInfo)
    local hive = (type(hiveOrInfo) == "table" and hiveOrInfo.hive) or hiveOrInfo or P.ST.lastHiveRef
    return P.getDistToHive(hive) <= P.CFG.HIVE_PROXIMITY_STUDS
end

function P.isNearHive(hiveOrInfo)
    local ok, near = pcall(P.nearHiveChecked,hiveOrInfo)
    return ok and near == true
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

function P.eggTier(stats, filledBees)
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
    return bought
end

function P.getBasicEggCost(stats, filledBees)
    local bought = P.eggTier(stats,filledBees)
    if P.ST.dynamicEggBees ~= bought then
        P.ST.dynamicEggBees, P.ST.dynamicEggCost = bought, 0
    end
    local base = (bought >= 29) and 10000000 or (P.BASIC_EGG_COSTS[bought] or 1000)
    return math.min(10000000, math.max(base, P.ST.dynamicEggCost or 0))
end

-- Read-only funding ETA. No spending authorization or live hive decisions use this.
function P.forecast(stats,info,cap,honey,reserve,free)
    local bees=info.filledBees
    local slots=math.max(25,info.totalSlots or bees)
    local cash=honey-(reserve or 0)
    local bought=P.eggTier(stats,bees)
    local rate=tonumber(BUS.honeyPerHr) or 0
    local total,labels=0,{}
    local nextBee=bees+1
    local goals=cap<40 and {cap,40,45,50} or {35,40,45,50}
    for _,target in ipairs(goals) do
        local value="ok"
        if bees<target then
            while nextBee<=target do
                if nextBee>slots then total=total+P.getSlotCost(nextBee) end
                if free>0 then
                    free=free-1
                else
                    local price=P.BASIC_EGG_COSTS[bought] or 10000000
                    if bought==P.ST.dynamicEggBees then price=math.max(price,P.ST.dynamicEggCost or 0) end
                    total=total+math.min(10000000,price)
                    bought=bought+1
                end
                nextBee=nextBee+1
            end
            local deficit=total>0 and math.max(0,total-cash) or 0
            if deficit==0 then value="0m"
            elseif rate<=0 then value="--"
            else
                local minutes=math.ceil(60*deficit/rate)
                if minutes<60 then value=minutes.."m"
                elseif minutes<1440 then value=math.ceil(minutes/60).."h"
                elseif minutes<1440000 then value=math.ceil(minutes/1440).."d"
                else value="999d+" end
            end
            if target>cap then value="lock" end
        end
        labels[#labels+1]=target.."="..value
    end
    return table.concat(labels," ")
end

function P.nextEggTier(cur)
    cur = tonumber(cur) or 1000
    for i = 0, 29 do
        if P.BASIC_EGG_COSTS[i] and P.BASIC_EGG_COSTS[i] > cur then return P.BASIC_EGG_COSTS[i] end
    end
    return 10000000
end

-- Purchase bounds do not affect the use of equipment already owned.
function P.guardRange(g,count,incomplete)
    return count>=g.minBees and (not g.maxBees or (not incomplete
        and math.max(count,P.ST.guardPeak or 0)<=g.maxBees))
end

function P.guardAllowed(name,stats,count,incomplete)
    if type(count)~="number" or count<1 or count>50 or count%1~=0 then return false end
    local key=P.normStr(name)
    for _,g in ipairs(P.GUARDS) do
        if key==P.normStr(g.name) then
            return P.CFG.AUTO_GUARDS and P.guardRange(g,count,incomplete)
        end
    end
    if count<P.GEAR_GATE["Cobalt Guard"] or type(stats)~="table" or not P.hasOwned(stats,"Diamond Mask","Hat") then return false end
    return key=="cobaltguard" or (key=="crimsonguard" and count>=40 and P.hasOwned(stats,"Petal Belt",nil) and P.hasOwned(stats,"Cobalt Guard","LeftGuard"))
end

function P.buyGearRemote(itemEvent, statsEvent, itemName, cat, slot, expectedCost, stats, info, spendFloor)
    if not P.ready() or P.isBlacklisted(itemName) or P.SKIP_GUARD[P.normStr(itemName)] or P.isBackedOff(itemName) or not P.actionReady() then
        return false
    end
    local recipe=P.stingerGear[P.normStr(itemName)]
    if recipe then
        if not info or not stats or type(stats.Eggs)~="table" then return false end
        local keep=P.saveStingers(recipe,stats,stats.Eggs,info) and P.EVENT_VICIOUS.cost or 0
        if P.getItemCount(stats.Eggs,"Stinger")<keep+recipe.mats.Stinger then return false end
    end
    local minimum=P.GEAR_GATE[itemName]
    if minimum and (not info or type(info.filledBees)~="number" or info.filledBees<minimum
        or info.filledBees>50 or info.filledBees%1~=0 or info.guardCountIncomplete) then return false end
    if P.PHASE_ONE[itemName] then
        local gear=P.PHASE_ONE[itemName]
        if not info or type(stats)~="table" or type(stats.Eggs)~="table"
            or not P.phaseOneAllowed(stats,info,gear) or expectedCost~=gear.cost
            or slot~=gear.slot or cat~=gear.cat then return false end
    elseif itemName=="Bubble Mask" then
        if type(stats)~="table"
            or P.bubbleDone(stats) then return false end
    elseif itemName=="Diamond Mask" then
        if type(stats)~="table"
            or not P.readOwned(stats,"Bubble Mask",nil) or P.readOwned(stats,"Diamond Mask",nil)
            or cat~="Accessory" or slot~="Hat" or expectedCost~=P.DIAMOND_MASK.cost
            or not P.hasAllMats(P.maskInventory(stats.Eggs),P.DIAMOND_MASK.mats) then return false end
    elseif itemName=="Hiking Boots" or itemName=="Belt Bag" then
        local gear=itemName=="Hiking Boots" and P.PRO_SHOP[1] or P.PRO_SHOP[2]
        if cat~="Accessory" or slot~=gear.slot or expectedCost~=gear.cost
            or not P.proShopEligible(stats,info,gear) then return false end
    elseif itemName==P.PROPELLER.name then
        if not info or slot~="Hat" or expectedCost~=P.PROPELLER.cost
            or not P.hatEligible(stats,info) then return false end
    elseif P.normStr(itemName):sub(-5)=="guard" then
        if not info or not P.guardAllowed(itemName,stats,info.filledBees,info.guardCountIncomplete)
            or P.readOwned(stats,itemName,slot) then return false end
    end
    local beforeHoney = P.getHoney(nil)
    if expectedCost and beforeHoney < expectedCost + (spendFloor or 0) then return false end
    local noSpace = string.gsub(itemName, "%s+", "")
    local attempts = {}

    if itemName=="Diamond Mask" then
        attempts={{Category="Accessory",Type="Diamond Mask"}}
    elseif slot == "Sprinkler" then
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
        attempts = pool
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
    local idx = ((P.ST.payloadCursor[itemName] or 1)-1) % #attempts + 1
    local pl = attempts[idx]
    local lastCat = pl.Category
    P.ST.payloadCursor[itemName] = idx % #attempts + 1
    local ok,res = pcall(P.callRemote,itemEvent,"Purchase",pl)
    local lr = ok and type(res)=="string" and res:lower() or ""
    local locked = lr:find("badge",1,true) or lr:find("quest",1,true) or lr:find("master",1,true)
    local poor = lr:find("not enough",1,true) or lr:find("afford",1,true)
    task.wait(P.CFG.VERIFY_WAIT)
    local okV, fresh = pcall(function() return P.callRemote(statsEvent) end)
    if not P.ready() then return false end
    if okV and type(fresh) == "table" and P.hasOwned(fresh, itemName, slot) then
        if (slot=="LeftGuard" or slot=="RightGuard") and P.readOwned(fresh,itemName,nil) then
            P.ST.sessionOwned[itemName]=true
        end
        if slot == "Sprinkler" and lastCat then P.ST.workingSprinklerCat = lastCat end
        P.ST.payloadCursor[itemName] = nil
        if itemName=="Diamond Mask" then P.ST.maskNote=nil end
        P.ST.progress=nil
        P.recordSuccess(itemName)
        return true
    end
    if (slot == "Sprinkler" or slot == "Parachute") and expectedCost and expectedCost >= 250000 and beforeHoney >= expectedCost then
        local live = P.readLocal("Honey")
        local reported = okV and type(fresh)=="table" and tonumber(fresh.Honey)
        if ok and res==true and live and reported and beforeHoney-live>=expectedCost and beforeHoney-reported>=expectedCost then
            if slot == "Sprinkler" and lastCat then P.ST.workingSprinklerCat = lastCat end
            P.ST.sessionOwned[itemName] = true
            P.ST.progress=nil
            P.recordSuccess(itemName)
            return true
        end
    end
    if itemName=="Diamond Mask" then
        local note=not ok and "Call error" or (res==false and "Rejected") or (poor and "Unaffordable")
            or (locked and "Requirement") or ((not okV or type(fresh)~="table") and "Stats unavailable") or "Not confirmed"
        P.ST.maskNote=note
        P.setHUD("Dia | "..note,true)
    end
    P.recordFail(itemName, locked and P.CFG.BACKOFF_MAX_SEC or (poor and 60 or nil))
    return false
end

-- Parse a single explicit total only. Never concatenate slot, deficit and balance numbers.
function P.quotedCost(reply)
    if type(reply) ~= "string" then return nil end
    local line = reply:lower()
    local raw = line:match("%f[%a]costs?%s*:?%s*(%d[%d,]*)%s+honey%f[%A]")
    if not raw then return nil end
    if raw:find(",",1,true) then
        local head,tail = raw:match("^(%d%d?%d?)(,.*)$")
        if not head or tail:gsub(",%d%d%d","") ~= "" then return nil end
    end
    local amount = tonumber((raw:gsub(",","")))
    if amount and amount>0 and amount<9007199254740992 then return amount end
    return nil
end

function P.canSpend(cost,reserve)
    local live = P.readLocal("Honey")
    return live ~= nil and cost > 0 and live >= cost + math.max(0,reserve or 0)
end

function P.buyHiveSlotRemote(itemEvent, statsEvent, currentSlots, reserve, snapshot, oldInfo)
    if type(snapshot)~="table" or not oldInfo or not oldInfo.hive or oldInfo.filledBees~=currentSlots
        or oldInfo.totalSlots~=currentSlots or currentSlots>=P.getSlotBracketCap(snapshot) then return false end
    local nextSlot = currentSlots + 1
    if not P.actionReady() or nextSlot>50 or not P.canSpend(P.getSlotCost(nextSlot),reserve) or P.isBackedOff("HiveSlot") then return false end
    -- Only on an affordable candidate. Re-read the server before any irreversible slot spend.
    local started,wall=os.clock(),os.time()
    local okS,freshStats=pcall(P.callRemote,statsEvent)
    if not okS or not P.actionReady() or type(freshStats)~="table" or type(freshStats.Eggs)~="table"
        or os.clock()-started>P.CFG.CYCLE_INTERVAL or math.abs(os.time()-wall)>P.CFG.CYCLE_INTERVAL+1
        or nextSlot>P.getSlotBracketCap(freshStats) then return false end
    local actual=P.getServerMaxSlots(freshStats,currentSlots)
    if actual and actual~=currentSlots then return false end
    local okH,info=pcall(P.analyzeHive,freshStats)
    if not okH or not info or info.hive~=oldInfo.hive or info.totalSlots~=currentSlots
        or info.filledBees~=currentSlots or info.guardCountIncomplete then return false end
    local beforeH=P.readLocal("Honey")
    if not beforeH then return false end
    local budget=math.min(beforeH,tonumber(freshStats.Honey) or beforeH)
    if P.beltPending(freshStats,info.filledBees) then return false end
    local gear,lock,_,keep=P.evaluateLadder(freshStats,freshStats.Eggs,info,budget)
    local floor=math.max(reserve or 0,keep)
    local cost=P.getSlotCost(nextSlot)
    if gear or lock or budget<floor+cost or not P.canSpend(cost,floor) or not P.actionReady()
        or not itemEvent or not itemEvent.Parent or P.isBackedOff("HiveSlot") then return false end
    P.markAction()
    local ok, res = pcall(function()
        return P.callRemote(itemEvent,"Purchase", { Category = "HiveSlot", Type = "Hive Slot", Amount = 1 })
    end)
    if ok and type(res) == "string" and (res:lower():find("not enough", 1, true) or res:lower():find("afford", 1, true)) then
        local d = P.quotedCost(res)
        if d and d > beforeH then P.ST.dynamicSlotCost[nextSlot] = d end
        P.recordFail("HiveSlot", 60)
        return false
    end
    task.wait(P.CFG.VERIFY_WAIT)
    local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
    if okF and type(fresh) == "table" then
        local srvMax = P.getServerMaxSlots(fresh, currentSlots)
        local live = P.readLocal("Honey")
        local price = P.getSlotCost(nextSlot)
        if (srvMax and srvMax > currentSlots) or (not srvMax and live and price>0 and beforeH-live>=price) then
            P.ST.dynamicSlotCost[nextSlot] = nil
            P.recordSuccess("HiveSlot")
            P.setHUD("Bought Hive Slot #" .. nextSlot, true)
            return true
        end
    end
    P.recordFail("HiveSlot")
    return false
end

-- Revalidate the slot, inventory, ladder and available Honey after the cooldown.
function P.chainBasicEgg(itemEvent,statsEvent,oldInfo,remaining,oldReserve)
    while not P.actionReady() do
        if not P.ready() then return false end
        local rem = P.CFG.ACTION_COOLDOWN - (os.clock() - P.ST.lastActionAt)
        task.wait(math.max(0.05, math.min(0.5, rem)))
    end
    if not P.ready() or not P.actionReady() or not itemEvent or not itemEvent.Parent
        or not statsEvent or not statsEvent.Parent then return false end
    local start,wall=os.clock(),os.time()
    local ok, fresh = pcall(P.callRemote,statsEvent)
    if not ok or not P.ready() or type(fresh) ~= "table" or type(fresh.Eggs) ~= "table"
        or os.clock()-start>P.CFG.CYCLE_INTERVAL or math.abs(os.time()-wall)>P.CFG.CYCLE_INTERVAL+1 then return false end
    local eggs = fresh.Eggs
    if P.getItemCount(eggs,"Gold") > 0 or P.getItemCount(eggs,"Silver") > 0
        or P.getItemCount(eggs,"Basic") > 0 then return false end
    local good, info = pcall(P.analyzeHive,fresh)
    if not good or not info or info.hive ~= oldInfo.hive or info.totalSlots ~= oldInfo.totalSlots+1
        or info.guardCountIncomplete or info.filledBees~=oldInfo.filledBees or info.filledBees >= info.totalSlots then return false end
    for _, name in ipairs(P.EVENT_HATCH_ORDER) do
        if not info.ownedBees[name] and not P.isBackedOff("Hatch"..name) and P.eventEggKey(eggs,name) then return false end
    end
    local honey = P.readLocal("Honey")
    if not honey then return false end
    honey = math.min(honey,tonumber(fresh.Honey) or honey)
    local gear, lock, _, reserve = P.evaluateLadder(fresh,eggs,info,honey)
    if gear or lock or info.filledBees >= P.getSlotBracketCap(fresh) then return false end
    local price = P.getBasicEggCost(fresh,info.filledBees)
    if not P.ready() or math.min(remaining,honey-math.max(oldReserve,reserve)) < price then return false end
    return P.buyBasicEggRemote(itemEvent,statsEvent,0,info.filledBees,price,math.max(oldReserve,reserve))
end

function P.buyBasicEggRemote(itemEvent, statsEvent, beforeEggs, filledBees, expectedCost, reserve)
    if not P.actionReady() or P.isBackedOff("BasicEgg") or not P.canSpend(expectedCost or 1000,reserve) then return false end
    local beforeH = P.getHoney(nil)
    P.markAction()
    local ok, res = pcall(function()
        return P.callRemote(itemEvent,"Purchase", { Category = "Eggs", Type = "Basic", Amount = 1 })
    end)
    if ok and type(res) == "string" and (res:lower():find("not enough", 1, true) or res:lower():find("afford", 1, true)) then
        local d = P.quotedCost(res)
        P.ST.dynamicEggCost = (d and d > beforeH and d <= 10000000) and d or P.nextEggTier(math.max(expectedCost or 1000, P.ST.dynamicEggCost or 0))
        P.recordFail("BasicEgg", 20)
        return false
    end
    task.wait(1.5)
    local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
    if okF and type(fresh) == "table" and P.getItemCount(fresh.Eggs, "Basic") > beforeEggs then
        P.ST.dynamicEggCost = 0
        P.recordSuccess("BasicEgg")
        P.ST.pendingHiveWork = true
        P.setHUD("Bought Basic Egg (" .. filledBees .. "B)", true)
        return true
    end
    if okF and type(fresh)=="table" and type(fresh.Eggs)=="table" and P.getHoney(fresh) >= beforeH and (expectedCost or 1000) < 10000000 then
        P.ST.dynamicEggCost = P.nextEggTier(math.max(expectedCost or 1000, P.ST.dynamicEggCost or 0))
    end
    P.recordFail("BasicEgg", 25)
    return false
end

function P.buyRegularTreatsRemote(itemEvent, statsEvent, qty, beforeTreats, spendFloor)
    qty = math.floor(tonumber(qty) or 0)
    if BUS.isReconnecting or qty <= 0 or not P.canSpend(qty*10000,spendFloor) or P.isBackedOff("BuyTreat") or not P.actionReady() then return false end
    P.markAction()
    pcall(function() P.callRemote(itemEvent,"Purchase", { Category = "Eggs", Type = "Treat", Amount = qty }) end)
    task.wait(P.CFG.VERIFY_WAIT)
    local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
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
-- Count dispatches (including fallback), even if verification times out.
function P.allowHiveDispatch(info, cell, item, fallback)
    if not P.ready() or not info or not cell or not info.cellsFolder or not info.hive or not info.hive.Parent
        or info.hive ~= P.ST.lastHiveRef or not P.ownsHive(info.hive) or info.cellsFolder.Parent ~= info.hive
        or info.hive:FindFirstChild("Cells") ~= info.cellsFolder or info.unverifiedSpend
        or not P.isNearHive(info) or not P.isSafeHiveWindow(info.filledBees) then return false end
    local st = P.ST
    if info.filledBees > 0 and (st.hiveAttempts or 0) >= math.min(2,P.CFG.HIVE_BURST_MAX) then return false end
    local hum = P.child(LP.Character,"Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local obj = cell.cellObj or P.child(info.cellsFolder,"C"..cell.x..","..cell.y)
    if not obj or obj ~= cell.cellObj or obj.Parent ~= info.cellsFolder
        or info.cellsFolder:FindFirstChild(obj.Name) ~= obj then return false end
    local nx,ny = obj.Name:match("(%d+)[,_](%d+)")
    local function matches(name, fromName, expected)
        local child,attr = obj:FindFirstChild(name),obj:GetAttribute(name)
        if child and tonumber(child.Value) ~= expected then return false end
        if attr ~= nil and tonumber(attr) ~= expected then return false end
        if fromName and tonumber(fromName) ~= expected then return false end
        return child ~= nil or attr ~= nil or fromName ~= nil
    end
    if not matches("CellX",nx,cell.x) or not matches("CellY",ny,cell.y) then return false end
    local key = cell.x..","..cell.y
    if info.filledBees == 0 then
        -- A delayed replication may have populated a different cell since the original snapshot.
        for _,candidate in ipairs(info.cellsFolder:GetChildren()) do
            local ct = candidate:FindFirstChild("CellType")
            local v = ct and tostring(ct.Value or "") or ""
            if v~="" and v~="Locked" and v~="None" and v~="Empty" then return false end
        end
    end
    local raw = P.readCellTypeNow(info,cell.x,cell.y,obj)
    if raw == nil then return false end
    local function confirmUngiftedLive(cObj, cRaw)
        if not cell.basicVerified or not P.basicType(cRaw) or not P.basicStatsOK(cell.statsEntry) then return false end
        if P.isBasicCellGifted(key,cell.statsEntry,cObj,cRaw,true) then
            info.giftedRejected = true
            return false
        end
        return true
    end
    if P.ALLOWED_HATCH_EGGS[item] then
        if (P.ST.invalidEmptyCells[key] or 0) > os.clock() then return false end
        if raw == "" or raw == "Empty" then
            if P.EVENT_HATCH_EGGS[item] then
                for _,other in ipairs(info.cellsFolder:GetChildren()) do
                    local ct=other:FindFirstChild("CellType")
                    if ct and P.normalizeBeeName(tostring(ct.Value or ""))==item then return false end
                end
            end
            return cell.emptyVerified == true and info.filledBees < math.min(info.slotCap or info.totalSlots,info.totalSlots)
                and P.emptyStatsOK(cell.statsEntry)
        end
        -- Full hive: the same Basic-only lock applies to Event eggs.
        if P.EVENT_HATCH_EGGS[item] and info.filledBees >= info.totalSlots
            and raw ~= "None" and raw ~= "Locked" and not cell.gifted then
            if cell.beeType == "Basic" and P.basicType(raw) then
                -- An unlocked cell or an egg already hatched since the snapshot cancels replacement.
                if info.guardCountIncomplete or not BUS.hiveBurstActive then return false end
                local filled=0
                for _,current in ipairs(info.cellsFolder:GetChildren()) do
                    local ct=current:FindFirstChild("CellType")
                    if ct then
                        local kind=tostring(ct.Value or "")
                        if kind=="" or kind=="Empty" then return false end
                        if kind~="Locked" and kind~="None" then
                            if P.normalizeBeeName(kind)==item then return false end
                            filled=filled+1
                        end
                    end
                end
                if filled~=info.totalSlots then return false end
                return confirmUngiftedLive(obj, raw)
            end
        end
        return false
    end
    if info.filledBees < 1 or raw == "" or raw == "Empty" or raw == "None" or raw == "Locked" then return false end
    local bee = P.basicType(raw) and "Basic" or P.normalizeBeeName(raw)
    if bee ~= cell.beeType then return false end
    if item == "Treat" then return true end
    if (P.ST.rjSkipCells[key] or 0) > os.clock() then return false end
    if item ~= "RoyalJelly" or fallback or bee ~= "Basic" or cell.gifted or not BUS.hiveBurstActive
        or not P.canRollBasic(info.filledBees, info.rjLeft, info.guardNeed) then return false end
    return confirmUngiftedLive(obj, raw)
end

function P.dispatchHive(remote, info, cell, item, qty, fallback)
    if not remote or not remote.Parent or type(qty)~="number" or qty<1 or qty%1~=0
        or (item~="Treat" and qty~=1) or (item=="Treat" and qty>P.CFG.TREAT_BATCH_MAX) then return false,nil end
    local checked, allowed = pcall(P.allowHiveDispatch,info,cell,item,fallback)
    if not checked or not allowed or info.distanceRejected then return false,nil end
    local wireItem=item
    if P.EVENT_HATCH_EGGS[item] then
        wireItem=P.eventEggKey(info.eggInventory,item)
        if not wireItem or P.isBackedOff("Hatch"..item) then return false,nil end
    end
    P.markAction()
    -- Debit each attempt even if the server reply is lost.
    if item == "RoyalJelly" then
        info.rjLeft = math.max(0,(info.rjLeft or 0)-1)
    end
    local already = BUS.hiveBurstActive
    BUS.hiveBurstActive = true
    if info.filledBees == 0 then
        P.ST.firstHatchSent = os.clock()
    else
        -- Keep the lock across stats refreshes and verifier errors until confirmed or a new bag.
        P.ST.awaitHiveConfirm = true
        P.ST.hiveAttempts = (P.ST.hiveAttempts or 0) + 1
    end
    local ok, res
    if fallback then ok,res = pcall(P.callRemote,remote,cell.x,cell.y,wireItem,qty)
    else ok,res = pcall(P.callRemote,remote,cell.x,cell.y,wireItem,qty,false) end
    if env.BSS_CUSTOM_PROG_GEN == MY_GEN then BUS.hiveBurstActive = already end
    return ok,res
end
function P.useHiveItem(hatchEvent, statsEvent, hiveInfo, cell, itemType, qty, verifyFn, failKey, inBurst)
    if not P.ready() or not (hatchEvent and cell and hiveInfo) or hiveInfo.unverifiedSpend or P.isBackedOff(failKey) then return false end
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

    local previousAttempts, previousFirst = P.ST.hiveAttempts, P.ST.firstHatchSent
    local alternate = P.ALLOWED_HATCH_EGGS[itemType] and P.ST.payloadCursor[failKey]==2
    local ok1, res1 = P.dispatchHive(hatchEvent,hiveInfo,cell,itemType,qty,alternate)
    if not ok1 then
        if previousAttempts~=P.ST.hiveAttempts or previousFirst~=P.ST.firstHatchSent then hiveInfo.unverifiedSpend=true end
        return false
    end
    if ok1 and tooFar(res1) then
        hiveInfo.distanceRejected=true
        return false
    end
    task.wait((itemType == "Treat") and 0.95 or 0.75)
    if not P.ready() then return false end

    local okVerify, msg = verifyFn(false)
    if not P.ready() then return false end
    if okVerify then
        P.ST.awaitHiveConfirm=false
        P.recordSuccess(failKey)
        if msg then P.setHUD(msg, true) end
        return true
    end

    -- A timeout is ambiguous even for Gold and Silver. Check again without a second spend.
    if P.isNearHive(hiveInfo) and P.ready() then
        task.wait((itemType == "Treat") and 1.0 or 0.85)
        if not P.ready() then return false end
        local okVerify2, msg2 = verifyFn(true)
        if not P.ready() then return false end
        if okVerify2 then
            P.ST.awaitHiveConfirm=false
            P.recordSuccess(failKey)
            if msg2 then P.setHUD(msg2, true) end
            return true
        end
    end

    hiveInfo.unverifiedSpend = true -- require a fresh stats snapshot before another hive action
    if P.ALLOWED_HATCH_EGGS[itemType] then P.ST.payloadCursor[failKey]=alternate and 1 or 2 end
    if curBees == 0 then return false end -- firstHatchSent owns the 10s retry
    if P.isNearHive(hiveInfo) then
        local cKey = cell.x .. "," .. cell.y
        if P.ALLOWED_HATCH_EGGS[itemType] then P.ST.invalidEmptyCells[cKey] = os.clock() + 60
        elseif itemType == "RoyalJelly" then P.ST.rjSkipCells[cKey] = os.clock() + 60 end
        P.recordFail(failKey)
    end
    return false
end

function P.hatchEgg(hatchEvent, statsEvent, hiveInfo, targetCell, eggType, beforeBees, inBurst)
    -- Hard safety lock: NEVER hatch Diamond, Mythic, Gifted, Star, or unwhitelisted eggs!
    if not P.ALLOWED_HATCH_EGGS[eggType] or not P.ready() then return false end
    local isEvent = P.EVENT_HATCH_EGGS[eggType] == true
    local preCt = P.readCellTypeNow(hiveInfo, targetCell.x, targetCell.y, targetCell.cellObj)
    local isOverwrite = preCt ~= nil and preCt ~= "" and preCt ~= "Empty" and preCt ~= "Locked" and preCt ~= "None"
    if isOverwrite and not isEvent then return false end
    local tag = (eggType == "Basic") and "" or ("[" .. eggType .. "] ")
    local okHatched = P.useHiveItem(hatchEvent, statsEvent, hiveInfo, targetCell, eggType, 1, function(checkStats)
        local ct = P.readCellTypeNow(hiveInfo, targetCell.x, targetCell.y, targetCell.cellObj)
        if targetCell.cellObj.Parent ~= hiveInfo.cellsFolder or not P.ownsHive(hiveInfo.hive)
            or hiveInfo.cellsFolder:FindFirstChild(targetCell.cellObj.Name) ~= targetCell.cellObj then return false end
        if ct and ct ~= "" and ct ~= "Empty" and ct ~= "Locked" and ct ~= "None" then
            local newName = P.normalizeBeeName(ct)
            if not isOverwrite and (not isEvent or newName == eggType) then
                return true, "Hatched " .. tag .. newName .. " (#" .. (beforeBees + 1) .. ")"
            elseif newName == eggType then
                P.ST.giftedCache[targetCell.x .. "," .. targetCell.y] = nil
                return true, "Hatched " .. eggType .. " Bee!"
            end
        end
        if checkStats then
            local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
            if not okF or not P.ready() or type(fresh) ~= "table" then return false end
            local after = P.analyzeHive(fresh)
            local live = after and after.cellsFolder == hiveInfo.cellsFolder and targetCell.cellObj.Parent == after.cellsFolder
                and P.readCellTypeNow(after,targetCell.x,targetCell.y,targetCell.cellObj)
            if after and after.hive==hiveInfo.hive and P.ready() and live and live~="" and live~="Empty"
                and live~="Locked" and live~="None" and ((not isEvent and not isOverwrite and after.filledBees > beforeBees)
                or (isEvent and P.normalizeBeeName(live)==eggType)) then
                return true, "Hatched " .. (isEvent and (eggType .. " Bee!") or (tag .. "Bee #" .. after.filledBees))
            end
        end
        return false
    end, "Hatch" .. eggType, inBurst)
    if okHatched and isEvent and P.ready() then
        local m = "Hatched " .. eggType .. " Bee!"
        BUS.milestoneMsg = (type(BUS.milestoneMsg) == "string" and #BUS.milestoneMsg > 0) and (BUS.milestoneMsg .. " + " .. m) or m
    end
    return okHatched
end

-- All diagnostics are calculated in the existing stats pass. No remote probes.
function P.describeRJ(info,stock,dist,near,safe,bound,eggFirst)
    local st=P.ST
    local n=#info.ungiftedBasicCells
    local reason
    if not P.CFG.AUTO_RJ_BASIC_BEES then reason="Off"
    elseif not bound then reason="Hive remote missing"
    elseif n==0 then
        reason=info.coolingBasic>0 and "Cell cooldown" or (info.protectedBasic>0 and "Gifted/data lock" or "No Basic")
    elseif stock<1 then reason="No jelly"
    elseif stock<=(info.blendNeed or 0) then reason="Blend goal "..info.blendNeed
    elseif stock<=(info.guardNeed or 0) then reason=(info.beltRJ or 0)>0 and ("Blend goal "..info.beltRJ) or "Elite Guard goal"
    elseif P.isBackedOff("RJBasic") then reason="Retry "..math.ceil(st.backoffUntil.RJBasic-os.clock()).."s"
    elseif not st.lastPollen then reason="No pollen stats"
    elseif st.awaitHiveConfirm then reason="Unverified | Next cycle"
    elseif (st.hiveAttempts or 0)>=2 then reason="Next cycle"
    elseif not st.sawFullBag then reason="Wait 75%"
    elseif not near then reason=dist<9999 and ("Hive "..math.floor(dist).." studs") or "Hive out of range"
    elseif not st.sawDrain or st.lastPollen>1 then reason="Convert "..P.fmtNum(st.lastPollen)
    elseif not safe then reason="Settle 0.5s"
    elseif eggFirst then reason="Egg first"
    else reason="Ready" end
    st.rjStatus="RJ "..stock.." | "..n.." Basic | "..reason
end

function P.watchProgress(info,label,eggStall,locked)
    local st,now,wall=P.ST,os.clock(),os.time()
    local w=st.progress
    if not w or w.hive~=info.hive or info.filledBees>w.bees or info.totalSlots>w.slots then
        w={hive=info.hive,bees=info.filledBees,slots=info.totalSlots,elapsed=0}
        st.progress=w
    elseif w.at then
        local dt,dw=now-w.at,wall-w.wall
        if dt>=0 and dt<=60 and dw>=0 and dw<=61 and math.abs(dw-dt)<=4 then w.elapsed=w.elapsed+dt end
    end
    w.at,w.wall=now,wall
    local mins=math.floor(w.elapsed/60)
    local done=info.filledBees>=50 and label=="P5 50B"
    local reason=locked==P.PETAL and label or (locked and ("Saving "..locked.name)) or (eggStall and "Diamond Eggs <5") or label
    st.blocked=not done and w.elapsed>=P.CFG.PROGRESS_WARN_SEC
    if st.blocked and st.lastFailKey and P.isBackedOff(st.lastFailKey) then
        reason="Retry "..st.lastFailKey.." "..math.ceil(st.backoffUntil[st.lastFailKey]-now).."s"
    end
    for _,bee in ipairs(P.EVENT_HATCH_ORDER) do
        local chk=st.eventChecks[bee]
        if chk and (chk.debit or P.isBackedOff("Event:"..bee)) then
            reason=bee.." | "..chk.note
            break
        end
    end
    st.watchText=done and "50 bees | No listed gate" or ((st.blocked and "Check " or "Since gain ")..mins.."m | "..reason)
    return st.blocked and (" | Check "..mins.."m "..reason) or ""
end

function P.rjUngiftedBasic(hatchEvent, statsEvent, hiveInfo, basicCell, inBurst)
    if not P.CFG.AUTO_RJ_BASIC_BEES then return false end
    -- Final live safety check right before invoking: MUST be ungifted Basic Bee!
    local preCt = P.readCellTypeNow(hiveInfo, basicCell.x, basicCell.y, basicCell.cellObj)
    if not P.basicType(preCt) then P.ST.rjStatus="RJ | Cell changed" return false end
    local cKey = basicCell.x .. "," .. basicCell.y
    -- The uncached live check runs inside allowHiveDispatch immediately before spending.
    if basicCell.gifted then P.ST.rjStatus="RJ | Gifted lock" return false end

    local rolled=P.useHiveItem(hatchEvent, statsEvent, hiveInfo, basicCell, "RoyalJelly", 1, function()
        local post = P.readCellTypeNow(hiveInfo, basicCell.x, basicCell.y, basicCell.cellObj)
        if post and post ~= "" and post ~= "Empty" and post ~= "Locked" and post ~= "None"
            and basicCell.cellObj.Parent == hiveInfo.cellsFolder and P.ownsHive(hiveInfo.hive)
            and hiveInfo.cellsFolder:FindFirstChild(basicCell.cellObj.Name) == basicCell.cellObj and not P.basicType(post)
            and P.normalizeBeeName(post) ~= "Basic" then
            P.ST.giftedCache[cKey] = nil
            return true, "RJ Basic -> " .. P.normalizeBeeName(post)
        end
        return false
    end, "RJBasic", inBurst)
    if rolled then P.ST.rjStatus="RJ | "..P.ST.lastHudText
    elseif hiveInfo.distanceRejected then P.ST.rjStatus="RJ | Server: too far"
    elseif hiveInfo.unverifiedSpend then P.ST.rjStatus="RJ | Unverified, wait"
    elseif hiveInfo.giftedRejected then P.ST.rjStatus="RJ | Gifted lock"
    elseif not P.isBackedOff("RJBasic") then P.ST.rjStatus="RJ | Live check blocked" end
    return rolled
end

-- Auto-Equip Best Owned Gear (checks currently equipped vs highest non-blacklisted owned item in P.TIERS)
function P.runAutoEquipBestGear(itemEvent, statsEvent, stats)
    if not (P.CFG.AUTO_EQUIP_BEST_GEAR and P.ready() and itemEvent and statsEvent and type(stats) == "table") then return false end
    if not P.actionReady() then return false end
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (char and hum and hum.Health > 0) then return false end
    for slot, defaultCat in pairs(P.EQUIP_SLOT_CATS) do
        local tierMap = P.TIERS[slot]
        if tierMap then
            local curRank = P.getCurrentlyEquippedInSlot(stats, slot)
            local isGuard=slot=="LeftGuard" or slot=="RightGuard"
            -- Use the same normalized, bounded ownership scan as the purchase planner.
            -- Do not fall back to a lower guard while the best one is in backoff.
            local ownedRank=isGuard and P.getEquippedRankInSlot(stats,slot) or 0
            local bestRank, bestName = curRank, nil
            for itemName, rank in pairs(tierMap) do
                if rank > bestRank and not P.isBlacklisted(itemName)
                    and ((isGuard and (rank==ownedRank or P.ST.sessionOwned[itemName]))
                        or (not isGuard and P.hasOwned(stats,itemName,nil) and not P.isBackedOff("Equip:"..itemName)))
                    and ((itemName~="Hiking Boots" and itemName~="Belt Bag") or P.getEquippedRankInSlot(stats,slot)<=rank) then
                    bestRank, bestName = rank, itemName
                end
            end
            if bestName and bestRank > curRank and not P.isBackedOff("Equip:"..bestName) then
                local cats = (slot == "Parachute") and { "Accessory", "Parachute" }
                    or ((defaultCat == "Accessory") and { "Accessory" } or { defaultCat, "Accessory" })
                P.markAction()
                local key = "Equip:"..bestName
                local idx = ((P.ST.payloadCursor[key] or 1)-1) % #cats + 1
                P.ST.payloadCursor[key] = idx % #cats + 1
                pcall(P.callRemote,itemEvent,"Equip",{Category=cats[idx],Type=bestName})
                task.wait(1.5)
                local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
                if okF and type(fresh) == "table" then
                    local newRank = P.getCurrentlyEquippedInSlot(fresh, slot)
                    if newRank >= bestRank then
                        P.ST.payloadCursor[key]=idx
                        P.recordSuccess(key)
                        P.setHUD("Equipped " .. bestName, true)
                        return true
                    end
                end
                P.recordFail(key, idx<#cats and P.CFG.CYCLE_INTERVAL or P.CFG.BACKOFF_MIN_SEC)
                return false
            end
        end
    end
    return false
end

-- Auto Event Bees: Strict 4-layer ownership check + Sequential Ticket Tent (Tabby -> Cobalt -> Festive) + Vicious (250 Stingers)
function P.hasEventBeeAnywhere(stats, eggs, hiveInfo, beeName)
    if P.ST.sessionOwned["EventBee:" .. beeName] then return true end
    if hiveInfo and hiveInfo.ownedBees and hiveInfo.ownedBees[beeName] then return true end
    if P.getItemCount(eggs, beeName) > 0 then return true end
    if P.getItemCount(eggs, beeName .. "BeeJelly") > 0 then return true end
    return false
end

-- One verification path for both transports. Vicious never uses the Ticket Tent.
function P.buyEventBeeRemote(itemEvent, statsEvent, hiveInfo, beeName, payloads, currencyName, expectedCost, toyEvent)
    local claim=beeName=="Vicious"
    local remote=claim and toyEvent or itemEvent
    local bound,validRemote=pcall(function()
        return remote and remote.Parent and remote:IsA(claim and "RemoteEvent" or "RemoteFunction")
            and (not claim or remote==toyEvent)
    end)
    if not bound or not validRemote then return false end
    local failKey = "Event:" .. beeName
    if not (P.ready() and statsEvent) or P.isBackedOff(failKey) or not P.actionReady() then return false end
    local start,wall=os.clock(),os.time()
    local ok0, st0 = pcall(function() return P.callRemote(statsEvent) end)
    local elapsed,elapsedWall=os.clock()-start,os.time()-wall
    if elapsed<0 or elapsed>P.CFG.IDLE_CYCLE_INTERVAL or elapsedWall<0
        or elapsedWall>P.CFG.IDLE_CYCLE_INTERVAL+1 then return false end
    local beforeCur = (ok0 and type(st0) == "table") and P.getItemCount(st0.Eggs, currencyName) or 0
    if not P.ready() or beforeCur%1~=0 or beforeCur < expectedCost or P.hasEventBeeAnywhere(st0,st0.Eggs,hiveInfo,beeName) then return false end
    -- Refresh the claimed hive after the yielding stats read, not just its inventory.
    local valid,live=pcall(P.analyzeHive,st0)
    if not valid or not live or live.guardCountIncomplete or not hiveInfo or not live.hive
        or live.hive~=hiveInfo.hive or live.cellsFolder~=hiveInfo.cellsFolder
        or live.filledBees~=hiveInfo.filledBees or not P.ready()
        or P.hasEventBeeAnywhere(st0,st0.Eggs,live,beeName) then return false end
    local matched=false
    if beeName=="Vicious" then
        matched=currencyName=="Stinger" and expectedCost==P.EVENT_VICIOUS.cost and toyEvent~=nil and itemEvent==nil
    elseif currencyName=="Ticket" then
        for _,ev in ipairs(P.EVENT_TICKET_LADDER) do
            if not P.hasEventBeeAnywhere(st0,st0.Eggs,live,ev.bee) then
                matched=ev.bee==beeName and ev.cost==expectedCost and ev.payloads==payloads
                break
            end
        end
    end
    if not matched then return false end
    local prev=P.ST.eventChecks[beeName]
    if prev and (prev.debit or beforeCur<=prev.before-expectedCost) then
        prev.debit=true
        prev.note="Debit, verify inventory"
        P.recordFail(failKey,30)
        return false
    end
    local pType=not claim and payloads[1]
    if not claim and (pType~=beeName.."Bee" or P.isBlacklisted(pType)) then return false end
    local check={before=beforeCur,note="Checking",currency=currencyName,cost=expectedCost}
    P.ST.eventChecks[beeName]=check
    P.ST.payloadCursor[failKey]=nil
    P.markAction()
    -- Start the cooldown before yielding so a disconnect cannot erase the attempt.
    P.ST.backoffUntil[failKey]=os.clock()+30
    local sent,reply=pcall(function()
        if not P.ready() or not remote.Parent then error("Event unavailable") end
        if claim then
            toyEvent:FireServer(P.EVENT_VICIOUS.toy)
            return
        end
        return P.callRemote(itemEvent,"Purchase",{Category="Eggs",Type=pType,Amount=1})
    end)
    check.note=sent and (reply==false and "Rejected" or "No inventory update") or "Call error"
    local verified=false
    do
        task.wait(P.CFG.VERIFY_WAIT)
        if not P.ready() then return false end
        local ok,fresh=pcall(P.callRemote,statsEvent)
        if not P.ready() then return false end
        local bag=ok and type(fresh)=="table" and fresh.Eggs
        if type(bag)=="table" then
            if P.getItemCount(bag,beeName)>0 or P.getItemCount(bag,beeName.."BeeJelly")>0 then
                P.ST.sessionOwned["EventBee:"..beeName]=true
                P.ST.payloadCursor[failKey],P.ST.eventChecks[beeName]=nil,nil
                P.recordSuccess(failKey)
                P.ST.pendingHiveWork=true
                local m="Acquired "..beeName.." Bee!"
                BUS.milestoneMsg=(type(BUS.milestoneMsg)=="string" and #BUS.milestoneMsg>0)
                    and (BUS.milestoneMsg.." + "..m) or m
                pcall(P.setHUD,m,true)
                return true
            end
            local after=P.getItemCount(bag,currencyName)
            if after>0 or bag[currencyName]==0 or bag[currencyName.."s"]==0
                or (after==0 and beforeCur==expectedCost) then
                verified=true
                if after<=beforeCur-expectedCost then check.debit=true end
            end
        end
    end
    if check.debit then check.note="Debit, verify inventory"
    elseif not verified then check.note="Stats unavailable"
    end
    P.recordFail(failKey,30)
    return false
end

function P.claimViciousBeeRemote(toyEvent,statsEvent,hiveInfo)
    return P.buyEventBeeRemote(nil,statsEvent,hiveInfo,P.EVENT_VICIOUS.bee,nil,"Stinger",P.EVENT_VICIOUS.cost,toyEvent)
end

function P.runAutoEventBees(itemEvent, statsEvent, stats, eggs, hiveInfo, toyEvent)
    if not (P.CFG.AUTO_EVENT_BEES and P.ready() and itemEvent and statsEvent and type(eggs) == "table" and hiveInfo) then
        return false
    end
    if not P.actionReady() then return false end

    -- Reconcile late replication before considering another spend.
    for _,bee in ipairs(P.EVENT_HATCH_ORDER) do
        local chk=P.ST.eventChecks[bee]
        if chk then
            if P.hasEventBeeAnywhere(stats,eggs,hiveInfo,bee) then
                P.ST.sessionOwned["EventBee:"..bee]=true
                if P.getItemCount(eggs,bee)>0 then P.ST.pendingHiveWork=true end
                P.recordSuccess("Event:"..bee)
                P.ST.payloadCursor["Event:"..bee],P.ST.eventChecks[bee]=nil,nil
            elseif not chk.debit then
                local bal=P.getItemCount(eggs,chk.currency)
                if (bal>0 or eggs[chk.currency]==0 or eggs[chk.currency.."s"]==0
                    or (bal==0 and chk.before==chk.cost)) and bal<=chk.before-chk.cost then
                    chk.debit,chk.note=true,"Debit, verify inventory"
                end
            end
        end
    end
    -- 1. Independent Vicious Bee (250 Stingers)
    if not P.hasEventBeeAnywhere(stats, eggs, hiveInfo, "Vicious") then
        local check=P.ST.eventChecks.Vicious
        if not (check and check.debit) and P.getItemCount(eggs, "Stinger") >= P.EVENT_VICIOUS.cost
            and not P.isBackedOff("Event:Vicious") then
            local seq=P.ST.actionSeq
            local claimed=P.claimViciousBeeRemote(toyEvent,statsEvent,hiveInfo)
            if claimed or not P.ready() or P.ST.actionSeq~=seq then return claimed end
        end
    end

    -- 2. Strict Sequential Ticket Tent Order (Earned Tickets ONLY: Tabby 500 -> Cobalt 250 -> Festive 500)
    local tickets = P.getItemCount(eggs, "Ticket")
    for _, ev in ipairs(P.EVENT_TICKET_LADDER) do
        if not P.hasEventBeeAnywhere(stats, eggs, hiveInfo, ev.bee) then
            local check=P.ST.eventChecks[ev.bee]
            if not (check and check.debit) and tickets >= ev.cost and not P.isBackedOff("Event:" .. ev.bee) then
                return P.buyEventBeeRemote(itemEvent, statsEvent, hiveInfo, ev.bee, ev.payloads, "Ticket", ev.cost)
            end
            -- Strictly sequential: never skip ahead to Cobalt before Tabby, or Festive before Cobalt!
            break
        end
    end
    return false
end

-- A missing counter can mean zero. A malformed or conflicting counter is unknown.
function P.readBlendRJ(eggs)
    if type(eggs)~="table" then return nil end
    local seen
    for _,key in ipairs(P.ITEM_ALIASES.RoyalJelly) do
        if eggs[key]~=nil then
            local n=tonumber(eggs[key])
            if not n or n<0 or n%1~=0 then return nil end
            if n>0 then
                if seen and seen~=n then return nil end
                seen=n
            end
        end
    end
    local count=seen or P.getItemCount(eggs,"RoyalJelly")
    if count>=0 and count%1==0 then return count end
end

function P.blendBudget(step,reserved,price,floor)
    return math.max(reserved,price or 0,step and ((floor or reserved)+step.cost) or 0)
end

-- Compare each source to its own baseline. Polling uses the existing main loop.
function P.checkBlendRJ(stats)
    local st=P.ST
    local tx=st.rjReceipt
    if not tx then return false end
    local localH=P.readLocal("Honey")
    local serverH=type(stats)=="table" and tonumber(stats.Honey) or nil
    if (localH and localH<tx.honey) or (serverH and tx.server and serverH<tx.server) then tx.debit=true end
    local count=type(stats)=="table" and P.readBlendRJ(stats.Eggs)
    if not count then return false end
    local gained=count-tx.before
    if gained>=tx.qty then
        st.rjReceipt=nil
        P.recordSuccess("BuyRJ")
        st.blenderDoneAt=os.clock()+P.CFG.ACTION_COOLDOWN
        st.blenderTrack.nextOrder=true
        P.blendStatus(tx.recipe.." | RJ ready")
        P.setHUD("Bought "..gained.." RJ (Blend)",true)
        return true
    end
    if gained>0 then tx.partial=true end
    if tx.debit or tx.partial or gained~=0 or not localH or (tx.server and not serverH) then return false end
    if localH==tx.honey and serverH==tx.server then tx.unchanged=true end
    -- Earned Honey during an explicit rejection does not imply a purchase.
    -- Only switch spelling when both balances and inventory were unchanged.
    if not P.isBackedOff("BuyRJ") and (tx.unchanged or tx.rejected) then
        if tx.unchanged then st.payloadCursor.BuyRJ=tx.name=="RoyalJelly" and 2 or 1 end
        st.rjReceipt=nil
        st.blendRJKey=nil
    end
    return false
end

function P.buyExactRJRemote(itemEvent,statsEvent,qty,beforeRJ,protectedHoney,recipe)
    local st=P.ST
    if not P.CFG.AUTO_BUY_BLENDER_RJ or not P.CFG.AUTO_BLENDER or not P.actionReady()
        or st.rjReceipt or P.isBackedOff("BuyRJ") or not itemEvent or not itemEvent.Parent
        or not statsEvent or not statsEvent.Parent or type(qty)~="number" or qty%1~=0 or qty<1 or qty>50
        or type(beforeRJ)~="number" or beforeRJ<0 or beforeRJ%1~=0
        or type(protectedHoney)~="number" or not (protectedHoney>=0) then return false end
    local seq=st.actionSeq
    local started,wall=os.clock(),os.time()
    local ok,live=pcall(P.callRemote,statsEvent)
    if os.clock()-started>P.CFG.IDLE_CYCLE_INTERVAL or math.abs(os.time()-wall)>P.CFG.IDLE_CYCLE_INTERVAL+1
        or not ok or type(live)~="table" or type(live.Eggs)~="table" or P.blendRead(live)~=0
        or not P.ready() or P.readBlendRJ(live.Eggs)~=beforeRJ then return false end
    local key,amount,shortage,need=P.blendPlan(live,true)
    if not key or (recipe and key~=recipe) or need~=qty then return false end
    local beforeHoney=P.readLocal("Honey")
    local serverH=tonumber(live.Honey)
    if live.Honey~=nil and (not serverH or not (serverH>=0 and serverH<math.huge)) then return false end
    -- A fresh stats read can cross a hive or gear gate. Recompute before committing.
    if st.lastHiveRef and beforeHoney then
        local ref=st.lastHiveRef
        local valid,info=pcall(P.analyzeHive,live)
        if not valid or not info or info.hive~=ref or info.guardCountIncomplete
            or info.filledBees~=st.lastFilledBees or P.beltPending(live,info.filledBees) then return false end
        local safe,step,lock,stall,keep,label,price,floor=pcall(P.evaluateLadder,live,live.Eggs,info,
            math.min(beforeHoney,serverH or beforeHoney))
        if not safe or lock or type(keep)~="number" then return false end
        protectedHoney=math.max(protectedHoney,P.blendBudget(step,keep,price,floor))
    end
    if not beforeHoney or not (beforeHoney-protectedHoney>=qty*1000000)
        or (serverH and not (serverH-protectedHoney>=qty*1000000))
        or not P.actionReady() or seq~=st.actionSeq or not itemEvent.Parent or not statsEvent.Parent
        or st.rjReceipt or P.isBackedOff("BuyRJ") then return false end
    local name=st.payloadCursor.BuyRJ==2 and "Royal Jelly" or "RoyalJelly"
    st.rjReceipt={before=beforeRJ,honey=beforeHoney,server=serverH,name=name,qty=qty,recipe=key}
    st.blendRJKey=key
    P.markAction()
    st.backoffUntil.BuyRJ=os.clock()+30
    local sent,reply=pcall(P.callRemote,itemEvent,"Purchase",{Category="Eggs",Type=name,Amount=qty})
    st.rjReceipt.rejected=sent and reply==false
    local balance=P.readLocal("Honey")
    if balance and balance<beforeHoney then st.rjReceipt.debit=true end
    task.wait(P.CFG.VERIFY_WAIT)
    local verified,fresh=pcall(P.callRemote,statsEvent)
    if P.ready() and P.checkBlendRJ(verified and fresh or nil) then return true end
    P.recordFail("BuyRJ",30)
    st.blenderDoneAt=os.clock()+30
    P.blendStatus(st.rjReceipt and st.rjReceipt.partial and "RJ | Partial credit"
        or (st.rjReceipt and not st.rjReceipt.unchanged and not st.rjReceipt.rejected and "RJ | Verify inventory")
        or (key.." needs RoyalJelly +"..qty))
    return false
end

-- Surplus-Only Royal Jelly Buyer (1M Honey each; strictly uses true surplus above Gear + Hive Slot!)
function P.buySurplusRJRemote(itemEvent, statsEvent, qty, beforeRJ, protectedHoney)
    if P.ST.rjReceipt or P.ST.blendRJKey then return false end
    qty = math.floor(tonumber(qty) or 0)
    if not P.ready() or not itemEvent or not statsEvent or not P.actionReady() or P.isBackedOff("BuyRJ")
        or type(protectedHoney) ~= "number" or protectedHoney < 0 or qty < 10 or qty > 50
        or type(beforeRJ) ~= "number" or beforeRJ + qty > P.CFG.RJ_TARGET_STOCK then return false end
    local beforeHoney = P.readLocal("Honey")
    if not beforeHoney or beforeHoney - protectedHoney < qty * 1000000 then return false end
    P.markAction()
    local name = P.ST.payloadCursor.BuyRJ==2 and "Royal Jelly" or "RoyalJelly"
    pcall(P.callRemote,itemEvent,"Purchase",{Category="Eggs",Type=name,Amount=qty})
    task.wait(P.CFG.VERIFY_WAIT)
    local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
    local afterRJ = (okF and type(fresh) == "table") and P.getItemCount(fresh.Eggs, "RoyalJelly") or beforeRJ
    if not P.ready() then return false end
    -- An unchanged balance can still be a delayed snapshot. Never replay this order.
    if okF and type(fresh)=="table" and type(fresh.Eggs)=="table" and afterRJ==beforeRJ
        and P.readLocal("Honey")==beforeHoney and tonumber(fresh.Honey)==beforeHoney then
        P.ST.payloadCursor.BuyRJ = name=="RoyalJelly" and 2 or 1
    end
    if afterRJ > beforeRJ then
        P.recordSuccess("BuyRJ")
        P.setHUD("Bought " .. (afterRJ - beforeRJ) .. " RJ (Surplus)", true)
        return true
    end
    P.recordFail("BuyRJ",30)
    return false
end

function P.feedRegularTreats(hatchEvent, statsEvent, hiveInfo, cell, qty, beforeTreats, label, inBurst)
    return P.useHiveItem(hatchEvent, statsEvent, hiveInfo, cell, "Treat", qty, function()
        local okF, fresh = pcall(function() return P.callRemote(statsEvent) end)
        if okF and type(fresh) == "table" and type(fresh.Eggs) == "table" then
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
-- Only the Diamond Mask uses this view. Never sum alternate names or
-- expose a higher balance to a lower-priority purchase.
P.maskKeys={
    BlueExtract={"BlueExtract","Blue Extract","BlueExtracts","Blue Extracts"},
    Oil={"Oil","Oils"}, Glitter={"Glitter","Glitters"},
    Diamond={"Diamond","DiamondEgg","Diamond Egg","DiamondEggs","Diamond Eggs"},
    ComfortingVial={"ComfortingVial","Comforting Vial","ComfortingVials","Comforting Vials","Comforting Nectar Vial","ComfortingNectarVial"},
}
function P.maskInventory(eggs)
    local view={}
    if type(eggs)~="table" then return view end
    for name,aliases in pairs(P.maskKeys) do
        local best=0
        for _,key in ipairs(aliases) do
            local n=tonumber(eggs[key])
            if n and n>best and n%1==0 then best=n end
        end
        if best==0 then
            local n=P.getItemCount(eggs,name)
            if n and n>0 and n%1==0 then best=n end
        end
        view[name]=best
    end
    return view
end

function P.hasAllMats(eggs, mats, extraLock)
    if not mats then return true end
    for mat, req in pairs(mats) do
        if P.getItemCount(eggs, mat) < (req + ((extraLock and extraLock[mat]) or 0)) then return false end
    end
    return true
end

-- Optional purchases use the existing guard/hat scheduler. No new progression gate.
function P.proShopEligible(stats,info,gear)
    local n=info and info.filledBees
    if not P.CFG.AUTO_PRO_SHOP_GEAR or type(n)~="number" or n<P.PROPELLER.minBees
        or n>=35 or n%1~=0 or info.guardCountIncomplete or type(stats)~="table"
        or type(stats.Eggs)~="table" or P.isBackedOff(gear.name)
        or not P.hasOwned(stats,"Honey Dipper","Collector") or not P.hasOwned(stats,"Port-O-Hive","Container")
        or P.hasOwned(stats,gear.name,gear.slot) or P.getEquippedRankInSlot(stats,gear.slot)>=2
        or not P.hasAllMats(stats.Eggs,gear.mats) then return false end
    for name,rank in pairs(P.TIERS[gear.slot]) do
        if rank>=2 and P.ST.sessionOwned[name] then return false end
    end
    if gear.slot=="Belt" then
        -- Do not spend the Mondo recipe or the fruit needed for the Propeller Hat.
        if math.max(n,P.ST.guardPeak or 0)>=25 then return false end
        if P.CFG.AUTO_PROPELLER_HAT and not P.hasOwned(stats,"Propeller Hat","Hat")
            and P.getItemCount(stats.Eggs,"Pineapple")<gear.mats.Pineapple+P.PROPELLER.mats.Pineapple then return false end
        if P.saveStingers(gear,stats,stats.Eggs,info)
            and P.getItemCount(stats.Eggs,"Stinger")<gear.mats.Stinger+P.EVENT_VICIOUS.cost then return false end
    end
    return true
end

function P.proShopPlan(stats,info,honey,cap,reserved,locked,step,needEgg)
    local n=info.filledBees
    if not P.CFG.AUTO_PRO_SHOP_GEAR or n<P.PROPELLER.minBees or n>=35
        or locked or P.beltPending(stats,n) or (step and step.phase~=1) then return nil end
    local keep=math.max(reserved,step and step.cost or 0)
    if n<cap then
        if info.totalSlots<cap then keep=keep+P.getSlotCost(info.totalSlots+1) end
        if needEgg then keep=keep+P.getBasicEggCost(stats,n) end
    end
    for _,g in ipairs(P.PRO_SHOP) do
        if honey>=keep+g.cost and (not step or step.slot~=g.slot)
            and P.proShopEligible(stats,info,g) then return g,keep end
    end
end

function P.hatEligible(stats,info)
    local hat=P.PROPELLER
    local n=info.filledBees
    return P.CFG.AUTO_PROPELLER_HAT and type(n)=="number" and n>=hat.minBees and n<=50
        and not info.guardCountIncomplete and type(stats)=="table" and type(stats.Eggs)=="table"
        and P.hasAllMats(stats.Eggs,hat.mats) and not P.isBackedOff(hat.name)
        and P.hasOwned(stats,"Honey Dipper","Collector") and P.hasOwned(stats,"Port-O-Hive","Container")
        and not P.hasOwned(stats,hat.name,hat.slot) and P.getEquippedRankInSlot(stats,"Hat")<2
end

-- Non-yielding plan. Never displace a hard lock, funded late gear, slot or egg.
function P.guardPlan(stats,info,honey,cap,reserved,locked,step,needEgg)
    local count=info.filledBees
    if count<10 or locked or type(stats.Eggs)~="table"
        or (step and step.phase~=1) then return nil end
    local eggs=stats.Eggs
    local diamond=count>=35 and not P.hasOwned(stats,"Diamond Mask","Hat")
    local keep=math.max(reserved,step and step.cost or 0,diamond and P.DIAMOND_LOCK.Honey or 0)
    if count<cap then
        if info.totalSlots<cap then keep=keep+P.getSlotCost(info.totalSlots+1) end
        if needEgg then keep=keep+P.getBasicEggCost(stats,count) end
    end
    local hat=P.PROPELLER
    if count>=hat.minBees and count<25 then info.hatBudget=keep+hat.cost end
    if honey>=keep+hat.cost and not info.deferHat and P.hatEligible(stats,info)
        and not (step and step.slot=="Hat")
        and (count<25 or not step or P.hasAllMats(eggs,hat.mats,step.mats)) then
        return hat,keep
    end
    if not P.CFG.AUTO_GUARDS or honey<keep+300000 then return nil end
    local blocked={}
    for _,g in ipairs(P.GUARDS) do
        if not blocked[g.slot] and P.guardRange(g,count,info.guardCountIncomplete) then
            if P.hasOwned(stats,g.name,g.slot) then
                blocked[g.slot]=true
            elseif P.hasOwned(stats,g.requires,g.requires=="Compressor" and "Container" or "Collector")
                and P.hasAllMats(eggs,g.mats,diamond and P.DIAMOND_LOCK or nil) then
                -- Hold the cheaper fallback while an Elite is funded or retrying.
                blocked[g.slot]=true
                local stingers=P.getItemCount(eggs,"Stinger")
                local saveVicious=P.saveStingers(g,stats,eggs,info)
                    and stingers<P.EVENT_VICIOUS.cost+g.mats.Stinger
                if not saveVicious and honey>=keep+g.cost and not P.isBackedOff(g.name) then
                    return g,keep
                end
            end
        end
    end
end

-- Read-only, uses the exact optional purchase budget from this snapshot.
function P.hatHint(stats,info,honey,planned)
    local hat=P.PROPELLER
    if not P.CFG.AUTO_PROPELLER_HAT or not info.hatBudget or info.guardCountIncomplete
        or not P.hasOwned(stats,"Honey Dipper","Collector") or not P.hasOwned(stats,"Port-O-Hive","Container")
        or P.hasOwned(stats,hat.name,hat.slot) or P.getEquippedRankInSlot(stats,"Hat")>=2 then return nil end
    if planned==hat then return "Propeller Hat ready" end
    if P.isBackedOff(hat.name) then return "Propeller Hat retry" end
    if not P.hasAllMats(stats.Eggs,hat.mats) then
        return "Propeller | "..P.getTopBottleneck(stats.Eggs,hat.mats)
    end
    if honey<info.hatBudget then return "Propeller | Need "..P.fullHoney(info.hatBudget) end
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

-- Reuse the ladder recipe, so the reserve and the purchase always agree.
for _,step in ipairs(P.GEAR_LADDER) do
    if step.name=="Petal Belt" then P.PETAL=step; break end
end

function P.beltPending(stats,filled)
    -- A temporary loss of replicated cells cannot switch off protection.
    return math.max(filled or 0,P.ST.guardPeak or 0)>=40 and not P.hasOwned(stats,P.PETAL.name,nil)
end

-- Other masks of equal or higher rank do not confirm the Bubble passive.
function P.bubbleDone(stats)
    return P.hasOwned(stats,"Diamond Mask",nil) or P.hasOwned(stats,"Bubble Mask",nil)
end

P.GEAR_GATE={}
P.PHASE_ONE={}
P.ORDERED={P.BLUE[1],P.BLUE[2]}
for _,g in ipairs(P.GEAR_LADDER) do P.ORDERED[#P.ORDERED+1]=g end
for _,g in ipairs(P.ORDERED) do
    P.GEAR_GATE[g.name]=g.minBees
    if g.isDiamondMask then P.DIAMOND_MASK=g end
    if g.phase==1 then P.PHASE_ONE[g.name]=g end
end

P.stingerGear={}
for _,group in ipairs({P.GUARDS,P.GEAR_LADDER,P.PRO_SHOP}) do
    for _,gear in ipairs(group) do
        if gear.mats and gear.mats.Stinger then P.stingerGear[P.normStr(gear.name)]=gear end
    end
end

function P.saveStingers(step,stats,eggs,info)
    if not step.mats or not step.mats.Stinger or not P.CFG.RESERVE_STINGERS_FOR_VICIOUS
        or not P.CFG.AUTO_EVENT_BEES then return false end
    if step.earlyStingers and P.getItemCount(eggs,"Stinger")<P.EVENT_VICIOUS.cost then return false end
    return not P.hasEventBeeAnywhere(stats,eggs,info,"Vicious")
end

function P.phaseOneAllowed(stats,info,gear)
    local n=info.filledBees
    if type(n)~="number" or n<gear.minBees or n>50 or info.guardCountIncomplete
        or not P.hasOwned(stats,"Honey Dipper","Collector") or not P.hasOwned(stats,"Port-O-Hive","Container") then return false end
    for _,g in ipairs(P.ORDERED) do
        if g.phase~=1 then return false end
        if not P.hasOwned(stats,g.name,g.slot) then
            if gear~=g then return false end
            local eggs=stats.Eggs
            if P.saveStingers(gear,stats,eggs,info)
                and P.getItemCount(eggs,"Stinger")<P.EVENT_VICIOUS.cost+gear.mats.Stinger then return false end
            local lock=n>=35 and not P.hasOwned(stats,"Diamond Mask","Hat") and P.DIAMOND_LOCK or nil
            return P.hasAllMats(eggs,gear.mats,lock)
        end
    end
    return false
end

function P.getSlotBracketCap(stats)
    if type(stats)~="table" then return 25 end
    -- Each missing item caps both new slots and hatches into already open cells.
    local gate=P.GEAR_GATE
    if not P.hasOwned(stats,"Porcelain Dipper","Collector") then return gate["Porcelain Dipper"] end
    if not P.hasOwned(stats,"Porcelain Port-O-Hive","Container") then return gate["Porcelain Port-O-Hive"] end
    if not P.bubbleDone(stats) then return gate["Bubble Mask"] end
    if not P.hasOwned(stats,"Diamond Mask","Hat") then return gate["Diamond Mask"] end
    if not P.hasOwned(stats,"Cobalt Guard","LeftGuard") then return gate["Cobalt Guard"] end
    if not P.hasOwned(stats,P.PETAL.name,nil) or not P.hasOwned(stats,"Coconut Clogs","Boots")
        or not P.hasOwned(stats,"Coconut Canister","Container") then return 40 end
    if not P.hasOwned(stats,"The Supreme Saturator","Sprinkler") then return 45 end
    return 50
end

-- Returns: buyStep, honeyLockStep, diamondEggStall, reservedHoney, activeLabel, starterPrice, spendFloor
-- CRITICAL FIX: reservedHoney protects priority gear Honey (esp. Diamond Mask 5B & Coco Set 10B/25B)
-- from ALL Hive Slots (including 36-40!), Sprinklers, and Treats even while mats/eggs are still accumulating!
function P.evaluateLadder(stats, eggs, hiveInfo, honey)
    local filledBees = hiveInfo.filledBees
    local hasBubble  = P.bubbleDone(stats)
    local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
    local hasPorc    = P.hasOwned(stats, "Porcelain Dipper", "Collector") and P.hasOwned(stats, "Porcelain Port-O-Hive", "Container")
    local maskBag=eggs
    if not hasDiamond and filledBees>=P.GEAR_GATE["Diamond Mask"] then maskBag=P.maskInventory(eggs) end
    local diamondEggs = P.getItemCount(maskBag, "Diamond")
    local diamondEggStall = hasBubble and (filledBees >= P.GEAR_GATE["Diamond Mask"]) and (not hasDiamond) and (diamondEggs < 5)
    local buckoQuests = P.getBuckoQuests(stats)
    local beltHold=P.beltPending(stats,filledBees)
    local beltCost=beltHold and P.PETAL.cost or 0
    local reservedHoney=beltCost+((filledBees>=35 and not hasDiamond) and P.DIAMOND_LOCK.Honey or 0)

    -- 1. Pure-Honey Starter Gear (strictly starts at Magnet)
    local starterDone = P.hasOwned(stats, "Honey Dipper", "Collector") and P.hasOwned(stats, "Port-O-Hive", "Container")
    if P.CFG.BUY_STARTER_GEAR and ((filledBees < 25) or not starterDone) then
        local firstUnowned = nil
        for _, st in ipairs(P.STARTER_GEAR) do
            if not P.isBlacklisted(st.name) and filledBees >= (st.minBees or 0)
                and not P.hasOwned(stats, st.name, st.slot) then
                if P.isBackedOff(st.name) then return nil,nil,diamondEggStall,reservedHoney,st.name.." retry",st.cost end
                if honey >= st.cost+reservedHoney then return st, nil, diamondEggStall, reservedHoney, st.name, nil, reservedHoney
                else firstUnowned = st; break end
            end
        end
        if firstUnowned then
            local nextEgg = P.getBasicEggCost(stats, filledBees)
            local lockStarter = filledBees>=25 or ((filledBees >= 5) and (nextEgg > firstUnowned.cost))
            return nil, (lockStarter and firstUnowned or nil), diamondEggStall,
                reservedHoney+(lockStarter and firstUnowned.cost or 0),
                firstUnowned.name .. " " .. P.fmtNum(honey) .. "/" .. P.fmtNum(firstUnowned.cost), firstUnowned.cost
        end
    end

    -- 2. Always lock 5B Honey for Diamond Mask at 35B+ (ALL slots 35-50, Sprinklers & Treats!)
    local primaryReserved = false
    local firstLabel, firstHoneyLock = nil, nil
    local viciousPending = (filledBees >= 35) and hiveInfo.hasVicious
        and hiveInfo.viciousCell and hiveInfo.viciousCell.levelKnown and (hiveInfo.viciousLevel < 12)

    for _, step in ipairs(P.ORDERED) do
        if filledBees<step.minBees then break end
        if beltHold and step.phase>3 then break end
        if beltHold and step==P.PETAL then
            -- Never fall through to Crimson/Coco while the Petal is missing or a retry is pending.
            if not hasDiamond or not P.hasOwned(stats,"Cobalt Guard","LeftGuard") then
                firstLabel=firstLabel or (hasDiamond and "Cobalt Guard first" or "Diamond Mask first")
                break
            end
            if P.isBackedOff(step.name) then firstLabel="Petal Belt retry"; break end
            if P.getItemCount(eggs,"SpiritPetal")<1 then firstLabel="Spirit Petal 0/1"; break end
            if P.hasOwned(stats,step.name,step.slot) then firstLabel="Verify Petal Belt"; break end
        end
        if step.isDiamondMask and not hasBubble then
            -- A missing prerequisite must not replace the current hive goal.
            if not firstLabel then firstLabel="Bubble Mask retry" end
            break
        end
        local missing=(step.name=="Bubble Mask" and not hasBubble)
            or (step.name~="Bubble Mask" and not P.hasOwned(stats,step.name,step.slot))
        if step.phase==1 and hasPorc and filledBees>=35 then missing=false end
        if not P.isBlacklisted(step.name) and missing then
            if step.phase==1 and (not starterDone or hiveInfo.guardCountIncomplete) then
                firstLabel="Check starter gear / hive"
                break
            end
            if (step.phase==1 or step.isCocoGear or step.name=="Bubble Mask" or step.name=="Cobalt Guard") and P.isBackedOff(step.name) then
                firstLabel=step.name.." retry"
                if filledBees>=25 then reservedHoney=reservedHoney+step.cost end
                break
            end
            if step.vial then
                local k=step.vial
                local v=tonumber(eggs[k.."Vial"] or eggs[k.." Vial"] or eggs[k.."Vials"])
                if k=="Comforting" and not hasDiamond then
                    v=math.max(0,P.getItemCount(eggs,"ComfortingVial")-P.DIAMOND_LOCK.ComfortingVial)
                end
                if v and v<step.vialCount then
                    firstLabel=step.name.." | "..k.." Vial "..v.."/"..step.vialCount
                    break
                end
            end
            local bypassed = false
            if step.isDiamondMask and not diamondEggStall and P.isBackedOff(step.name) then
                if P.hasAllMats(maskBag,step.mats) then firstHoneyLock=step end
                firstLabel=firstLabel or "Diamond Mask retry"
                break
            end
            if P.isBackedOff(step.name) or filledBees < (step.minBees or 0) then
                bypassed = true
            elseif step.isDiamondMask and diamondEggStall then
                bypassed = true
                firstLabel = firstLabel or ("DiaMask(" .. diamondEggs .. "/5E)")
            elseif (step.slot=="LeftGuard" or step.slot=="RightGuard")
                and not P.guardAllowed(step.name,stats,filledBees) then
                -- Never reserve or order a locked guard, even with fewer than five Diamond Eggs.
                bypassed=true
            elseif step.needsSpiritPetal and P.getItemCount(eggs, "SpiritPetal") < 1 then
                bypassed = true
            elseif step.bypassOnLowStingers then
                local needSting = 100 + ((P.CFG.RESERVE_STINGERS_FOR_VICIOUS and P.CFG.AUTO_EVENT_BEES
                    and not P.hasEventBeeAnywhere(stats, eggs, hiveInfo, "Vicious")) and P.EVENT_VICIOUS.cost or 0)
                if P.getItemCount(eggs, "Stinger") < needSting then bypassed = true end
            elseif step.isCocoGear and viciousPending then
                bypassed = true
            end

            if not bypassed then
                -- ALWAYS protect Diamond Mask mats & 5B Honey from ALL Phase 3-5 gear whenever Diamond Mask is unowned!
                -- Also protect 250 Stingers from Cobalt/Crimson Guards while Vicious Bee is still unowned!
                local protectDiamond = (not hasDiamond) and ((step.phase or 0) >= 3 or (step.phase==1 and filledBees>=35))
                local protectViciousStingers = P.saveStingers(step,stats,eggs,hiveInfo)
                local extraLock = nil
                if protectDiamond and protectViciousStingers then
                    extraLock = { Honey = P.DIAMOND_LOCK.Honey, BlueExtract = P.DIAMOND_LOCK.BlueExtract,
                        Oil = P.DIAMOND_LOCK.Oil, Glitter = P.DIAMOND_LOCK.Glitter, ComfortingVial=P.DIAMOND_LOCK.ComfortingVial, Stinger = P.EVENT_VICIOUS.cost }
                elseif protectDiamond then
                    extraLock = P.DIAMOND_LOCK
                elseif protectViciousStingers then
                    extraLock = { Stinger = P.EVENT_VICIOUS.cost }
                end
                if beltHold and step~=P.PETAL and not step.isDiamondMask then
                    -- Diamond Mask stays first. Other purchases must leave the full belt budget.
                    local combined={}
                    for k,v in pairs(extraLock or {}) do combined[k]=v end
                    combined.Honey=(combined.Honey or 0)+beltCost
                    for k,v in pairs(P.PETAL.mats) do combined[k]=(combined[k] or 0)+v end
                    extraLock=combined
                end
                local lockedBase = extraLock and extraLock.Honey or 0
                local reqHoney = (step.cost or 0) + lockedBase

                local inventory=step.isDiamondMask and maskBag or eggs
                local matsOK = P.hasAllMats(inventory, step.mats, extraLock)
                if filledBees<25 then
                    if beltHold then break end
                    -- Keep one egg funded and never place a pre-25 hive under a gear lock.
                    local needEgg=true
                    for name in pairs(P.ALLOWED_HATCH_EGGS) do
                        if P.getItemCount(eggs,name)>0 and (not P.EVENT_HATCH_EGGS[name]
                            or (hiveInfo.ownedBees and not hiveInfo.ownedBees[name])) then needEgg=false; break end
                    end
                    local keep=reservedHoney+(needEgg and P.getBasicEggCost(stats,filledBees) or 0)
                    if matsOK and honey>=keep+step.cost then return step,nil,false,reservedHoney,step.name,nil,keep end
                    local detail=matsOK and ("Need "..P.fullHoney(keep+step.cost)) or P.getTopBottleneck(eggs,step.mats,extraLock)
                    return nil,nil,false,reservedHoney,step.name.." | "..detail,matsOK and keep+step.cost or nil
                end
                local badgeOK,unknownBadges = true,false
                if step.minBadgeRank then
                    local cnt, readable = P.countBadgesAtLeast(stats, step.minBadgeRank)
                    unknownBadges=not readable
                    -- A missing snapshot cannot prove readiness or justify a 55.56B lock.
                    -- Preserve the existing server-checked attempt only when already funded.
                    badgeOK=(readable and cnt >= (step.minBadgeCount or 10)) or (unknownBadges and honey>=reqHoney)
                end
                local questOK = (not step.minBuckoQuests) or (buckoQuests >= step.minBuckoQuests)

                -- Protect active priority gear Honey from Hive Slots/Sprinklers/Treats:
                -- Diamond Mask 5B is ALWAYS locked at 35B+; Bubble Mask/Cobalt lock immediately; heavy P3-P5 gear locks once >=70% mats ready!
                if not primaryReserved then
                    local minRsvBees = step.reserveFromBees or (step.minBees or 25)
                    local canReserve = (filledBees >= minRsvBees) and (step.phase == 1 or hasPorc)
                    local matsClose = (step.cost <= 500000000) or (P.getMatsProgress(eggs, step.mats, extraLock) >= 0.70 and badgeOK and questOK)
                    if canReserve and matsClose and not unknownBadges and not step.isDiamondMask then
                        reservedHoney = math.max(reservedHoney, reqHoney)
                        primaryReserved = true
                    end
                end

                if matsOK and badgeOK and questOK then
                    if honey >= reqHoney then
                        return step, nil, diamondEggStall, reservedHoney, step.name, nil, lockedBase
                    else
                        -- HARD HONEY-LOCK: all mats/badges/quests ready -> pause ALL lower-priority spending!
                        firstHoneyLock = step
                        reservedHoney = math.max(reservedHoney, reqHoney)
                        firstLabel = "LOCK:" .. step.name .. " " .. P.fmtNum(honey) .. "/" .. P.fmtNum(reqHoney) .. P.fmtEta(reqHoney - honey)
                        break
                    end
                else
                    local need=not badgeOK and (unknownBadges and "Badge data pending" or "Badge gate") or (not questOK and ("Bucko "..buckoQuests.."/"..step.minBuckoQuests))
                    firstLabel = firstLabel or (step.name .. ": " .. (need or P.getTopBottleneck(inventory, step.mats, extraLock)))
                    -- If bot has 5/5 Diamond Eggs (not stalled on eggs) and is waiting on Diamond Mask mats, do NOT fall through to Phase 3-5!
                    if step.phase==1 or step.isCocoGear or step.slot=="RightGuard" or (step.isDiamondMask and not diamondEggStall) then
                        break
                    end
                end
            end
        end
    end

    if beltHold then
        firstHoneyLock=firstHoneyLock or P.PETAL
        if hasDiamond or not hasBubble then firstLabel="Belt 15B | "..(firstLabel or "Check mats") end
    end
    local cap=P.getSlotBracketCap(stats)
    local fallback = filledBees<cap and ("Hive "..filledBees.."/"..cap.."B") or (filledBees>=50 and "50 bees" or "Gear check")
    return nil, firstHoneyLock, diamondEggStall, reservedHoney, firstLabel or fallback
end

--====================================================================
-- 6. AUTO-TREATS (VICIOUS LV12 -> OVERFLOW 10/12/15, RESPECTS RESERVE)
--====================================================================
function P.baselineGoal(info)
    if not P.CFG.AUTO_BASELINE_BEE_LEVEL or info.filledBees < 25
        or not info.lowestCell or not info.lowestCell.levelKnown then return nil end
    if info.filledBees >= 35 and info.hasVicious and (not info.viciousCell or not info.viciousCell.levelKnown or info.viciousLevel < 12) then return nil end
    local goal = info.filledBees >= 40 and 10 or (info.filledBees >= 35 and 9 or 8)
    if info.lowestCell.level < goal then return goal end
    return nil
end

function P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, inBurst, touched)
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
    local baseline = P.baselineGoal(hiveInfo)
    if hiveInfo.filledBees >= 35 and vicKnown and hiveInfo.viciousLevel < 12 then
        targetCell, label = hiveInfo.viciousCell, "Vic Lv" .. hiveInfo.viciousLevel
    elseif baseline then
        local nextCost = hiveInfo.totalSlots < slotCap and P.getSlotCost(hiveInfo.totalSlots+1) or 0
        if hiveInfo.totalSlots < slotCap and nextCost <= 0 then return false end
        local live = P.readLocal("Honey")
        if not live then return false end
        availHoney = math.max(0,math.min(honey,live) - (reservedHoney or 0) - nextCost)
        targetCell = hiveInfo.lowestCell
        label = targetCell.beeType.." Lv"..targetCell.level.."->"..baseline
    elseif vicKnown and hiveInfo.viciousLevel >= 12 and hiveInfo.filledBees >= slotCap
        and hiveInfo.lowestCell and hiveInfo.lowestCell.levelKnown then
        local goal = (hiveInfo.minBeeLevel >= 12) and 15 or ((hiveInfo.minBeeLevel >= 10) and 12 or 10)
        if hiveInfo.lowestCell.level < goal then
            targetCell = hiveInfo.lowestCell
            label = targetCell.beeType .. " Lv" .. targetCell.level .. "->" .. goal
        end
    end
    if not targetCell or (touched and touched[targetCell.cellObj]) then return false end

    if treats >= P.CFG.TREAT_BATCH_MIN then
        if nearHive then
            return P.feedRegularTreats(hatchEvent, statsEvent, hiveInfo, targetCell, math.min(treats, P.CFG.TREAT_BATCH_MAX), treats, label, inBurst)
        end
        return false
    end

    if touched then return false end
    local buyQty = pickBatch(availHoney)
    if buyQty >= P.CFG.TREAT_BATCH_MIN and P.buyRegularTreatsRemote(itemEvent, statsEvent, buyQty, treats, honey-availHoney) then
        if P.isNearHive(hiveInfo) and P.isSafeHiveWindow(hiveInfo.filledBees) then
            if not P.ready() then return false end
            BUS.hiveBurstActive = true
            task.wait(0.4)
            local ok, fed = pcall(P.feedRegularTreats, hatchEvent, statsEvent, hiveInfo, targetCell, buyQty, treats + buyQty, label, true)
            if ok and fed then P.clearCycle() end

            if env.BSS_CUSTOM_PROG_GEN == MY_GEN then BUS.hiveBurstActive = false end
        end
        return true
    end
    return false
end

--====================================================================
-- 7. PHASE-GATED BLENDER (SERVER-TIME CLAIM, RESERVES & COCO FAST-TRACK)
--====================================================================
function P.getBlenderPhase(stats, eggs)
    local hasBubble  = P.bubbleDone(stats)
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
    -- At 40+ prepare the belt even before Spirit Bear gives the petal.
    if P.beltPending(stats,P.ST.lastFilledBees) then return 2 end
    -- Below 40, retain FAST_TRACK_COCO.
    -- Diamond supplies are complete during an egg stall. Cobalt cannot be bought yet.
    -- Continue Petal/Coco preparation and return to Cobalt after Diamond ownership.
    if hasDiamond and not hasCobalt then return 2 end
    if not hasPetalB and not (P.CFG.FAST_TRACK_COCO and P.getItemCount(eggs, "SpiritPetal") < 1) then return 2 end
    if not hasCoco or (hasDiamond and hasCobalt and not P.hasOwned(stats, "Crimson Guard", "RightGuard") and P.getItemCount(eggs, "Stinger") >= 80) then return 3 end
    return 4
end

-- Elite goals track total purchase costs separately from Blender eligibility.
-- Never treat the Diamond Mask's 250 missing extracts as a guard order.
function P.eliteGoals(stats,count)
    if not P.CFG.AUTO_GUARDS or count<20 or not P.hasOwned(stats,"Honey Dipper","Collector") then return end
    local eggs=stats.Eggs
    local function goal(g,key,fruit,label,lock)
        if count<g.minBees or P.hasOwned(stats,g.name,g.slot) then return nil end
        local usable=P.getItemCount(eggs,key)-lock
        local missing=math.max(0,g.mats[key]-math.max(0,usable))
        local recipe=P.RECIPES[key].mats
        return {name=g.name,key=key,fruit=fruit,label=label,held=g.mats[fruit],
            have=math.max(0,usable),missing=missing,locked=usable<0,
            need=g.mats.RoyalJelly+missing*recipe.RoyalJelly,
            berries=g.mats[fruit]+missing*recipe[fruit]}
    end
    local lock=count>=35 and not P.hasOwned(stats,"Diamond Mask","Hat") and P.DIAMOND_LOCK.BlueExtract or 0
    return goal(P.GUARDS[1],"BlueExtract","Blueberry","Blue",lock),
        goal(P.GUARDS[2],"RedExtract","Strawberry","Red",0)
end

-- Never buy surplus RJ during a belt lock. Keep earned jelly for the next missing
-- recipe so a Basic roll cannot strand the Blender just below its minimum.
function P.beltJellyNeed(stats,info)
    if not P.CFG.AUTO_BLENDER or not P.beltPending(stats,info.filledBees) then return 0 end
    local eggs=stats.Eggs
    local count,_,key=P.blendRead(stats)
    local function missing(item,target)
        return P.getItemCount(eggs,item)+(key==item and (count or 0) or 0)<target
    end
    local recipe
    if missing("StarJelly",P.PETAL.mats.StarJelly) then recipe="StarJelly"
    elseif missing("Glue",P.PETAL.mats.Glue) then recipe="Glue"
    elseif not P.hasOwned(stats,"Diamond Mask","Hat") and missing("Oil",P.DIAMOND_LOCK.Oil) then recipe="Oil"
    elseif not P.hasOwned(stats,"Diamond Mask","Hat") and missing("BlueExtract",P.DIAMOND_LOCK.BlueExtract) then recipe="BlueExtract"
    elseif not P.hasOwned(stats,"Cobalt Guard","LeftGuard") then
        if missing("Enzymes",50) then recipe="Enzymes"
        elseif missing("BlueExtract",100) then recipe="BlueExtract" end
    end
    if not recipe then return 0 end
    return P.RECIPES[recipe].mats.RoyalJelly
end

function P.guardProgress(stats,info,stock,planned)
    if P.beltPending(stats,info.filledBees) then
        P.ST.guardText="Guard | Petal Belt priority"
        info.beltRJ=P.beltJellyNeed(stats,info)
        return info.beltRJ
    end
    local blue,red=P.eliteGoals(stats,info.filledBees)
    local goal=blue or red
    if not goal then
        P.ST.guardText=not P.CFG.AUTO_GUARDS and "Guard | Off"
            or (info.filledBees<20 and "Elite Blue | 20 bees" or
            (not P.hasOwned(stats,"Honey Dipper","Collector") and "Guard | Need Honey Dipper"
            or (info.filledBees<22 and "Elite Red | 22 bees" or "Elite tiers owned or better")))
        return 0
    end
    if red and ((planned and red.name==planned.name) or (blue and blue.locked)) then goal=red end
    local qty,_,key=P.blendRead(stats)
    local pending=key==goal.key and math.min(qty or 0,goal.missing) or 0
    local need=goal.need-pending*P.RECIPES[goal.key].mats.RoyalJelly
    local fruit=P.getItemCount(stats.Eggs,goal.fruit)
    local text="Elite "..goal.label.." | Ext "..math.min(3,goal.have).."/3"
    if planned and planned.name==goal.name then text=goal.name.." | Ready"
    elseif goal.locked then text=text.." | Diamond lock"
    elseif pending>0 then text=text.." | +"..pending.." blending"
    elseif stock<need then text=text.." | RJ "..stock.."/"..need
    elseif fruit<goal.berries then text=text.." | Fruit "..fruit.."/"..goal.berries
    elseif goal.missing>0 then text=text.." | Blend"
    elseif goal==blue and P.getItemCount(stats.Eggs,"MoonCharm")<15 then text=text.." | Need 15 Moon"
    elseif goal==red then
        local g=P.GUARDS[2]
        local required=g.mats.Stinger+(P.saveStingers(g,stats,stats.Eggs,info) and P.EVENT_VICIOUS.cost or 0)
        local have=P.getItemCount(stats.Eggs,"Stinger")
        text=text..(have<required and (" | Sting "..have.."/"..required) or " | Wait purchase")
    else text=text.." | Wait purchase" end
    P.ST.guardText=text
    -- Basic rolls may spend only the surplus. This does not limit the guard order itself.
    if goal.locked then return 0 end
    if not P.CFG.AUTO_BLENDER then return goal.missing==0 and need or 0 end
    return need
end

function P.getBlenderReserve(stats, bPhase, ing, recipeKey, dLock, elite)
    -- All phases, including Elite orders. Batch size and HUD share this rule.
    if ing=="RoyalJelly" or ing=="Blueberry" then return 0 end
    if elite and elite.key==recipeKey and not elite.locked and elite.missing>0
        and ing==elite.fruit then return elite.held end
    local hasCobalt = ing == "Glitter" and recipeKey == "StarJelly" and P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
    local hasCoco = ing == "Coconut" and P.hasOwned(stats, "Coconut Clogs", "Boots")
        and P.hasOwned(stats, "Coconut Canister", "Container")
    local res = 0
    if ing == "Strawberry" or ing == "SunflowerSeed" or ing == "Pineapple" then res = 100
    elseif ing == "Coconut" then res = hasCoco and 25 or 160
    elseif ing == "MagicBean" then res = 15
    elseif ing == "Gumdrops" then res = 100
    elseif ing == "Neonberry" or ing == "SoftWax" then res = (bPhase >= 4) and 0 or 10
    elseif ing == "Glitter" and recipeKey == "StarJelly" then res = hasCobalt and 50 or 75 end

    if bPhase==1 and (P.ST.lastFilledBees or 0)>=25 and P.hasOwned(stats,"Honey Dipper","Collector") then
        if (ing=="Pineapple" or ing=="SunflowerSeed") and not P.hasOwned(stats,"Mondo Belt Bag","Belt") then
            res=math.max(res,150)
        elseif ing=="Oil" and recipeKey=="SoftWax" and not P.hasOwned(stats,"Beekeeper's Boots","Boots") then
            res=5
        elseif ing=="Enzymes" and recipeKey=="SoftWax" and not P.hasOwned(stats,"Beekeeper's Mask","Hat") then
            res=5
        end
    end
    if bPhase==1 and ing=="MoonCharm" then
        local keep=0
        if P.CFG.AUTO_PROPELLER_HAT and not P.hasOwned(stats,"Propeller Hat","Hat") then keep=5 end
        if P.CFG.AUTO_GUARDS and not P.hasOwned(stats,"Elite Blue Guard","LeftGuard") then keep=keep+15 end
        if not P.hasOwned(stats,"Porcelain Port-O-Hive","Container") then keep=keep+10 end
        res=math.max(res,keep)
    end
    if P.PETAL.mats[ing] and P.beltPending(stats,P.ST.lastFilledBees) then
        res=math.max(res,P.PETAL.mats[ing])
    end
    if dLock and P.DIAMOND_LOCK[ing] then
        res = (recipeKey == "StarJelly" and ing == "Glitter")
            and math.max(res, P.DIAMOND_LOCK.Glitter + (hasCobalt and 50 or 75))
            or math.max(res, P.DIAMOND_LOCK[ing])
    end
    return res
end

-- One scheduler and one outstanding transaction. A successful pcall is not a receipt.
function P.blendStatus(msg)
    local st=P.ST
    st.blendText="Blend | "..msg
    if st.view==4 then pcall(P.refreshHUDVisual) end
end

P.blendKeys={}
for key,recipe in pairs(P.RECIPES) do
    P.blendKeys[P.normStr(key)]=key
    P.blendKeys[P.normStr(recipe.disp)]=key
    for _,alias in ipairs(P.ITEM_ALIASES[key] or {}) do P.blendKeys[P.normStr(alias)]=key end
end

function P.blendRead(stats)
    if type(stats)~="table" or type(stats.Eggs)~="table" then return nil end
    local b=stats.BlenderState
    local alt=stats.Blender
    if type(alt)=="table" and (not b or (type(b)=="table" and
        (tonumber(b.Count or b.count) or 0)==0 and (tonumber(alt.Count or alt.count) or 0)>0)) then b=alt end
    if b==nil then b=alt end
    if b==nil or b==false then return 0 end
    if type(b)~="table" then return nil end
    local count=tonumber(b.Count or b.count)
    if not count and next(b)==nil then return 0 end
    if not count or count<0 or count%1~=0 then return nil end
    if count==0 then return 0,b end
    local name=b.Recipe or b.recipe
    if type(name)~="string" or name=="" then return nil end
    local key=P.blendKeys[P.normStr(name)]
    local stamp=tonumber(b.StartTime or b.Time or b.time or b.startTime) or 0
    if stamp>=1000000000000 then stamp=stamp/1000 end
    if stamp<0 or not (stamp<math.huge) then return nil end
    return count,b,key or name,stamp
end

function P.blendRemain(stats,b,count,stamp,seen)
    local finish=tonumber(b.EndTime or b.FinishTime or b.endTime or b.finishTime)
    if finish and finish>=1000000000000 then finish=finish/1000 end
    if finish and not (finish>0 and finish<math.huge) then finish=nil end
    if finish and stamp>0 and ((finish>=1e9)~=(stamp>=1e9) or finish<=stamp) then finish=nil end
    local due=finish or (stamp>0 and stamp+count*300+15)
    if due and due>=1e9 then
        local ok,t=pcall(function() return workspace and workspace:GetServerTimeNow() end)
        if not ok or type(t)~="number" or not (t>=1e9 and t<math.huge) then return nil end
        return due-t
    end
    if due then
        local pt=tonumber(stats.PlayTime or stats.Playtime or (type(stats.Totals)=="table" and (stats.Totals.PlayTime or stats.Totals.Playtime)))
        if pt and pt>0 and pt<math.huge and pt>=stamp then return due-pt end
        if finish then return nil end
    end
    -- Preserve the conservative full-duration fallback when no comparable clock is exposed.
    return count*300+15-(os.clock()-seen)
end

function P.blendWait(seconds,msg)
    P.ST.blenderDoneAt=os.clock()+math.max(0.1,seconds)
    P.blendStatus(msg)
end

function P.blendCheck(stats)
    local st=P.ST
    local tr=st.blenderTrack
    local now=os.clock()
    local count,b,key,stamp=P.blendRead(stats)
    if not count then P.blendWait(15,"Waiting for stats"); return false end
    local id=count>0 and (stamp.."|"..count.."|"..key) or ""
    local tx=tr.pending
    if tx then
        if tx.place then
            if count>0 then
                tr.pending=nil
                if key==tx.key then
                    P.recordSuccess("Blend:"..key)
                    P.setHUD("Blend P"..tx.phase..": "..count.."x "..key,true)
                end
            else
                if now<tx.retry then P.blendWait(tx.retry-now,"Verify order "..tx.key); return false end
                -- A late order may already have consumed ingredients. Do not immediately resend.
                tr.pending=nil
                local rec=P.RECIPES[tx.key]
                if rec.disp~=tx.key then tr.names[tx.key]=tx.name==rec.disp and tx.key or rec.disp end
                P.recordFail("Blend:"..tx.key)
                P.blendWait(P.CFG.BLENDER_INTERVAL,"Order unverified "..tx.key)
                tr.hold=st.blenderDoneAt
                return false
            end
        else
            local gain=P.getItemCount(stats.Eggs,tx.key)-tx.before
            if count>0 and id~=tx.id then
                -- Another batch is visible. Never stop it as a retry for the old one.
                tr.pending=nil
            elseif count==0 then
                if tx.credited or gain>=tx.qty then
                    tr.pending,tr.key,tr.nextOrder=nil,"",true
                    P.blendWait(st.lastActionAt+P.CFG.ACTION_COOLDOWN+0.05-now,"Claimed +"..tx.qty.." "..tx.key)
                    return true
                end
                -- Order disappeared first. Read inventory again without another StopOrder.
                tx.emptyAt=tx.emptyAt or now
                if now-tx.emptyAt<45 then
                    P.blendWait(6,"Verify mats "..tx.key)
                    return false
                end
                -- Stats may reflect spending or a manual clear. Resume only on repeated idle snapshots.
                tr.pending,tr.key=nil,""
                tr.hold=now+P.CFG.BLENDER_INTERVAL
                P.blendWait(P.CFG.BLENDER_INTERVAL,"Idle | gain unverified")
                return false
            else
                tx.emptyAt=nil
                if gain>=tx.qty then tx.credited=true end
                if tx.credited then P.blendWait(15,"Mats up | sync order"); return false end
                if now<tx.retry then P.blendWait(tx.retry-now,"Retry "..tx.key.." "..math.ceil(tx.retry-now).."s"); return false end
            end
        end
    end
    if count==0 then
        if tr.key~="" then
            tr.key=""
            tr.hold=now+6
            P.blendWait(6,"Confirm idle")
            return false
        end
        return not tr.hold or now>=tr.hold
    end
    tr.hold,tr.nextOrder=nil,nil
    if st.blendRJKey==key and not st.rjReceipt then st.blendRJKey=nil end
    if tr.key~=id then tr.key,tr.seenAt=id,now end
    local rem=P.blendRemain(stats,b,count,stamp,tr.seenAt)
    if not rem then P.blendWait(15,"Clock unavailable"); return false end
    if rem>0 then
        P.blendWait(math.max(1,rem),count.."x "..key.." "..math.ceil(rem).."s")
        return false
    end
    return false,id,count,key
end

function P.blendVerify(blenderEvent,statsEvent,action,payload)
    P.markAction()
    local ok,res
    if payload then ok,res=pcall(P.callRemote,blenderEvent,action,payload)
    else ok,res=pcall(P.callRemote,blenderEvent,action) end
    if not P.ready() then return true end
    if not ok or res==false then P.blendStatus("Request failed | checking") end
    task.wait(P.CFG.VERIFY_WAIT)
    if not P.ready() or not statsEvent.Parent then return true end
    local started,wall=os.clock(),os.time()
    local got,fresh=pcall(P.callRemote,statsEvent)
    if not P.ready() then return true end
    if not got or os.clock()-started>P.CFG.IDLE_CYCLE_INTERVAL or math.abs(os.time()-wall)>P.CFG.IDLE_CYCLE_INTERVAL+1 then
        P.blendWait(10,"Waiting for fresh stats")
        return true
    end
    P.blendCheck(fresh)
    return true
end

-- Runs after the safe Hive window. Only verified follow-up orders bypass the ordinary placement priority.
function P.blendService(blenderEvent,statsEvent,stats,itemEvent,honey,reservedHoney,honeyLocked)
    if not P.ready() or not P.CFG.AUTO_BLENDER then return false end
    if not (blenderEvent and blenderEvent.Parent and statsEvent and statsEvent.Parent) then
        P.blendStatus("Remote unavailable"); return false
    end
    local st,tr=P.ST,P.ST.blenderTrack
    local idle,id,count,key=P.blendCheck(stats)
    if not id and not (idle and tr.nextOrder) then return false end
    if idle and st.blendRJKey and st.blenderDoneAt>os.clock() then return false end
    if not P.actionReady() then
        P.blendWait(st.lastActionAt+P.CFG.ACTION_COOLDOWN+0.05-os.clock(),"Cooldown")
        return false
    end
    if idle then
        tr.nextOrder=nil
        st.blenderDoneAt=os.clock()
        return P.runBlender(blenderEvent,statsEvent,stats,itemEvent,honey,reservedHoney,honeyLocked)
    end
    if not P.RECIPES[key] then P.blendStatus("Unknown recipe "..key); return false end
    local tx=tr.pending or {id=id,key=key,qty=count,tries=0}
    tx.before=P.getItemCount(stats.Eggs,key)
    tx.tries=math.min(4,tx.tries+1)
    local waitSec=({15,30,60,180})[tx.tries]
    tx.retry=os.clock()+waitSec
    tr.pending=tx
    st.lastBlenderAt=os.clock()
    P.blendWait(waitSec,"Claiming "..key)
    return P.blendVerify(blenderEvent,statsEvent,"StopOrder")
end

-- Phase 1 only. Keep the Elite exception separate from normal crafting.
function P.mountainQueue(stats,queue,blue,red,dLock)
    local count=P.ST.lastFilledBees or 0
    if count<25 or not P.hasOwned(stats,"Honey Dipper","Collector")
        or P.beltPending(stats,count) then return end
    local boots=not P.hasOwned(stats,"Beekeeper's Boots","Boots")
    local mask=not P.hasOwned(stats,"Beekeeper's Mask","Hat")
    local wax=(P.hasOwned(stats,"Mondo Belt Bag","Belt") and 0 or 1)
    local port=not P.hasOwned(stats,"Porcelain Port-O-Hive","Container")
    local bluePort=not P.hasOwned(stats,"Blue Port-O-Hive","Container")
    local blueWax=bluePort and 2 or 0
    local waxGoal=blueWax+wax+(port and 3 or 0)
    local eggs=stats.Eggs
    local extra=math.min(math.max(0,waxGoal-P.getItemCount(eggs,"SoftWax")),
        math.floor(P.getItemCount(eggs,"Honeysuckle")/5))
    local goals={}
    local function add(key,target)
        if target<=0 then return end
        local lock=dLock and P.DIAMOND_LOCK[key] or 0
        goals[#goals+1]={key=key,target=target+lock}
    end
    if bluePort then add("BlueExtract",blue and 5 or 2) end
    add("SoftWax",blueWax+wax)
    local urgent=math.min(extra,math.max(0,blueWax+wax-P.getItemCount(eggs,"SoftWax")))
    if urgent>0 then
        add("Oil",(boots and 5 or 0)+urgent)
        add("Enzymes",(mask and 5 or 0)+urgent)
    end
    if boots then
        add("Oil",5)
        add("BlueExtract",(blue and 6 or 3)+(bluePort and 2 or 0))
        add("RedExtract",red and 6 or 3)
    end
    if mask then
        add("Enzymes",5)
        add("Glue",3)
        add("Glitter",1)
    end
    if extra>0 then
        add("Oil",(boots and 5 or 0)+extra)
        add("Enzymes",(mask and 5 or 0)+extra)
        add("SoftWax",waxGoal)
    end
    if port then add("Glitter",(mask and 1 or 0)+3) end
    if dLock then
        for _,v in ipairs(goals) do queue[#queue+1]=v end
    else
        for i=#goals,1,-1 do table.insert(queue,1,goals[i]) end
    end
end

-- Shared read-only planner for hive protection, the live preflight and order placement.
function P.blendPlan(stats,canBuy)
    local reserveRJ=0
    local chosen,amount,missing
    local shortage
    local eggs = stats.Eggs or {}
    local bPhase = P.getBlenderPhase(stats, eggs)
    local hasDiamond = P.hasOwned(stats, "Diamond Mask", "Hat")
    local hasCobalt  = P.hasOwned(stats, "Cobalt Guard", "LeftGuard")
    local hasCrimson = P.hasOwned(stats, "Crimson Guard", "RightGuard")
    local hasClog    = P.hasOwned(stats, "Coconut Clogs", "Boots")
    local hasCan     = P.hasOwned(stats, "Coconut Canister", "Container")
    local dAdd       = hasDiamond and 0 or 1
    local dLock      = (bPhase >= 2 or (P.ST.lastFilledBees or 0) >= 35) and (not hasDiamond)

    local queue
    if (P.ST.lastFilledBees or 0)<25 then
        -- Elite extracts are prepended below. Keep the Blue HQ goal after Elite ownership.
        queue={}
        local port=P.BLUE[2]
        if (P.ST.lastFilledBees or 0)>=port.minBees and P.hasOwned(stats,"Honey Dipper","Collector")
            and not P.hasOwned(stats,port.name,port.slot) then
            queue[1]={key="BlueExtract",target=port.mats.BlueExtract}
        end
    elseif bPhase == 1 then
        queue = P.bubbleDone(stats)
            and { { key = "Oil", target = 150 }, { key = "Glitter", target = 100 }, { key = "BlueExtract", target = 250 } }
            or  { { key = "Oil", target = 25 },  { key = "Glitter", target = 15 } }
        if not P.bubbleDone(stats) then
            queue[#queue+1]={key="BlueExtract",target=50}
        end
    elseif bPhase == 2 then
        local needCobalt=hasDiamond and not hasCobalt
        local wantPetalMats = P.beltPending(stats,P.ST.lastFilledBees) or
            (not P.hasOwned(stats, "Petal Belt", "Belt")
            and not (P.CFG.FAST_TRACK_COCO and P.getItemCount(eggs, "SpiritPetal") < 1))
        if wantPetalMats then
            local glReserve = (hasCobalt and 50 or 75) + (dAdd * 100)
            local sjMissing = math.max(0, 25 - P.getItemCount(eggs, "StarJelly"))
            -- Next-batch Glitter headroom above reserve so Star Jelly (3 Glitter each) never stalls at reserve floor!
            local glHeadroom = math.min(sjMissing * 3, P.CFG.BLENDER_HEAVY_BATCH * 3)
            queue = {
                { key = "Glitter", target = glReserve + glHeadroom },
                { key = "BlueExtract", target = (needCobalt and 100 or 0) + (dAdd * 250) },
                { key = "Enzymes", target = needCobalt and 50 or 0 },
                { key = "Glue", target = 100 },
                { key = "StarJelly", target = 25, needGlitter = glReserve },
            }
        else
            -- FAST_TRACK_COCO with SpiritPetal == 0: craft strictly Cobalt Guard mats without burning RJ/Glitter on Star Jelly!
            queue = {
                { key = "Glitter", target = (needCobalt and 25 or 0) + (dAdd * 100) },
                { key = "BlueExtract", target = (needCobalt and 100 or 0) + (dAdd * 250) },
                { key = "Enzymes", target = needCobalt and 50 or 0 },
            }
        end
    elseif bPhase == 3 then
        local needCrimson=hasDiamond and hasCobalt and not hasCrimson
        local tdGoal = (hasClog and 0 or 50) + (hasCan and 0 or 150)
        local tdMissing = math.max(0, tdGoal - P.getItemCount(eggs, "TropicalDrink"))
        -- Next-batch Enzymes & Oil headroom for Tropical Drink (2 Enzymes + 2 Oil each) while preserving all reserves!
        local tdSubHeadroom = math.min(tdMissing * 2, P.CFG.BLENDER_FAST_BATCH * 2)
        queue = {
            { key = "TropicalDrink", target = tdGoal },
            { key = "Enzymes",       target = tdSubHeadroom },
            { key = "Oil",           target = (needCrimson and 50 or 0) + (hasClog and 0 or 100) + (dAdd * 150) + tdSubHeadroom },
            { key = "Glue",          target = hasClog and 0 or 100 },
            { key = "BlueExtract",   target = (hasCan and 0 or 150) + (dAdd * 250) },
            { key = "RedExtract",    target = (needCrimson and 100 or 0) + (hasCan and 0 or 150) },
            { key = "Glitter",       target = (needCrimson and 25 or 0) + (dAdd * 100) },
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

    local blue,red
    if not P.beltPending(stats,P.ST.lastFilledBees) then
        blue,red=P.eliteGoals(stats,P.ST.lastFilledBees)
    end
    if bPhase==1 then P.mountainQueue(stats,queue,blue,red,dLock) end
    local function addElite(g,first)
        if not g or g.locked or g.missing<=0 then return end
        local order={key=g.key,target=P.getItemCount(eggs,g.key)+g.missing,elite=g}
        if first then table.insert(queue,1,order) else queue[#queue+1]=order end
    end
    if bPhase==1 and not dLock then
        addElite(red,true)
        addElite(blue,true)
    else
        addElite(blue,false)
        addElite(red,false)
    end

    if bPhase==4 then
        -- Subtract existing Hard Wax before budgeting its Soft Wax ingredients.
        local sw=math.max(0,75-P.getItemCount(eggs,"SwirledWax"))
        local hard=math.max(0,sw*P.RECIPES.SwirledWax.mats.HardWax-P.getItemCount(eggs,"HardWax"))
        local soft=sw*P.RECIPES.SwirledWax.mats.SoftWax+hard*P.RECIPES.HardWax.mats.SoftWax
        if soft>P.getItemCount(eggs,"SoftWax") and P.getItemCount(eggs,"Honeysuckle")>=P.RECIPES.SoftWax.mats.Honeysuckle then
            queue[#queue+1]={key="SoftWax",target=soft}
        end
    end

    -- Prefer a funded order only while it still qualifies under the current ladder.
    local funded=P.ST.blendRJKey
    if funded and not P.ST.rjReceipt and P.getItemCount(eggs,"RoyalJelly")>=P.RECIPES[funded].mats.RoyalJelly then
        for i,item in ipairs(queue) do
            if item.key==funded and item.target>P.getItemCount(eggs,funded) then
                if i>1 then table.insert(queue,1,table.remove(queue,i)) end
                break
            end
        end
    end
    local function placeBatch(rKey, deficit, elite)
        if elite then deficit=math.min(deficit,elite.missing) end
        if deficit <= 0 then return false end
        local rec = P.RECIPES[rKey]
        if not rec then return false end
        local canMake,others,availRJ=math.huge,true,0
        for ing, cost in pairs(rec.mats) do
            local avail = math.max(0, P.getItemCount(eggs, ing) - P.getBlenderReserve(stats, bPhase, ing, rKey, dLock, elite))
            if ing=="RoyalJelly" then availRJ=avail elseif avail<cost then others=false end
            canMake = math.min(canMake, math.floor(avail / cost))
        end
        local cap = rec.heavy and P.CFG.BLENDER_HEAVY_BATCH or P.CFG.BLENDER_FAST_BATCH
        local qty = math.min(deficit, (canMake == math.huge) and 0 or canMake, cap)
        local rj=rec.mats.RoyalJelly
        if others and rj and reserveRJ==0 and not P.isBackedOff("Blend:"..rKey) then reserveRJ=rj end
        if P.isBackedOff("Blend:"..rKey) then return false end
        if qty <= 0 then
            if others and rj and availRJ<rj then
                local need=math.ceil(rj-availRJ)
                local msg=rKey.." needs RoyalJelly +"..need
                if canBuy and need>=1 and need<=50 then
                    chosen,amount,missing,shortage=rKey,0,need,msg
                    return true
                end
                shortage=shortage or msg
            end
            if not shortage then
                for ing,cost in pairs(rec.mats) do
                    local left=P.getItemCount(eggs,ing)-P.getBlenderReserve(stats,bPhase,ing,rKey,dLock,elite)
                    if ing~="RoyalJelly" and left<cost then
                        local held=P.getItemCount(eggs,ing)-left
                        shortage=rKey.." needs "..ing.." +"..math.ceil(cost-left)
                            ..(held>0 and (" (keep "..held..")") or "")
                        break
                    end
                end
            end
            return false
        end

        chosen,amount=rKey,qty
        return true
    end

    for _, item in ipairs(queue) do
        local deficit = (item.target or 0) - P.getItemCount(eggs, item.key)
        if deficit > 0 and ((not item.needGlitter) or P.getItemCount(eggs, "Glitter") >= item.needGlitter) then
            if placeBatch(item.key, deficit, item.elite) then return chosen,amount,shortage,missing,reserveRJ,bPhase end
            if bPhase == 4 and P.RECIPES[item.key] then
                for _, sub in ipairs({ "Oil", "Enzymes", "RedExtract", "Glue", "Glitter", "TropicalDrink", "StarJelly" }) do
                    local per = P.RECIPES[item.key].mats[sub]
                    if per and per > 0 then
                        local subNeed = (deficit * per) - P.getItemCount(eggs, sub)
                        if subNeed > 0 and placeBatch(sub, subNeed) then return chosen,amount,shortage,missing,reserveRJ,bPhase end
                    end
                end
            end
        end
    end
    return nil,0,shortage,nil,reserveRJ,bPhase
end

function P.blendRollFloor(stats)
    local st=P.ST
    if not P.CFG.AUTO_BLENDER then return 0 end
    if P.readBlendRJ(stats.Eggs)==nil then return math.huge end
    local held=st.blendRJKey and P.RECIPES[st.blendRJKey]
    local floor=held and held.mats.RoyalJelly or 0
    if P.blendRead(stats)~=0 then return floor end
    local key,amount,shortage,missing,need=P.blendPlan(stats,true)
    return math.max(floor,need or 0)
end

function P.runBlender(blenderEvent, statsEvent, stats, itemEvent, honey, reservedHoney, honeyLocked)
    if not P.ready() or not (P.CFG.AUTO_BLENDER and blenderEvent and blenderEvent.Parent
        and statsEvent and statsEvent.Parent and type(stats) == "table" and type(stats.Eggs) == "table") then return false end
    local now,tr = os.clock(),P.ST.blenderTrack
    if tr.pending or tr.key~="" or (tr.hold and now<tr.hold) or P.blendRead(stats)~=0 then return false end
    if tr.nextOrder and P.ST.blendRJKey and now<P.ST.blenderDoneAt then return false end
    local dueWake = P.ST.blenderDoneAt > 0 and now >= P.ST.blenderDoneAt
    if (not dueWake and (now - P.ST.lastBlenderAt) < P.CFG.BLENDER_INTERVAL) or not P.actionReady() then return false end
    P.ST.lastBlenderAt,P.ST.blenderDoneAt = now,0
    local st=P.ST
    if P.readBlendRJ(stats.Eggs)==nil then
        P.blendWait(15,"Waiting for valid RJ stats")
        return false
    end
    if st.rjReceipt and P.checkBlendRJ(stats) then return true end
    local canBuy=P.CFG.AUTO_BUY_BLENDER_RJ and honeyLocked==false and itemEvent and itemEvent.Parent
        and type(honey)=="number" and type(reservedHoney)=="number" and reservedHoney>=0
    local rKey,qty,shortage,need,_,bPhase=P.blendPlan(stats,canBuy)
    if st.rjReceipt and st.rjReceipt.partial then
        P.blendStatus("RJ | Partial credit")
        if rKey and P.RECIPES[rKey].mats.RoyalJelly then return false end
    end
    if not st.rjReceipt then st.blendRJKey=nil end
    if need then
        local ownedRJ=P.getItemCount(stats.Eggs,"RoyalJelly")
        P.blendStatus(shortage)
        if not st.rjReceipt and not P.isBackedOff("BuyRJ") and honey-reservedHoney>=need*1000000 then
            local seq=st.actionSeq
            if P.buyExactRJRemote(itemEvent,statsEvent,need,ownedRJ,reservedHoney,rKey) then return true end
            if seq~=st.actionSeq then return true end
            -- Live preflight invalidated this snapshot. Replan before any other spend.
            st.blenderDoneAt=os.clock()+P.CFG.ACTION_COOLDOWN
            return true
        end
        -- Unaffordable jelly must not block another ready, no-purchase craft.
        rKey,qty=P.blendPlan(stats,false)
    end
    if not rKey then
        if st.rjReceipt and (st.rjReceipt.debit or (not st.rjReceipt.rejected and not st.rjReceipt.unchanged)) then
            shortage="RJ | Verify inventory"
        end
        P.blendStatus(shortage or ((st.lastFilledBees or 0)<25 and "Waiting for 25 bees") or ("P"..bPhase.." | No eligible order"))
        return false
    end
    if not st.rjReceipt and P.RECIPES[rKey].mats.RoyalJelly then st.blendRJKey=rKey end
    -- One placement per snapshot. Alternate spelling only after a fresh planning pass.
    local track = P.ST.blenderTrack
    track.names = track.names or {}
    local recipe = track.names[rKey] or P.RECIPES[rKey].disp
    if not P.ready() or not P.actionReady() then return false end
    track.pending={place=true,key=rKey,name=recipe,phase=bPhase,retry=os.clock()+15}
    P.blendWait(15,"Ordering "..qty.."x "..rKey)
    return P.blendVerify(blenderEvent,statsEvent,"PlaceOrder",{Recipe=recipe,Count=qty})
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
        local okR, fresh = pcall(function() return P.callRemote(statsEvent) end)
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
-- Wealth Clock shares the progression loop. Use the same time domain as ToyTimes.
function P.wealthStamp(stats)
    local toys = type(stats) == "table" and stats.ToyTimes
    if type(toys) ~= "table" then return nil end
    local raw = toys["Wealth Clock"]
    if raw==nil then raw=toys["WealthClock"] end
    if raw == nil then return 0 end
    local stamp = tonumber(raw)
    if stamp and stamp >= 0 and stamp < math.huge then return stamp end
    return nil
end

function P.wealthRemaining(stats, stamp)
    if stamp == 0 then return 0 end
    local current
    if stamp > 1000000000 then
        if not workspace then return nil end
        local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
        if ok then current = t end
    else
        local totals = type(stats.Totals) == "table" and stats.Totals or {}
        current = tonumber(stats.PlayTime or stats.Playtime or totals.PlayTime or totals.Playtime)
    end
    if type(current) ~= "number" or not (current >= stamp and current < math.huge) then return nil end
    return math.max(0, stamp + P.CFG.WEALTH_CLOCK_COOLDOWN - current)
end

function P.runWealthClock(toy, statsEvent, stats)
    local st, now = P.ST, os.clock()
    if not P.CFG.AUTO_WEALTH_CLOCK or not P.ready() or now < st.nextWealthClockAt
        or not toy or not statsEvent or not LP or not P.actionReady() then return false end
    local stamp = P.wealthStamp(stats)
    if not stamp then return false end
    local remaining = P.wealthRemaining(stats, stamp)
    if not remaining then return false end
    if remaining > 0 then
        st.nextWealthClockAt = now + remaining
        return false
    end
    if not st.clubMember then
        if now < st.nextClubCheckAt then return false end
        local ok, member = pcall(function() return LP:IsInGroup(P.CFG.BSS_CLUB_GROUP_ID) end)
        st.clubMember = ok and member == true
        if not st.clubMember then
            st.nextClubCheckAt = os.clock() + 1800
            st.nextWealthClockAt = st.nextClubCheckAt
            return false
        end
    end
    if not P.ready() or not P.actionReady() then return false end
    local tickets = P.getItemCount(stats.Eggs, "Ticket")
    local sent = pcall(function()
        if not toy.Parent or not statsEvent.Parent or not toy:IsA("RemoteEvent")
            or not statsEvent:IsA("RemoteFunction") or not P.ready() then error("Clock unavailable") end
        toy:FireServer("Wealth Clock")
    end)
    if not sent then
        st.nextWealthClockAt = os.clock() + P.CFG.BACKOFF_MIN_SEC
        return false
    end
    P.markAction()
    -- Reserve the full cooldown even when the verification snapshot arrives late.
    st.nextWealthClockAt = os.clock() + P.CFG.WEALTH_CLOCK_COOLDOWN
    task.wait(P.CFG.VERIFY_WAIT)
    if not P.ready() then return true end
    local ok, fresh = pcall(P.callRemote,statsEvent)
    if not P.ready() then return true end
    if ok and type(fresh) == "table" then
        local after = P.wealthStamp(fresh)
        local count = P.getItemCount(fresh.Eggs, "Ticket")
        if (after and after > stamp) or (tickets and count and count > tickets) then
            if after and after > stamp then
                local delay = P.wealthRemaining(fresh,after)
                if delay then st.nextWealthClockAt = math.max(st.nextWealthClockAt,os.clock()+delay) end
            end
            P.setHUD("Wealth Clock verified",true)
            return true
        end
    end
    P.setHUD("Wealth Clock unverified",true)
    return true
end

-- Read-only wake hints. All eligibility checks run again against a fresh stats reply.
function P.watchHoney(price, current)
    if type(price) ~= "number" or price <= current then return end
    local st = P.ST
    st.wakePrice = math.min(st.wakePrice or price, price)
end

function P.priceReached()
    local price = P.ST.wakePrice
    local st=P.ST
    local draw=st.honeyLabel and not st.hudCollapsed and os.clock()>=(st.nextBalanceDraw or 0)
    local watch=price and P.actionReady()
    if not draw and not watch then return false end
    local balance=P.readLocal("Honey")
    if draw then
        st.nextBalanceDraw=os.clock()+1
        pcall(P.showHoney,balance)
    end
    return watch and balance~=nil and balance>=price or false
end

function P.followGear()
    -- Four consecutive expedited refreshes at most, then a normal snapshot interval.
    local st = P.ST
    if (st.quickCount or 0) < 4 then
        st.quickCount = (st.quickCount or 0) + 1
        st.gearDue = st.lastActionAt + P.CFG.ACTION_COOLDOWN
    end
end

function P.sleepDeadline(interval)
    local now, due = os.clock(), P.ST.nextWealthClockAt
    local deadline = now + interval
    if (P.ST.eventMisses or 0)>0 then deadline=math.min(deadline,now+P.CFG.CYCLE_INTERVAL) end
    if P.ST.gearDue then
        deadline = math.min(deadline, math.max(now + 0.1, P.ST.gearDue + 0.01))
    end
    if P.CFG.AUTO_BLENDER and P.ST.blenderDoneAt > now then
        deadline = math.min(deadline, P.ST.blenderDoneAt)
    end
    if P.CFG.AUTO_WEALTH_CLOCK and due > now then deadline = math.min(deadline,due) end
    if P.ST.lastFilledBees == 0 and P.ST.firstHatchSent then
        local retry = P.ST.firstHatchSent + 10
        if retry > now then deadline = math.min(deadline,retry) end
    end
    return deadline
end

--====================================================================
-- 9. SINGLE MAIN PROGRESSION LOOP (ADAPTIVE POLLING + BUS SYNC)
--====================================================================
pcall(P.initHUD)

task.spawn(function()
    -- Rebind only at cycle boundaries. A detached folder invalidates all old handles.
    local events, itemEvent, statsEvent, hatchEvent, blenderEvent, promoEvent, toyEvent
    local function bindEvents()
        local folder = P.child(ReplicatedStorage,"Events")
        if events ~= folder then
            events = folder
            itemEvent, statsEvent, hatchEvent, blenderEvent, promoEvent, toyEvent = nil,nil,nil,nil,nil,nil
            P.clearCycle()
        end
        if not folder then return false end
        if not itemEvent or itemEvent.Parent ~= folder then itemEvent = P.child(folder,"ItemPackageEvent") end
        if not statsEvent or statsEvent.Parent ~= folder then statsEvent = P.child(folder,"RetrievePlayerStats") end
        if not hatchEvent or hatchEvent.Parent ~= folder then hatchEvent = P.child(folder,"ConstructHiveCellFromEgg") end
        if not blenderEvent or blenderEvent.Parent ~= folder then blenderEvent = P.child(folder,"BlenderCommand") end
        if not promoEvent or promoEvent.Parent ~= folder then promoEvent = P.child(folder,"PromoCodeEvent") end
        if not toyEvent or toyEvent.Parent ~= folder then toyEvent = P.child(folder,"ToyEvent") end
        return itemEvent ~= nil and statsEvent ~= nil
    end

    -- Wait passively until Hive is claimed
    local bootStats = nil
    while env.BSS_CUSTOM_PROG_GEN == MY_GEN do
        local bound, available = pcall(bindEvents)
        if not bound or not available then
            pcall(P.setHUD,"Waiting for BSS Events...",true)
        elseif P.ready() then
            local ok0, st0 = pcall(function() return P.callRemote(statsEvent) end)
            local okHive, claimed = pcall(P.analyzeHive,ok0 and st0 or nil)
            if okHive and claimed and P.ready() and ok0 and type(st0) == "table" then
                bootStats = (ok0 and type(st0) == "table") and st0 or nil
                break
            end
            P.setHUD("Waiting for Hive...", true)
        end
        task.wait(5)
    end

    if not promoEvent and bootStats and P.CFG.AUTO_REDEEM_HONEY_CODES then
        promoEvent = P.child(events,"PromoCodeEvent",5)
    end
    -- One-time starter Honey codes ONLY on fresh <15B bots
    if P.CFG.AUTO_REDEEM_HONEY_CODES and promoEvent and bootStats then
        local valid, bh = pcall(P.analyzeHive,bootStats)
        if not valid then bh = nil end
        if bh and bh.filledBees < 15 then
            task.wait(1.5)
            pcall(P.redeemStarterHoneyCodes, promoEvent, statsEvent, bootStats)
        else
            P.ST.honeyCodesDone = true
        end
    end

    while env.BSS_CUSTOM_PROG_GEN == MY_GEN do
        if BUS.isReconnecting or BUS.atlasReady ~= true then
            if env.BSS_CUSTOM_PROG_GEN == MY_GEN then BUS.hiveBurstActive = false end
            P.clearCycle()
            P.ST.progress=nil
            P.ST.rjStatus="RJ | Paused"
            P.setHUD("Paused (Reconnecting)...", true)
            task.wait(3)
        else
            P.ST.wakePrice, P.ST.gearDue = nil, nil
            local okLoop, errLoop = pcall(function()
                if not bindEvents() then
                    P.ST.pendingHiveWork, P.ST.idleWakeHoney = false, 0
                    P.setHUD("Waiting for BSS Events...",true)
                    return
                end
                P.ST.pendingHiveWork, P.ST.idleWakeHoney = false, 0
                local requested,started = os.time(),os.clock()
                local okS, stats = pcall(function() return P.callRemote(statsEvent) end)
                local observedAt,elapsed=os.time(),os.clock()-started
                if observedAt<requested or elapsed<0 or elapsed>P.CFG.IDLE_CYCLE_INTERVAL
                    or observedAt-requested>P.CFG.IDLE_CYCLE_INTERVAL+1 then
                    P.clearCycle()
                    P.ST.rjStatus="RJ | Stale stats"
                    P.setHUD("Refreshing stale stats",true)
                    return
                end
                if not P.ready() or not (okS and type(stats) == "table" and type(stats.Eggs) == "table")
                    or not P.readLocal("Honey") then
                    P.ST.rjStatus="RJ | No stats"
                    P.setHUD("Waiting for stats...",true)
                    return
                end

                local hiveInfo = P.analyzeHive(stats)
                if not hiveInfo then P.ST.rjStatus="RJ | Waiting for hive" P.setHUD("Waiting for Hive..."); return end

                local honey = P.readLocal("Honey")
                if not honey then return end
                local serverHoney = tonumber(stats.Honey)
                if serverHoney and serverHoney >= 0 then honey = math.min(honey,serverHoney) end
                local eggs       = stats.Eggs or {}
                local filledBees = hiveInfo.filledBees
                P.ST.lastFilledBees = filledBees
                P.ST.guardPeak = math.max(P.ST.guardPeak or 0,filledBees)
                local safeHiveWin = P.isSafeHiveWindow(filledBees)

                P.ST.gearPlan = { stats = stats, ranks = {} }
                local buyStep, honeyLockStep, diamondEggStall, reservedHoney, activeLabel, starterPrice, spendFloor = P.evaluateLadder(stats, eggs, hiveInfo, honey)
                local honeyLocked = (honeyLockStep ~= nil) or P.beltPending(stats,filledBees)
                local slotCap     = P.getSlotBracketCap(stats)
                hiveInfo.slotCap=slotCap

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

                -- Periodic 21-day cache hygiene (prune expired skip/gifted entries every 10 min)
                local nowPrune = os.clock()
                if (nowPrune - (P.ST.lastPruneAt or 0)) >= 600 then
                    P.ST.lastPruneAt = nowPrune
                    for k, exp in pairs(P.ST.invalidEmptyCells) do if exp <= nowPrune then P.ST.invalidEmptyCells[k] = nil end end
                    for k, exp in pairs(P.ST.rjSkipCells) do if exp <= nowPrune then P.ST.rjSkipCells[k] = nil end end
                    local gcCnt = 0
                    for _ in pairs(P.ST.giftedCache) do gcCnt = gcCnt + 1 end
                    if gcCnt > 80 then P.ST.giftedCache = {} end
                end

                local eventQueue=P.readyEventEggs(eggs,hiveInfo)
                local pendingEventEgg,pendingEventCount=eventQueue[1],#eventQueue
                local canPlaceEventEgg = pendingEventEgg ~= nil and (
                    (hiveInfo.emptyCell ~= nil and filledBees < math.min(slotCap,hiveInfo.totalSlots))
                    or (filledBees >= hiveInfo.totalSlots and #hiveInfo.eventOverwriteCells > 0)
                )

                local wantHatch    = (not pendingEventEgg or canPlaceEventEgg) and P.CFG.AUTO_HIVE_SLOTS and filledBees < slotCap
                    and hiveInfo.emptyCell ~= nil and filledBees < hiveInfo.totalSlots and totalHatchEggs > 0
                local guard,guardKeep
                if filledBees<=25 and not hiveInfo.guardCountIncomplete and not P.beltPending(stats,filledBees)
                    and (buyStep==P.BLUE[1] or buyStep==P.BLUE[2]
                    or honeyLockStep==P.BLUE[1] or honeyLockStep==P.BLUE[2]
                    or (filledBees==25 and not P.hasOwned(stats,"Blue Port-O-Hive","Container") and not buyStep)) then
                    -- A 25+ hat must still be surplus after reserving the current Blue HQ step.
                    hiveInfo.deferHat=filledBees>=25 and honey<reservedHoney+P.PROPELLER.cost
                    guard,guardKeep=P.guardPlan(stats,hiveInfo,honey,slotCap,0,false,nil,
                        not pendingEventEgg and totalHatchEggs==0)
                    if guard==P.PROPELLER and filledBees>=25 then guardKeep=reservedHoney end
                else
                    guard,guardKeep=P.guardPlan(stats,hiveInfo,honey,slotCap,reservedHoney,honeyLocked,buyStep,
                        not pendingEventEgg and totalHatchEggs==0)
                end
                if not guard then
                    guard,guardKeep=P.proShopPlan(stats,hiveInfo,honey,slotCap,reservedHoney,honeyLocked,buyStep,
                        not pendingEventEgg and totalHatchEggs==0)
                end
                if P.ST.rjReceipt then P.checkBlendRJ(stats) end
                hiveInfo.guardNeed=P.guardProgress(stats,hiveInfo,ownedRJ,guard)
                if ownedRJ>0 and #hiveInfo.ungiftedBasicCells>0 and P.CFG.AUTO_RJ_BASIC_BEES then
                    hiveInfo.blendNeed=P.blendRollFloor(stats)
                    hiveInfo.guardNeed=math.max(hiveInfo.guardNeed,hiveInfo.blendNeed)
                end
                local wantRJ = (not pendingEventEgg or canPlaceEventEgg) and P.canRollBasic(filledBees, ownedRJ, hiveInfo.guardNeed) and #hiveInfo.ungiftedBasicCells > 0
                local wantFeed     = P.CFG.AUTO_TREATS and (not honeyLocked) and (ownedTreats >= P.CFG.TREAT_BATCH_MIN)
                    and (vicNeeds12 or P.baselineGoal(hiveInfo) ~= nil or (hiveInfo.hasVicious and hiveInfo.viciousCell and hiveInfo.viciousCell.levelKnown
                        and hiveInfo.viciousLevel >= 12 and filledBees >= slotCap and hiveInfo.lowestCell
                        and hiveInfo.lowestCell.levelKnown and hiveInfo.lowestCell.level < 15))
                P.ST.pendingHiveWork = hatchEvent ~= nil and (canPlaceEventEgg or wantHatch or wantRJ or wantFeed)

                -- Compute exact wake threshold for adaptive idle polling
                if honeyLocked and honeyLockStep and honeyLockStep.cost then
                    P.ST.idleWakeHoney = math.max(reservedHoney, honeyLockStep.cost)
                elseif reservedHoney > honey then
                    P.ST.idleWakeHoney = reservedHoney
                else
                    P.ST.idleWakeHoney = 0
                end

                -- Arm only below a threshold locally and on the server. Never spin on stale stats.
                local current = P.readLocal("Honey")
                pcall(P.showHoney,current)
                if current then
                    P.watchHoney(P.ST.idleWakeHoney, current)
                    P.watchHoney(starterPrice, current)
                    if P.CFG.AUTO_HIVE_SLOTS and not honeyLocked and filledBees < slotCap
                        and not (vicNeeds12 and hiveInfo.totalSlots >= 40) then
                        if hiveInfo.emptyCell and filledBees < hiveInfo.totalSlots then
                            if not pendingEventEgg and ownedGold == 0 and ownedSilver == 0 and totalHatchEggs == 0
                                and not P.isBackedOff("BasicEgg") then
                                P.watchHoney(reservedHoney + P.getBasicEggCost(stats,filledBees), current)
                            end
                        elseif filledBees == hiveInfo.totalSlots and hiveInfo.totalSlots < slotCap and not P.isBackedOff("HiveSlot") then
                            P.watchHoney(reservedHoney + P.getSlotCost(hiveInfo.totalSlots+1), current)
                        end
                    end
                end

                P.ST.gearPlan = nil
                local bCnt,_,bName=P.blendRead(stats)
                local bTag = (bCnt and bCnt>0) and (" | B:"..bCnt.."x"..bName:sub(1,5)) or ""
                local rsvTag = (reservedHoney > 0 and not honeyLocked) and (" | RSV:" .. P.fmtNum(reservedHoney)) or ""
                local vicTag = vicNeeds12 and (" | Vic:" .. hiveInfo.viciousLevel .. "/12") or ""
                local hTag = ""
                if P.ST.pendingHiveWork and (not nearHive or not safeHiveWin) then
                    local ds = (hiveDist < 9999) and ("(" .. math.floor(hiveDist) .. ")") or ""
                    if nearHive and not safeHiveWin then
                        hTag = P.ST.firstHatchSent and " | Verify egg"
                            or (not P.ST.lastPollen and " | No stats")
                            or (not P.ST.sawFullBag and " | Wait 75%")
                            or ((P.ST.awaitHiveConfirm or (P.ST.hiveAttempts or 0) >= 2) and " | Next cycle")
                            or " | WaitConv"
                    else
                        local eggTag = pendingEventEgg or (usableGold > 0 and "Gold") or (usableSilver > 0 and "Slv") or "Egg"
                        hTag = (canPlaceEventEgg or wantHatch) and (" | Hive:" .. eggTag .. ds)
                            or ((wantRJ) and (" | Hive:RJ" .. ds) or (" | Hive:Feed" .. ds))
                    end
                end
                local spdTag = (filledBees >= 25 and hiveInfo.speedBees < 2) and (" | Spd:" .. hiveInfo.speedBees .. "/2") or ""
                local countTag = filledBees > slotCap and (filledBees .. "B | Cap " .. slotCap) or (filledBees .. "/" .. slotCap .. "B")
                local summaryStr = countTag .. " | " .. activeLabel .. rsvTag .. vicTag .. spdTag .. hTag .. bTag
                local okEta, eta = pcall(P.forecast, stats, hiveInfo, slotCap, honey, reservedHoney,
                    totalHatchEggs + pendingEventCount)
                P.ST.eta = okEta and eta or "--"
                P.describeRJ(hiveInfo,ownedRJ,hiveDist,nearHive,safeHiveWin,hatchEvent~=nil,canPlaceEventEgg or wantHatch)
                if pendingEventEgg and not canPlaceEventEgg then
                    P.ST.rjStatus=P.isBackedOff("Hatch"..pendingEventEgg) and ("RJ | Wait "..pendingEventEgg.." retry") or "RJ | Event slot reserved"
                end
                local warning=P.watchProgress(hiveInfo,activeLabel,diamondEggStall,honeyLockStep)
                BUS.progSummary = summaryStr .. warning .. " | " .. P.ST.rjStatus .. " | Seen=" .. observedAt .. " | ETA " .. P.ST.eta
                local hint
                if guard==P.PRO_SHOP[1] or guard==P.PRO_SHOP[2] then
                    hint=guard.name.." ready"
                elseif filledBees<25 and not honeyLocked and (not buyStep or buyStep.phase==1) then
                    hint=P.hatHint(stats,hiveInfo,honey,guard)
                end
                local display=hint and (countTag.." | "..hint..hTag) or summaryStr
                if filledBees>=36 and slotCap==36 then
                    local missing=activeLabel:match("^Diamond Mask: (.+)$")
                    if missing then display="Dia | "..missing.." | "..filledBees.."B"
                    elseif diamondEggStall then display="Dia | "..activeLabel
                    elseif activeLabel=="Diamond Mask retry" then
                        display="Dia | "..(P.ST.maskNote or "Retry").." "..math.ceil((P.ST.backoffUntil["Diamond Mask"] or 0)-os.clock()).."s"
                    elseif buyStep==P.DIAMOND_MASK then
                        display="Dia | "..(hiveInfo.guardCountIncomplete and "Hive incomplete" or P.ST.maskNote or "Ready")
                    elseif honeyLockStep==P.DIAMOND_MASK then
                        display="Dia | Need "..P.fullHoney(math.max(0,P.DIAMOND_MASK.cost-honey)).." Honey"
                    end
                end
                P.setHUD(display)
                if P.ST.view==2 or P.ST.view==3 or P.ST.view==5 then pcall(P.refreshHUDVisual) end

                local planSeq=P.ST.actionSeq
                -- PRIORITY 0: Post-Convert Passive Hive Burst (ONLY runs when bag is empty after convert, or 0 bees!)
                if nearHive and safeHiveWin and P.ST.pendingHiveWork then
                    BUS.hiveBurstActive = true
                    local burstDone, rjDone, evDone = 0, 0, 0
                    local curBees, curGold, curSilver, curBasic, curRJ = filledBees, usableGold, usableSilver, ownedBasic, ownedRJ
                    local usedEmptyIdx, usedBasicIdx = 0, 0
                    local touched={}
                    local function room()
                        return P.ready() and not hiveInfo.distanceRejected and not hiveInfo.unverifiedSpend and burstDone<math.min(2,P.CFG.HIVE_BURST_MAX)
                            and (filledBees>0 or burstDone==0) and P.isNearHive(hiveInfo)
                            and P.isSafeHiveWindow(filledBees)
                    end
                    local okB = pcall(function()
                        -- 0A. Highest Priority: Hatch owned Event Bee Eggs (Tabby -> Cobalt -> Festive -> Vicious; Row 1-2 first!)
                        if canPlaceEventEgg then
                            for _,eventName in ipairs(eventQueue) do
                                if not room() or P.isBackedOff("Hatch"..eventName) then return end
                                local empty=curBees<hiveInfo.totalSlots
                                if empty and curBees>=slotCap then break end
                                -- Never infer a full-hive overwrite from a just-hatched, stale snapshot.
                                local target
                                if empty then target=hiveInfo.emptyCells[usedEmptyIdx+1]
                                elseif filledBees>=hiveInfo.totalSlots then target=hiveInfo.eventOverwriteCells[usedBasicIdx+1] end
                                if not target or touched[target.cellObj] then return end
                                if not P.hatchEgg(hatchEvent,statsEvent,hiveInfo,target,eventName,curBees,true) then return end
                                touched[target.cellObj]=true
                                burstDone,evDone=burstDone+1,evDone+1
                                if empty then curBees,usedEmptyIdx=curBees+1,usedEmptyIdx+1
                                else usedBasicIdx=usedBasicIdx+1 end
                            end
                        end
                        -- Stop after 1 initial hatch when starting from 0 bees so the next cycle refreshes stats cleanly
                        if filledBees == 0 and burstDone > 0 then return end
                        -- 0B. Standard Eggs (Gold -> Silver -> Basic)
                        if wantHatch and hiveInfo.emptyCells then
                            for idx, ec in ipairs(hiveInfo.emptyCells) do
                                if idx > usedEmptyIdx then
                                    local pickEgg = (curGold > 0 and not P.isBackedOff("HatchGold")) and "Gold"
                                        or ((curSilver > 0 and not P.isBackedOff("HatchSilver")) and "Silver"
                                        or ((curBasic > 0 and not P.isBackedOff("HatchBasic")) and "Basic" or nil))
                                    if not pickEgg or curBees>=math.min(slotCap,hiveInfo.totalSlots) or not room() then break end
                                    if P.hatchEgg(hatchEvent, statsEvent, hiveInfo, ec, pickEgg, curBees, true) then
                                        touched[ec.cellObj]=true
                                        burstDone, curBees = burstDone + 1, curBees + 1
                                        if pickEgg == "Gold" then curGold = curGold - 1
                                        elseif pickEgg == "Silver" then curSilver = curSilver - 1
                                        else curBasic = curBasic - 1 end
                                        -- Freshly hatched cells wait for the next stats snapshot before any roll.
                                        if filledBees == 0 then break end
                                    else break end
                                end
                            end
                        end
                        -- 0C. Only Basics from this snapshot, after a verified conversion.
                        if wantRJ and not P.isBackedOff("RJBasic") and room() then
                            for _, bc in ipairs(hiveInfo.ungiftedBasicCells) do
                                if not touched[bc.cellObj] then
                                    if curRJ <= (hiveInfo.guardNeed or 0) or not room() then break end
                                    if P.rjUngiftedBasic(hatchEvent, statsEvent, hiveInfo, bc, true) then
                                        touched[bc.cellObj]=true
                                        burstDone, rjDone, curRJ = burstDone + 1, rjDone + 1, curRJ - 1
                                    elseif hiveInfo.unverifiedSpend or not P.ready() or (P.ST.hiveAttempts or 0) >= 2 then
                                        break
                                    end
                                end
                            end
                        end
                        -- 0F. Feed Regular Treats
                        -- Fill spare capacity with stock only, never feed a replaced cell.
                        if wantFeed and curBees==filledBees and room() then
                            if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, true, touched) then
                                burstDone = burstDone + 1
                            end
                        end
                    end)
                    if env.BSS_CUSTOM_PROG_GEN == MY_GEN then
                        BUS.hiveBurstActive = false
                        if P.ST.view==2 then pcall(P.refreshHUDVisual) end
                    end
                    if not okB or hiveInfo.unverifiedSpend or hiveInfo.distanceRejected then
                        if not okB then P.ST.rjStatus="Hive | Check failed" end
                        if filledBees>0 then P.ST.pendingHiveWork=false end
                        if burstDone > 0 then P.clearCycle() end
                        return
                    end
                    if burstDone > 0 then
                        -- Require a fresh farm+convert cycle before next burst so Atlas immediately leaves Hive to farm!
                        P.clearCycle()
                        local remEggs = curGold + curSilver + curBasic
                        P.ST.pendingHiveWork = (pendingEventCount > evDone)
                            or (remEggs > 0 and curBees < slotCap and curBees < hiveInfo.totalSlots)
                            or (P.canRollBasic(curBees,curRJ,hiveInfo.guardNeed) and #hiveInfo.ungiftedBasicCells > rjDone)
                            or wantFeed
                        return
                    end
                end

                -- Avoid a 0.5s remote polling loop if every candidate is temporarily blocked.
                if nearHive and safeHiveWin and P.ST.pendingHiveWork then P.ST.pendingHiveWork=false end
                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- Mature orders cannot be starved by purchases. Use the current snapshot only.
                -- A claim follow-up can run ahead of gear, so protect its entire pending price.
                local blendKeep=P.blendBudget(buyStep,reservedHoney,starterPrice,spendFloor)
                if P.blendService(blenderEvent,statsEvent,stats,itemEvent,honey,blendKeep,honeyLocked) then return end
                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 0.5: Auto-Equip Best Owned Gear (if laggy buy or respawn left old gear equipped)
                if P.runAutoEquipBestGear(itemEvent, statsEvent, stats) then
                    P.followGear()
                    return
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- Optional catch-up. A dispatched attempt invalidates this snapshot even on timeout.
                if guard and P.canSpend(guard.cost,guardKeep) then
                    if P.buyGearRemote(itemEvent,statsEvent,guard.name,"Accessory",guard.slot,guard.cost,stats,hiveInfo,guardKeep) then
                        local msg="Bought "..guard.name.."!"
                        if guard~=P.PROPELLER then P.ST.guardText=msg end
                        P.setHUD(msg,true)
                        P.followGear()
                        return
                    end
                    if not P.ready() or P.ST.actionSeq~=planSeq then return end
                end
                -- PRIORITY 1: Buy Ready Priority Gear
                if buyStep then
                    if P.buyGearRemote(itemEvent, statsEvent, buyStep.name, buyStep.cat, buyStep.slot, buyStep.cost, stats, hiveInfo, spendFloor) then
                        if P.MILESTONE_GEAR[buyStep.name] then
                            local m = "Bought " .. buyStep.name .. "!"
                            BUS.milestoneMsg = (type(BUS.milestoneMsg) == "string" and #BUS.milestoneMsg > 0) and (BUS.milestoneMsg .. " + " .. m) or m
                        end
                        P.setHUD("Bought " .. buyStep.name .. "!", true)
                        P.followGear()
                        return
                    end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 1B: Auto Event Bees (Tabby -> Cobalt -> Festive w/ Earned Tickets; Vicious w/ 250 Stingers)
                -- Alternating unconfirmed Vicious and ticket attempts can otherwise consume
                -- every snapshot. Reserve one fresh pass for lower priorities after two.
                if (P.ST.eventMisses or 0)>=2 then
                    P.ST.eventMisses=0
                else
                    if not toyEvent or toyEvent.Parent~=events then toyEvent=P.child(events,"ToyEvent") end
                    local bought=P.runAutoEventBees(itemEvent,statsEvent,stats,eggs,hiveInfo,toyEvent)
                    if bought then P.ST.eventMisses=0; return end
                    if P.ST.actionSeq~=planSeq then
                        P.ST.eventMisses=(P.ST.eventMisses or 0)+1
                        return
                    end
                    P.ST.eventMisses=0
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 2: Vicious Lv12 Treats (strictly respects reservedHoney!)
                if vicNeeds12 and not honeyLocked then
                    if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, false) then
                        return
                    end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 3: Hive Slots & Basic Eggs (strictly respects honeyLocked AND reservedHoney for ALL slots!)
                if P.CFG.AUTO_HIVE_SLOTS and not honeyLocked and filledBees < slotCap then
                    if not (vicNeeds12 and hiveInfo.totalSlots >= 40) then
                        local availHoney = math.max(0, honey - reservedHoney)
                        local openEmpty = math.max(0, math.min(slotCap, hiveInfo.totalSlots) - filledBees)
                        if hiveInfo.emptyCell and openEmpty > 0 then
                            -- Skip buying Basic Eggs while Silver/Gold Eggs are available to hatch (saves Honey!)
                            local maxStock = (filledBees < 25) and math.min(3, openEmpty) or 1
                            if pendingEventEgg == nil and P.getItemCount(eggs,"Gold") == 0 and P.getItemCount(eggs,"Silver") == 0 and usableFreeEggs == 0 and totalHatchEggs < maxStock then
                                local eggCost = P.getBasicEggCost(stats, filledBees)
                                if availHoney >= eggCost then
                                    if P.buyBasicEggRemote(itemEvent, statsEvent, ownedBasic, filledBees, eggCost,reservedHoney) then
                                        if P.ready() and P.isNearHive(hiveInfo) and P.isSafeHiveWindow(filledBees) then
                                            BUS.hiveBurstActive = true
                                            task.wait(0.45)
                                            local ok, hatched = pcall(P.hatchEgg,hatchEvent,statsEvent,hiveInfo,hiveInfo.emptyCell,"Basic",filledBees,true)
                                            if ok and hatched then P.clearCycle() end

                                            if env.BSS_CUSTOM_PROG_GEN == MY_GEN then BUS.hiveBurstActive = false end
                                        end
                                        return
                                    end
                                end
                            end
                        elseif openEmpty == 0 and hiveInfo.totalSlots < slotCap then
                            local slotCost = P.getSlotCost(hiveInfo.totalSlots + 1)
                            if availHoney >= slotCost then
                                if P.buyHiveSlotRemote(itemEvent, statsEvent, hiveInfo.totalSlots,reservedHoney,stats,hiveInfo) then
                                    if pendingEventEgg or totalHatchEggs > 0 then P.ST.pendingHiveWork = true end
                                    local remaining = availHoney - slotCost
                                    if not pendingEventEgg and usableFreeEggs == 0 and ownedBasic == 0
                                        and P.getItemCount(eggs,"Gold") == 0 and P.getItemCount(eggs,"Silver") == 0
                                        and remaining >= P.getBasicEggCost(stats,filledBees) then
                                        P.chainBasicEgg(itemEvent,statsEvent,hiveInfo,remaining,reservedHoney)
                                    end
                                    return
                                end
                            end
                        end
                    end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 4: Side-Track Sprinklers (strictly respects honeyLocked AND reservedHoney!)
                if P.CFG.BUY_SPRINKLERS and not honeyLocked then
                    local availHoney = math.max(0, honey - reservedHoney)
                    for _, sp in ipairs(P.SIDE_SPRINKLERS) do
                        if not P.hasOwned(stats, sp.name, sp.slot) then
                            local cnt, readable = P.countBadgesAtLeast(stats, sp.minBadgeRank)
                            if ((not readable) or cnt >= sp.minBadgeCount) and not P.isBackedOff(sp.name) and availHoney >= sp.cost then
                                if P.buyGearRemote(itemEvent, statsEvent, sp.name, sp.cat, sp.slot, sp.cost, stats, hiveInfo, reservedHoney) then
                                    P.setHUD("Bought " .. sp.name .. "!", true)
                                    return
                                end
                            end
                            break
                        end
                    end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 5: Overflow Auto-Treats (respects reservedHoney)
                if not vicNeeds12 and not honeyLocked then
                    if P.runAutoTreats(itemEvent, hatchEvent, statsEvent, eggs, hiveInfo, honey, slotCap, honeyLocked, reservedHoney, false) then
                        return
                    end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 5B: True Surplus-Only Royal Jelly Buyer (strictly above reservedHoney AND next Hive Slot cost!)
                if P.CFG.AUTO_BUY_SURPLUS_RJ and not honeyLocked and filledBees >= 25 and ownedRJ < P.CFG.RJ_TARGET_STOCK then
                    local slotReserve = (hiveInfo.totalSlots < slotCap) and P.getSlotCost(hiveInfo.totalSlots + 1) or 0
                    local availRJ = math.max(0, honey - reservedHoney - (slotReserve or 0))
                    if slotReserve and (hiveInfo.totalSlots >= slotCap or slotReserve > 0) and availRJ >= 10000000 then
                        local needRJ = P.CFG.RJ_TARGET_STOCK - ownedRJ
                        local affRJ = math.floor(availRJ / 1000000)
                        local buyRJ = math.min(needRJ, affRJ, 50)
                        if buyRJ >= 10 and P.buySurplusRJRemote(itemEvent, statsEvent, buyRJ, ownedRJ, reservedHoney + slotReserve) then
                            return
                        end
                    end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 6: Phase-Gated Auto-Blender
                if P.runBlender(blenderEvent,statsEvent,stats,itemEvent,honey,blendKeep,honeyLocked) then return end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 6B: Wealth Clock, only after higher priorities yield.
                if P.CFG.AUTO_WEALTH_CLOCK then
                    if not toyEvent or not toyEvent.Parent then toyEvent = P.child(events,"ToyEvent") end
                    if P.runWealthClock(toyEvent,statsEvent,stats) then return end
                end

                if not P.ready() or P.ST.actionSeq~=planSeq then return end
                -- PRIORITY 7: Evergreen No-Group Ticket & Material Codes (Connoisseur, 38217, Bopmaster, Cog, Crawlers, Roof, etc.)
                if P.CFG.AUTO_REDEEM_TICKET_CODES and promoEvent then
                    P.redeemNextTicketCode(promoEvent, stats)
                end
            end)

            if env.BSS_CUSTOM_PROG_GEN == MY_GEN then BUS.hiveBurstActive = false end
            P.ST.gearPlan = nil
            if not okLoop or not P.ST.gearDue then P.ST.quickCount = 0 end
            if not okLoop and errLoop then
                P.setHUD("Err: " .. tostring(errLoop):sub(1, 26), true)
            end

            -- Adaptive Zero-Remote Sleep (Hive proximity wakeup | Idle Honey wakeup)
            if P.ST.pendingHiveWork then
                local dl = P.sleepDeadline(P.CFG.CYCLE_INTERVAL)
                while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting and os.clock() < dl do
                    task.wait(math.max(0, math.min(P.CFG.HIVE_WINDOW_POLL, dl - os.clock())))
                    -- Update local pollen tracker every 0.5s; wake the instant post-convert window opens at Hive!
                    if P.isSafeHiveWindow(P.ST.lastFilledBees) and (os.clock() - P.ST.lastActionAt) >= 1.0 and P.isNearHive(P.ST.lastHiveRef) then
                        break
                    end
                    if P.priceReached() then break end
                end
            elseif P.ST.idleWakeHoney > 0 and (os.clock() - P.ST.lastBlenderAt) < (P.CFG.BLENDER_INTERVAL - 10) then
                local dl = P.sleepDeadline(P.CFG.IDLE_CYCLE_INTERVAL)
                while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting and os.clock() < dl do
                    task.wait(math.max(0, math.min(1.5, dl - os.clock())))
                    P.updatePollenTracker()
                    if P.priceReached() then break end
                end
            else
                local dl = P.sleepDeadline(P.CFG.CYCLE_INTERVAL)
                while env.BSS_CUSTOM_PROG_GEN == MY_GEN and not BUS.isReconnecting and os.clock() < dl do
                    task.wait(math.max(0, math.min(2.5, dl - os.clock())))
                    P.updatePollenTracker()
                    if P.priceReached() then break end
                end
            end
        end
    end
end)
