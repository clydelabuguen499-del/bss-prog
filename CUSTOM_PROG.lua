-- ==========================================
-- BSS MACRO-BLUE PROGRESSION — FULL-LIFECYCLE FINAL (v59)
-- Set "prog": false and "progblender": false in Atlas JSON
-- ==========================================
local CONFIG = {
  CHECK_INTERVAL          = 4,     -- Check kada 4s para mabilis ang 1-by-1 egg buy
  TWEEN_SPEED             = 115,   -- Smooth tween speed (studs/sec)
  AUTO_CLAIM_CODES        = true,  -- Auto-redeem ng 8 starter codes (1x per account, saved!)
  AUTO_HATCH_EGG          = true,  -- Auto-buy & hatch Basic Egg isa-isa hanggang target bees
  AUTO_HATCH_SILVER_GOLD  = true,  -- Auto-hatch Silver & Gold Eggs sa empty hive slot (Diamond Eggs PROTECTED!)
  AUTO_EVENT_BEES         = true,  -- Auto-buy (Tickets) & hatch Event Bees: Tabby -> Cobalt -> Festive
  EVENT_REPLACE_BASIC     = true,  -- Kung puno ang hive, puwedeng ipalit ang Event Bee sa non-gifted Basic Bee lang
  AUTO_RJ_BASIC_BEES      = true,  -- Bawat normal Basic Bee lalagyan ng RJ (Gifted Basic = AS IS!)
  RJ_KEEP_RESERVE         = 0,     -- Ilang RJ ang ititira (0 = gamitin agad sa Basic Bees)
  FIX_FIRST_EGG_STUCK     = true,  -- Pure Tween Hive refresh pag stuck sa 1st bee convert
  AUTO_FIELD_UPGRADE      = true,  -- Auto-switch ng Atlas field1 & best fields sa 5/10/15/35 Bees
  SYNC_ATLAS_JSON_FILE    = true,  -- I-save din ang upgraded fields sa Atlas JSON file ng clone
  SYNC_ATLAS_ADVANCED     = false, -- false = ONLY sync proven 4 field string keys (prevents Atlas live memory/JSON freeze!)
  BUY_GREEN_PLANTERS      = true,  -- Parallel auto-buy ng Green-Arrow Planters
  BUY_SPRINKLERS          = true,  -- Parallel auto-buy ng Sprinklers (Basic -> Supreme Saturator)
  AUTO_BLENDER            = true,  -- Auto-craft ng kulang na materials sa Blender
  AUTO_BUY_RJ_FOR_BLENDER = true,  -- Auto-buy ng SAKTONG RJ para sa Blender mats (15+ Bees, 1M/RJ, 0 sobra!)
  RJ_UNIT_COST            = 1000000, -- Presyo ng 1 Royal Jelly sa BSS (1M Honey)
  MAX_RJ_BUY_PER_ORDER    = 10000, -- Max RJ na puwedeng bilhin sa 1 bulk Blender order
  BLENDER_MAX_BATCH       = 999,   -- Max items per craft batch (hanggang max na kaya, hindi lalagpas sa goal!)
  SKIP_COBALT_FOR_DIAMOND = false, -- true kung laktawan muna Cobalt Guard
  STRICT_MIDGAME          = false, -- false = di maiipit sa Spirit Petal/Eggs/Stingers
  ALLOW_SHOP_PAD_FALLBACK = false, -- false = 100% Pure Remote lang (walang pupunta sa Shop Pad / walang BuyButton bug!)
  SHOW_STATUS_HUD         = true,  -- Maliit na 1-line status HUD
  AUTO_NECTAR_VIALS       = true,  -- Module 2: Auto-condense Comforting/Refreshing Vials at 35B+
  AUTO_DIAMOND_EGG_TICKETS = true, -- Module 3: Ticket Tent Step 4 Diamond Eggs (max 4 pre-30B lid)
  AUTO_STAR_TREAT         = true,  -- Module 3: Ticket Tent Step 5 Star Treats -> Event Bees order
  AUTO_VICIOUS_BEE        = true,  -- Module 3: Claim Vicious Bee (250 Stingers) before Guards
  AUTO_GUMMY_BEE          = true,  -- Module 3: Auto-claim Gummy Bee (2,500 Gumdrops) via Pure-Remote ToyEvent
  AUTO_PUPPY_BEE_POST_SSA = true,  -- Module 3: Post-SSA Puppy Bee (500T) after Diamond Mask + 1x SSA
  AUTO_LEVEL_VICIOUS      = true,  -- Module 3: Level Vicious Bee to Lv12 at 35B+ for Coconut Crab
  AUTO_LEVEL_HIVE         = true,  -- Module 5: Whole-hive Regular Treat leveler (30B->Lv9 .. 45B+Gifted Puppy->Lv15)
  AUTO_GIFTED_BASIC_ROLL  = true,  -- Module 5: BASIC_EGG_MODE roller (35B+, Bubble+Porcelain, >=500M)
  AUTO_GIFTED_29_COLLECT  = true,  -- Module 5: GIFTED_COLLECT_MODE (<40 Gifted Types, >1.3x next queue)
  AUTO_STAR_EGG_HATCH     = true,  -- Module 5: STAR_EGG_GUARD (ONLY hatch at 29/29 active NON_MYTHIC_29)
  AUTO_FAV_FRUIT_MYTHIC   = false, -- Disabled in v57 (keeps Regular Treats & Quests intact; ZERO 50-fruit feeding)
  AUTO_STAR_AMULET_LADDER = true,  -- Module 5: Strict 1-buy-per-tier Star Amulet Ladder (Bronze->Silver->Gold->Diamond->1x Supreme)
  ONE_ROLL_PER_STAR_AMULET = true, -- true = strictly 1 purchase per tier, NEVER reroll any tier (including Supreme Star Amulet!)
  AUTO_SSA_ROLL           = true,  -- Module 5: Supreme Star Amulet at 40+ Gifted + Diamond Mask (1x when ONE_ROLL_PER_STAR_AMULET=true)
  AUTO_HIVE_COMP          = true,  -- Module 5: Pre-SSA & Post-SSA unprotected slot hive composition targets
  AUTO_FREE_DISPENSERS    = true,  -- Clean-account Pure-Remote ToyEvent Dispensers (NO group required!)
  AUTO_QUEST_ROUTING      = true,  -- Module 6: Quest tracking/accept, Black Bear Q35 Diamond Egg cap, Translators & Petals
  DISCORD_WEBHOOK         = "",    -- Optional 49-bot Discord Webhook URL (empty = disabled)
  STUCK_ALERT_MIN         = 60,    -- Stuck-bot watchdog alert threshold in minutes
}

-- 0. STARTER MATERIAL CODES (Walang boost codes)
local STARTER_CODES = {
  "BeesBuzz123",
  "38217",
  "BopMaster",
  "Connoisseur",
  "Crawlers",
  "Nectar",
  "Roof",
  "Wax",
}

-- 0B. AUTO-FIELD TIERS BY BEE COUNT (Macro-Blue Safe: skip Stump Snail & Coconut Crab)
local FIELD_TIERS = {
  { minBees = 0,  field1 = "Dandelion Field",  blue = "Blue Flower Field", red = "Mushroom Field",   white = "Sunflower Field", anchor = nil,         convertPct = 95, maxGatherMin = 10 },
  { minBees = 5,  field1 = "Bamboo Field",     blue = "Bamboo Field",      red = "Strawberry Field", white = "Spider Field",    anchor = nil,         convertPct = 95, maxGatherMin = 10 },
  { minBees = 10, field1 = "Bamboo Field",     blue = "Bamboo Field",      red = "Strawberry Field", white = "Pineapple Patch", anchor = nil,         convertPct = 95, maxGatherMin = 10 },
  { minBees = 15, field1 = "Pine Tree Forest", blue = "Pine Tree Forest",  red = "Rose Field",       white = "Pumpkin Patch",   anchor = "UpperLeft", convertPct = 95, maxGatherMin = 12 },
  { minBees = 35, field1 = "Pine Tree Forest", blue = "Pine Tree Forest",  red = "Pepper Patch",     white = "Pumpkin Patch",   anchor = "UpperLeft", convertPct = 95, maxGatherMin = 12 },
}

-- 0C. EVENT BEE ORDER (Ticket Tent: Tabby -> Cobalt -> Festive)
local EVENT_BEE_ORDER = {
  {
    id = "Tabby",
    display = "Tabby Bee",
    ticketCost = 500,
    eggKeys = { "Tabby", "TabbyBee", "TabbyEgg", "TabbyBeeJelly", "TabbyJelly" },
    buyTypes = { "Tabby", "TabbyBee", "Tabby Bee Egg", "Tabby Egg" },
  },
  {
    id = "Cobalt",
    display = "Cobalt Bee",
    ticketCost = 250,
    eggKeys = { "Cobalt", "CobaltBee", "CobaltEgg", "CobaltBeeJelly", "CobaltJelly" },
    buyTypes = { "Cobalt", "CobaltBee", "Cobalt Bee Egg", "Cobalt Egg" },
  },
  {
    id = "Festive",
    display = "Festive Bee",
    ticketCost = 500,
    eggKeys = { "Festive", "FestiveBee", "FestiveEgg", "FestiveBeeJelly", "FestiveJelly" },
    buyTypes = { "Festive", "FestiveBee", "Festive Bee Egg", "Festive Egg" },
  },
}

-- 0D. SPECIAL EGGS TO AUTO-HATCH INTO EMPTY SLOTS ONLY (NEVER Diamond Eggs!)
local SPECIAL_EMPTY_SLOT_EGGS = {
  { label = "Gold Egg",   keys = { "Gold", "GoldEgg" } },
  { label = "Silver Egg", keys = { "Silver", "SilverEgg" } },
}



-- 1. MAIN PROGRESSION (v59 Live BSS Verified Recipes & Non-Blocking Material Gates; HARD SKIPS: Honeycomb Belt, Bucko/Riley Guards, Honey/Fire Masks)
local PROGRESSION = {
  -- [PAGE 2: 0 - 25 BEES (VERIFIED LIVE MATS + NON-BLOCKING MAT GATES)]
  { phase = "early", type = "item", name = "Magnet",         cat = "Collector", slot = "Collector", cost = 5500 },
  { phase = "early", type = "item", name = "Backpack",       cat = "Container", slot = "Container", cost = 5500 },
  { phase = "early", type = "bees", target = 5 },
  { phase = "early", type = "item", name = "Vacuum",         cat = "Collector", slot = "Collector", cost = 14000 },
  { phase = "early", type = "item", name = "Belt Pocket",    cat = "Accessory", slot = "Belt",      cost = 14000,
   nonBlockingOnMats = true, mats = { SunflowerSeed = 10 } },
  { phase = "early", type = "item", name = "Helmet",         cat = "Accessory", slot = "Hat",       cost = 30000,
   nonBlockingOnMats = true, mats = { Pineapple = 5, MoonCharm = 1 } },
  { phase = "early", type = "item", name = "Mega-Jug",       cat = "Container", slot = "Container", cost = 50000 },
  { phase = "early", type = "bees", target = 10 },
  { phase = "early", type = "item", name = "Pulsar",         cat = "Collector", slot = "Collector", cost = 125000 },
  { phase = "early", type = "item", name = "Compressor",     cat = "Container", slot = "Container", cost = 160000 },
  { phase = "early", type = "bees", target = 15 },
  { phase = "early", type = "item", name = "Electro-Magnet", cat = "Collector", slot = "Collector", cost = 300000 },
  { phase = "early", type = "item", name = "Port-O-Hive",    cat = "Container", slot = "Container", cost = 1250000 },
  { phase = "early", type = "item", name = "Honey Dipper",   cat = "Collector", slot = "Collector", cost = 1500000 },
  { phase = "early", type = "bees", target = 20 },
  { phase = "early", type = "item", name = "Propeller Hat",  cat = "Accessory", slot = "Hat",       cost = 2500000,
   nonBlockingOnMats = true, mats = { Gumdrops = 25, Pineapple = 100, MoonCharm = 5 } },
  { phase = "early", type = "item", name = "Bubble Wand",    cat = "Collector", slot = "Collector", cost = 3500000 },
  { phase = "early", type = "bees", target = 25 },

  -- [PAGE 3: 25 - 35 BEES (VERIFIED LIVE MATS + FULL MONDO SET + EARLY BUBBLE MASK + NON-BLOCKING MAT GEAR)]
  { phase = "early", type = "item", name = "Glider",                cat = "Accessory", slot = "Parachute", cost = 5000000 },
  { phase = "early", type = "item", name = "Blue Port-O-Hive",      cat = "Container", slot = "Container", cost = 12500000,
   nonBlockingOnMats = true, mats = { BlueExtract = 2, SoftWax = 2 } },
  { phase = "early", type = "item", name = "Mondo Belt Bag",        cat = "Accessory", slot = "Belt",      cost = 12400000,
   nonBlockingOnMats = true, mats = { SoftWax = 1, Pineapple = 150, SunflowerSeed = 150, Stinger = 10 } },
  { phase = "early", type = "item", name = "Beekeeper's Boots",     cat = "Accessory", slot = "Boots",     cost = 15000000,
   nonBlockingOnMats = true, mats = { Oil = 5, RedExtract = 3, BlueExtract = 3 } },
  { phase = "early", type = "item", name = "Beekeeper's Mask",      cat = "Accessory", slot = "Hat",       cost = 20000000,
   nonBlockingOnMats = true, mats = { Enzymes = 5, Glue = 3, Glitter = 1 } },
  { phase = "early", type = "item", name = "Elite Blue Guard",      cat = "Accessory", slot = "LeftGuard", cost = 5000000,
   nonBlockingOnMats = true, mats = { BlueExtract = 3, Blueberry = 50, RoyalJelly = 5, MoonCharm = 15 } },
  { phase = "early", type = "bees", target = 30 },
  { phase = "early", type = "item", name = "Elite Red Guard",       cat = "Accessory", slot = "RightGuard", cost = 5000000,
   nonBlockingOnMats = true, mats = { RedExtract = 3, Strawberry = 50, RoyalJelly = 5, Stinger = 5 } },
  { phase = "early", type = "item", name = "Porcelain Dipper",      cat = "Collector", slot = "Collector", cost = 150000000 },
  { phase = "early", type = "item", name = "Bubble Mask",           cat = "Accessory", slot = "Hat",       cost = 100000000,
   nonBlockingOnMats = true, mats = { Blueberry = 500, BlueExtract = 50, Oil = 25, Glitter = 15 } },
  { phase = "early", type = "bees", target = 33 },
  { phase = "early", type = "item", name = "Porcelain Port-O-Hive", cat = "Container", slot = "Container", cost = 250000000,
   nonBlockingOnMats = true, mats = { Glitter = 3, SoftWax = 3, MoonCharm = 10 } },
  { phase = "early", type = "bees", target = 35 },

  -- [PAGE 4: 35 - 45 BEES (40B -> DIAMOND MASK -> COBALT GUARD -> 43B -> SSA POP STAR RUSH -> PETAL BELT)]
  { phase = "mid",   type = "bees", target = 40 },
  { phase = "mid",   type = "item", name = "Diamond Mask",          cat = "Accessory", slot = "Hat",       cost = 5000000000,
   nonBlockingOnMats = true, blendMinBees = 35, blendNeedBubbleMask = true,
   mats = { BlueExtract = 250, Oil = 150, Glitter = 100, Diamond = 5, ComfortingVial = 1 } },
  { phase = "mid",   type = "item", name = "Cobalt Guard",          cat = "Accessory", slot = "LeftGuard", cost = 200000000,
   nonBlockingOnMats = true, optionalCobalt = true, needDiamondMask = true, needViciousBeforeStinger = true,
   blendMinBees = 40, blendNeedBubbleMask = true,
   mats = { BlueExtract = 100, Stinger = 100, Enzymes = 50, Glitter = 25 } },
  { phase = "mid",   type = "bees", target = 43, needDiamondMask = true },
  { phase = "mid",   type = "ssa_popstar", name = "Supreme Star Amulet", minGiftedTypes = 40, cost = 10000000000, needDiamondMask = true },
  { phase = "mid",   type = "item", name = "Petal Belt",            cat = "Accessory", slot = "Belt",      cost = 15000000000,
   nonBlockingOnMats = true, blendMinBees = 38, blendNeedBubbleMask = true,
   mats = { SpiritPetal = 1, StarJelly = 25, Glitter = 50, Glue = 100 } },
  { phase = "mid",   type = "bees", target = 45, needPopStar = true },
  { phase = "mid",   type = "item", name = "Coconut Canister",      cat = "Container", slot = "Container", cost = 25000000000,
   nonBlockingOnMats = true, blendMinBees = 40, blendNeedBubbleMask = true,
   mats = { Coconut = 250, TropicalDrink = 150, RedExtract = 150, BlueExtract = 150, RefreshingVial = 2 } },
  { phase = "mid",   type = "item", name = "Coconut Clogs",         cat = "Accessory", slot = "Boots",     cost = 10000000000,
   nonBlockingOnMats = true, blendMinBees = 40, blendNeedBubbleMask = true,
   mats = { Coconut = 150, TropicalDrink = 50, Glue = 100, Oil = 100, RefreshingVial = 1 } },
  { phase = "mid",   type = "item", name = "Petal Wand",            cat = "Collector", slot = "Collector", cost = 1500000000,
   nonBlockingOnMats = true, needPetalBelt = true, blendMinBees = 40, blendNeedBubbleMask = true,
   mats = { SpiritPetal = 1, StarJelly = 10, Glitter = 25, Enzymes = 75 } },
  { phase = "mid",   type = "item", name = "Crimson Guard",         cat = "Accessory", slot = "RightGuard", cost = 200000000,
   nonBlockingOnMats = true, needCocoSet = true, needViciousBeforeStinger = true, blendMinBees = 43, blendNeedBubbleMask = true,
   mats = { RedExtract = 100, Stinger = 100, Oil = 50, Glitter = 25 } },

  -- [PAGE 5: 50 BEES + MACRO OVER 18H BLUE ENDGAME]
  { phase = "late",  type = "bees", target = 50, needPopStar = true },
  { phase = "late",  type = "item", name = "Tide Popper",           cat = "Collector", slot = "Collector", cost = 2500000000000,
   nonBlockingOnMats = true, minBuckoQuests = 250, blendMinBees = 48, blendNeedBubbleMask = true,
   mats = { BlueExtract = 1500, Stinger = 150, TropicalDrink = 150, SwirledWax = 75, SuperSmoothie = 50, ComfortingVial = 3 } },
  { phase = "late",  type = "item", name = "Hydroponic Planter",    cat = "Planter",   cost = 750000000000,
   nonBlockingOnMats = true, minBuckoQuests = 150, blendMinBees = 48, blendNeedBubbleMask = true,
   mats = { MagicBean = 75, BlueExtract = 750, SoftWax = 500, CausticWax = 25, Turpentine = 1 } },
  { phase = "late",  type = "item", name = "Petal Planter",         cat = "Planter",   cost = 5000000000000,
   nonBlockingOnMats = true, blendMinBees = 48, blendNeedBubbleMask = true,
   mats = { MagicBean = 100, Glitter = 100, SoftWax = 250, SwirledWax = 50, SuperSmoothie = 25 } },
  { phase = "late",  type = "item", name = "Coconut Belt",          cat = "Accessory", slot = "Belt",      cost = 7500000000000,
   nonBlockingOnMats = true, blendMinBees = 48, blendNeedBubbleMask = true,
   mats = { Coconut = 500, TropicalDrink = 1500, PurplePotion = 200, HardWax = 200, RefreshingVial = 3, Turpentine = 3 } },
}

-- 2. PARALLEL PLANTERS (v59 Exact Recipes + Early Soft Wax Guard; Plastic Planter exempt!)
local GREEN_ARROW_PLANTERS = {
  { minBees = 10, name = "Plastic Planter",   cat = "Planter", cost = 750000,    exemptSoftWaxGuard = true,
   mats = { MagicBean = 3, SoftWax = 1 } },
  { minBees = 15, name = "Candy Planter",     cat = "Planter", cost = 5000000,   useSoftWaxGuard = true,
   mats = { MagicBean = 5, Gumdrops = 30, JellyBean = 3, SoftWax = 5 } },
  { minBees = 25, name = "Blue Clay Planter", cat = "Planter", cost = 10000000,  needBubbleOrBlueExt65 = true, useSoftWaxGuard = true,
   mats = { MagicBean = 5, BlueExtract = 15, SoftWax = 20 } },
  { minBees = 25, name = "Tacky Planter",     cat = "Planter", cost = 50000000,  needBubbleMask = true, useSoftWaxGuard = true,
   mats = { MagicBean = 10, PurplePotion = 1, HardWax = 5, SoftWax = 20 } },
  { minBees = 35, name = "Red Clay Planter",  cat = "Planter", cost = 10000000,  needPorcelain = true, useSoftWaxGuard = true,
   mats = { MagicBean = 5, RedExtract = 15, SoftWax = 20 } },
  { minBees = 40, name = "Pesticide Planter", cat = "Planter", cost = 750000000, needBubbleMask = true,
   mats = { MagicBean = 25, Neonberry = 25, Glue = 15, CausticWax = 3, HardWax = 10 } },
}

-- 2B. PARALLEL SPRINKLERS (Exact BSS Sprinkler Builder prices & progression gates; Supreme Saturator after SSA Pop Star + 43B)
local SPRINKLERS = {
  { minBees = 15, name = "Basic Sprinkler",       cat = "Accessory", slot = "Sprinkler", cost = 1111111,     needPortOHive = true },
  { minBees = 25, name = "Silver Soakers",        cat = "Accessory", slot = "Sprinkler", cost = 22222222,    needBluePortOHive = true, needMondoBelt = true },
  { minBees = 35, name = "Golden Gushers",        cat = "Accessory", slot = "Sprinkler", cost = 333333333,   needPorcelain = true, needBubbleMask = true },
  { minBees = 40, name = "Diamond Drenchers",     cat = "Accessory", slot = "Sprinkler", cost = 4444444444,  needDiamondMask = true, holdPreSSA38 = true },
  { minBees = 43, name = "The Supreme Saturator", cat = "Accessory", slot = "Sprinkler", cost = 55555555555, needPopStar = true, needPetalBelt = true },
}

-- 3. GEAR TIER MAPS
local TIERS = {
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
    ["Basic Sprinkler"] = 1,
    ["Silver Soakers"] = 2,
    ["Golden Gushers"] = 3,
    ["Diamond Drenchers"] = 4,
    ["The Supreme Saturator"] = 5,
    ["Supreme Saturator"] = 5,
  },
}

-- 4. VERIFIED BLENDER RECIPES (Sadyang walang SoftWax)
local RECIPES = {
  BlueExtract   = { Blueberry = 50, RoyalJelly = 10 },
  RedExtract    = { Strawberry = 50, RoyalJelly = 10 },
  Oil           = { SunflowerSeed = 50, RoyalJelly = 10 },
  Enzymes       = { Pineapple = 50, RoyalJelly = 10 },
  Glue          = { Gumdrops = 50, RoyalJelly = 10 },
  Glitter       = { MoonCharm = 25, MagicBean = 1 },
  TropicalDrink = { Coconut = 10, Enzymes = 2, Oil = 2 },
  StarJelly     = { RoyalJelly = 100, Glitter = 3 },
  HardWax       = { SoftWax = 3, Enzymes = 3, Bitterberry = 33, RoyalJelly = 33 },
  PurplePotion  = { Neonberry = 3, RedExtract = 3, BlueExtract = 3, Glue = 3 },
  SwirledWax    = { HardWax = 3, SoftWax = 9, PurplePotion = 6, RoyalJelly = 3333 },
  CausticWax    = { HardWax = 5, Enzymes = 5, Neonberry = 25, RoyalJelly = 5252 },
  SuperSmoothie = { Neonberry = 3, StarJelly = 3, PurplePotion = 3, TropicalDrink = 6 },
}

local BLENDER_DISPLAY = {
  BlueExtract   = "Blue Extract",
  RedExtract    = "Red Extract",
  Oil           = "Oil",
  Enzymes       = "Enzymes",
  Glue          = "Glue",
  Glitter       = "Glitter",
  TropicalDrink = "Tropical Drink",
  StarJelly     = "Star Jelly",
  HardWax       = "Hard Wax",
  PurplePotion  = "Purple Potion",
  SwirledWax    = "Swirled Wax",
  CausticWax    = "Caustic Wax",
  SuperSmoothie = "Super Smoothie",
}

local BLENDER_SHORT = {
  BlueExtract   = "BlueExt",
  RedExtract    = "RedExt",
  Oil           = "Oil",
  Enzymes       = "Enzymes",
  Glue          = "Glue",
  Glitter       = "Glitter",
  TropicalDrink = "TropDrk",
  StarJelly     = "StarJel",
  HardWax       = "HardWax",
  PurplePotion  = "PurpPot",
  SwirledWax    = "SwrlWax",
  CausticWax    = "CausWax",
  SuperSmoothie = "Smoothie",
}

-- 4B. CONSOLIDATED v59 MODULE NAMESPACE (1 top-level local; 175/200 total top-level locals!)
local V48 = {
  BLENDER_HARD_BANS = {
    StarJelly  = true,
    CausticWax = true,
    SwirledWax = true,
  },
  TICKET_HARD_BANS = {
    RoyalJelly = true,
    Gumdrops   = true,
    Stinger    = true,
    Gold       = true,
    GoldEgg    = true,
    Mythic     = true,
    MythicEgg  = true,
  },
  NON_MYTHIC_29 = {
    "Basic",
    "Bomber", "Brave", "Bumble", "Cool", "Hasty", "Looker", "Rad", "Rascal", "Stubborn",
    "Bubble", "Bucko", "Commander", "Demo", "Exhausted", "Fire", "Frosty", "Honey", "Rage", "Riley", "Shocked",
    "Baby", "Carpenter", "Demon", "Diamond", "Lion", "Music", "Ninja", "Shy",
  },
  NON_MYTHIC_29_SET = {},
  EVENT_BEES_SET = {
    Tabby = true, Cobalt = true, Crimson = true, Festive = true, Photon = true,
    Gummy = true, Vicious = true, Puppy = true, Windy = true, Bear = true, Digital = true,
  },
  MYTHIC_BEES_SET = {
    Fuzzy = true, Buoyant = true, Tadpole = true, Vector = true, Spicy = true, Precise = true,
  },
  BLUE_META_SET = { Music = true, Baby = true, Frosty = true, Bubble = true, Carpenter = true, Diamond = true, Ninja = true },
  STAR_TREAT_ORDER = { "Tabby", "Festive", "Vicious", "Cobalt", "Puppy", "Gummy", "Photon" },
  PETAL_ORDER      = { "Petal Belt", "Petal Wand", "Wind Shrine" },
  -- Medium #1: Black Bear Diamond Egg finale ("Quest Of Legends") & post-Diamond Egg milestones (avoids Stump/Coconut/1B Star Jelly & Mythic quests)
  BLACK_BEAR_CAP_QUESTS = {
    questoflegends               = true,
    blissfullyblue               = true,
    whiteassnow                  = true,
    whitecloverredux             = true,
    whispyandcrispy              = true,
    blackbearwhy                 = true,
    beeastar                     = true,
    bambooboogie2bambooboogaloo  = true,
    rockyredmountain             = true,
    sweetandsour                 = true,
    lowtiertrek                  = true,
    mythinthemaking              = true,
  },
  state = {
    gen                  = 0,
    filledBees           = 0,
    nextQueueHoneyCost   = 0,
    hasPopStar           = false,
    hasAnySSA            = false,
    starAmuletTier       = 0,
    amuletStatsReadable  = false,
    hasPetalBelt         = false,
    hasPetalWand         = false,
    buckoQuests          = 0,
    viciousBuyFails      = 0,
    ssaDebugDumped       = false,
    ssaStatsDebugDumped  = false,
    sprinklerDebugDumped = false,
    sprinklerPayloads    = nil,
    hasGummy             = false,
    gummyBuyFails        = 0,
    lastHoneyVal         = -1,
    lastHoneyMoveAt      = 0,
    viciousDiag          = "",
    lastLiveAtlasSig     = "",
    lastJsonAtlasSig     = "",
    cooldowns            = {},
  },
  Planters   = {},
  Tickets    = {},
  Hive       = {},
  Quests     = {},
  Atlas      = {},
  Dispensers = {},
  Webhook    = {},
}
for _, bName in ipairs(V48.NON_MYTHIC_29) do
  V48.NON_MYTHIC_29_SET[bName] = true
end

-- Medium #4: CausticWax/SwirledWax unlock at 48B+ with Pop Star SSA; StarJelly unlocks only after Petal Belt + Petal Wand owned at 48B+!
function V48.isRecipeAllowed(recipeKey, eggs, filledBees)
  if not recipeKey or not RECIPES[recipeKey] then return false end
  local bees = filledBees or V48.state.filledBees or 0
  if V48.BLENDER_HARD_BANS[recipeKey] then
    local endgameUnlocked = (bees >= 48) and (V48.state.hasPopStar == true)
    if not endgameUnlocked then return false end
    if recipeKey == "StarJelly" then
      if not (V48.state.hasPetalBelt and V48.state.hasPetalWand) then
        return false
      end
    end
  end
  if recipeKey == "TropicalDrink" then
    local coco = 0
    if type(eggs) == "table" then
      coco = math.max(tonumber(eggs.Coconut) or 0, tonumber(eggs.Coconuts) or 0)
    end
    if coco <= 400 then return false end
  end
  return true
end

function V48.isTicketBuyAllowed(itemType)
  if type(itemType) ~= "string" then return false end
  if V48.TICKET_HARD_BANS[itemType] then return false end
  local compact = string.gsub(itemType, "%s+", "")
  if V48.TICKET_HARD_BANS[compact] then return false end
  return true
end

local env = (getgenv and getgenv()) or _G
env.BSS_MACRO_BLUE_PROG_GEN = (tonumber(env.BSS_MACRO_BLUE_PROG_GEN) or 0) + 1
V48.state.gen = env.BSS_MACRO_BLUE_PROG_GEN

repeat task.wait(1) until game:IsLoaded()

local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local RunService          = game:GetService("RunService")
local HttpService         = game:GetService("HttpService")
local GuiService          = game:GetService("GuiService")
local VirtualInputManager = pcall(function() return game:GetService("VirtualInputManager") end)
  and game:GetService("VirtualInputManager") or nil
local LocalPlayer         = Players.LocalPlayer

-- ==========================================
-- PER-ACCOUNT PERSISTENT SAVE STATE
-- ==========================================
local STATE_FILE = "CUSTOM_PROG_STATE_" .. tostring(LocalPlayer.UserId) .. ".json"
local savedState = {
  codesClaimed = false,
  redeemedCodes = {},
  owned = {},
  eggPadPos = nil,
  eggModelName = nil,
  slotPadPos = nil,
  slotModelName = nil,
  rjPadPos = nil,
  rjModelName = nil,
  lidDiamondEggClaimed = false,
  diamondEggTentSoldOut = false,
  hasPopStar = false,
  hasAnySSA = false,
  starAmuletTier = 0,
  translatorsGiven = {},
  petalsUsed = {},
  dispenserLast = {},
  notified = {},
}

local function loadState()
  if not (isfile and readfile) then return end
  pcall(function()
    if isfile(STATE_FILE) then
      local raw = readfile(STATE_FILE)
      local decoded = HttpService:JSONDecode(raw)
      if type(decoded) == "table" then
        if decoded.codesClaimed == true then savedState.codesClaimed = true end
        if type(decoded.redeemedCodes) == "table" then savedState.redeemedCodes = decoded.redeemedCodes end
        if type(decoded.owned) == "table" then savedState.owned = decoded.owned end
        if type(decoded.eggPadPos) == "table" and decoded.eggPadPos.x then
          savedState.eggPadPos = decoded.eggPadPos
        end
        if type(decoded.eggModelName) == "string" then
          savedState.eggModelName = decoded.eggModelName
        end
        if type(decoded.slotPadPos) == "table" and decoded.slotPadPos.x then
          savedState.slotPadPos = decoded.slotPadPos
        end
        if type(decoded.slotModelName) == "string" then
          savedState.slotModelName = decoded.slotModelName
        end
        if type(decoded.rjPadPos) == "table" and decoded.rjPadPos.x then
          savedState.rjPadPos = decoded.rjPadPos
        end
        if type(decoded.rjModelName) == "string" then
          savedState.rjModelName = decoded.rjModelName
        end
        if decoded.lidDiamondEggClaimed == true then
          savedState.lidDiamondEggClaimed = true
        end
        if decoded.diamondEggTentSoldOut == true then
          savedState.diamondEggTentSoldOut = true
        end
        if decoded.hasPopStar == true then
          savedState.hasPopStar = true
          savedState.hasAnySSA = true
          savedState.starAmuletTier = math.max(savedState.starAmuletTier or 0, 5)
        end
        if decoded.hasAnySSA == true then
          savedState.hasAnySSA = true
          savedState.starAmuletTier = math.max(savedState.starAmuletTier or 0, 5)
        end
        if type(decoded.starAmuletTier) == "number" and decoded.starAmuletTier > (savedState.starAmuletTier or 0) then
          savedState.starAmuletTier = math.floor(decoded.starAmuletTier)
        end
        if type(decoded.translatorsGiven) == "table" then
          savedState.translatorsGiven = decoded.translatorsGiven
        end
        if type(decoded.petalsUsed) == "table" then
          savedState.petalsUsed = decoded.petalsUsed
        end
        if type(decoded.dispenserLast) == "table" then
          savedState.dispenserLast = decoded.dispenserLast
        end
        if type(decoded.notified) == "table" then
          savedState.notified = decoded.notified
        end
      end
    end
  end)
end

local function saveState()
  if not writefile then return end
  pcall(function()
    writefile(STATE_FILE, HttpService:JSONEncode(savedState))
  end)
end

loadState()

local ownedCache = {}
for k, v in pairs(savedState.owned) do
  if v == true then ownedCache[k] = true end
end

local function markOwned(itemName)
  if not ownedCache[itemName] then
    ownedCache[itemName] = true
    if not savedState.owned[itemName] then
      savedState.owned[itemName] = true
      saveState()
    end
  end
end

local giftedBasicCache = {}
local rjFailCooldown = {}
local itemFailCooldown = {}
local lastEggAttemptTime = 0
local lastEggDiag = ""
local workingEggPayload = nil
local cachedEggPadCF = savedState.eggPadPos
  and CFrame.new(savedState.eggPadPos.x, savedState.eggPadPos.y, savedState.eggPadPos.z)
  or nil
local cachedEggModelName = savedState.eggModelName
local discoveredEggPayloads = {}
local discoveredEggToyNames = {}
local discoveredEggPositions = {}
local discoveredSlotPayloads = {}
local discoveredSlotToyNames = {}
local discoveredSlotPositions = {}
local discoveredItemPayloads = {} -- [itemName] = { {Mute=true, Category=..., Type=...}, ... }
local introspectionDone = false
local debugDumped = false
local lastSlotAttemptTime = 0
local slotFailCount = 0
local slotSilentTested = false
local slotDebugDumped = false
local rjDebugDumped = false
local lastSlotDiag = ""
local workingSlotPayload = nil
local cachedSlotPadCF = savedState.slotPadPos
  and CFrame.new(savedState.slotPadPos.x, savedState.slotPadPos.y, savedState.slotPadPos.z)
  or nil
local cachedSlotModelName = savedState.slotModelName
local AutoBuyRJ = {
  discoveredPayloads = {},
  discoveredToys     = {},
  discoveredPositions = {},
  workingMethod      = nil, -- "remote" | "toy" | "pad"
  workingTemplate    = nil,
  workingToyName     = nil,
  supportsBulk       = nil, -- true | false | nil
  packMode           = nil, -- "exact" | "packs" | "single" | nil
  silentTested       = false,
  lastFailTime       = 0,
  debugDumped        = false,
  cachedPadCF        = savedState.rjPadPos and CFrame.new(savedState.rjPadPos.x, savedState.rjPadPos.y, savedState.rjPadPos.z) or nil,
  cachedModelName    = savedState.rjModelName,
}
local EggShopState = {
  dynamicCost      = 0,
  dynamicCostBees  = -1,
  dynamicCostSetAt = 0,
  failCount        = 0,
  lastRJDiag       = "",
  lastRJTime       = 0,
}
local invalidEmptyCells = {} -- ["x,y"] = expireTime (guards against locked cells)
local lastItemDiag = {} -- [itemName] = short server reply
local statusLabel = nil

-- Safe minimum Honey floors for ALL Hive Slots 26..50 (every floor is safely BELOW actual BSS cost so NO slot is ever blocked!)
-- If Mountain Top Shop says "Cannot Afford", the script reads the exact price from the Shop UI into dynamicSlotCost[slot]!
-- 100% EXACT BSS Wiki Hive Slot Costs (Slots 26-50, verified against live game!)
local SLOT_MIN_COST = {
  [26] = 3000000,
  [27] = 7750000,
  [28] = 14562500,
  [29] = 24057292,
  [30] = 37085938,
  [31] = 54774609,
  [32] = 78597363,
  [33] = 110474899,
  [34] = 152902986,
  [35] = 209117953,
  [36] = 283309237,
  [37] = 380891931,
  [38] = 508855908,
  [39] = 676212647,
  [40] = 894566712,
  [41] = 1327768458,
  [42] = 2375844017,
  [43] = 4554611273,
  [44] = 9296140310,
  [45] = 20132877003,
  [46] = 46154052716,
  [47] = 111775127496,
  [48] = 285456003884,
  [49] = 767503162196,
  [50] = 2169203229760,
}
local dynamicSlotCost = {} -- Learned exact Shop UI price per slot when "Cannot Afford"

local fullPollenStart = 0
local lastFullPollenVal = -1
local lastToggleFire = 0
local lastTweenRefresh = 0

local function normStr(s)
  return string.gsub(string.lower(tostring(s or "")), "%s+", "")
end

local function fmtNum(n)
  n = tonumber(n) or 0
  if n >= 1e12 then return string.format("%.1fT", n / 1e12)
  elseif n >= 1e9 then return string.format("%.1fB", n / 1e9)
  elseif n >= 1e6 then return string.format("%.1fM", n / 1e6)
  elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
  end
  return tostring(math.floor(n))
end

local function setStatus(text)
  if statusLabel then
    pcall(function() statusLabel.Text = "PROG: " .. text end)
  end
end

if CONFIG.SHOW_STATUS_HUD then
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

      statusLabel = Instance.new("TextLabel")
      statusLabel.Size = UDim2.new(0, 305, 0, 20)
      statusLabel.Position = UDim2.new(1, -315, 0, 74)
      statusLabel.BackgroundColor3 = Color3.fromRGB(20, 24, 28)
      statusLabel.BackgroundTransparency = 0.25
      statusLabel.TextColor3 = Color3.fromRGB(160, 240, 180)
      statusLabel.TextSize = 10
      statusLabel.Font = Enum.Font.GothamBold
      statusLabel.TextXAlignment = Enum.TextXAlignment.Left
      statusLabel.Text = "PROG: Waiting for Atlas Hive..."
      statusLabel.Parent = gui

      local pad = Instance.new("UIPadding")
      pad.PaddingLeft = UDim.new(0, 6)
      pad.Parent = statusLabel

      local corner = Instance.new("UICorner")
      corner.CornerRadius = UDim.new(0, 5)
      corner.Parent = statusLabel
    end)
  end)
end

local function callRemote(remote, ...)
  if not remote then return nil end
  if remote:IsA("RemoteFunction") then
    return remote:InvokeServer(...)
  elseif remote:IsA("RemoteEvent") then
    remote:FireServer(...)
  end
  return nil
end

local function getCoreStats(stats)
  local cs = LocalPlayer:FindFirstChild("CoreStats")
  local hObj = cs and cs:FindFirstChild("Honey")
  local pObj = cs and cs:FindFirstChild("Pollen")
  local cObj = cs and cs:FindFirstChild("Capacity")

  -- Always prefer live CoreStats.Honey.Value (updates immediately after purchases); only fall back to stats.Honey if missing!
  local liveH = hObj and tonumber(hObj.Value) or nil
  local statH = (type(stats) == "table" and tonumber(stats.Honey)) or 0
  local honey = (liveH ~= nil) and liveH or statH
  local pollen = (pObj and tonumber(pObj.Value)) or 0
  local capacity = (cObj and tonumber(cObj.Value)) or 0
  return honey, pollen, capacity
end

local function getActivateButtonInfo()
  local pg = LocalPlayer:FindFirstChild("PlayerGui")
  local sg = pg and pg:FindFirstChild("ScreenGui")
  local btn = sg and sg:FindFirstChild("ActivateButton")
  if not btn then return nil, "", false end

  local visible = true
  pcall(function()
    if btn.Visible == false then visible = false end
    -- Exact offscreen check: only hidden if the ENTIRE button bottom is above Y=2
    if btn.AbsolutePosition and btn.AbsoluteSize then
      if (btn.AbsolutePosition.Y + btn.AbsoluteSize.Y) <= 2 then
        visible = false
      end
    end
  end)

  local text = ""
  local tb = btn:FindFirstChild("TextBox") or btn:FindFirstChildWhichIsA("TextLabel", true)
  if tb and tb:IsA("TextLabel") then
    text = tb.Text or ""
  elseif btn:IsA("TextButton") or btn:IsA("TextLabel") then
    text = btn.Text or ""
  end
  return btn, tostring(text), visible
end

local function isGuiActuallyVisible(obj)
  local cur = obj
  for _ = 1, 10 do
    if not cur then return false end
    if cur:IsA("ScreenGui") then
      return cur.Enabled ~= false
    end
    if cur:IsA("GuiObject") and not cur.Visible then
      return false
    end
    cur = cur.Parent
  end
  return true
end

-- Verifies a GuiObject is BOTH Visible AND actually inside the screen viewport (prevents false match on slid-offscreen closed BSS frames!)
local function isGuiOnScreen(obj, minW, minH)
  if not (obj and obj:IsA("GuiObject") and isGuiActuallyVisible(obj)) then
    return false
  end
  local ok, onScr = pcall(function()
    local p = obj.AbsolutePosition
    local s = obj.AbsoluteSize
    if not (p and s) then return false end
    if s.X < (minW or 8) or s.Y < (minH or 8) then return false end
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    return (p.X + s.X > 6) and (p.X < vp.X - 6) and (p.Y + s.Y > 6) and (p.Y < vp.Y - 6)
  end)
  return ok and onScr == true
end

local function pressEKey()
  if not VirtualInputManager then return end
  pcall(function()
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
    task.wait(0.06)
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
  end)
end

local function fireGuiSignalsOnce(btn)
  if not btn then return end
  local fired = false
  if getconnections then
    for _, sigName in ipairs({ "MouseButton1Click", "Activated", "TouchTap" }) do
      local okS, sig = pcall(function() return btn[sigName] end)
      if okS and sig then
        local okC, conns = pcall(getconnections, sig)
        if okC and type(conns) == "table" and #conns > 0 then
          for _, conn in ipairs(conns) do
            pcall(function() conn:Fire() end)
          end
          fired = true
          break -- Stop after first live signal type to avoid double-toggling!
        end
      end
    end
  end
  if not fired and firesignal then
    pcall(firesignal, btn.MouseButton1Click)
    pcall(firesignal, btn.Activated)
  end
end

local function getGuiButtonCenter(btn, includeInset)
  if not btn then return nil, nil end
  local ok, cx, cy = pcall(function()
    local p = btn.AbsolutePosition
    local s = btn.AbsoluteSize
    if not (p and s and s.X > 10 and s.Y > 10) then return nil, nil end
    local yOff = 0
    if includeInset then
      local sg = btn:FindFirstAncestorOfClass("ScreenGui")
      local inset = GuiService:GetGuiInset()
      yOff = (sg and sg.IgnoreGuiInset) and 0 or inset.Y
    end
    local xFrac = (btn.Name == "ActivateButton") and 0.72 or 0.5
    return p.X + s.X * xFrac, p.Y + s.Y * 0.5 + yOff
  end)
  if ok then return cx, cy end
  return nil, nil
end

local function sendCleanTouchAt(cx, cy)
  if not (cx and cy and VirtualInputManager and VirtualInputManager.SendTouchEvent) then return end
  pcall(function()
    VirtualInputManager:SendTouchEvent(9, 0, cx, cy)
    task.wait(0.08)
    VirtualInputManager:SendTouchEvent(9, 2, cx, cy)
  end)
end

local function sendCleanMouseClickAt(cx, cy)
  if not (cx and cy and VirtualInputManager) then return end
  pcall(function()
    pcall(function() VirtualInputManager:SendMouseMoveEvent(cx, cy, game) end)
    task.wait(0.04)
    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
    task.wait(0.08)
    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
  end)
end

local function selectAndReturnClick(btn)
  if not (btn and VirtualInputManager and isGuiActuallyVisible(btn)) then return end
  pcall(function()
    local prevSel = GuiService.SelectedObject
    GuiService.SelectedObject = btn
    task.wait(0.08)
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
    task.wait(0.08)
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
    task.wait(0.06)
    GuiService.SelectedObject = prevSel
  end)
end

local function tapGuiButtonScreen(btn, alsoTouch)
  if not (btn and VirtualInputManager and isGuiActuallyVisible(btn)) then return end
  local cx, cyIn = getGuiButtonCenter(btn, true)
  if not (cx and cyIn) then return end
  if alsoTouch and VirtualInputManager.SendTouchEvent then
    sendCleanTouchAt(cx, cyIn)
    task.wait(0.08)
  end
  sendCleanMouseClickAt(cx, cyIn)
end

-- Clean button clicker: mode false = signals/E; mode true = direct screen tap
local function clickActivateButton(btn, allowScreenTap)
  if not btn then return end
  if allowScreenTap then
    tapGuiButtonScreen(btn)
  else
    fireGuiSignalsOnce(btn)
    if btn.Name == "ActivateButton" then
      pressEKey()
    end
  end
end

-- Click any BSS Yes/Buy/Purchase/Confirm dialog button (excludes buyBtn itself so confirm popups inside Shop still work!)
local function clickConfirmPurchaseButton(excludeBtn)
  local pg = LocalPlayer:FindFirstChild("PlayerGui")
  if not pg then return false end

  for _, sg in ipairs(pg:GetChildren()) do
    if sg:IsA("ScreenGui") and sg.Enabled ~= false and sg.Name ~= "CustomProgHUD" then
      for _, obj in ipairs(sg:GetDescendants()) do
        local insideExcluded = excludeBtn and (obj == excludeBtn or obj:IsDescendantOf(excludeBtn))
        if (not insideExcluded) and (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Name ~= "ActivateButton" and isGuiOnScreen(obj, 12, 12) then
          local rawTxt = ""
          if obj:IsA("TextButton") and (obj.Text or "") ~= "" then
            rawTxt = obj.Text
          else
            local lbl = obj:FindFirstChildWhichIsA("TextLabel", true)
            if lbl then rawTxt = lbl.Text or "" end
          end
          local lt = string.lower(rawTxt)
          local nt = normStr(rawTxt)
          local isConfirm = (nt == "yes" or nt == "buy" or nt == "purchase" or nt == "confirm"
            or string.find(lt, "purchase", 1, true)
            or string.find(lt, "buy", 1, true)
            or (string.find(lt, "yes", 1, true) and #nt <= 10))
          if isConfirm
            and nt ~= "no"
            and nt ~= "nope"
            and not string.find(lt, "robux", 1, true)
            and not string.find(lt, "r$", 1, true)
            and not string.find(lt, "cancel", 1, true)
            and not string.find(lt, "close", 1, true)
            and not string.find(lt, "not enough", 1, true) then
            fireGuiSignalsOnce(obj)
            task.wait(0.15)
            if isGuiActuallyVisible(obj) then
              tapGuiButtonScreen(obj)
            end
            return true
          end
        end
      end
    end
  end
  return false
end

-- True WORLD-SPACE bounding size of any BasePart (fixes Roblox rotated Cylinders where Size.X is thickness and Size.Y is diameter!)
local function getWorldPartSize(part)
  if not (part and part:IsA("BasePart")) then return 0, 0, 0 end
  local cf = part.CFrame
  local s = part.Size
  local wx = math.abs(cf.XVector.X) * s.X + math.abs(cf.YVector.X) * s.Y + math.abs(cf.ZVector.X) * s.Z
  local wy = math.abs(cf.XVector.Y) * s.X + math.abs(cf.YVector.Y) * s.Y + math.abs(cf.ZVector.Y) * s.Z
  local wz = math.abs(cf.XVector.Z) * s.X + math.abs(cf.YVector.Z) * s.Y + math.abs(cf.ZVector.Z) * s.Z
  return wx, wy, wz
end

local function getPartStandCFrame(part)
  if not (part and part:IsA("BasePart")) then return nil end
  local pos = part.Position
  local _, wy, _ = getWorldPartSize(part)
  local halfY = math.min(wy * 0.5, 2.5)
  return CFrame.new(pos.X, pos.Y + halfY + 2.8, pos.Z)
end

local function getHiveCFrame(hive)
  if not hive then return nil end
  local ok, cf = pcall(function()
    local sp = hive:FindFirstChild("SpawnPos")
    if sp then
      if sp:IsA("CFrameValue") then
        local p = sp.Value.Position
        return CFrame.new(p.X, math.max(p.Y, 5), p.Z)
      elseif sp:IsA("Vector3Value") then
        local p = sp.Value
        return CFrame.new(p.X, math.max(p.Y, 5), p.Z)
      elseif sp:IsA("BasePart") then
        return getPartStandCFrame(sp)
      end
    end
    local plat = hive:FindFirstChild("Platform")
    if plat and plat:IsA("BasePart") then
      return getPartStandCFrame(plat)
    end
    if hive.PrimaryPart then
      return getPartStandCFrame(hive.PrimaryPart)
    end
    local p = hive:GetPivot().Position
    return CFrame.new(p.X, math.max(p.Y, 5), p.Z)
  end)
  return ok and cf or nil
end

local function tweenToAndHold(targetCF, waitAfterArrive, actionFn, waitAfterAction)
  if not targetCF then
    return actionFn and actionFn() or false
  end

  local char = LocalPlayer.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  if not root then return false end

  local curPos = root.Position
  local targetPos = targetCF.Position
  local speed = CONFIG.TWEEN_SPEED or 115
  local arrived = (curPos - targetPos).Magnitude <= 2.5
  local holding = true
  local startT = os.clock()

  local function applyCF()
    local c = LocalPlayer.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if not r then return end
    r.AssemblyLinearVelocity = Vector3.zero
    r.AssemblyAngularVelocity = Vector3.zero
    r.CFrame = arrived and targetCF or CFrame.new(curPos)
  end

  local conn = RunService.Heartbeat:Connect(function(dt)
    if not holding then return end
    if not arrived then
      local step = math.clamp(dt, 0.001, 0.08) * speed
      local diff = targetPos - curPos
      local dist = diff.Magnitude
      if dist <= step or dist <= 2.0 or (os.clock() - startT) > 6 then
        curPos = targetPos
        arrived = true
      else
        curPos = curPos + diff.Unit * step
      end
    end
    applyCF()
  end)

  local connStep = RunService.Stepped:Connect(function()
    if holding then applyCF() end
  end)

  local t0 = os.clock()
  while not arrived and (os.clock() - t0) < 6.5 do
    task.wait(0.05)
  end

  task.wait(waitAfterArrive or 0.7)

  local ok, res = true, true
  if actionFn then
    ok, res = pcall(actionFn)
  end

  task.wait(waitAfterAction or 0.25)
  holding = false
  if conn then conn:Disconnect() end
  if connStep then connStep:Disconnect() end

  return ok and res or false
end

local function runAtHive(hive, label, actionFn)
  local hiveCF = getHiveCFrame(hive)
  if not hiveCF then
    return actionFn()
  end

  if label then setStatus(label) end

  local char = LocalPlayer.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  local nearHive = root and ((root.Position - hiveCF.Position).Magnitude <= 9)
  -- Always hold CFrame via tweenToAndHold (shorter wait if already at hive) so Atlas cannot drag us away mid-RJ/hatch!
  return tweenToAndHold(hiveCF, nearHive and 0.25 or 0.65, actionFn, 0.3)
end

local function tweenRefreshHivePad(hive, hiveCmd)
  local hiveCF = getHiveCFrame(hive)
  if not hiveCF then return end

  local optA = (hiveCF * CFrame.new(0, 0, 22)).Position
  local optB = (hiveCF * CFrame.new(0, 0, -22)).Position
  local awayPos = (optA.Magnitude < optB.Magnitude) and optA or optB
  local awayCF = CFrame.new(awayPos.X, hiveCF.Position.Y, awayPos.Z)

  tweenToAndHold(awayCF, 0.45, nil, 0.1)
  tweenToAndHold(hiveCF, 0.65, function()
    local btn, btnText = getActivateButtonInfo()
    if btn and string.find(string.lower(btnText), "make honey", 1, true) then
      clickActivateButton(btn, false)
    end
    if hiveCmd then
      pcall(callRemote, hiveCmd, "ToggleHoneyMaking")
    end
    return true
  end, 0.35)
end

-- ==========================================
-- RUNTIME BSS REPLICATEDSTORAGE INTROSPECTION (READS EXACT BASIC EGG DEF!)
-- ==========================================
local function isOtherEggType(normText)
  local bad = { "diamond", "gold", "silver", "mythic", "star", "gifted", "royal", "plastic", "candy", "clay", "tacky", "pesticide", "hydroponic", "petal", "festive", "eviction" }
  for _, w in ipairs(bad) do
    if string.find(normText, w, 1, true) then return true end
  end
  return false
end

local function introspectBSSForBasicEgg()
  if introspectionDone or not CONFIG.ALLOW_SHOP_PAD_FALLBACK then return end
  introspectionDone = true

  local seenToys = {}
  local seenSlotToys = {}
  local seenRJToys = {}

  local function addToy(name)
    if type(name) ~= "string" or #name == 0 then return end
    if not seenToys[name] then
      seenToys[name] = true
      table.insert(discoveredEggToyNames, name)
    end
  end

  local function addSlotToy(name)
    if type(name) ~= "string" or #name == 0 then return end
    if not seenSlotToys[name] then
      seenSlotToys[name] = true
      table.insert(discoveredSlotToyNames, name)
    end
  end

  local function addRJToy(name)
    if type(name) ~= "string" or #name == 0 then return end
    local ln = normStr(name)
    if string.find(ln, "free", 1, true) or string.find(ln, "star", 1, true) or string.find(ln, "ticket", 1, true) then return end
    if not seenRJToys[name] then
      seenRJToys[name] = true
      table.insert(AutoBuyRJ.discoveredToys, name)
    end
  end

  -- Safe workspace child-name scan only (ZERO ReplicatedStorage require() hangs!)
  for _, folderName in ipairs({ "Toys", "Shops", "Activatables" }) do
    local f = workspace:FindFirstChild(folderName)
    if f then
      for _, child in ipairs(f:GetChildren()) do
        local ln = normStr(child.Name)
        if string.find(ln, "egg", 1, true) and not isOtherEggType(ln) then
          addToy(child.Name)
        elseif string.find(ln, "hiveslot", 1, true) then
          addSlotToy(child.Name)
        elseif string.find(ln, "royaljelly", 1, true) and (string.find(ln, "shop", 1, true) or string.find(ln, "dispenser", 1, true)) then
          addRJToy(child.Name)
        end
      end
    end
  end
end

-- ==========================================
-- CLEAN SURGICAL BASIC EGG SHOP LOCATOR (ZERO WANDERING, NO "star" BUG!)
-- ==========================================
local function isExcludedFolder(obj)
  if not obj then return true end
  local badRootNames = {
    "Honeycombs", "NPCs", "FlowerZones", "Collectibles", "Particles",
    "Bees", "Monsters", "Gates", "NPCBees", "HivePlatforms",
  }
  for _, rn in ipairs(badRootNames) do
    local br = workspace:FindFirstChild(rn)
    if br and (obj == br or obj:IsDescendantOf(br)) then return true end
  end
  for _, plr in ipairs(Players:GetPlayers()) do
    if plr.Character and obj:IsDescendantOf(plr.Character) then return true end
  end
  return false
end

local function isPadColor(part)
  if not (part and part:IsA("BasePart")) then return false end
  local c = part.Color
  local isRed = (c.R > 0.45 and c.G < 0.38 and c.B < 0.38)
  local isYellow = (c.R > 0.55 and c.G > 0.45 and c.B < 0.35)
  return isRed or isYellow
end

local DECOR_PART_BLACKLIST = {
  "cell", "egg", "sign", "text", "wall", "roof", "post", "pillar",
  "frame", "border", "decor", "display", "honeycomb", "bee",
  "awning", "counter", "booth", "glass", "window", "door", "handle",
}

local function isDecorPartName(normName)
  for _, w in ipairs(DECOR_PART_BLACKLIST) do
    if normName == w or string.find(normName, w, 1, true) then
      return true
    end
  end
  return false
end

local function scorePadPart(part, minY, maxY)
  if not (part and part:IsA("BasePart")) then return -999 end
  local p = part.Position
  if p.Y < minY or p.Y > maxY then return -999 end

  local ln = normStr(part.Name)
  -- HARD REJECT decorative display parts like HiveSlot/Cell so we NEVER land on the floating honeycomb!
  if isDecorPartName(ln) then return -999 end

  -- Use TRUE WORLD-SPACE dimensions (fixes rotated BSS Cylinder pads where local Size.Y is 10-stud diameter!)
  local wx, wy, wz = getWorldPartSize(part)
  local maxXZ = math.max(wx, wz)
  local isFlat = (wy <= 2.4 and maxXZ >= 3.0 and maxXZ <= 18)
  local isCylinder = (part:IsA("Part") and part.Shape == Enum.PartType.Cylinder)

  local score = 0
  if ln == "circle" or ln == "platform" or ln == "pad" or ln == "button" or ln == "trigger" or ln == "stand" then
    score = score + 120
  elseif string.find(ln, "circle", 1, true) or string.find(ln, "platform", 1, true) or string.find(ln, "pad", 1, true) then
    score = score + 90
  end

  if isFlat then score = score + 50 end
  if isCylinder and isFlat then score = score + 35 end
  if isPadColor(part) then score = score + 35 end

  if wy > 3.0 then score = score - 80 end
  if maxXZ > 20 then score = score - 70 end

  -- Strong tie-breaker favoring floor-level parts (lower Y inside the allowed band)
  score = score - ((p.Y - minY) * 0.4)
  return score
end

local function findPadInContainer(container, minY, maxY, minScore)
  if not container then return nil end
  minY = minY or 0
  maxY = maxY or 30
  if container:IsA("BasePart") then
    local p = container.Position
    return (p.Y >= minY and p.Y <= maxY) and container or nil
  end

  local bestPart, bestScore = nil, (minScore or 25)
  for _, obj in ipairs(container:GetDescendants()) do
    local sc = scorePadPart(obj, minY, maxY)
    if sc > bestScore then
      bestScore = sc
      bestPart = obj
    end
  end
  return bestPart
end

local function findNearbyFlatPads(anchorPos, minY, maxY, maxRadius)
  local found = {}
  if not anchorPos then return found end
  maxRadius = maxRadius or 24

  for _, obj in ipairs(workspace:GetDescendants()) do
    if obj:IsA("BasePart") and not isExcludedFolder(obj) then
      local p = obj.Position
      if p.Y >= minY and p.Y <= maxY and (p - anchorPos).Magnitude <= maxRadius then
        local sc = scorePadPart(obj, minY, maxY)
        if sc >= 40 then
          table.insert(found, { part = obj, score = sc, dist = (p - anchorPos).Magnitude })
        end
      end
    end
  end

  table.sort(found, function(a, b)
    if math.abs(a.score - b.score) > 15 then return a.score > b.score end
    return a.dist < b.dist
  end)
  return found
end

-- Backwards-compatible wrapper for Basic Egg Shop (ground level: Y 0..30, minScore=75 skips display booth walls/pedestals!)
local function findPadInEggContainer(container)
  return findPadInContainer(container, 0, 30, 75)
end

-- Returns high-precision red-pad candidates (NEVER lands inside the yellow BasicEgg display booth!)
local function getPrecisionBasicEggTargets()
  local targets = {}
  local seen = {}

  local function addTarget(cf, name)
    if not cf then return end
    local p = cf.Position
    local key = string.format("%d,%d", math.floor(p.X / 5), math.floor(p.Z / 5))
    if seen[key] then return end
    seen[key] = true
    table.insert(targets, { cf = cf, name = name })
  end

  -- 1. From ReplicatedStorage introspection
  for _, t in ipairs(discoveredEggPositions) do
    addTarget(t.cf, t.name)
  end

  -- 3. Direct workspace match by Model/Folder with real flat Circle/Platform pad (NEVER picks decorative BasePart!)
  for _, obj in ipairs(workspace:GetDescendants()) do
    if not isExcludedFolder(obj) then
      if obj:IsA("Model") or obj:IsA("Folder") then
        local ln = normStr(obj.Name)
        if (string.find(ln, "basicegg", 1, true) or ln == "eggshop" or ln == "eggdispenser" or ln == "eggmachine")
          and not isOtherEggType(ln) then
          local pad = findPadInEggContainer(obj)
          if pad then
            addTarget(getPartStandCFrame(pad), obj.Name .. "/" .. pad.Name)
          else
            local okP, piv = pcall(function() return obj:GetPivot().Position end)
            if okP and piv and piv.Y < 35 then
              local nearby = findNearbyFlatPads(piv, 0, 25, 22)
              if nearby[1] then
                addTarget(getPartStandCFrame(nearby[1].part), obj.Name .. "~" .. nearby[1].part.Name)
              end
            end
          end
        end
      elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        local okT, rawTxt = pcall(function() return obj.Text end)
        if okT and type(rawTxt) == "string" and #rawTxt > 0 then
          local nt = normStr(rawTxt)
          if string.find(nt, "basicegg", 1, true) and not isOtherEggType(nt) then
            local sp = obj:FindFirstAncestorWhichIsA("BasePart")
            if sp and sp.Position.Y < 45 then
              local mdl = sp:FindFirstAncestorOfClass("Model")
              local pad = (mdl and mdl ~= workspace) and findPadInEggContainer(mdl) or nil
              if pad then
                addTarget(getPartStandCFrame(pad), ((mdl and mdl.Name) or "BasicEggSign") .. "/" .. pad.Name)
              else
                local nearby = findNearbyFlatPads(sp.Position, 0, 25, 22)
                if nearby[1] then
                  addTarget(getPartStandCFrame(nearby[1].part), "BasicEggSign~" .. nearby[1].part.Name)
                end
              end
            end
          end
        end
      end
    end
  end

  -- 3. Fallback Starter Zone shop red circle pad coordinates (only accepted if Shop UI confirms Basic Egg!)
  addTarget(CFrame.new(-136.5, 5.2, 243.5), "BasicEggCoord1")
  addTarget(CFrame.new(-139.0, 5.2, 248.0), "BasicEggCoord2")

  return targets
end

-- Raycast downward from Y=195 while excluding the HiveSlot booth model -> hits exact walkable Mountain Top floor!
local function getMountainTopFloorY(x, z, fallbackY, ignoreModel)
  local floorY = math.clamp(fallbackY or 176.0, 172.0, 186.0)
  pcall(function()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
    if ignoreModel then table.insert(ignore, ignoreModel) end
    params.FilterDescendantsInstances = ignore
    local res = workspace:Raycast(Vector3.new(x, 195, z), Vector3.new(0, -35, 0), params)
    if res and res.Position and res.Position.Y >= 170 and res.Position.Y <= 186 then
      floorY = res.Position.Y
    end
  end)
  return floorY
end

-- Mountain Top Hive Slot Shop locator (STRICTLY Y 140..250; NEVER picks HiveSlot/Cell; returns targets + booth anchors!)
local function getPrecisionHiveSlotTargets()
  local targets = {}
  local seen = {}
  local slotAnchors = {}

  local function addTarget(cf, name, modelObj)
    if not cf then return end
    local p = cf.Position
    if p.Y < 140 or p.Y > 250 then return end
    local key = string.format("%d,%d,%d", math.floor(p.X / 3), math.floor(p.Y / 4), math.floor(p.Z / 3))
    if seen[key] then return end
    seen[key] = true
    table.insert(targets, { cf = cf, name = name, model = modelObj })
  end

  -- 1. From ReplicatedStorage / getgc() introspection (highest priority!)
  for _, t in ipairs(discoveredSlotPositions) do
    addTarget(t.cf, t.name, nil)
  end

  -- 2. Direct Mountain Top Shop & HiveSlot workspace match (minScore = 75 so plain gray "Part" is skipped!)
  for _, obj in ipairs(workspace:GetDescendants()) do
    if not isExcludedFolder(obj) then
      if obj:IsA("Model") or obj:IsA("Folder") then
        local ln = normStr(obj.Name)
        local isMTopShop = string.find(ln, "mountaintop", 1, true) and string.find(ln, "shop", 1, true)
        local isHiveSlotMdl = string.find(ln, "hiveslot", 1, true)
        if isMTopShop or isHiveSlotMdl then
          local pad = findPadInContainer(obj, 140, 250, 75)
          if pad then
            addTarget(getPartStandCFrame(pad), obj.Name .. "/" .. pad.Name, obj)
          end
          local okP, piv = pcall(function() return obj:GetPivot().Position end)
          if okP and piv and piv.Y > 140 and piv.Y < 250 then
            table.insert(slotAnchors, { pos = piv, name = obj.Name, model = obj })
          else
            local anyP = obj:FindFirstChildWhichIsA("BasePart", true)
            if anyP and anyP.Position.Y > 140 and anyP.Position.Y < 250 then
              table.insert(slotAnchors, { pos = anyP.Position, name = obj.Name, model = obj })
            end
          end
        end
      elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        local okT, rawTxt = pcall(function() return obj.Text end)
        if okT and type(rawTxt) == "string" and #rawTxt > 0 then
          local nt = normStr(rawTxt)
          if string.find(nt, "hiveslot", 1, true) then
            local sp = obj:FindFirstAncestorWhichIsA("BasePart")
            if sp and sp.Position.Y > 140 and sp.Position.Y < 250 then
              local mdl = sp:FindFirstAncestorOfClass("Model")
              local pad = (mdl and mdl ~= workspace) and findPadInContainer(mdl, 140, 250, 75) or nil
              if pad then
                addTarget(getPartStandCFrame(pad), ((mdl and mdl.Name) or "HiveSlot") .. "/" .. pad.Name, mdl)
              end
              table.insert(slotAnchors, { pos = sp.Position, name = (mdl and mdl.Name) or "HiveSlotSign", model = mdl })
            end
          end
        end
      end
    end
  end

  -- 3. Nearby sibling flat Circle/Platform pads within 28 studs of the Mountain Top Shop / HiveSlot booth (floor Y 168..185!)
  for _, anc in ipairs(slotAnchors) do
    local nearby = findNearbyFlatPads(anc.pos, 168, 185, 28)
    for i = 1, math.min(#nearby, 4) do
      local p = nearby[i].part
      addTarget(getPartStandCFrame(p), anc.name .. "~" .. p.Name, anc.model)
    end
  end

  -- 4. Fallback in workspace.Shops / workspace.Toys (Y 140..250, prefers real Circle/Platform pads!)
  for _, fName in ipairs({ "Shops", "Toys" }) do
    local f = workspace:FindFirstChild(fName)
    if f then
      for _, child in ipairs(f:GetChildren()) do
        local ln = normStr(child.Name)
        if string.find(ln, "slot", 1, true) or string.find(ln, "mountain", 1, true) or string.find(ln, "shop", 1, true) then
          local pad = findPadInContainer(child, 140, 250, 75)
          if pad then
            addTarget(getPartStandCFrame(pad), child.Name .. "/" .. pad.Name, child)
          end
        end
      end
    end
  end

  return targets, slotAnchors
end

local function dumpSlotDebugOnce(lastReply, lastBtn, targetObj)
  if slotDebugDumped or not writefile then return end
  slotDebugDumped = true
  pcall(function()
    local lines = {
      "=== CUSTOM_PROG v59 HIVE SLOT DEBUG ===",
      "LastRemoteReply: " .. tostring(lastReply),
      "LastActivateBtn: " .. tostring(lastBtn),
      "DiscoveredSlotPayloads: " .. tostring(#discoveredSlotPayloads),
      "DiscoveredSlotToys: " .. table.concat(discoveredSlotToyNames, ", "),
    }
    if targetObj then
      table.insert(lines, "Model: " .. targetObj:GetFullName())
      for _, d in ipairs(targetObj:GetDescendants()) do
        if d:IsA("BasePart") then
          local p, s = d.Position, d.Size
          table.insert(lines, string.format("  Part %s | Pos=(%.1f,%.1f,%.1f) Size=(%.1f,%.1f,%.1f)", d.Name, p.X, p.Y, p.Z, s.X, s.Y, s.Z))
        end
      end
    end
    writefile("CUSTOM_PROG_SLOT_DEBUG.txt", table.concat(lines, "\n"))
  end)
end


local function dumpEggDebugOnce(lastReply, lastBtn)
  if debugDumped or not writefile then return end
  debugDumped = true
  pcall(function()
    local lines = {
      "=== CUSTOM_PROG v59 DEBUG ===",
      "LastRemoteReply: " .. tostring(lastReply),
      "LastActivateBtn: " .. tostring(lastBtn),
      "DiscoveredPayloads: " .. tostring(#discoveredEggPayloads),
      "DiscoveredToys: " .. table.concat(discoveredEggToyNames, ", "),
    }
    for _, fName in ipairs({ "Toys", "Shops", "Activatables" }) do
      local f = workspace:FindFirstChild(fName)
      if f then
        local names = {}
        for _, c in ipairs(f:GetChildren()) do
          table.insert(names, c.Name)
        end
        table.insert(lines, "workspace." .. fName .. ": " .. table.concat(names, ", "))
      end
    end
    local ev = ReplicatedStorage:FindFirstChild("Events")
    if ev then
      local evNames = {}
      for _, c in ipairs(ev:GetChildren()) do
        table.insert(evNames, c.Name)
      end
      table.insert(lines, "Events: " .. table.concat(evNames, ", "))
    end
    writefile("CUSTOM_PROG_EGG_DEBUG.txt", table.concat(lines, "\n"))
  end)
end

-- ==========================================
-- HIVE DATA (LOCKED-CELL-PROOF — NEVER RETURNS LOCKED SLOTS AS EMPTY!)
-- ==========================================
local function getServerMaxSlots(stats, filledHint)
  if type(stats) == "table" then
    -- Handle BSS UnlockedCells safely whether it stores total cells (25..50) OR extra unlocked cells (0..25)!
    local uc = tonumber(stats.UnlockedCells)
    if uc and uc >= 0 and uc <= 50 then
      uc = math.floor(uc)
      if uc > 25 then
        return uc
      elseif uc < 25 then
        -- Extra unlocked cells beyond base 25 (e.g. 0 -> 25, 13 -> 38)
        return 25 + uc
      else
        -- uc == 25: if player already has >25 bees, it means +25 extra slots (= 50); otherwise 25 base slots
        if (filledHint or 0) > 25 then
          return 50
        end
        return 25
      end
    end

    for _, k in ipairs({ "MaxBees", "HiveSlots", "MaxHiveSlots", "MaxSlots", "HiveSlotCount" }) do
      local v = tonumber(stats[k])
      if v and v >= 25 and v <= 50 then
        return math.floor(v)
      end
    end
    if type(stats.Eggs) == "table" then
      local bought = tonumber(stats.Eggs.HiveSlot) or tonumber(stats.Eggs.HiveSlots)
      if bought and bought > 0 and bought <= 25 then
        return 25 + math.floor(bought)
      end
    end
  end

  -- Fallback: check LocalPlayer / CoreStats NumberValue/IntValue
  for _, parent in ipairs({ LocalPlayer, LocalPlayer:FindFirstChild("CoreStats") }) do
    if parent then
      for _, k in ipairs({ "UnlockedCells", "MaxBees", "HiveSlots", "MaxHiveSlots" }) do
        local obj = parent:FindFirstChild(k)
        if obj and obj:IsA("ValueBase") then
          local v = tonumber(obj.Value)
          if v and v >= 25 and v <= 50 then
            return math.floor(v)
          end
        end
      end
    end
  end

  return nil
end

local function isCellVisuallyUnlocked(cell)
  if not cell then return false end

  -- 1. Check explicit lock attributes / BoolValues
  if cell:GetAttribute("Locked") == true or cell:GetAttribute("CellLocked") == true then
    return false
  end
  local lockedVal = cell:FindFirstChild("CellLocked") or cell:FindFirstChild("Locked")
  if lockedVal and lockedVal:IsA("BoolValue") and lockedVal.Value == true then
    return false
  end

  -- 2. In BSS, unlocked hive cells are visible (Transparency < 0.85), locked/unbought cells are invisible (Transparency == 1)
  if cell:IsA("BasePart") then
    return cell.Transparency < 0.85
  end
  local sawPart = false
  for _, d in ipairs(cell:GetDescendants()) do
    if d:IsA("BasePart") then
      sawPart = true
      if d.Transparency < 0.85 then
        return true
      end
    end
  end
  return not sawPart
end

local function getHiveData(stats)
  local hive = nil
  local hcRef = LocalPlayer:FindFirstChild("Honeycomb")
  if hcRef and hcRef:IsA("ObjectValue") and hcRef.Value then
    hive = hcRef.Value
  end

  if not hive then
    local honeycombs = workspace:FindFirstChild("Honeycombs")
    if honeycombs then
      for _, h in ipairs(honeycombs:GetChildren()) do
        local owner = h:FindFirstChild("Owner")
        if owner and (owner.Value == LocalPlayer or tostring(owner.Value) == LocalPlayer.Name) then
          hive = h
          break
        end
      end
    end
  end
  if not hive then return nil, 0, 0, nil, {}, {} end

  local cells = hive:FindFirstChild("Cells")
  if not cells then return hive, 0, 0, nil, {}, {} end

  local quickFilled = 0
  for _, c0 in ipairs(cells:GetChildren()) do
    local ct0 = c0:FindFirstChild("CellType")
    if ct0 then
      local s0 = tostring(ct0.Value or "")
      if s0 ~= "Empty" and s0 ~= "" and s0 ~= "Locked" and s0 ~= "None" then
        quickFilled = quickFilled + 1
      end
    end
  end
  local serverMax = getServerMaxSlots(stats, quickFilled)
  local now = os.time()
  local visibleUnlocked = 0
  local filledBees = 0
  local emptyCells = {}
  local basicCells = {}
  local presentBees = {}

  for _, cell in ipairs(cells:GetChildren()) do
    local cellType = cell:FindFirstChild("CellType")
    if cellType then
      local cx = cell:FindFirstChild("CellX")
      local cy = cell:FindFirstChild("CellY")
      local x, y = nil, nil
      if cx and cy then
        x, y = tonumber(cx.Value), tonumber(cy.Value)
      else
        local ax, ay = cell:GetAttribute("CellX"), cell:GetAttribute("CellY")
        if ax and ay then
          x, y = tonumber(ax), tonumber(ay)
        else
          local sx, sy = string.match(cell.Name, "(%d+)[,_](%d+)")
          if sx and sy then
            x, y = tonumber(sx), tonumber(sy)
          end
        end
      end

      local ct = tostring(cellType.Value or "")
      local isLockedStr = (ct == "Locked" or ct == "None")
      local isFilled = (ct ~= "Empty" and ct ~= "" and not isLockedStr)

      if isFilled then
        filledBees = filledBees + 1
        visibleUnlocked = visibleUnlocked + 1
        presentBees[ct] = true
        local baseName = string.gsub(ct, "%s*[Bb]ee$", "")
        baseName = string.match(baseName, "^%s*(.-)%s*$") or baseName
        presentBees[baseName] = true
        presentBees[normStr(baseName)] = true
        local nct = normStr(ct)
        if (nct == "basic" or nct == "basicbee" or string.find(nct, "basic", 1, true)) and x and y then
          table.insert(basicCells, { x = x, y = y, cell = cell })
        end
      elseif (not isLockedStr) and x and y then
        local slotIdx = (y - 1) * 5 + x
        local visuallyOpen = isCellVisuallyUnlocked(cell)
        local withinServerCap = (serverMax == nil) or (slotIdx <= serverMax)
        if visuallyOpen and withinServerCap then
          visibleUnlocked = visibleUnlocked + 1
          local cKey = tostring(x) .. "," .. tostring(y)
          if (invalidEmptyCells[cKey] or 0) <= now then
            table.insert(emptyCells, { x = x, y = y, slotIdx = slotIdx })
          end
        end
      end
    end
  end

  local totalSlots = serverMax and math.max(filledBees, serverMax) or math.max(filledBees, visibleUnlocked)
  if totalSlots > 50 then totalSlots = 50 end

  -- HARD GUARD: If hive is full (filledBees >= totalSlots), there is ZERO empty slot!
  if filledBees >= totalSlots then
    emptyCells = {}
  end

  table.sort(emptyCells, function(a, b)
    if a.y == b.y then return a.x < b.x end
    return a.y < b.y
  end)
  table.sort(basicCells, function(a, b)
    if a.y == b.y then return a.x < b.x end
    return a.y < b.y
  end)

  return hive, totalSlots, filledBees, emptyCells[1], basicCells, presentBees
end

-- ==========================================
-- TRIPLE-CHECK GIFTED BASIC BEE PROTECTION (v32 GUARANTEED — ZERO FALSE-POSITIVE, ZERO DEADLOCK!)
-- ==========================================
local function isGuiVisuallyOpaque(obj)
  if not (obj and obj:IsA("GuiObject") and isGuiActuallyVisible(obj)) then return false end
  local lc = obj:FindFirstAncestorWhichIsA("LayerCollector")
  if lc and lc.Enabled == false then return false end
  local okSz, hasSz = pcall(function()
    local s = obj.AbsoluteSize
    return s and s.X > 1 and s.Y > 1
  end)
  if okSz and not hasSz then return false end
  if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
    return (obj.Image ~= nil and obj.Image ~= "") and (obj.ImageTransparency < 0.9)
  elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
    return (obj.Text ~= nil and obj.Text ~= "") and (obj.TextTransparency < 0.9)
  elseif obj:IsA("Frame") then
    return obj.BackgroundTransparency < 0.9
  end
  return false
end

local function isGoldGiftedColor(c)
  if typeof(c) ~= "Color3" then return false end
  -- Gifted hive outline/cell in BSS is bright yellow-gold (normal Basic Bee is medium/dark brown!)
  return (c.R > 0.82 and c.G > 0.68 and c.B < 0.34)
end

local function isWorkspaceCellGifted(cell)
  if not cell then return true, false end

  local attr1 = cell:GetAttribute("Gifted")
  local attr2 = cell:GetAttribute("CellGifted")
  if attr1 == true or attr2 == true then return true, true end
  if attr1 == false or attr2 == false then return false, true end

  if cell:IsA("BasePart") then
    if cell.Material == Enum.Material.Neon and isGoldGiftedColor(cell.Color) then
      return true, true
    end
  end

  local explicitFalse = false
  for _, obj in ipairs(cell:GetDescendants()) do
    local lname = string.lower(obj.Name or "")
    -- 1. Explicit Gifted-named children (strictly active/opaque!)
    if string.find(lname, "gift", 1, true) then
      if obj:IsA("BoolValue") then
        if obj.Value == true then
          return true, true
        else
          explicitFalse = true
        end
      elseif obj:IsA("IntValue") or obj:IsA("NumberValue") then
        if (tonumber(obj.Value) or 0) > 0 then
          return true, true
        else
          explicitFalse = true
        end
      elseif obj:IsA("GuiObject") then
        if isGuiVisuallyOpaque(obj) then
          return true, true
        end
      elseif obj:IsA("ParticleEmitter") or obj:IsA("Sparkles") or obj:IsA("Light") or obj:IsA("Highlight") then
        if obj.Enabled == true then return true, true end
      elseif obj:IsA("UIStroke") then
        if obj.Enabled == true and obj.Transparency < 0.9 then return true, true end
      elseif obj:IsA("SelectionBox") then
        if obj.Visible == true and obj.Transparency < 0.9 then return true, true end
      elseif obj:IsA("BasePart") or obj:IsA("Decal") or obj:IsA("Texture") then
        if obj.Transparency < 0.9 then return true, true end
      end
    -- 2. BSS Gifted visual indicators even if unnamed: Neon gold outline, Sparkles, or enabled Highlight!
    elseif obj:IsA("BasePart") and obj.Transparency < 0.85 and obj.Material == Enum.Material.Neon and isGoldGiftedColor(obj.Color) then
      return true, true
    elseif (obj:IsA("Sparkles") or obj:IsA("Highlight")) and obj.Enabled == true then
      return true, true
    end
  end

  return false, explicitFalse
end

-- FIXED: Checks Type/T/BeeType/Bee FIRST so numeric Bond (entry.B = 250!) NEVER masks entry.T!
local function entryContradictsBasic(entry)
  if type(entry) == "string" then
    local n = normStr(entry)
    return not (n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee" or string.find(n, "basic", 1, true))
  end
  if type(entry) ~= "table" then return true end
  local tVal = entry.T or entry.t or entry.Type or entry.type or entry.BeeType or entry.Bee or entry.bee or entry.CellType or entry.Name
  if type(tVal) == "string" and #tVal > 0 then
    local n = normStr(tVal)
    return not (n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee" or string.find(n, "basic", 1, true))
  end
  if type(tVal) == "number" then
    return tVal ~= 1
  end
  -- Only check entry.B if it is a STRING (because numeric entry.B in BSS is Bond!)
  if type(entry.B) == "string" and #entry.B > 0 then
    local n = normStr(entry.B)
    return not (n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee" or string.find(n, "basic", 1, true))
  end
  return false
end

local function entryMatchesBasic(entry)
  if type(entry) == "string" then
    local n = normStr(entry)
    return (n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee")
  end
  if type(entry) ~= "table" then return false end
  -- Check type fields FIRST (NEVER let numeric Bond entry.B mask entry.T!)
  local tVal = entry.T or entry.t or entry.Type or entry.type or entry.BeeType
    or entry.Bee or entry.bee or entry.CellType or entry.Name or entry.N or entry.n
    or entry.BeeID or entry.BeeId or entry.ID or entry.Id or entry.id
  if tVal == 1 or tVal == "1" then return true end
  if type(tVal) == "string" then
    local n = normStr(tVal)
    return (n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee" or string.find(n, "basic", 1, true) ~= nil)
  end
  if type(entry.B) == "string" then
    local n = normStr(entry.B)
    return (n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee" or string.find(n, "basic", 1, true) ~= nil)
  end
  for _, v in pairs(entry) do
    if type(v) == "string" then
      local n = normStr(v)
      if n == "basic" or n == "basicbee" or n == "giftedbasic" or n == "giftedbasicbee" then
        return true
      end
    end
  end
  -- If table looks like a bee cell (has L/Lvl/B/Bond/E) and doesn't contradict Basic, accept it!
  if (entry.L ~= nil or entry.Lvl ~= nil or entry.Level ~= nil or entry.B ~= nil or entry.E ~= nil or entry.G ~= nil)
    and not entryContradictsBasic(entry) then
    return true
  end
  return false
end

local function isEntryGifted(entry)
  if type(entry) == "string" then
    return string.find(string.lower(entry), "gifted", 1, true) ~= nil
  end
  if type(entry) ~= "table" then return false end
  local gFlag = entry.G or entry.g or entry.Gifted or entry.gifted or entry.IsGifted or entry.isGifted or entry.Star
  if gFlag == true or (type(gFlag) == "number" and gFlag > 0) then
    return true
  end
  for k, v in pairs(entry) do
    local lk = string.lower(tostring(k))
    if string.find(lk, "gifted", 1, true) and (v == true or (type(v) == "number" and v > 0)) then
      return true
    end
    if type(v) == "string" and string.find(string.lower(v), "gifted", 1, true) then
      return true
    end
  end
  return false
end

local function readStatsCellEntry(container, x, y, cellName)
  if type(container) ~= "table" then return nil end

  -- 0. EXACT LIVE-CAPTURED BSS HONEYCOMB FORMAT: stats.Honeycomb["x" .. x]["y" .. y] (e.g. x4.y8)!
  local xCol = container["x" .. tostring(x)] or container["X" .. tostring(x)]
  if type(xCol) == "table" then
    local entry = xCol["y" .. tostring(y)] or xCol["Y" .. tostring(y)] or xCol[y] or xCol[tostring(y)]
    if (type(entry) == "table" or type(entry) == "string") and not entryContradictsBasic(entry) then
      return entry
    end
  end

  -- 1. Standard BSS 2D Grid: [x][y] or ["x"]["y"]
  local col = container[x] or container[tostring(x)]
  if type(col) == "table" then
    local entry = col[y] or col[tostring(y)]
    if (type(entry) == "table" or type(entry) == "string") and entryMatchesBasic(entry) then
      return entry
    end
  end

  -- 2. Keyed by cell.Name / "Cx,y" / "x,y" / slotIdx (1..50)
  local k1 = "C" .. tostring(x) .. "," .. tostring(y)
  local k2 = tostring(x) .. "," .. tostring(y)
  local slotIdx = (y - 1) * 5 + x
  local e1 = (cellName and container[cellName]) or container[k1] or container[k2] or container[slotIdx] or container[tostring(slotIdx)]
  if (type(e1) == "table" or type(e1) == "string") and entryMatchesBasic(e1) then
    return e1
  end

  -- 3. Row-major [y][x] (ONLY if the bee type actually matches Basic!)
  local row = container[y] or container[tostring(y)]
  if type(row) == "table" then
    local entry = row[x] or row[tostring(x)]
    if (type(entry) == "table" or type(entry) == "string") and entryMatchesBasic(entry) then
      return entry
    end
  end

  -- 4. Flat array of cell objects with X/Y or Col/Row fields
  for _, v in ipairs(container) do
    if type(v) == "table" then
      local vx = tonumber(v.X or v.x or v.Col or v.CellX)
      local vy = tonumber(v.Y or v.y or v.Row or v.CellY)
      if vx == x and vy == y and entryMatchesBasic(v) then
        return v
      end
    end
  end

  return nil
end

local function getClientCacheStats()
  local ok, data = pcall(function()
    local mod = ReplicatedStorage:FindFirstChild("ClientStatCache")
    if mod and mod:IsA("ModuleScript") then
      local cache = require(mod)
      if type(cache) == "table" and type(cache.Get) == "function" then
        return cache:Get()
      elseif type(cache) == "table" then
        return cache
      end
    end
    return nil
  end)
  return (ok and type(data) == "table") and data or nil
end

-- FIXED: Strictly checks *gifted* bee tables ONLY (NEVER matches Beesmas GiftBoxes!) and never confuses array index 1!
local function accountNeverHadGiftedBasic(stats)
  local sources = {}
  if type(stats) == "table" then table.insert(sources, stats) end
  local cStats = getClientCacheStats()
  if type(cStats) == "table" then table.insert(sources, cStats) end

  for _, srcTbl in ipairs(sources) do
    local buckets = {}
    for _, k in ipairs({ "GiftedBees", "DiscoveredGiftedBees", "GiftedTypes", "GiftedBeeTypes", "DiscoveredGifted" }) do
      if type(srcTbl[k]) == "table" then table.insert(buckets, srcTbl[k]) end
    end
    for k, v in pairs(srcTbl) do
      if type(v) == "table" then
        local lk = string.lower(tostring(k))
        if string.find(lk, "gifted", 1, true)
          and not string.find(lk, "box", 1, true)
          and not string.find(lk, "egg", 1, true)
          and not string.find(lk, "quest", 1, true)
          and not string.find(lk, "boost", 1, true)
          and not string.find(lk, "jelly", 1, true)
          and not string.find(lk, "treat", 1, true) then
          table.insert(buckets, v)
        end
      end
    end

    if #buckets > 0 then
      for _, discovered in ipairs(buckets) do
        for k, v in pairs(discovered) do
          local lk = normStr(k)
          if (lk == "basic" or lk == "basicbee") and (v == true or (type(v) == "number" and v > 0)) then
            return false
          end
          -- Only treat key 1 as Basic Bee when value is boolean true (ID->bool map), NOT numeric/string arrays!
          if (k == 1 or k == "1") and v == true then
            return false
          end
          if type(v) == "string" then
            local lv = normStr(v)
            if lv == "basic" or lv == "basicbee" or lv == "giftedbasic" or lv == "giftedbasicbee" then
              return false
            end
          elseif type(v) == "number" and v == 1 and type(k) == "number" then
            return false
          end
        end
      end
      return true
    end
  end
  return false
end

local function dumpRJDebugOnce(stats, x, y, cell, reason, hatchEvent)
  if rjDebugDumped or not writefile then return end
  rjDebugDumped = true
  pcall(function()
    local lines = {
      "=== CUSTOM_PROG v59 RJ DEBUG ===",
      "Reason: " .. tostring(reason or "UnverifiedGifted"),
      "Cell: (" .. tostring(x) .. "," .. tostring(y) .. ") Name=" .. tostring(cell and cell.Name or "nil"),
      "HatchEvent: " .. tostring(hatchEvent and (hatchEvent.Name .. " [" .. hatchEvent.ClassName .. "]") or "nil"),
    }
    if type(stats) == "table" then
      local allKeys = {}
      for k, v in pairs(stats) do
        table.insert(allKeys, tostring(k) .. ":" .. type(v))
      end
      table.sort(allKeys)
      table.insert(lines, "All stats keys: " .. table.concat(allKeys, ", "))

      local hc = stats.Honeycomb or stats.Hive
      if type(hc) == "table" then
        local keys = {}
        for k, v in pairs(hc) do
          table.insert(keys, tostring(k) .. ":" .. type(v))
        end
        table.insert(lines, "Honeycomb keys: " .. table.concat(keys, ", "))
        local grid = hc.Grid or hc.Cells or hc
        if type(grid) == "table" then
          local col = grid["x" .. tostring(x)] or grid[x] or grid[tostring(x)] or grid[y] or grid[tostring(y)]
          if type(col) == "table" then
            local sample = col["y" .. tostring(y)] or col[y] or col[tostring(y)] or col[x] or col[tostring(x)]
            if type(sample) == "table" then
              local skv = {}
              for sk, sv in pairs(sample) do
                table.insert(skv, tostring(sk) .. "=" .. tostring(sv))
              end
              table.insert(lines, "Sample Grid(" .. tostring(x) .. "," .. tostring(y) .. "): " .. table.concat(skv, ", "))
            else
              table.insert(lines, "Sample Grid val: " .. tostring(sample))
            end
          end
        end
      else
        table.insert(lines, "Honeycomb type: " .. type(hc))
      end
    end
    if cell then
      local ch = {}
      for _, c in ipairs(cell:GetDescendants()) do
        local extra = ""
        if c:IsA("ValueBase") then extra = "=" .. tostring(c.Value)
        elseif c:IsA("BasePart") or c:IsA("Decal") or c:IsA("Texture") then extra = " tr=" .. string.format("%.2f", c.Transparency)
        elseif c:IsA("ImageLabel") or c:IsA("ImageButton") then extra = " vis=" .. tostring(c.Visible) .. " itr=" .. string.format("%.2f", c.ImageTransparency)
        elseif c:IsA("GuiObject") then extra = " vis=" .. tostring(c.Visible)
        elseif c:IsA("LayerCollector") or c:IsA("ParticleEmitter") or c:IsA("Highlight") then extra = " en=" .. tostring(c.Enabled)
        end
        table.insert(ch, c.Name .. "(" .. c.ClassName .. extra .. ")")
        if #ch >= 35 then break end
      end
      table.insert(lines, "WS Cell descendants: " .. table.concat(ch, ", "))
    end
    writefile("CUSTOM_PROG_RJ_DEBUG.txt", table.concat(lines, "\n"))
  end)
end

local function verifyBasicCellGifted(stats, x, y, cell, hatchEvent)
  local key = tostring(x) .. "," .. tostring(y)
  if giftedBasicCache[key] then
    return true, true
  end

  -- 1. SERVER STATS + CLIENTSTATCACHE STRUCTURAL HIVE GRID CHECK (Highest authority!)
  local cellName = cell and cell.Name or nil
  local statSources = {}
  if type(stats) == "table" then table.insert(statSources, stats) end
  local cStats = getClientCacheStats()
  if type(cStats) == "table" then table.insert(statSources, cStats) end

  for _, srcTbl in ipairs(statSources) do
    local roots = {}
    local seenRoot = {}
    local function addRoot(r)
      if type(r) == "table" and not seenRoot[r] then
        seenRoot[r] = true
        table.insert(roots, r)
      end
    end

    -- Priority 0: EXACT LIVE-CAPTURED stats.Honeycomb["x"..x]["y"..y] directly!
    if type(srcTbl.Honeycomb) == "table" then
      addRoot(srcTbl.Honeycomb)
    end

    -- Named hive containers first
    for statK, statV in pairs(srcTbl) do
      if type(statV) == "table" then
        local lk = string.lower(tostring(statK))
        if string.find(lk, "comb", 1, true) or string.find(lk, "hive", 1, true)
          or string.find(lk, "grid", 1, true) or string.find(lk, "cell", 1, true)
          or lk == "bees" or lk == "slots" then
          addRoot(statV.Grid)
          addRoot(statV.Cells)
          addRoot(statV.Rows)
          addRoot(statV)
          for _, sub in pairs(statV) do
            if type(sub) == "table" then addRoot(sub) end
          end
        end
      end
    end

    -- Structural 2D grid fallback: any top-level table with [1..5][1..10] cell entries
    for _, statV in pairs(srcTbl) do
      if type(statV) == "table" and not seenRoot[statV] then
        local c1 = statV[1] or statV["1"]
        if type(c1) == "table" and type(c1[1] or c1["1"]) == "table" then
          addRoot(statV)
        end
      end
    end

    for _, root in ipairs(roots) do
      local entry = readStatsCellEntry(root, x, y, cellName)
      if entry ~= nil then
        if isEntryGifted(entry) then
          giftedBasicCache[key] = true
          return true, true
        else
          local wsG = isWorkspaceCellGifted(cell)
          if wsG then
            giftedBasicCache[key] = true
            return true, true
          end
          return true, false
        end
      end
    end
  end

  -- 2. Workspace Gifted Check (attributes, BoolValues, GiftedCell/Outline, Neon Gold border, Sparkles/Highlight)
  local wsGifted, wsExplicitFalse = isWorkspaceCellGifted(cell)
  if wsGifted then
    giftedBasicCache[key] = true
    return true, true
  end

  -- 3. Explicit ungifted flag OR account has never discovered Gifted Basic Bee
  if wsExplicitFalse or accountNeverHadGiftedBasic(stats) then
    return true, false
  end

  -- 4. Visual-Verified Safe Fallback: If NEITHER server stats NOR Workspace shows ANY Gifted indicator (no Neon gold border, no Gifted flag, no Sparkles),
  -- log debug once for transparency and allow Auto-RJ instead of permanently deadlocking!
  dumpRJDebugOnce(stats, x, y, cell, "VisualFallbackNormal", hatchEvent)
  return true, false
end

-- ==========================================
-- OWNED & TIER DETECTION
-- ==========================================
local function tableContainsItem(tbl, itemName, noSpace, depth)
  if type(tbl) ~= "table" or (depth or 0) > 2 then return false end
  local v1, v2 = tbl[itemName], tbl[noSpace]
  if v1 == true or (type(v1) == "number" and v1 > 0) then return true end
  if v2 == true or (type(v2) == "number" and v2 > 0) then return true end
  for _, v in pairs(tbl) do
    if v == itemName or v == noSpace then
      return true
    elseif type(v) == "table" and (depth or 0) < 2 then
      if tableContainsItem(v, itemName, noSpace, (depth or 0) + 1) then
        return true
      end
    end
  end
  return false
end

local function getEquippedRankInSlot(stats, slot)
  local tierMap = TIERS[slot]
  if not tierMap then return 0 end
  local bestRank = 0

  local function checkName(n)
    if type(n) == "string" and tierMap[n] and tierMap[n] > bestRank then
      bestRank = tierMap[n]
    end
  end

  if type(stats) == "table" then
    local ea = stats.EquippedAccessories or stats.Accessories
    if slot == "Collector" then
      checkName(stats.Collector)
      checkName(stats.EquippedCollector)
      if type(ea) == "table" then checkName(ea.Collector) end
    elseif slot == "Container" then
      checkName(stats.EquippedBackpack)
      checkName(stats.Backpack)
      checkName(stats.Container)
      checkName(stats.EquippedContainer)
      if type(ea) == "table" then
        checkName(ea.Container)
        checkName(ea.Backpack)
      end
    elseif slot == "Parachute" then
      if type(ea) == "table" then
        checkName(ea.Parachute)
        checkName(ea.Glider)
      end
      checkName(stats.EquippedParachute)
      checkName(stats.Parachute)
      checkName(stats.Glider)
    elseif slot == "Sprinkler" then
      if type(ea) == "table" then
        checkName(ea.Sprinkler)
      end
      checkName(stats.EquippedSprinkler)
      checkName(stats.Sprinkler)
      if type(stats.Eggs) == "table" then
        for sName in pairs(tierMap) do
          local ns = string.gsub(sName, "%s+", "")
          if (tonumber(stats.Eggs[sName]) or 0) > 0 or (tonumber(stats.Eggs[ns]) or 0) > 0 then
            checkName(sName)
          end
        end
      end
    else
      if type(ea) == "table" then
        checkName(ea[slot])
      end
    end

    local ownedBucketKeys = {
      "OwnedAccessories", "Accessories", "EquippedAccessories",
      "OwnedParachutes",  "Parachutes",  "EquippedParachutes",
      "OwnedSprinklers",  "Sprinklers",  "EquippedSprinklers",
      "OwnedCollectors",  "Collectors",
      "OwnedContainers",  "Containers",  "Backpacks",
      "OwnedEquipment",   "Equipment",
    }
    for _, bKey in ipairs(ownedBucketKeys) do
      local bucket = stats[bKey]
      if type(bucket) == "table" then
        for k, v in pairs(bucket) do
          if v == true or (type(v) == "number" and v > 0) then
            checkName(k)
          elseif type(v) == "string" then
            checkName(v)
          end
        end
      end
    end
  end

  local char = LocalPlayer.Character
  if char then
    for _, child in ipairs(char:GetChildren()) do
      checkName(child.Name)
    end
  end

  return bestRank
end

local SKIP_STATS_KEYS = {
  Quests = true, NPCs = true, Honeycomb = true, Hive = true, Blender = true, BlenderState = true,
  Badges = true, MonsterRespawns = true, Stickers = true, Beequips = true,
  Buffs = true, Codes = true, PromoCodes = true, RedeemedCodes = true,
  Settings = true, FieldDecors = true, PlanterData = true, GiftedBees = true,
  DiscoveredBees = true, DiscoveredGiftedBees = true, Leaderboard = true,
}

local function deepStatsHasOwned(stats, itemName, noSpace, allowEggs)
  if type(stats) ~= "table" then return false end
  local visited = {}

  local function scan(tbl, depth)
    if type(tbl) ~= "table" or visited[tbl] or depth > 3 then return false end
    visited[tbl] = true

    local v1, v2 = tbl[itemName], tbl[noSpace]
    if v1 == true or (type(v1) == "number" and v1 > 0) then return true end
    if v2 == true or (type(v2) == "number" and v2 > 0) then return true end

    for k, v in pairs(tbl) do
      if depth == 0 and (SKIP_STATS_KEYS[k] or (k == "Eggs" and not allowEggs)) then
        -- skip non-equipment subtables
      elseif v == itemName or v == noSpace then
        return true
      elseif type(v) == "table" and depth < 3 then
        if scan(v, depth + 1) then return true end
      end
    end
    return false
  end

  return scan(stats, 0)
end

local function hasOwnedItem(stats, itemName, cat, slot)
  if ownedCache[itemName] then return true end
  if type(stats) ~= "table" then return false end

  local noSpace = string.gsub(itemName, "%s+", "")
  local altName = (itemName == "The Supreme Saturator") and "Supreme Saturator" or nil
  local altNoSpace = altName and string.gsub(altName, "%s+", "") or nil

  -- 1. Direct stats fields (including Parachute / Glider / Sprinkler!)
  if stats.Collector == itemName or stats.EquippedCollector == itemName
    or stats.EquippedBackpack == itemName or stats.Backpack == itemName or stats.Container == itemName or stats.EquippedContainer == itemName
    or stats.Parachute == itemName or stats.EquippedParachute == itemName or stats.Glider == itemName
    or stats.Sprinkler == itemName or stats.EquippedSprinkler == itemName then
    markOwned(itemName)
    return true
  end

  -- 2. Character & Backpack check
  local char = LocalPlayer.Character
  if char and (char:FindFirstChild(itemName) or char:FindFirstChild(noSpace)) then
    markOwned(itemName)
    return true
  end
  local bp = LocalPlayer:FindFirstChild("Backpack")
  if bp and (bp:FindFirstChild(itemName) or bp:FindFirstChild(noSpace)) then
    markOwned(itemName)
    return true
  end

  -- 3. Tier-aware check (strictly > targetRank so side-grades like Honey/Fire Mask NEVER falsely skip Bubble Mask!)
  if slot and TIERS[slot] then
    local targetRank = TIERS[slot][itemName]
    if targetRank and getEquippedRankInSlot(stats, slot) > targetRank then
      markOwned(itemName)
      return true
    end
  end

  -- 4. Known buckets + Parachute/Equipment/Planted Planter tables (key-list avoids Lua ipairs nil-hole cutoff!)
  local bucketKeys = {
    "OwnedAccessories", "EquippedAccessories", "Accessories",
    "OwnedParachutes",  "Parachutes",          "EquippedParachutes",
    "OwnedSprinklers",  "Sprinklers",          "EquippedSprinklers",
    "OwnedCollectors",  "Collectors",
    "OwnedContainers",  "Containers",          "Backpacks",
    "OwnedPlanters",    "Planters",
    "OwnedEquipment",   "Equipment",           "OwnedTools", "Tools",
  }
  if cat == "Planter" then
    table.insert(bucketKeys, "Eggs")
    table.insert(bucketKeys, "PlanterData")
    table.insert(bucketKeys, "PlantedPlanters")
  elseif slot == "Sprinkler" then
    table.insert(bucketKeys, "Eggs")
  end

  for _, bKey in ipairs(bucketKeys) do
    local list = stats[bKey]
    if type(list) == "table" and tableContainsItem(list, itemName, noSpace, 0) then
      markOwned(itemName)
      return true
    end
  end

  -- 5. Safe deep scan of RetrievePlayerStats() (catches Glider/Parachute/Sprinkler/Mountain Top gear under ANY key!)
  if deepStatsHasOwned(stats, itemName, noSpace, cat == "Planter" or slot == "Sprinkler") then
    markOwned(itemName)
    return true
  end
  if altName and deepStatsHasOwned(stats, altName, altNoSpace, true) then
    markOwned(itemName)
    return true
  end

  return false
end

local ITEM_KEY_ALIASES = {
  Diamond        = { "Diamond", "DiamondEgg" },
  ComfortingVial = { "ComfortingVial", "ComfortingNectarVial", "Comforting Vial" },
  RefreshingVial = { "RefreshingVial", "RefreshingNectarVial", "Refreshing Vial" },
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
  Turpentine     = { "Turpentine", "Turpentines" },
  SoftWax        = { "SoftWax", "Soft Wax" },
  HardWax        = { "HardWax", "Hard Wax" },
  SwirledWax     = { "SwirledWax", "Swirled Wax" },
  CausticWax     = { "CausticWax", "Caustic Wax" },
  BlueExtract    = { "BlueExtract", "Blue Extract" },
  RedExtract     = { "RedExtract", "Red Extract" },
  TropicalDrink  = { "TropicalDrink", "Tropical Drink" },
  StarJelly      = { "StarJelly", "Star Jelly" },
  PurplePotion   = { "PurplePotion", "Purple Potion" },
  SuperSmoothie  = { "SuperSmoothie", "Super Smoothie" },
  Oil            = { "Oil", "Oils" },
  Glue           = { "Glue", "Glues" },
  Glitter        = { "Glitter", "Glitters" },
  JellyBean      = { "JellyBean", "JellyBeans", "Jelly Bean", "Jelly Beans" },
  StarTreat      = { "StarTreat", "Star Treat", "StarTreats" },
  Treat          = { "Treat", "Treats" },
  StarEgg        = { "Star", "StarEgg", "Star Egg" },
  Translator     = { "Translator", "Translators" },
}

local function getItemCount(eggs, name)
  if type(eggs) ~= "table" or not name then return 0 end
  local v = tonumber(eggs[name])
  if v then return v end
  local aliases = ITEM_KEY_ALIASES[name]
  if aliases then
    for _, ak in ipairs(aliases) do
      local av = tonumber(eggs[ak])
      if av then return av end
    end
  end
  local target = normStr(name)
  for k, val in pairs(eggs) do
    local nk = normStr(k)
    if nk == target then
      return tonumber(val) or 0
    end
    if aliases then
      for _, ak in ipairs(aliases) do
        if nk == normStr(ak) then
          return tonumber(val) or 0
        end
      end
    end
  end
  return 0
end

local function getBasicEggCount(eggs)
  if type(eggs) ~= "table" then return 0 end
  local c1 = tonumber(eggs.Basic) or 0
  local c2 = tonumber(eggs.BasicEgg) or 0
  return math.max(c1, c2)
end

-- ==========================================
-- AUTO-BLENDER (NO SOFTWAX, ANTI-OVERCRAFT)
-- ==========================================
local function getReserve(stats, ing, protectedMats, filledBees)
  local bees = filledBees or V48.state.filledBees or 0
  local baseRes = 0
  if ing == "Blueberry" then
    -- Medium #5: Apply 500 Blueberry reserve only at 30B+ (or after Beekeeper's Boots + Elite Blue Guard owned) so 25B bots can craft Blue Extracts!
    if hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat") then
      baseRes = 0
    elseif bees >= 30 or (hasOwnedItem(stats, "Beekeeper's Boots", "Accessory", "Boots") and hasOwnedItem(stats, "Elite Blue Guard", "Accessory", "LeftGuard")) then
      baseRes = 500
    else
      baseRes = hasOwnedItem(stats, "Elite Blue Guard", "Accessory", "LeftGuard") and 0 or 50
    end
  elseif ing == "SunflowerSeed" or ing == "Pineapple" then
    baseRes = 0
  elseif ing == "MoonCharm" then
    baseRes = hasOwnedItem(stats, "Elite Blue Guard", "Accessory", "LeftGuard") and 0 or 15
  elseif ing == "MagicBean" then
    -- Critical #10: Keep MagicBean reserve at 25 while Pesticide Planter is unowned (5 pre-BlueClay, 10 pre-Tacky, 25 while Pesticide unowned!)
    if not hasOwnedItem(stats, "Pesticide Planter", "Planter") then
      if bees >= 35 or hasOwnedItem(stats, "Tacky Planter", "Planter") then
        baseRes = 25
      elseif not hasOwnedItem(stats, "Blue Clay Planter", "Planter") then
        baseRes = 5
      else
        baseRes = 10
      end
    else
      baseRes = 0
    end
  elseif ing == "Gumdrops" then
    if not hasOwnedItem(stats, "Candy Planter", "Planter") then
      baseRes = 30
    elseif bees >= 20 and not V48.state.hasGummy then
      baseRes = 2500
    else
      baseRes = 0
    end
  elseif ing == "Strawberry" then
    baseRes = hasOwnedItem(stats, "Elite Red Guard", "Accessory", "RightGuard") and 0 or 50
  elseif ing == "Coconut" then
    -- Module 4.1: NEVER craft Tropical Drink unless Coconuts > 400!
    baseRes = 400
  elseif ing == "SoftWax" then
    -- Critical #1: Protect Soft Wax for Blue Port-O-Hive (2) + Mondo Belt Bag (1) + Porcelain Port-O-Hive (3) + Clay/Tacky Planters!
    local earlySW = V48.getEarlySoftWaxNeeded(stats)
    local needClayOrTacky = (not hasOwnedItem(stats, "Blue Clay Planter", "Planter"))
      or (not hasOwnedItem(stats, "Red Clay Planter", "Planter"))
      or (not hasOwnedItem(stats, "Tacky Planter", "Planter"))
    baseRes = earlySW + (needClayOrTacky and 20 or 0)
  elseif ing == "RoyalJelly" then
    -- Critical #10: Always keep >= 25 RoyalJelly below 30 Bees so Auto-RJ Basic Bees & Guards are never starved!
    if bees < 30 then
      baseRes = 25
    elseif CONFIG.AUTO_BUY_RJ_FOR_BLENDER then
      baseRes = 0
    else
      baseRes = hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat") and 50 or 15
    end
  elseif ing == "Bitterberry" then
    baseRes = 25
  elseif ing == "Neonberry" then
    baseRes = hasOwnedItem(stats, "Pesticide Planter", "Planter") and 10 or 25
  end
  -- Dynamic anti-cannibalization: NEVER let composite recipes eat crafted/raw mats needed by earlier active unowned gear!
  local dynRes = (type(protectedMats) == "table" and tonumber(protectedMats[ing])) or 0
  return math.max(baseRes, dynRes)
end

local function maxCraftable(stats, eggs, recipeName, protectedMats)
  if not V48.isRecipeAllowed(recipeName, eggs) then return 0 end
  local req = RECIPES[recipeName]
  if not req then return 0 end
  local maxAmt = math.huge
  for ing, perUnit in pairs(req) do
    local owned = getItemCount(eggs, ing)
    local reserve = getReserve(stats, ing, protectedMats)
    local usable = math.max(0, owned - reserve)
    local canMake = math.floor(usable / perUnit)
    if canMake < maxAmt then maxAmt = canMake end
  end
  return (maxAmt == math.huge) and 0 or maxAmt
end

-- Caps sub-recipe crafting by NON-CRAFTABLE raw bottlenecks (e.g. won't waste Honey on Enzymes for Tropical Drink if usable Coconuts = 0!)
local function maxUnitsByNonCraftableRaw(stats, eggs, recipeName, protectedMats)
  if not V48.isRecipeAllowed(recipeName, eggs) then return 0 end
  local req = RECIPES[recipeName]
  if not req then return 0 end
  local maxAmt = math.huge
  for ing, perUnit in pairs(req) do
    if (not RECIPES[ing]) and ing ~= "RoyalJelly" then
      local owned = getItemCount(eggs, ing)
      local reserve = getReserve(stats, ing, protectedMats)
      local usable = math.max(0, owned - reserve)
      local canMake = math.floor(usable / perUnit)
      if canMake < maxAmt then maxAmt = canMake end
    end
  end
  return (maxAmt == math.huge) and CONFIG.BLENDER_MAX_BATCH or maxAmt
end

local function pickRecipeToCraft(stats, eggs, targetMat, neededAmt, depth, protectedMats)
  depth = depth or 0
  if depth > 3 or neededAmt <= 0 or not V48.isRecipeAllowed(targetMat, eggs) then return nil, 0 end

  local canNow = maxCraftable(stats, eggs, targetMat, protectedMats)
  if canNow > 0 then
    local batch = math.min(neededAmt, canNow, CONFIG.BLENDER_MAX_BATCH)
    return targetMat, batch
  end

  local rawCap = math.min(neededAmt, CONFIG.BLENDER_MAX_BATCH, maxUnitsByNonCraftableRaw(stats, eggs, targetMat, protectedMats))
  if rawCap <= 0 then return nil, 0 end

  local subKeys = {}
  for ing in pairs(RECIPES[targetMat]) do
    if V48.isRecipeAllowed(ing, eggs) then table.insert(subKeys, ing) end
  end
  table.sort(subKeys)

  for _, ing in ipairs(subKeys) do
    local perUnit = RECIPES[targetMat][ing]
    local owned = getItemCount(eggs, ing)
    local subReserve = getReserve(stats, ing, protectedMats)
    local reqTotal = subReserve + (perUnit * rawCap)
    if owned < reqTotal then
      local subName, subAmt = pickRecipeToCraft(stats, eggs, ing, reqTotal - owned, depth + 1, protectedMats)
      if subName and subAmt > 0 then
        return subName, subAmt
      end
    end
  end
  return nil, 0
end

local function hasMissingMats(eggs, mats)
  if not mats then return false end
  for mat, target in pairs(mats) do
    if getItemCount(eggs, mat) < target then
      return true
    end
  end
  return false
end

local function hasMissingCraftableMats(eggs, mats)
  if not mats then return false end
  for mat, target in pairs(mats) do
    if V48.isRecipeAllowed(mat, eggs) and getItemCount(eggs, mat) < target then
      return true
    end
  end
  return false
end

local function getServerPlayTime(stats)
  if type(stats) ~= "table" then return 0 end
  local direct = tonumber(stats.PlayTime) or tonumber(stats.Playtime) or tonumber(stats.TotalPlaytime) or tonumber(stats.TotalPlayTime) or tonumber(stats.TimePlayed)
  if direct and direct > 0 then return direct end
  if type(stats.Totals) == "table" then
    local t = tonumber(stats.Totals.Playtime) or tonumber(stats.Totals.PlayTime) or tonumber(stats.Totals.TimePlayed)
    if t and t > 0 then return t end
  end
  return 0
end

local blenderBusyUntil = 0
local blenderOrderTrack = { startT = 0, firstSeen = 0 }

local function placeBlenderOrder(blenderEvent, statsEvent, recipeKey, qty)
  if V48.BLENDER_HARD_BANS[recipeKey] and not V48.isRecipeAllowed(recipeKey, nil, V48.state.filledBees) then return false end
  local displayName = BLENDER_DISPLAY[recipeKey] or recipeKey

  -- EXACT LIVE-CAPTURED BSS BLENDER CALL: BlenderCommand:InvokeServer("PlaceOrder", { Recipe = "BlueExtract", Count = qty })
  pcall(callRemote, blenderEvent, "PlaceOrder", { Recipe = recipeKey, Count = qty })
  task.wait(0.75)

  local okCheck, fresh = pcall(function() return statsEvent:InvokeServer() end)
  local bTbl1 = (okCheck and type(fresh) == "table") and (fresh.BlenderState or fresh.Blender) or nil
  local activeCount = (type(bTbl1) == "table" and (tonumber(bTbl1.Count) or tonumber(bTbl1.count))) or 0

  -- Fallback only if server didn't accept no-space Recipe
  if activeCount <= 0 and displayName ~= recipeKey then
    pcall(callRemote, blenderEvent, "PlaceOrder", { Recipe = displayName, Count = qty })
    task.wait(0.75)
    local ok2, fresh2 = pcall(function() return statsEvent:InvokeServer() end)
    local bTbl2 = (ok2 and type(fresh2) == "table") and (fresh2.BlenderState or fresh2.Blender) or nil
    activeCount = (type(bTbl2) == "table" and (tonumber(bTbl2.Count) or tonumber(bTbl2.count))) or 0
  end

  if activeCount > 0 then
    -- Short 10s debounce only; live stats.BlenderState handles active/completed tracking (reacts immediately to manual SpeedUpOrder/StopOrder!)
    blenderBusyUntil = os.time() + 10
    setStatus("Blender: " .. tostring(activeCount) .. "x " .. displayName)
    return true
  end
  return false
end

local function runAutoBlender(blenderEvent, itemEvent, toyEvent, statsEvent, stats, matNeeds, filledBees, honey)
  if not (CONFIG.AUTO_BLENDER and blenderEvent and type(stats) == "table") then return end

  local now = os.time()
  if now < blenderBusyUntil then return end

  -- EXACT LIVE-CAPTURED BSS BLENDER STATE: { Recipe = "BlueExtract", StartTime = <Playtime>, Count = N }
  local b = stats.BlenderState or stats.Blender
  if type(b) == "table" and ((tonumber(b.Count) or tonumber(b.count) or 0) > 0) then
    local count = tonumber(b.Count) or tonumber(b.count) or 0
    local startT = tonumber(b.StartTime) or tonumber(b.Time) or tonumber(b.time) or 0
    local duration = (count * 300) + 15

    if blenderOrderTrack.startT ~= startT then
      blenderOrderTrack.startT = startT
      blenderOrderTrack.firstSeen = now
    end

    local isDone = false
    if startT > 0 then
      if startT > 1000000000 then
        isDone = (now >= (startT + duration))
      else
        local playT = getServerPlayTime(stats)
        if playT > 0 then
          isDone = (playT >= (startT + duration))
        elseif (now - blenderOrderTrack.firstSeen) >= duration then
          -- Wall-clock safety fallback if Playtime key is ever absent
          isDone = true
        end
      end
    end
    if isDone then
      pcall(callRemote, blenderEvent, "StopOrder")
      blenderBusyUntil = 0
      blenderOrderTrack.startT = 0
      task.wait(0.6)
      local okAfterStop, frStop = pcall(function() return statsEvent:InvokeServer() end)
      if okAfterStop and type(frStop) == "table" then
        stats = frStop
        local bAfter = stats.BlenderState or stats.Blender
        if type(bAfter) == "table" and ((tonumber(bAfter.Count) or tonumber(bAfter.count) or 0) > 0) then
          return
        end
      else
        return
      end
    else
      return
    end
  else
    blenderOrderTrack.startT = 0
  end

  local eggs = stats.Eggs or {}
  for _, need in ipairs(matNeeds) do
    local missing = need.target - getItemCount(eggs, need.mat)
    if missing > 0 then
      local prot = need.protectedMats
      -- Step 1: If we can ALREADY craft at least 1 unit with current RJ, check if we want to top up to full affordable batch first, or just craft!
      local recipeKey, qty = pickRecipeToCraft(stats, eggs, need.mat, missing, 0, prot)

      -- Step 2: If AUTO_BUY_RJ_FOR_BLENDER is on & this mat is an active progression/planter mat (not background pre-craft),
      -- compute the EXACT RJ deficit for the craftable batch and buy ONLY that exact amount, then place the order IMMEDIATELY!
      if CONFIG.AUTO_BUY_RJ_FOR_BLENDER and need.allowBuyRJ and AutoBuyRJ.planAndBuyExact then
        local planRecipe, planUnits, rjToBuy = AutoBuyRJ.planForNeed(stats, eggs, need.mat, missing, filledBees, honey, prot)
        if planRecipe and planUnits > 0 and rjToBuy > 0 then
          local boughtOK, freshStats = AutoBuyRJ.buyExactAmount(rjToBuy, itemEvent, toyEvent, statsEvent, filledBees, honey)
          if boughtOK and type(freshStats) == "table" then
            stats = freshStats
            eggs = freshStats.Eggs or eggs
            -- Craft the EXACT planned recipe we just bought RJ for (100% deterministic -> 0 leftover RJ!)
            local finalCan = maxCraftable(stats, eggs, planRecipe, prot)
            local finalQty = math.min(planUnits, finalCan, CONFIG.BLENDER_MAX_BATCH)
            if finalQty > 0 then
              placeBlenderOrder(blenderEvent, statsEvent, planRecipe, finalQty)
              return
            end
            local fallbackRecipe, fallbackQty = pickRecipeToCraft(stats, eggs, need.mat, missing, 0, prot)
            if fallbackRecipe and fallbackQty > 0 then
              placeBlenderOrder(blenderEvent, statsEvent, fallbackRecipe, fallbackQty)
              return
            end
          end
        end
      end

      -- Step 3: Craft with whatever RJ is already in bag (0 RJ bought)
      if recipeKey and qty > 0 then
        placeBlenderOrder(blenderEvent, statsEvent, recipeKey, qty)
        return
      end
    end
  end
end

-- ==========================================
-- ITEM, HIVE SLOT & BASIC EGG PURCHASING
-- ==========================================
local function replyMeansAlreadyOwned(res)
  if type(res) ~= "string" then return false end
  local lr = string.lower(res)
  return (string.find(lr, "already", 1, true) ~= nil)
    or (string.find(lr, "owned", 1, true) ~= nil)
    or (string.find(lr, "you have", 1, true) ~= nil)
end

local function buyItem(itemEvent, statsEvent, itemName, cat, slot, expectedCost)
  local now = os.time()
  if (itemFailCooldown[itemName] or 0) > now then
    return false
  end

  local beforeHoney = getCoreStats(nil)
  local noSpace = string.gsub(itemName, "%s+", "")
  local attempts = {}

  -- 1. Any payloads discovered directly from ReplicatedStorage shop modules
  if discoveredItemPayloads[itemName] then
    for _, p in ipairs(discoveredItemPayloads[itemName]) do
      table.insert(attempts, p)
    end
  end

  -- 2. Slot/Category specific payloads (includes Amount = 1 matching live BSS ItemPackageEvent capture!)
  if slot == "Parachute" then
    table.insert(attempts, { Category = "Accessory", Type = itemName, Amount = 1 })
    table.insert(attempts, { Category = "Parachute", Type = itemName, Amount = 1 })
    table.insert(attempts, { Mute = true, Category = "Accessory", Type = itemName })
    table.insert(attempts, { Mute = true, Category = "Glider",    Type = itemName })
    table.insert(attempts, { Mute = true, Category = "Accessory", Type = noSpace })
  elseif slot == "Sprinkler" then
    local seenSp = {}
    local function pushSp(p)
      if type(p) ~= "table" or type(p.Category) ~= "string" or type(p.Type) ~= "string" then return end
      -- HARD GUARD: NEVER send Category = "Eggs" for Sprinklers (prevents accidental Basic/Diamond Egg buys!)
      if normStr(p.Category) == "eggs" then return end
      local k = p.Category .. "|" .. p.Type .. "|" .. tostring(p.Amount or "") .. "|" .. tostring(p.Mute == true)
      if not seenSp[k] then
        seenSp[k] = true
        table.insert(attempts, p)
      end
    end
    local gcSp = V48.findSprinklerPayloads and V48.findSprinklerPayloads(itemName) or nil
    if type(gcSp) == "table" then
      for _, p in ipairs(gcSp) do pushSp(p) end
    end
    local typeVariants = { itemName, noSpace }
    if itemName == "The Supreme Saturator" then
      table.insert(typeVariants, "Supreme Saturator")
      table.insert(typeVariants, "SupremeSaturator")
    end
    local cats = { "Accessory", "Sprinkler", "Sprinklers", "Tool" }
    for _, c in ipairs(cats) do
      for _, t in ipairs(typeVariants) do
        pushSp({ Category = c, Type = t, Amount = 1 })
      end
    end
    for _, c in ipairs(cats) do
      for _, t in ipairs(typeVariants) do
        pushSp({ Mute = true, Category = c, Type = t })
      end
    end
  elseif cat == "Container" then
    table.insert(attempts, { Category = "Accessory", Type = itemName, Amount = 1 })
    table.insert(attempts, { Category = "Backpack",  Type = itemName, Amount = 1 })
    table.insert(attempts, { Mute = true, Category = "Accessory", Type = itemName })
    table.insert(attempts, { Mute = true, Category = "Container", Type = itemName })
  elseif cat == "Planter" then
    table.insert(attempts, { Category = "Planter",   Type = itemName, Amount = 1 })
    table.insert(attempts, { Category = "Planter",   Type = noSpace,  Amount = 1 })
    table.insert(attempts, { Category = "Planters",  Type = itemName, Amount = 1 })
    table.insert(attempts, { Category = "Eggs",      Type = noSpace,  Amount = 1 })
    table.insert(attempts, { Category = "Eggs",      Type = itemName, Amount = 1 })
    table.insert(attempts, { Category = "Accessory", Type = itemName, Amount = 1 })
    table.insert(attempts, { Mute = true, Category = "Planter",   Type = itemName })
  elseif cat == "Collector" then
    table.insert(attempts, { Category = "Collector", Type = itemName, Amount = 1 })
    table.insert(attempts, { Category = "Accessory", Type = itemName, Amount = 1 })
    table.insert(attempts, { Mute = true, Category = "Collector", Type = itemName })
  else
    table.insert(attempts, { Category = cat, Type = itemName, Amount = 1 })
    table.insert(attempts, { Mute = true, Category = cat, Type = itemName })
    if noSpace ~= itemName then
      table.insert(attempts, { Category = cat, Type = noSpace, Amount = 1 })
    end
  end

  local lastReply = ""
  local badgeLocked = false
  local notAfford = false
  local spReplies = {}
  local spSeenReply = {}
  local lastFreshStats = nil
  for _, payload in ipairs(attempts) do
    local okCall, res = pcall(function()
      return itemEvent:InvokeServer("Purchase", payload)
    end)
    if okCall and res ~= nil then
      lastReply = tostring(res)
      if slot == "Sprinkler" and not spSeenReply[lastReply] then
        spSeenReply[lastReply] = true
        table.insert(spReplies, "[" .. tostring(payload.Category) .. "/" .. tostring(payload.Type) .. "] " .. lastReply)
      end
      if replyMeansAlreadyOwned(res) then
        markOwned(itemName)
        itemFailCooldown[itemName] = nil
        lastItemDiag[itemName] = nil
        return true
      end
      local lres = string.lower(lastReply)
      if string.find(lres, "badge", 1, true) or string.find(lres, "grandmaster", 1, true)
        or string.find(lres, "master badge", 1, true) or string.find(lres, "ace badge", 1, true) then
        badgeLocked = true
        break
      end
      if string.find(lres, "not enough", 1, true) or string.find(lres, "afford", 1, true) then
        notAfford = true
        break
      end
    end
    task.wait(0.4)
    local ok, fresh = pcall(function() return statsEvent:InvokeServer() end)
    if ok and type(fresh) == "table" then
      lastFreshStats = fresh
      if hasOwnedItem(fresh, itemName, cat, slot) then
        itemFailCooldown[itemName] = nil
        lastItemDiag[itemName] = nil
        return true
      end
    end
    -- Backup Honey-delta confirmation for Sprinklers in case BSS stores them under an unmapped key
    if slot == "Sprinkler" and expectedCost and expectedCost >= 1000000 and beforeHoney >= expectedCost then
      local afterHoney = getCoreStats(ok and fresh or nil)
      if (beforeHoney - afterHoney) >= (expectedCost * 0.75) then
        markOwned(itemName)
        itemFailCooldown[itemName] = nil
        lastItemDiag[itemName] = nil
        return true
      end
    end
  end

  if slot == "Sprinkler" and (not badgeLocked) and (not notAfford) and (not V48.state.sprinklerDebugDumped) and writefile then
    V48.state.sprinklerDebugDumped = true
    pcall(function()
      local dLines = {
        "=== CUSTOM_PROG v59 SPRINKLER DEBUG ===",
        "Item: " .. tostring(itemName),
        "Attempts: " .. tostring(#attempts),
        "BeforeHoney: " .. tostring(beforeHoney),
        "UniqueReplies (" .. tostring(#spReplies) .. "): " .. (#spReplies > 0 and table.concat(spReplies, " | ") or "(none)"),
      }
      if type(lastFreshStats) ~= "table" then
        local okD, stD = pcall(function() return statsEvent:InvokeServer() end)
        if okD and type(stD) == "table" then lastFreshStats = stD end
      end
      if type(lastFreshStats) == "table" then
        local ea = lastFreshStats.EquippedAccessories
        if type(ea) == "table" then
          local sub = {}
          for ek, ev in pairs(ea) do
            table.insert(sub, tostring(ek) .. "=" .. tostring(ev))
          end
          table.sort(sub)
          table.insert(dLines, "EquippedAccessories: {" .. table.concat(sub, ", ") .. "}")
        else
          table.insert(dLines, "EquippedAccessories: " .. tostring(ea))
        end
        for sk, sv in pairs(lastFreshStats) do
          if string.find(string.lower(tostring(sk)), "sprinkler", 1, true) then
            if type(sv) == "table" then
              local sub = {}
              local n = 0
              for k2, v2 in pairs(sv) do
                n = n + 1
                if n <= 20 then table.insert(sub, tostring(k2) .. "=" .. tostring(v2)) end
              end
              table.insert(dLines, tostring(sk) .. ": {" .. table.concat(sub, ", ") .. "}")
            else
              table.insert(dLines, tostring(sk) .. " = " .. tostring(sv))
            end
          end
        end
      end
      writefile("CUSTOM_PROG_SPRINKLER_DEBUG.txt", table.concat(dLines, "\n"))
    end)
  end

  if lastReply ~= "" then
    lastItemDiag[itemName] = string.sub(lastReply, 1, 18)
  end
  -- Longer 180s cooldown for badge-locked Sprinklers so we never spam remotes while grinding Badges!
  itemFailCooldown[itemName] = now + (badgeLocked and 180 or (slot == "Sprinkler" and 90 or 20))
  return false
end

-- ==========================================
-- MOUNTAIN TOP HIVE SLOT PURCHASING (FIXED: EGGS/HIVESLOT REMOTES + MOUNTAIN TOP PAD FALLBACK)
-- ==========================================
local function didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney)
  local ok, fresh = pcall(function() return statsEvent:InvokeServer() end)
  if ok and type(fresh) == "table" then
    local srvMax = getServerMaxSlots(fresh, beforeSlots)
    if srvMax and srvMax > beforeSlots then return true end
    local _, afterSlots = getHiveData(fresh)
    if afterSlots > beforeSlots then return true end
    if beforeHoney and beforeHoney >= 3000000 then
      local afterHoney = getCoreStats(fresh)
      if afterHoney <= (beforeHoney - 2500000) then return true end
    end
  else
    local _, afterSlots = getHiveData(nil)
    if afterSlots > beforeSlots then return true end
  end
  return false
end

local function buildHiveSlotPayloads()
  if workingSlotPayload then return { workingSlotPayload } end
  -- EXACT LIVE-CAPTURED BSS HIVE SLOT PAYLOADS ONLY (zero 25-payload spam!)
  return {
    { Type = "Hive Slot", Amount = 1, Category = "HiveSlot" },
    { Mute = true, Type = "Hive Slot", Amount = 1, Category = "HiveSlot" },
  }
end

local function tryHiveSlotRemotes(itemEvent, toyEvent, statsEvent, beforeSlots)
  local lastReply = ""
  local sawNotEnough = false
  local needPadFallback = false
  local beforeHoney = getCoreStats(nil)

  for _, payload in ipairs(buildHiveSlotPayloads()) do
    local okCall, res = pcall(function()
      return itemEvent:InvokeServer("Purchase", payload)
    end)
    if okCall and res ~= nil then
      lastReply = tostring(res)
      local lr = string.lower(lastReply)
      if string.find(lr, "not enough", 1, true) or string.find(lr, "afford", 1, true) or string.find(lr, "honey", 1, true) then
        sawNotEnough = true
        local nextSlotIdx = beforeSlots + 1
        local digits = string.gsub(lastReply, "[^%d]", "")
        local val = tonumber(digits)
        if val and val > beforeHoney then
          dynamicSlotCost[nextSlotIdx] = val
        else
          dynamicSlotCost[nextSlotIdx] = math.max(dynamicSlotCost[nextSlotIdx] or 0, math.floor(beforeHoney * 1.15))
        end
        break
      elseif string.find(lr, "far", 1, true) or string.find(lr, "near", 1, true) or string.find(lr, "range", 1, true) or string.find(lr, "shop", 1, true) then
        needPadFallback = true
      end
    end
    task.wait(0.32)

    if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then
      workingSlotPayload = payload
      return true, "ok", false, false
    end
  end

  if sawNotEnough then
    return false, lastReply, true, false
  end

  return false, lastReply, false, needPadFallback
end

-- Mountain Top Shop UI Auto-Buyer (v22 AUDITED: On-Screen Viewport Check, Full State Signature, Zero Double-Buy!)
local MTopShopUI = {}

function MTopShopUI.getButtonText(btn)
  if not btn then return "" end
  if btn:IsA("TextButton") and (btn.Text or "") ~= "" then
    return btn.Text
  end
  local lbl = btn:FindFirstChildWhichIsA("TextLabel", true)
  return (lbl and lbl.Text) or ""
end

function MTopShopUI.findOpenShopFrame()
  local pg = LocalPlayer:FindFirstChild("PlayerGui")
  if not pg then return nil end

  local sg = pg:FindFirstChild("ScreenGui")

  -- Priority 1: Direct BSS Shop frame inside ScreenGui — MUST be ON-SCREEN (rejects closed off-screen Shop frames!)
  if sg and sg.Enabled ~= false then
    for _, name in ipairs({ "Shop", "ShopFrame", "Shops", "ShopGui" }) do
      local f = sg:FindFirstChild(name)
      if f and isGuiOnScreen(f, 100, 80) then
        for _, d in ipairs(f:GetDescendants()) do
          if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 14, 14) then
            return f
          end
        end
      end
    end
  end

  -- Priority 2: Any on-screen frame in PlayerGui displaying Mountain Top Shop items (skips CustomProgHUD & Atlas)
  local mtopHints = { "hiveslot", "goldenrake", "mondobelt", "beekeepers", "porcelain", "glider", "sparkstaff" }
  for _, screen in ipairs(pg:GetChildren()) do
    if screen:IsA("ScreenGui") and screen.Enabled ~= false and screen.Name ~= "CustomProgHUD" then
      for _, child in ipairs(screen:GetChildren()) do
        if child:IsA("GuiObject") and child.Name ~= "ActivateButton" and isGuiOnScreen(child, 100, 80) then
          local hasBtn = false
          local hasHint = false
          for _, d in ipairs(child:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 14, 14) then
              hasBtn = true
            elseif d:IsA("TextLabel") and isGuiOnScreen(d, 12, 8) then
              local nt = normStr(d.Text)
              if #nt <= 42 then
                for _, h in ipairs(mtopHints) do
                  if string.find(nt, h, 1, true) then
                    hasHint = true
                    break
                  end
                end
              end
            end
            if hasBtn and hasHint then
              return child
            end
          end
        end
      end
    end
  end
  return nil
end

-- Full snapshot of ALL visible text inside the open Shop UI (guarantees 100% accurate arrow-change detection!)
function MTopShopUI.getShopStateSignature(shopFrame)
  if not shopFrame then return "" end
  local parts = {}
  for _, d in ipairs(shopFrame:GetDescendants()) do
    if d:IsA("TextLabel") and isGuiOnScreen(d, 8, 6) then
      local raw = d.Text or ""
      if #raw > 0 and #raw <= 60 then
        table.insert(parts, raw)
      end
    end
  end
  return table.concat(parts, "|")
end

function MTopShopUI.getCurrentShopItemTitle(shopFrame)
  if not shopFrame then return "" end
  local bestText = ""
  local bestSize = 0
  for _, d in ipairs(shopFrame:GetDescendants()) do
    if d:IsA("TextLabel") and isGuiOnScreen(d, 10, 8) then
      local raw = d.Text or ""
      local lr = string.lower(raw)
      local nt = normStr(raw)
      -- Never confuse the window header ("Mountain Top Shop") with the current item title!
      if #nt >= 4 and #nt <= 36 and not string.find(lr, "shop", 1, true) then
        if string.find(nt, "hiveslot", 1, true) and #nt <= 22 then
          return raw
        end
        local ln = normStr(d.Name)
        if ln == "itemname" or ln == "name" or ln == "title" or string.find(ln, "itemname", 1, true) then
          return raw
        end
        local ts = tonumber(d.TextSize) or 0
        if ts > bestSize and not string.find(lr, "honey", 1, true) and not string.find(raw, "%d%d%d") then
          bestSize = ts
          bestText = raw
        end
      end
    end
  end
  return bestText
end

function MTopShopUI.isShowingHiveSlot(shopFrame)
  if not shopFrame then return false end
  for _, d in ipairs(shopFrame:GetDescendants()) do
    if d:IsA("TextLabel") and isGuiOnScreen(d, 10, 8) then
      local raw = d.Text or ""
      local nt = normStr(raw)
      if nt == "hiveslot" or nt == "extrahiveslot"
        or (string.find(nt, "hiveslot", 1, true) and #nt <= 20 and not string.find(nt, "shop", 1, true)) then
        return true
      end
    end
  end
  return false
end

function MTopShopUI.findShopPurchaseButton(shopFrame)
  if not shopFrame then return nil, "" end
  -- EXACT LIVE-CAPTURED BSS SHOP BUY BUTTON: PlayerGui.ScreenGui.Shop.Scroller.BuyButton!
  local scroller = shopFrame:FindFirstChild("Scroller")
  local directBuy = scroller and scroller:FindFirstChild("BuyButton")
  if directBuy and (directBuy:IsA("TextButton") or directBuy:IsA("ImageButton")) and isGuiOnScreen(directBuy, 20, 14) then
    return directBuy, MTopShopUI.getButtonText(directBuy)
  end
  local bestBtn, bestTxt, bestScore = nil, "", 0
  for _, d in ipairs(shopFrame:GetDescendants()) do
    if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 20, 14) then
      local ln = normStr(d.Name)
      local txt = MTopShopUI.getButtonText(d)
      local lt = string.lower(txt)
      local nt = normStr(txt)

      local isBad = string.find(lt, "robux", 1, true) or string.find(lt, "r$", 1, true)
        or string.find(lt, "close", 1, true) or string.find(lt, "cancel", 1, true)
        or string.find(lt, "owned", 1, true) or string.find(lt, "equip", 1, true)
        or nt == "x" or nt == "<" or nt == ">"

      if not isBad then
        local sc = 0
        if ln == "purchase" or ln == "purchasebutton" or ln == "buy" or ln == "buybutton" then
          sc = sc + 100
        elseif string.find(ln, "purchase", 1, true) or string.find(ln, "buy", 1, true) then
          sc = sc + 80
        end
        if nt == "purchase" or nt == "buy" or string.find(lt, "purchase", 1, true) then
          sc = sc + 70
        elseif string.find(lt, "cannot afford", 1, true) or string.find(lt, "can't afford", 1, true) or string.find(lt, "not enough", 1, true) then
          sc = sc + 65
        elseif string.find(lt, "buy", 1, true) and not string.find(lt, "buy honey", 1, true) then
          sc = sc + 55
        end
        if sc > bestScore then
          bestScore = sc
          bestBtn = d
          bestTxt = txt
        end
      end
    end
  end
  return bestBtn, bestTxt
end

function MTopShopUI.findShopArrowButtons(shopFrame)
  if not shopFrame then return nil, nil end
  local nextBtn, prevBtn = nil, nil
  local candidates = {}

  for _, d in ipairs(shopFrame:GetDescendants()) do
    if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 14, 14) then
      local ln = normStr(d.Name)
      local txt = normStr(MTopShopUI.getButtonText(d))
      local isNonArrow = string.find(ln, "purchase", 1, true) or string.find(ln, "buy", 1, true)
        or string.find(ln, "close", 1, true) or string.find(ln, "exit", 1, true)
        or string.find(txt, "purchase", 1, true) or string.find(txt, "buy", 1, true)
        or string.find(txt, "afford", 1, true) or txt == "x" or txt == "close"

      if not isNonArrow then
        if ln == "next" or ln == "nextbutton" or ln == "right" or ln == "rightbutton" or ln == "rightarrow" or ln == "forward"
          or string.find(ln, "next", 1, true) or string.find(ln, "right", 1, true) or string.find(ln, "forward", 1, true)
          or txt == ">" or txt == ">>" then
          nextBtn = nextBtn or d
        elseif ln == "prev" or ln == "prevbutton" or ln == "previous" or ln == "left" or ln == "leftbutton" or ln == "leftarrow" or ln == "back"
          or string.find(ln, "prev", 1, true) or string.find(ln, "left", 1, true) or string.find(ln, "back", 1, true)
          or txt == "<" or txt == "<<" then
          prevBtn = prevBtn or d
        else
          local sz = d.AbsoluteSize
          if sz and sz.X >= 16 and sz.X <= 160 and sz.Y >= 16 and sz.Y <= 160 then
            table.insert(candidates, d)
          end
        end
      end
    end
  end

  if (not nextBtn or not prevBtn) and #candidates >= 2 then
    table.sort(candidates, function(a, b) return a.AbsolutePosition.X < b.AbsolutePosition.X end)
    prevBtn = prevBtn or candidates[1]
    nextBtn = nextBtn or candidates[#candidates]
  end
  return nextBtn, prevBtn
end

function MTopShopUI.fireSignalList(btn, sigNames, callDirectFn, extraArgs)
  if not btn then return false end
  local firedAny = false
  if getconnections then
    for _, sigName in ipairs(sigNames) do
      local okS, sig = pcall(function() return btn[sigName] end)
      if okS and sig then
        local okC, conns = pcall(getconnections, sig)
        if okC and type(conns) == "table" and #conns > 0 then
          for _, conn in ipairs(conns) do
            if callDirectFn and conn.Function then
              if extraArgs then
                pcall(conn.Function, table.unpack(extraArgs))
              else
                pcall(conn.Function)
              end
            else
              local okF
              if extraArgs then
                okF = pcall(function() conn:Fire(table.unpack(extraArgs)) end)
              else
                okF = pcall(function() conn:Fire() end)
              end
              if not okF and conn.Function then
                if extraArgs then
                  pcall(conn.Function, table.unpack(extraArgs))
                else
                  pcall(conn.Function)
                end
              end
            end
          end
          firedAny = true
        end
      end
    end
  end
  if not firedAny and firesignal then
    for _, sigName in ipairs(sigNames) do
      local okS, sig = pcall(function() return btn[sigName] end)
      if okS and sig then
        if extraArgs then
          pcall(firesignal, sig, table.unpack(extraArgs))
        else
          pcall(firesignal, sig)
        end
        firedAny = true
      end
    end
  end
  return firedAny
end

-- Extract exact Hive Slot ItemPackageEvent payload directly from buyBtn's live upvalues OR getgc("Increases the capacity of your hive")!
function MTopShopUI.extractAndTryLivePayload(buyBtn, itemEvent, statsEvent, beforeSlots, beforeHoney)
  if not itemEvent then return false, "" end
  local candidates = {}
  local seen = {}

  local function pushPayload(tbl)
    if type(tbl) ~= "table" then return end
    local cat = rawget(tbl, "Category") or rawget(tbl, "ItemCategory")
    local typ = rawget(tbl, "Type") or rawget(tbl, "ItemType") or rawget(tbl, "Name")
    if type(cat) == "string" then
      local k = cat .. "|" .. tostring(typ or "")
      if not seen[k] then
        seen[k] = true
        local p = { Mute = true, Category = cat }
        if typ ~= nil then p.Type = typ end
        table.insert(candidates, p)
      end
    end
  end

  local function scanTblForPayload(tbl, depth, vis)
    if type(tbl) ~= "table" or depth > 3 or vis[tbl] then return end
    vis[tbl] = true
    pushPayload(tbl)
    local n = 0
    for k, v in pairs(tbl) do
      n = n + 1
      if n > 80 then break end
      if type(v) == "table" then
        local lk = string.lower(tostring(k))
        if lk == "item" or lk == "package" or lk == "product" or lk == "currentitem" or lk == "selecteditem"
          or string.find(lk, "slot", 1, true) or string.find(lk, "shop", 1, true) or depth < 2 then
          scanTblForPayload(v, depth + 1, vis)
        end
      end
    end
  end

  -- 1. Inspect upvalues of buyBtn's connected functions
  local getUpv = (debug and debug.getupvalues) or getupvalues
  if buyBtn and getconnections and getUpv then
    local vis = {}
    for _, sn in ipairs({ "MouseButton1Click", "MouseButton1Down", "Activated", "TouchTap", "InputBegan" }) do
      local okS, sig = pcall(function() return buyBtn[sn] end)
      if okS and sig then
        local okC, conns = pcall(getconnections, sig)
        if okC and type(conns) == "table" then
          for _, conn in ipairs(conns) do
            if conn.Function then
              local okU, upvs = pcall(getUpv, conn.Function)
              if okU and type(upvs) == "table" then
                for _, uv in pairs(upvs) do
                  if type(uv) == "table" then
                    scanTblForPayload(uv, 0, vis)
                  end
                end
              end
            end
          end
        end
      end
    end
  end

  -- 2. Scan getgc(true) for the exact BSS Hive Slot shop definition ("Increases the capacity of your hive")
  if getgc then
    pcall(function()
      local checked = 0
      local vis = {}
      for _, obj in ipairs(getgc(true)) do
        if type(obj) == "table" then
          checked = checked + 1
          if checked > 35000 then break end
          local okD, desc = pcall(rawget, obj, "Description")
          local okN, nm = pcall(rawget, obj, "Name")
          local isSlotDef = (okD and type(desc) == "string" and string.find(string.lower(desc), "capacity of your hive", 1, true))
            or (okN and type(nm) == "string" and normStr(nm) == "hiveslot")
          if isSlotDef then
            scanTblForPayload(obj, 0, vis)
          end
        end
      end
    end)
  end

  local lastRep = ""
  for _, payload in ipairs(candidates) do
    local okR, res = pcall(function() return itemEvent:InvokeServer("Purchase", payload) end)
    if okR and res ~= nil then lastRep = tostring(res) end
    task.wait(0.35)
    if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then
      workingSlotPayload = payload
      return true, "ok"
    end
  end
  return false, lastRep
end

-- Properly closes BSS Mountain Top Shop via "Tap to Leave Shop" (ActivateButton) / E key!
function MTopShopUI.closeShop(shopFrame)
  if not shopFrame or not isGuiOnScreen(shopFrame, 50, 50) then return end

  -- 1. BSS Shop closes via ScreenGui.ActivateButton ("Tap to Leave Shop") or E key!
  local actBtn, actTxt, actVis = getActivateButtonInfo()
  local la = string.lower(actTxt or "")
  if actBtn and actVis and (string.find(la, "leave", 1, true) or string.find(la, "close", 1, true)) then
    pressEKey()
    task.wait(0.32)
    if not isGuiOnScreen(shopFrame, 50, 50) then return end

    fireGuiSignalsOnce(actBtn)
    task.wait(0.32)
    if not isGuiOnScreen(shopFrame, 50, 50) then return end

    selectAndReturnClick(actBtn)
    task.wait(0.32)
    if not isGuiOnScreen(shopFrame, 50, 50) then return end

    tapGuiButtonScreen(actBtn, true)
    task.wait(0.35)
    if not isGuiOnScreen(shopFrame, 50, 50) then return end
  else
    pressEKey()
    task.wait(0.32)
    if not isGuiOnScreen(shopFrame, 50, 50) then return end
  end

  -- 2. Fallback: explicit Close / X button inside shopFrame if present
  for _, d in ipairs(shopFrame:GetDescendants()) do
    if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 12, 12) then
      local ln = normStr(d.Name)
      local txt = normStr(MTopShopUI.getButtonText(d))
      if string.find(ln, "close", 1, true) or string.find(ln, "exit", 1, true) or txt == "x" or txt == "close" then
        fireGuiSignalsOnce(d)
        task.wait(0.15)
        if isGuiOnScreen(shopFrame, 50, 50) then tapGuiButtonScreen(d, true) end
        return
      end
    end
  end
end

function MTopShopUI.dumpShopGuiTree(shopFrame, tag, buyBtn)
  if slotDebugDumped or not writefile then return end
  slotDebugDumped = true
  pcall(function()
    local lines = { "=== CUSTOM_PROG v59 MTOP SHOP UI DEBUG ===", "Tag: " .. tostring(tag) }
    local getUpv = (debug and debug.getupvalues) or getupvalues
    local getCon = (debug and debug.getconstants) or getconstants
    if buyBtn then
      local p, s = buyBtn.AbsolutePosition, buyBtn.AbsoluteSize
      table.insert(lines, string.format("BuyBtn: %s [%s] Pos=(%.1f,%.1f) Size=(%.1f,%.1f)", buyBtn:GetFullName(), buyBtn.ClassName, p.X, p.Y, s.X, s.Y))
      if getconnections then
        local sigInfo = {}
        for _, sn in ipairs({ "MouseButton1Click", "MouseButton1Down", "MouseButton1Up", "Activated", "TouchTap", "InputBegan", "InputEnded" }) do
          local okS, sig = pcall(function() return buyBtn[sn] end)
          local cnt = 0
          if okS and sig then
            local okC, c = pcall(getconnections, sig)
            if okC and type(c) == "table" then
              cnt = #c
              for idx, conn in ipairs(c) do
                if conn.Function and idx == 1 then
                  if getCon then
                    local okK, ks = pcall(getCon, conn.Function)
                    if okK and type(ks) == "table" then
                      local strK = {}
                      for _, kv in pairs(ks) do
                        if type(kv) == "string" and #kv <= 32 then table.insert(strK, kv) end
                      end
                      if #strK > 0 then
                        table.insert(lines, "  " .. sn .. " consts: " .. table.concat(strK, ", "))
                      end
                    end
                  end
                  if getUpv then
                    local okU, us = pcall(getUpv, conn.Function)
                    if okU and type(us) == "table" then
                      local uParts = {}
                      for uk, uv in pairs(us) do
                        if type(uv) == "table" then
                          local sub = {}
                          local sc = 0
                          for sk, sv in pairs(uv) do
                            sc = sc + 1
                            if sc <= 8 then table.insert(sub, tostring(sk) .. "=" .. tostring(sv)) end
                          end
                          table.insert(uParts, tostring(uk) .. ":{" .. table.concat(sub, ";") .. "}")
                        else
                          table.insert(uParts, tostring(uk) .. "=" .. tostring(uv))
                        end
                      end
                      table.insert(lines, "  " .. sn .. " upvs: " .. string.sub(table.concat(uParts, " | "), 1, 260))
                    end
                  end
                end
              end
            end
          end
          table.insert(sigInfo, sn .. "=" .. tostring(cnt))
        end
        table.insert(lines, "BuyBtn Signals: " .. table.concat(sigInfo, ", "))
      end
    end
    -- Also dump any GC table describing Hive Slot
    if getgc then
      pcall(function()
        local checked = 0
        for _, obj in ipairs(getgc(true)) do
          if type(obj) == "table" then
            checked = checked + 1
            if checked > 30000 then break end
            local okD, desc = pcall(rawget, obj, "Description")
            if okD and type(desc) == "string" and string.find(string.lower(desc), "capacity of your hive", 1, true) then
              local kv = {}
              for k, v in pairs(obj) do
                table.insert(kv, tostring(k) .. "=" .. tostring(v))
              end
              table.insert(lines, "GC HiveSlot Def: " .. string.sub(table.concat(kv, ", "), 1, 280))
              break
            end
          end
        end
      end)
    end
    if shopFrame then
      table.insert(lines, "ShopFrame: " .. shopFrame:GetFullName())
      local n = 0
      for _, d in ipairs(shopFrame:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("TextLabel")) and isGuiOnScreen(d, 6, 6) then
          n = n + 1
          if n <= 45 then
            local t = (d:IsA("TextLabel") or d:IsA("TextButton")) and (d.Text or "") or ""
            table.insert(lines, string.format("  %s [%s] txt=%q", d.Name, d.ClassName, string.sub(t, 1, 35)))
          end
        end
      end
    else
      table.insert(lines, "ShopFrame: nil (Shop UI did not open)")
    end
    writefile("CUSTOM_PROG_SLOT_DEBUG.txt", table.concat(lines, "\n"))
  end)
end

-- Opens the Mountain Top Shop UI ("Tap to Open Shop"), goes LEFT 1 click (Golden Rake -> Hive Slot!), buys cleanly, & leaves shop!
function MTopShopUI.openAndBuyHiveSlot(btn, itemEvent, statsEvent, beforeSlots)
  local beforeHoney = getCoreStats(nil)
  local shopFrame = MTopShopUI.findOpenShopFrame()

  -- 1. Open Shop UI (E -> GuiSignals -> SelectedObject+Return -> ScreenTap on right side of "Tap to Open Shop")
  if not shopFrame then
    pressEKey()
    task.wait(0.5)
    shopFrame = MTopShopUI.findOpenShopFrame()
  end
  if not shopFrame then
    fireGuiSignalsOnce(btn)
    task.wait(0.5)
    shopFrame = MTopShopUI.findOpenShopFrame()
  end
  if not shopFrame then
    selectAndReturnClick(btn)
    task.wait(0.5)
    shopFrame = MTopShopUI.findOpenShopFrame()
  end
  if not shopFrame then
    tapGuiButtonScreen(btn, true)
    task.wait(0.6)
    shopFrame = MTopShopUI.findOpenShopFrame()
  end

  if not shopFrame then
    MTopShopUI.dumpShopGuiTree(nil, "ShopDidNotOpen", nil)
    return false, false, "ShopNotOpened"
  end

  -- 2. Navigate to "Hive Slot" — START WITH LEFT ARROW (<) because shop opens at Golden Rake (1 LEFT click = Hive Slot!)
  local nextBtn, prevBtn = MTopShopUI.findShopArrowButtons(shopFrame)
  local usePrev = (prevBtn ~= nil)
  local flippedDir = false
  local stuckCount = 0
  local notEnoughHoney = false
  local bought = false
  local lastBuyBtn = nil
  local diag = "NoHiveSlotItem"

  for stepIdx = 1, 14 do
    if not isGuiOnScreen(shopFrame, 80, 60) then
      diag = "ShopClosedEarly"
      break
    end

    if MTopShopUI.isShowingHiveSlot(shopFrame) then
      setStatus("MTop Shop -> Buying Hive Slot...")
      -- Wait 0.55s so BSS finishes item-switch camera tween & unlocks the Buy button!
      task.wait(0.55)

      local buyBtn, buyTxt = MTopShopUI.findShopPurchaseButton(shopFrame)
      lastBuyBtn = buyBtn
      local lbt = string.lower(buyTxt or "")

      if string.find(lbt, "cannot afford", 1, true)
        or string.find(lbt, "can't afford", 1, true)
        or string.find(lbt, "not enough", 1, true) then
        notEnoughHoney = true
        local parsedPrice = nil
        local btnDigits = string.gsub(buyTxt or "", "[^%d]", "")
        local btnVal = tonumber(btnDigits)
        if btnVal and btnVal >= 2500000 then
          parsedPrice = btnVal
        end
        if not parsedPrice then
        for _, d in ipairs(shopFrame:GetDescendants()) do
          if d:IsA("TextLabel") and isGuiOnScreen(d, 8, 6) then
            local raw = d.Text or ""
            if string.find(string.lower(raw), "honey", 1, true) then
              local digits = string.gsub(raw, "[^%d]", "")
              local val = tonumber(digits)
              if val and val >= 2500000 then
                parsedPrice = val
                break
              end
            end
          end
        end
        end
        local nextSlotIdx = beforeSlots + 1
        if parsedPrice and parsedPrice > beforeHoney then
          dynamicSlotCost[nextSlotIdx] = parsedPrice
          diag = "Need " .. fmtNum(parsedPrice)
        else
          dynamicSlotCost[nextSlotIdx] = math.floor(beforeHoney * 1.12)
          diag = "NeedHoney(" .. string.sub(buyTxt, 1, 12) .. ")"
        end
      elseif buyBtn then
        local function checkBoughtOrConfirm()
          if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then return true end
          -- Only exclude buyBtn itself so any separate Confirm/Yes button (even inside shopFrame!) still gets clicked!
          if clickConfirmPurchaseButton(buyBtn) then
            task.wait(0.55)
            if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then return true end
          end
          return false
        end

        local cxRaw, cyRaw = getGuiButtonCenter(buyBtn, false)
        local cxIn, cyIn = getGuiButtonCenter(buyBtn, true)

        -- Stage 1: Native Roblox C++ UI Selection + Return Key (bypasses ALL mobile Touch-vs-Mouse & inset bugs!)
        selectAndReturnClick(buyBtn)
        task.wait(0.55)
        if checkBoughtOrConfirm() then bought = true; diag = "ok" end

        -- Stage 2: Clean MouseButton1Click (conn:Fire, then direct conn.Function fallback!)
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Click" }, false)
          task.wait(0.5)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Click" }, true)
          task.wait(0.5)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 3: Activated & TouchTap WITH proper mock InputObject / TouchPositions arguments!
        if not bought then
          local mockTouchInput = {
            UserInputType = Enum.UserInputType.Touch,
            UserInputState = Enum.UserInputState.End,
            Position = Vector3.new(cxRaw or 0, cyRaw or 0, 0),
          }
          MTopShopUI.fireSignalList(buyBtn, { "Activated" }, false, { mockTouchInput, 1 })
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "TouchTap" }, false, { { Vector2.new(cxRaw or 0, cyRaw or 0) }, false })
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 4: MouseButton1Down -> MouseButton1Up AND InputBegan -> InputEnded (mock Touch + MouseButton1)
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Down" }, false)
          task.wait(0.06)
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Up" }, false)
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought then
          local mBegin = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.Begin, Position = Vector3.new(cxRaw or 0, cyRaw or 0, 0) }
          local mEnd = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.End, Position = Vector3.new(cxRaw or 0, cyRaw or 0, 0) }
          MTopShopUI.fireSignalList(buyBtn, { "InputBegan" }, false, { mBegin })
          task.wait(0.06)
          MTopShopUI.fireSignalList(buyBtn, { "InputEnded" }, false, { mEnd })
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 5: Separated Android Touch taps (raw Y without inset, then with inset) + clean Mouse click (repeatCount=0)
        if not bought and cxRaw and cyRaw then
          sendCleanTouchAt(cxRaw, cyRaw)
          task.wait(0.55)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought and cxIn and cyIn and cyIn ~= cyRaw then
          sendCleanTouchAt(cxIn, cyIn)
          task.wait(0.55)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought and cxIn and cyIn then
          sendCleanMouseClickAt(cxIn, cyIn)
          task.wait(0.55)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 6: Direct live upvalue / GC payload extraction & ItemPackageEvent call!
        if not bought then
          local okLive, repLive = MTopShopUI.extractAndTryLivePayload(buyBtn, itemEvent, statsEvent, beforeSlots, beforeHoney)
          if okLive then
            bought = true
            diag = "ok"
          elseif repLive and repLive ~= "" then
            diag = "LiveR:" .. string.sub(repLive, 1, 12)
          end
        end

        -- Stage 7: Parent/child wrapper button check (SelectedObject+Return + signals)
        if not bought then
          local altBtn = (buyBtn.Parent and (buyBtn.Parent:IsA("TextButton") or buyBtn.Parent:IsA("ImageButton")) and buyBtn.Parent)
            or buyBtn:FindFirstChildWhichIsA("TextButton", true)
            or buyBtn:FindFirstChildWhichIsA("ImageButton", true)
          if altBtn and altBtn ~= buyBtn then
            selectAndReturnClick(altBtn)
            task.wait(0.45)
            if checkBoughtOrConfirm() then
              bought = true; diag = "ok"
            else
              MTopShopUI.fireSignalList(altBtn, { "MouseButton1Click", "MouseButton1Down", "Activated", "TouchTap" }, false)
              task.wait(0.5)
              if checkBoughtOrConfirm() then bought = true; diag = "ok" end
            end
          end
        end

        if not bought and diag == "NoHiveSlotItem" then
          diag = "BuyClick(" .. string.sub(buyTxt, 1, 12) .. ")"
        end
      else
        diag = "NoBuyBtn"
      end
      break
    end

    local curSig = MTopShopUI.getShopStateSignature(shopFrame)
    local curTitle = MTopShopUI.getCurrentShopItemTitle(shopFrame)
    setStatus("MTop Shop (" .. (usePrev and "<" or ">") .. tostring(stepIdx) .. "): " .. string.sub(curTitle, 1, 12))

    local arrow = usePrev and (prevBtn or nextBtn) or (nextBtn or prevBtn)
    if not arrow then
      diag = "NoArrows"
      break
    end

    fireGuiSignalsOnce(arrow)
    task.wait(0.28)
    if MTopShopUI.getShopStateSignature(shopFrame) == curSig then
      selectAndReturnClick(arrow)
      task.wait(0.28)
    end
    if MTopShopUI.getShopStateSignature(shopFrame) == curSig then
      tapGuiButtonScreen(arrow, true)
      task.wait(0.3)
    end

    if MTopShopUI.getShopStateSignature(shopFrame) == curSig then
      stuckCount = stuckCount + 1
      if stuckCount >= 2 then
        if not flippedDir and nextBtn and prevBtn then
          usePrev = not usePrev
          flippedDir = true
          stuckCount = 0
        else
          break
        end
      end
    else
      stuckCount = 0
    end
  end

  if not bought and not notEnoughHoney then
    MTopShopUI.dumpShopGuiTree(shopFrame, diag, lastBuyBtn)
  end

  -- ALWAYS close the Shop via "Tap to Leave Shop" / E key before returning to Atlas!
  MTopShopUI.closeShop(shopFrame)
  return bought, notEnoughHoney, diag
end

-- Returns: isValidMTopPad (bool), notEnoughHoney (bool), isOpenShop (bool)
local function isHiveSlotActivateText(btnText, btnVisible)
  if btnVisible == false then return false, false, false end
  local lowerBtn = string.lower(btnText or "")
  local normBtn = normStr(btnText or "")

  -- Mountain Top Shop pad shows "Tap to Open Shop" / "Open Shop" (verified from live gameplay!)
  local isOpenShop = string.find(lowerBtn, "open shop", 1, true) ~= nil
    or (string.find(lowerBtn, "shop", 1, true) ~= nil and string.find(lowerBtn, "open", 1, true) ~= nil)
  if isOpenShop then
    return true, false, true
  end

  local isDirectSlot = string.find(normBtn, "hiveslot", 1, true) ~= nil
    or (string.find(lowerBtn, "slot", 1, true) ~= nil
      and (string.find(lowerBtn, "purchase", 1, true) ~= nil
        or string.find(lowerBtn, "buy", 1, true) ~= nil
        or string.find(lowerBtn, "honey", 1, true) ~= nil))
  local notEnough = string.find(lowerBtn, "not enough", 1, true) ~= nil
  return isDirectSlot, notEnough, false
end

local function executePurchaseOnVerifiedSlotPad(btn, isOpenShop, modelName, itemEvent, toyEvent, statsEvent, beforeSlots)
  local beforeHoney = getCoreStats(nil)

  -- PATH A: Standing ON Mountain Top Shop Pad -> try 1-shot exact live remote FIRST (0.35s, zero UI touch bugs!), then Shop UI fallback!
  if isOpenShop then
    if itemEvent then
      pcall(function()
        itemEvent:InvokeServer("Purchase", { Type = "Hive Slot", Amount = 1, Category = "HiveSlot" })
      end)
      task.wait(0.35)
      if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then
        return true, false, "ok"
      end
    end
    local bought, notEnough, shopDiag = MTopShopUI.openAndBuyHiveSlot(btn, itemEvent, statsEvent, beforeSlots)
    if bought then return true, false, "ok" end
    if notEnough then return false, true, shopDiag end
    -- Zero 7-second stall! Only try remotes if they haven't already failed this session
    if not slotSilentTested then
      slotSilentTested = true
      local okRem, rep = tryHiveSlotRemotes(itemEvent, toyEvent, statsEvent, beforeSlots)
      if okRem then return true, false, "ok" end
      return false, false, (shopDiag ~= "" and shopDiag) or (rep or "")
    end
    return false, false, shopDiag or "ShopFail"
  end

  -- PATH B: Direct standalone slot prompt
  pressEKey()
  task.wait(0.55)
  if clickConfirmPurchaseButton() then task.wait(0.6) end
  if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then return true, false, "ok" end

  fireGuiSignalsOnce(btn)
  task.wait(0.55)
  if clickConfirmPurchaseButton() then task.wait(0.6) end
  if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then return true, false, "ok" end

  tapGuiButtonScreen(btn, true)
  task.wait(0.55)
  if clickConfirmPurchaseButton() then task.wait(0.6) end
  if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then return true, false, "ok" end

  if toyEvent and modelName then
    local cleanName = string.match(modelName, "^([^/~]+)") or modelName
    pcall(callRemote, toyEvent, cleanName)
    task.wait(0.6)
    if didBuyHiveSlot(statsEvent, beforeSlots, beforeHoney) then return true, false, "ok" end
  end

  if not slotSilentTested then
    slotSilentTested = true
    local okRem, rep = tryHiveSlotRemotes(itemEvent, toyEvent, statsEvent, beforeSlots)
    if okRem then return true, false, "ok" end
    return false, false, rep or ""
  end
  return false, false, "PadFail"
end

local function attemptBuyHiveSlotAtPadCF(padCF, modelName, itemEvent, toyEvent, statsEvent, beforeSlots)
  local sawSlotBtn = false
  local notEnoughHoney = false
  local diagBtn = ""
  local diagReply = ""

  local bought = tweenToAndHold(padCF, 0.85, function()
    local btn, btnText, vis = getActivateButtonInfo()
    diagBtn = vis and ((#btnText > 20) and string.sub(btnText, 1, 20) or btnText) or "Hidden"
    local isSlotPad, notEnough, isOpenShop = isHiveSlotActivateText(btnText, vis)

    if isSlotPad then
      notEnoughHoney = notEnough
      if notEnough then
        sawSlotBtn = true
        return false
      end

      local okBuy, shortHoney, rep = executePurchaseOnVerifiedSlotPad(btn, isOpenShop, modelName, itemEvent, toyEvent, statsEvent, beforeSlots)
      if shortHoney then notEnoughHoney = true end
      diagReply = rep
      -- Only mark this pad as verified Hive Slot shop if Hive Slot was actually found (never cache a wrong shop!)
      if rep ~= "NoHiveSlotItem" then
        sawSlotBtn = true
      end
      return okBuy
    end

    return false
  end, 0.2)

  return bought, sawSlotBtn, notEnoughHoney, diagBtn, diagReply
end

-- SINGLE-TRIP FLOOR MICRO-SWEEP AROUND THE MOUNTAIN TOP SHOP:
local function sweepFloorAroundHiveSlotAnchor(anchorPos, modelName, ignoreModel, itemEvent, toyEvent, statsEvent, beforeSlots)
  if not anchorPos then return false, false, false, nil, "NoAnchor", "" end

  local floorY = getMountainTopFloorY(anchorPos.X, anchorPos.Z, 176.2, ignoreModel)
  local standY = floorY + 3.0
  local offsets = {
    { 0, 0 },
    { 0, 5 },  { 0, -5 },  { 5, 0 },  { -5, 0 },
    { 5, 5 },  { -5, 5 },  { 5, -5 }, { -5, -5 },
    { 0, 10 }, { 0, -10 }, { 10, 0 }, { -10, 0 },
    { 8, 8 },  { -8, 8 },  { 8, -8 }, { -8, -8 },
  }

  local curTargetCF = CFrame.new(anchorPos.X, standY, anchorPos.Z)
  local holding = true
  local speed = CONFIG.TWEEN_SPEED or 115

  local char = LocalPlayer.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  if not root then return false, false, false, nil, "NoChar", "" end
  local curPos = root.Position

  local function applySweepCF()
    local c = LocalPlayer.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if not r then return end
    r.AssemblyLinearVelocity = Vector3.zero
    r.AssemblyAngularVelocity = Vector3.zero
    r.CFrame = CFrame.new(curPos)
  end

  local conn = RunService.Heartbeat:Connect(function(dt)
    if not holding then return end
    local targetPos = curTargetCF.Position
    local diff = targetPos - curPos
    local dist = diff.Magnitude
    local step = math.clamp(dt, 0.001, 0.08) * speed
    if dist <= step or dist <= 1.5 then
      curPos = targetPos
    else
      curPos = curPos + diff.Unit * step
    end
    applySweepCF()
  end)

  local connStep = RunService.Stepped:Connect(function()
    if holding then applySweepCF() end
  end)

  local t0 = os.clock()
  while (curPos - curTargetCF.Position).Magnitude > 3 and (os.clock() - t0) < 6.0 do
    task.wait(0.05)
  end

  local bought, sawBtn, notEnough = false, false, false
  local foundCF = nil
  local lastBtn, diagReply = "Hidden", ""

  for idx, off in ipairs(offsets) do
    local ptY = getMountainTopFloorY(anchorPos.X + off[1], anchorPos.Z + off[2], floorY, ignoreModel) + 3.0
    curTargetCF = CFrame.new(anchorPos.X + off[1], ptY, anchorPos.Z + off[2])
    setStatus("MTop Floor Sweep (" .. tostring(idx) .. "/" .. tostring(#offsets) .. ")...")

    local w0 = os.clock()
    while (curPos - curTargetCF.Position).Magnitude > 2.0 and (os.clock() - w0) < 1.2 do
      task.wait(0.05)
    end
    task.wait(0.4)

    local btn, btnText, vis = getActivateButtonInfo()
    if vis and btnText ~= "" then
      lastBtn = (#btnText > 18) and string.sub(btnText, 1, 18) or btnText
    end

    local isSlotPad, isShort, isOpenShop = isHiveSlotActivateText(btnText, vis)
    if isSlotPad then
      sawBtn = true
      notEnough = isShort
      foundCF = curTargetCF
      if not isShort then
        setStatus(isOpenShop and "Opening MTop Shop..." or "Found MTop Pad! Buying...")
        local okB, shortH, rep = executePurchaseOnVerifiedSlotPad(btn, isOpenShop, modelName, itemEvent, toyEvent, statsEvent, beforeSlots)
        bought = okB
        if shortH then notEnough = true end
        diagReply = rep
      end
      break
    end
  end

  holding = false
  if conn then conn:Disconnect() end
  if connStep then connStep:Disconnect() end

  return bought, sawBtn, notEnough, foundCF, lastBtn, diagReply
end

local function buyHiveSlot(itemEvent, toyEvent, statsEvent, beforeSlots, filledBees, honey)
  if beforeSlots >= 50 then return false end
  if (filledBees or 0) < 25 then return false end

  local nextSlot = beforeSlots + 1
  local minCost = math.max(SLOT_MIN_COST[nextSlot] or 2169203229760, dynamicSlotCost[nextSlot] or 0)
  if honey < minCost then
    lastSlotDiag = ""
    return false
  end

  -- Pure remote uses fast 15s cooldown (0 movement!); pad fallback uses 60s/120s backoff
  local now = os.time()
  local cooldownSec = CONFIG.ALLOW_SHOP_PAD_FALLBACK and ((slotFailCount >= 2) and 120 or 60) or 15
  if (now - lastSlotAttemptTime) < cooldownSec then
    return false
  end
  lastSlotAttemptTime = now

  introspectBSSForBasicEgg()

  -- Layer 1: EXACT LIVE-CAPTURED Silent Remote ({Type="Hive Slot", Amount=1, Category="HiveSlot"}) — ZERO movement!
  local lastRemReply = ""
  local needPadFallback = false
  setStatus("Buying Slot #" .. tostring(nextSlot) .. " (Remote)...")
  local okRem, rep, sawNotEnough, wantsPad = tryHiveSlotRemotes(itemEvent, toyEvent, statsEvent, beforeSlots)
  lastRemReply = rep or ""
  needPadFallback = wantsPad == true
  if okRem then
    slotFailCount = 0
    lastSlotAttemptTime = 0
    dynamicSlotCost[nextSlot] = nil
    lastSlotDiag = ""
    setStatus("Bought Hive Slot #" .. tostring(nextSlot) .. "!")
    return true
  end
  if sawNotEnough then
    lastSlotAttemptTime = os.time()
    lastSlotDiag = ""
    return false
  end
  -- Pure Remote Mode (default): NEVER fly to Mountain Top Shop Pad / UI!
  if not CONFIG.ALLOW_SHOP_PAD_FALLBACK then
    slotFailCount = slotFailCount + 1
    lastSlotAttemptTime = os.time()
    lastSlotDiag = ""
    return false
  end
  if (not needPadFallback) and slotFailCount < 1 then
    slotFailCount = slotFailCount + 1
    lastSlotAttemptTime = os.time()
    dynamicSlotCost[nextSlot] = math.max(dynamicSlotCost[nextSlot] or 0, math.floor(honey * 1.15))
    lastSlotDiag = ""
    return false
  end

  -- Layer 2: Saved Mountain Top Shop pad (1-shot Smooth Tween -> Open Shop -> Hive Slot -> Purchase!)
  if cachedSlotPadCF then
    setStatus("Tween->MTop Shop (Slot #" .. tostring(nextSlot) .. ")...")
    local bought, sawBtn, notEnough, diagBtn, diagReply = attemptBuyHiveSlotAtPadCF(
      cachedSlotPadCF, cachedSlotModelName, itemEvent, toyEvent, statsEvent, beforeSlots
    )
    if bought then
      slotFailCount = 0
      lastSlotAttemptTime = 0
      dynamicSlotCost[nextSlot] = nil
      lastSlotDiag = ""
      setStatus("Bought Hive Slot #" .. tostring(nextSlot) .. "!")
      return true
    end
    if sawBtn then
      slotFailCount = slotFailCount + 1
      lastSlotAttemptTime = os.time()
      lastSlotDiag = notEnough and ("NeedHoney(" .. diagReply .. ")") or ("Shop(" .. string.sub(diagReply, 1, 14) .. ")")
      return false
    end
    cachedSlotPadCF = nil
    savedState.slotPadPos = nil
    saveState()
  end

  -- Layer 3: Check filtered Mountain Top Shop floor pads (NO generic gray "Part"!)
  local targets, slotAnchors = getPrecisionHiveSlotTargets()
  local lastBtn = "Hidden"
  local firstModel = (slotAnchors[1] and slotAnchors[1].model) or (targets[1] and targets[1].model) or nil
  local limit = math.min(#targets, 3)

  for i = 1, limit do
    local t = targets[i]
    setStatus("Tween->MTop Pad (" .. tostring(t.name) .. ")...")
    local bought, sawBtn, notEnough, diagBtn, diagReply = attemptBuyHiveSlotAtPadCF(
      t.cf, t.name, itemEvent, toyEvent, statsEvent, beforeSlots
    )
    if diagBtn ~= "Hidden" then lastBtn = diagBtn end
    if diagReply ~= "" then lastRemReply = diagReply end

    if sawBtn then
      cachedSlotPadCF = t.cf
      cachedSlotModelName = t.name
      savedState.slotPadPos = { x = t.cf.Position.X, y = t.cf.Position.Y, z = t.cf.Position.Z }
      savedState.slotModelName = t.name
      saveState()

      if bought then
        slotFailCount = 0
        lastSlotAttemptTime = 0
        dynamicSlotCost[nextSlot] = nil
        lastSlotDiag = ""
        setStatus("Bought Hive Slot #" .. tostring(nextSlot) .. "!")
        return true
      else
        slotFailCount = slotFailCount + 1
        lastSlotAttemptTime = os.time()
        lastSlotDiag = notEnough and ("NeedHoney(" .. diagReply .. ")") or ("MTopShop(" .. string.sub(diagReply, 1, 14) .. ")")
        dumpSlotDebugOnce(lastRemReply, diagBtn, t.model)
        return false
      end
    end
  end

  -- Layer 4: Single-trip floor micro-sweep around Mountain Top Shop
  local anc = slotAnchors[1]
  if anc and anc.pos then
    local bought, sawBtn, notEnough, foundCF, sweepBtn, sweepRep = sweepFloorAroundHiveSlotAnchor(
      anc.pos, anc.name, anc.model, itemEvent, toyEvent, statsEvent, beforeSlots
    )
    if sweepBtn ~= "Hidden" then lastBtn = sweepBtn end
    if sweepRep ~= "" then lastRemReply = sweepRep end

    if sawBtn and foundCF then
      cachedSlotPadCF = foundCF
      cachedSlotModelName = anc.name
      savedState.slotPadPos = { x = foundCF.Position.X, y = foundCF.Position.Y, z = foundCF.Position.Z }
      savedState.slotModelName = anc.name
      saveState()

      if bought then
        slotFailCount = 0
        lastSlotAttemptTime = 0
        dynamicSlotCost[nextSlot] = nil
        lastSlotDiag = ""
        setStatus("Bought Hive Slot #" .. tostring(nextSlot) .. "!")
        return true
      else
        slotFailCount = slotFailCount + 1
        lastSlotAttemptTime = os.time()
        lastSlotDiag = notEnough and ("NeedHoney(" .. sweepRep .. ")") or ("MTopShop(" .. string.sub(sweepRep, 1, 14) .. ")")
        dumpSlotDebugOnce(lastRemReply, sweepBtn, anc.model)
        return false
      end
    end
  end

  slotFailCount = slotFailCount + 1
  lastSlotAttemptTime = os.time()
  dumpSlotDebugOnce(lastRemReply, lastBtn, firstModel)
  lastSlotDiag = "MTopPad?(B:" .. string.sub(lastBtn, 1, 12) .. ")"
  return false
end

-- ==========================================
-- EXACT AUTO-BUY ROYAL JELLY FOR BLENDER (v26 AUDITED — ZERO EXCESS / SAKTO LANG!)
-- 1. Only triggers for active progression/planter mats (NEVER wastes Honey on background pre-craft!)
-- 2. Only buys when ALL non-RJ ingredients (Blueberries, Strawberries, Sunflower Seeds, etc.) are ready!
-- 3. Buys EXACT deficit (u * perUnitRJ - ownedRJ) so 100% of bought RJ goes straight into Blender!
-- 4. If remote is single-only, caps exact buy at 50 per order so 1 pass ALWAYS finishes with 0 leftover RJ!
-- 5. Layer 1: Silent ItemPackageEvent / ToyEvent (1-RJ probe first!) -> Layer 2: 15-Bee RJ Shop Pad + Dedicated RJ Shop UI!
-- ==========================================
function AutoBuyRJ.getRJCount(eggs)
  if type(eggs) ~= "table" then return 0 end
  return math.max(getItemCount(eggs, "RoyalJelly"), getItemCount(eggs, "Royal Jelly"))
end

function AutoBuyRJ.maxCraftableIgnoringRJ(stats, eggs, recipeName, protectedMats)
  if not V48.isRecipeAllowed(recipeName, eggs) then return 0 end
  local req = RECIPES[recipeName]
  if not req then return 0 end
  local maxAmt = math.huge
  for ing, perUnit in pairs(req) do
    if ing ~= "RoyalJelly" then
      local owned = getItemCount(eggs, ing)
      local reserve = getReserve(stats, ing, protectedMats)
      local usable = math.max(0, owned - reserve)
      local canMake = math.floor(usable / perUnit)
      if canMake < maxAmt then maxAmt = canMake end
    end
  end
  return (maxAmt == math.huge) and 0 or maxAmt
end

function AutoBuyRJ.pickRecipeIgnoringRJ(stats, eggs, targetMat, neededAmt, depth, protectedMats)
  depth = depth or 0
  if depth > 3 or neededAmt <= 0 or not V48.isRecipeAllowed(targetMat, eggs) then return nil, 0 end

  local canNonRJ = AutoBuyRJ.maxCraftableIgnoringRJ(stats, eggs, targetMat, protectedMats)
  if canNonRJ > 0 then
    local batch = math.min(neededAmt, canNonRJ, CONFIG.BLENDER_MAX_BATCH)
    return targetMat, batch
  end

  local rawCap = math.min(neededAmt, CONFIG.BLENDER_MAX_BATCH, maxUnitsByNonCraftableRaw(stats, eggs, targetMat, protectedMats))
  if rawCap <= 0 then return nil, 0 end

  local subKeys = {}
  for ing in pairs(RECIPES[targetMat]) do
    if V48.isRecipeAllowed(ing, eggs) then table.insert(subKeys, ing) end
  end
  table.sort(subKeys)

  for _, ing in ipairs(subKeys) do
    local perUnit = RECIPES[targetMat][ing]
    local owned = getItemCount(eggs, ing)
    local subReserve = getReserve(stats, ing, protectedMats)
    local reqTotal = subReserve + (perUnit * rawCap)
    if owned < reqTotal then
      local subName, subAmt = AutoBuyRJ.pickRecipeIgnoringRJ(stats, eggs, ing, reqTotal - owned, depth + 1, protectedMats)
      if subName and subAmt > 0 then
        return subName, subAmt
      end
    end
  end
  return nil, 0
end

-- Returns: recipeKey, unitsToCraft, exactRJToBuy (Module 4.2: FREEZE pre-30B/pre-Dipper; 30B+ requires Honey > NextQueueHoneyCost * 1.25!)
function AutoBuyRJ.planForNeed(stats, eggs, targetMat, missingAmt, filledBees, honey, protectedMats)
  if not CONFIG.AUTO_BUY_RJ_FOR_BLENDER then return nil, 0, 0 end
  if (filledBees or 0) < 30 then return nil, 0, 0 end
  if not hasOwnedItem(stats, "Porcelain Dipper", "Collector", "Collector") then return nil, 0, 0 end
  local honeyFloor = math.floor((V48.state.nextQueueHoneyCost or 0) * 1.25)
  if (honey or 0) <= honeyFloor then return nil, 0, 0 end
  local unitCost = CONFIG.RJ_UNIT_COST or 1000000
  if (honey or 0) < (honeyFloor + unitCost) then return nil, 0, 0 end

  local recipeKey, maxBatch = AutoBuyRJ.pickRecipeIgnoringRJ(stats, eggs, targetMat, missingAmt, 0, protectedMats)
  if not (recipeKey and maxBatch > 0) then return nil, 0, 0 end

  local req = RECIPES[recipeKey]
  local perUnitRJ = req and tonumber(req.RoyalJelly) or 0
  if perUnitRJ <= 0 then return nil, 0, 0 end

  local ownedRJ = AutoBuyRJ.getRJCount(eggs)
  local maxBuyCap = CONFIG.MAX_RJ_BUY_PER_ORDER or 500
  -- If server only allows 1-by-1 RJ (no bulk/pack), cap to 100 RJ (10x extracts) per order so cloud phones never stall!
  if AutoBuyRJ.supportsBulk == false then
    maxBuyCap = math.min(maxBuyCap, 100)
  end

  for u = maxBatch, 1, -1 do
    local neededTotalRJ = u * perUnitRJ
    local toBuy = math.max(0, neededTotalRJ - ownedRJ)
    if toBuy == 0 then
      return recipeKey, u, 0
    end
    if toBuy <= maxBuyCap and honey >= (honeyFloor + (toBuy * unitCost)) then
      return recipeKey, u, toBuy
    end
  end

  return nil, 0, 0
end

function AutoBuyRJ.fetchFreshRJ(statsEvent)
  local ok, fresh = pcall(function() return statsEvent:InvokeServer() end)
  if ok and type(fresh) == "table" then
    return AutoBuyRJ.getRJCount(fresh.Eggs), fresh
  end
  return nil, nil
end

function AutoBuyRJ.dumpDebugOnce(lastReply, lastBtn)
  if AutoBuyRJ.debugDumped or not writefile then return end
  AutoBuyRJ.debugDumped = true
  pcall(function()
    local lines = {
      "=== CUSTOM_PROG v59 AUTO-BUY RJ DEBUG ===",
      "LastRemoteReply: " .. tostring(lastReply),
      "LastActivateBtn: " .. tostring(lastBtn),
      "DiscoveredPayloads: " .. tostring(#AutoBuyRJ.discoveredPayloads),
      "DiscoveredToys: " .. table.concat(AutoBuyRJ.discoveredToys, ", "),
      "DiscoveredPositions: " .. tostring(#AutoBuyRJ.discoveredPositions),
    }
    writefile("CUSTOM_PROG_RJ_BUY_DEBUG.txt", table.concat(lines, "\n"))
  end)
end

-- Dedicated on-screen Royal Jelly Shop / Dispenser UI frame finder (does NOT rely on Mountain Top hints!)
function AutoBuyRJ.findOpenRJShopFrame()
  local pg = LocalPlayer:FindFirstChild("PlayerGui")
  if not pg then return nil end

  local sg = pg:FindFirstChild("ScreenGui")
  if sg and sg.Enabled ~= false then
    for _, name in ipairs({ "Shop", "ShopFrame", "Shops", "ShopGui", "RoyalJellyShop" }) do
      local f = sg:FindFirstChild(name)
      if f and isGuiOnScreen(f, 90, 70) then
        for _, d in ipairs(f:GetDescendants()) do
          if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 14, 14) then
            return f
          end
        end
      end
    end
  end

  for _, screen in ipairs(pg:GetChildren()) do
    if screen:IsA("ScreenGui") and screen.Enabled ~= false and screen.Name ~= "CustomProgHUD" then
      for _, child in ipairs(screen:GetChildren()) do
        if child:IsA("GuiObject") and child.Name ~= "ActivateButton" and isGuiOnScreen(child, 90, 70) then
          local hasRJText = false
          local hasAction = false
          for _, d in ipairs(child:GetDescendants()) do
            if d:IsA("TextLabel") and isGuiOnScreen(d, 10, 8) then
              local nt = normStr(d.Text)
              if string.find(nt, "royaljelly", 1, true) then
                hasRJText = true
              end
            elseif (d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("TextBox")) and isGuiOnScreen(d, 14, 14) then
              hasAction = true
            end
            if hasRJText and hasAction then
              return child
            end
          end
        end
      end
    end
  end
  return nil
end

-- Finds the 15-Bee Zone Honey Royal Jelly Dispenser/Shop pad + anchor (STRICTLY excludes Free/Star/Ticket/Robux!)
function AutoBuyRJ.getPrecisionRJTargets()
  local targets = {}
  local seen = {}
  local rjAnchors = {}

  local function addTarget(cf, name, mdlObj)
    if not cf then return end
    local p = cf.Position
    if p.Y < 15 or p.Y > 130 then return end
    local key = string.format("%d,%d,%d", math.floor(p.X / 4), math.floor(p.Y / 5), math.floor(p.Z / 4))
    if seen[key] then return end
    seen[key] = true
    table.insert(targets, { cf = cf, name = name, model = mdlObj })
  end

  for _, t in ipairs(AutoBuyRJ.discoveredPositions) do
    addTarget(t.cf, t.name, nil)
  end

  for _, obj in ipairs(workspace:GetDescendants()) do
    if not isExcludedFolder(obj) then
      if obj:IsA("Model") or obj:IsA("Folder") then
        local ln = normStr(obj.Name)
        if string.find(ln, "royaljelly", 1, true)
          and (string.find(ln, "shop", 1, true) or string.find(ln, "dispenser", 1, true))
          and not string.find(ln, "free", 1, true)
          and not string.find(ln, "star", 1, true)
          and not string.find(ln, "ticket", 1, true) then
          local pad = findPadInContainer(obj, 15, 130, 50)
          if pad then
            addTarget(getPartStandCFrame(pad), obj.Name .. "/" .. pad.Name, obj)
          end
          local okP, piv = pcall(function() return obj:GetPivot().Position end)
          if okP and piv and piv.Y >= 15 and piv.Y <= 130 then
            table.insert(rjAnchors, { pos = piv, name = obj.Name, model = obj })
          end
        end
      elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        local okT, rawTxt = pcall(function() return obj.Text end)
        if okT and type(rawTxt) == "string" and #rawTxt > 0 then
          local nt = normStr(rawTxt)
          if string.find(nt, "royaljelly", 1, true)
            and (string.find(nt, "1000000", 1, true) or string.find(nt, "1,000,000", 1, true) or string.find(nt, "shop", 1, true) or string.find(nt, "honey", 1, true))
            and not string.find(nt, "free", 1, true)
            and not string.find(nt, "robux", 1, true)
            and not string.find(nt, "ticket", 1, true) then
            local sp = obj:FindFirstAncestorWhichIsA("BasePart")
            if sp and sp.Position.Y >= 15 and sp.Position.Y <= 130 then
              local mdl = sp:FindFirstAncestorOfClass("Model")
              local pad = (mdl and mdl ~= workspace) and findPadInContainer(mdl, 15, 130, 45) or nil
              if pad then
                addTarget(getPartStandCFrame(pad), ((mdl and mdl.Name) or "RJShop") .. "/" .. pad.Name, mdl)
              else
                local nearby = findNearbyFlatPads(sp.Position, 15, 130, 22)
                if nearby[1] then
                  addTarget(getPartStandCFrame(nearby[1].part), "RJSign~" .. nearby[1].part.Name, mdl)
                end
              end
              table.insert(rjAnchors, { pos = sp.Position, name = (mdl and mdl.Name) or "RJSign", model = mdl })
            end
          end
        end
      end
    end
  end

  for _, anc in ipairs(rjAnchors) do
    local nearby = findNearbyFlatPads(anc.pos, math.max(15, anc.pos.Y - 12), math.min(130, anc.pos.Y + 8), 22)
    for i = 1, math.min(#nearby, 3) do
      addTarget(getPartStandCFrame(nearby[i].part), anc.name .. "~" .. nearby[i].part.Name, anc.model)
    end
  end

  return targets, rjAnchors
end

-- Accepts direct RJ purchase prompt OR "Tap to Open Shop" (only called when standing at the 15-Bee RJ Shop!)
function AutoBuyRJ.isHoneyRJActivateText(btnText, btnVisible)
  if btnVisible == false then return false, false end
  local lb = string.lower(btnText or "")
  local nb = normStr(btnText or "")
  if string.find(lb, "robux", 1, true) or string.find(lb, "r$", 1, true)
    or string.find(lb, "ticket", 1, true) or string.find(lb, "free", 1, true)
    or string.find(lb, "star", 1, true) or string.find(lb, "claim", 1, true) then
    return false, false
  end
  local isOpenShop = string.find(lb, "open shop", 1, true) ~= nil
    or (string.find(lb, "shop", 1, true) ~= nil and string.find(lb, "open", 1, true) ~= nil)
  if isOpenShop then
    return true, true
  end
  local hasRJ = string.find(nb, "royaljelly", 1, true) ~= nil
  local isBuy = hasRJ and (string.find(lb, "purchase", 1, true) ~= nil or string.find(lb, "buy", 1, true) ~= nil or string.find(lb, "honey", 1, true) ~= nil)
  return isBuy, false
end

function AutoBuyRJ.trySilentRemoteBuy(targetRJ, curRJ, itemEvent, toyEvent, statsEvent)
  local lastReply = ""
  local unitCost = CONFIG.RJ_UNIT_COST or 1000000
  local latestStats = nil

  -- EXACT LIVE-CAPTURED BSS RJ PAYLOAD: { Type = "RoyalJelly", Amount = N, Category = "Eggs" }
  local rem = targetRJ - curRJ
  if rem <= 0 then return curRJ, latestStats, "ok" end

  -- Stage A: Try exact bulk purchase in 1 call (if not already forced to packs/single)
  if AutoBuyRJ.packMode ~= "packs" and AutoBuyRJ.packMode ~= "single" and rem > 1 then
    setStatus("Buying " .. tostring(rem) .. " RJ (Exact)...")
    local okB, resB = pcall(function()
      return itemEvent:InvokeServer("Purchase", { Type = "RoyalJelly", Amount = rem, Category = "Eggs" })
    end)
    if okB and resB ~= nil then lastReply = tostring(resB) end
    task.wait(0.32)
    local afterBulk, freshB = AutoBuyRJ.fetchFreshRJ(statsEvent)
    if afterBulk and afterBulk > curRJ then
      local delta = afterBulk - curRJ
      curRJ = afterBulk
      latestStats = freshB
      AutoBuyRJ.workingMethod = "remote"
      AutoBuyRJ.workingTemplate = { Category = "Eggs", Type = "RoyalJelly" }
      if delta >= rem or curRJ >= targetRJ then
        AutoBuyRJ.packMode = "exact"
        AutoBuyRJ.supportsBulk = true
        return curRJ, latestStats, "ok"
      elseif delta == 1 then
        AutoBuyRJ.packMode = "single"
        AutoBuyRJ.supportsBulk = false
      end
    end
  end

  -- Stage B: BSS Power-of-10 Dispenser Packs (1000 -> 100 -> 10) if arbitrary exact Amount wasn't accepted!
  if AutoBuyRJ.packMode ~= "single" and curRJ < targetRJ then
    local badPack = {}
    local packLoops = 0
    while curRJ < targetRJ and packLoops < 60 do
      local left = targetRJ - curRJ
      local curHoney = getCoreStats(latestStats)
      local chosenPack = nil
      for _, pk in ipairs({ 1000, 100, 10 }) do
        if (not badPack[pk]) and left >= pk and curHoney >= (pk * unitCost) then
          chosenPack = pk
          break
        end
      end
      if not chosenPack then break end

      packLoops = packLoops + 1
      setStatus("Buying " .. tostring(chosenPack) .. " RJ (" .. tostring(left) .. " left)...")
      local okP, resP = pcall(function()
        return itemEvent:InvokeServer("Purchase", { Type = "RoyalJelly", Amount = chosenPack, Category = "Eggs" })
      end)
      if okP and resP ~= nil then lastReply = tostring(resP) end
      task.wait(0.24)

      local afterP, freshP = AutoBuyRJ.fetchFreshRJ(statsEvent)
      if afterP and afterP > curRJ then
        local delta = afterP - curRJ
        curRJ = afterP
        latestStats = freshP
        AutoBuyRJ.workingMethod = "remote"
        AutoBuyRJ.workingTemplate = { Category = "Eggs", Type = "RoyalJelly" }
        if delta >= chosenPack then
          AutoBuyRJ.packMode = "packs"
          AutoBuyRJ.supportsBulk = true
        elseif delta == 1 then
          AutoBuyRJ.packMode = "single"
          AutoBuyRJ.supportsBulk = false
          break
        end
      else
        badPack[chosenPack] = true
        if chosenPack == 10 then
          AutoBuyRJ.packMode = "single"
          AutoBuyRJ.supportsBulk = false
          break
        end
      end
    end
    if curRJ >= targetRJ then
      return curRJ, latestStats, "ok"
    end
  end

  -- Stage C: Exact 1-by-1 purchase for remaining 1..9 RJ (or single-only fallback up to 100 RJ with batched stat checks!)
  local loops, fails = 0, 0
  local estRJ = curRJ
  while estRJ < targetRJ and loops < 100 and fails < 2 do
    if getCoreStats(latestStats) < unitCost then break end
    loops = loops + 1
    setStatus("Buying RJ (" .. tostring(targetRJ - estRJ) .. " left)...")
    local ok1, res1 = pcall(function()
      return itemEvent:InvokeServer("Purchase", { Type = "RoyalJelly", Amount = 1, Category = "Eggs" })
    end)
    if ok1 and res1 ~= nil then lastReply = tostring(res1) end
    estRJ = estRJ + 1
    task.wait(0.08)

    -- Verify with server on 1st buy, every 5th buy, or on the final buy (5x faster on cloud phones, zero overbuy!)
    if loops == 1 or (loops % 5 == 0) or estRJ >= targetRJ then
      local afterChk, freshChk = AutoBuyRJ.fetchFreshRJ(statsEvent)
      if afterChk and afterChk > curRJ then
        curRJ = afterChk
        estRJ = afterChk
        latestStats = freshChk
        AutoBuyRJ.workingMethod = "remote"
        AutoBuyRJ.workingTemplate = { Category = "Eggs", Type = "RoyalJelly" }
        fails = 0
      else
        fails = fails + 1
        estRJ = curRJ
      end
    end
  end

  return curRJ, latestStats, (curRJ >= targetRJ) and "ok" or lastReply
end

function AutoBuyRJ.attemptBuyAtPadCF(padCF, targetRJ, startRJ, itemEvent, statsEvent)
  local sawRJBtn = false
  local diagBtn = "Hidden"
  local curRJ = startRJ
  local latestStats = nil
  local unitCost = CONFIG.RJ_UNIT_COST or 1000000

  tweenToAndHold(padCF, 0.85, function()
    local btn, btnText, vis = getActivateButtonInfo()
    diagBtn = vis and ((#btnText > 20) and string.sub(btnText, 1, 20) or btnText) or "Hidden"
    local isRJPad, isOpenShop = AutoBuyRJ.isHoneyRJActivateText(btnText, vis)
    if not isRJPad then return false end

    -- On-pad exact live remote fast-path (works even if BSS requires proximity to 15-Bee RJ Dispenser!)
    if itemEvent and curRJ < targetRJ then
      local remOnPad = targetRJ - curRJ
      pcall(function()
        itemEvent:InvokeServer("Purchase", { Type = "RoyalJelly", Amount = remOnPad, Category = "Eggs" })
      end)
      task.wait(0.35)
      local nPad, frPad = AutoBuyRJ.fetchFreshRJ(statsEvent)
      if nPad and nPad > curRJ then
        curRJ = nPad
        latestStats = frPad
        sawRJBtn = true
        if curRJ >= targetRJ then return true end
      end
    end

    -- Path A: Opens Royal Jelly Shop UI (uses dedicated findOpenRJShopFrame!)
    if isOpenShop then
      pressEKey()
      task.wait(0.45)
      local shopFrame = AutoBuyRJ.findOpenRJShopFrame()
      if not shopFrame then
        fireGuiSignalsOnce(btn)
        task.wait(0.45)
        shopFrame = AutoBuyRJ.findOpenRJShopFrame()
      end
      if not shopFrame then
        selectAndReturnClick(btn)
        task.wait(0.45)
        shopFrame = AutoBuyRJ.findOpenRJShopFrame()
      end
      if not shopFrame then
        tapGuiButtonScreen(btn, true)
        task.wait(0.55)
        shopFrame = AutoBuyRJ.findOpenRJShopFrame()
      end
      if shopFrame then
        -- Verify this actually is the Royal Jelly shop BEFORE caching pad (never cache a wrong shop!)
        local sig = normStr(MTopShopUI.getShopStateSignature(shopFrame))
        if string.find(sig, "royaljelly", 1, true) then
          sawRJBtn = true
          local rem = targetRJ - curRJ
          local enteredBulk = false
          for _, d in ipairs(shopFrame:GetDescendants()) do
            if d:IsA("TextBox") and isGuiOnScreen(d, 16, 12) then
              pcall(function() d.Text = tostring(rem) end)
              enteredBulk = true
              task.wait(0.15)
              break
            end
          end
          local buyBtn = MTopShopUI.findShopPurchaseButton(shopFrame)
          if buyBtn then
            local loops = enteredBulk and 1 or math.min(rem, 60)
            for _ = 1, loops do
              if curRJ >= targetRJ or getCoreStats(latestStats) < unitCost then break end
              MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Click", "MouseButton1Down", "Activated", "TouchTap" })
              task.wait(0.45)
              local nRJ, fr = AutoBuyRJ.fetchFreshRJ(statsEvent)
              if nRJ and nRJ > curRJ then
                curRJ = nRJ
                latestStats = fr
              else
                tapGuiButtonScreen(buyBtn, true)
                task.wait(0.48)
                local nRJ2, fr2 = AutoBuyRJ.fetchFreshRJ(statsEvent)
                if nRJ2 and nRJ2 > curRJ then
                  curRJ = nRJ2
                  latestStats = fr2
                else
                  break
                end
              end
            end
          end
        end
        MTopShopUI.closeShop(shopFrame)
        return curRJ >= targetRJ
      end
    end

    -- Path B: Direct 1-by-1 Royal Jelly Dispenser pad ("Purchase Royal Jelly (1,000,000 Honey)")
    sawRJBtn = true
    AutoBuyRJ.supportsBulk = false
    local loops, fails = 0, 0
    while curRJ < targetRJ and loops < 60 and fails < 2 do
      if getCoreStats(latestStats) < unitCost then break end
      loops = loops + 1
      setStatus("RJ Pad (" .. tostring(targetRJ - curRJ) .. " left)...")

      pressEKey()
      task.wait(0.32)
      local nRJ, fr = AutoBuyRJ.fetchFreshRJ(statsEvent)
      if nRJ and nRJ > curRJ then
        curRJ = nRJ
        latestStats = fr
        fails = 0
      else
        fireGuiSignalsOnce(btn)
        task.wait(0.32)
        local nRJ2, fr2 = AutoBuyRJ.fetchFreshRJ(statsEvent)
        if nRJ2 and nRJ2 > curRJ then
          curRJ = nRJ2
          latestStats = fr2
          fails = 0
        else
          tapGuiButtonScreen(btn, true)
          task.wait(0.38)
          local nRJ3, fr3 = AutoBuyRJ.fetchFreshRJ(statsEvent)
          if nRJ3 and nRJ3 > curRJ then
            curRJ = nRJ3
            latestStats = fr3
            fails = 0
          else
            fails = fails + 1
          end
        end
      end
    end
    return curRJ >= targetRJ
  end, 0.2)

  return curRJ, latestStats, sawRJBtn, diagBtn
end

function AutoBuyRJ.buyExactAmount(exactQty, itemEvent, toyEvent, statsEvent, filledBees, honey)
  exactQty = math.floor(tonumber(exactQty) or 0)
  local unitCost = CONFIG.RJ_UNIT_COST or 1000000
  if exactQty <= 0 or (filledBees or 0) < 15 or (honey or 0) < (exactQty * unitCost) then
    return false, nil
  end

  local now = os.time()
  if (now - AutoBuyRJ.lastFailTime) < 60 then
    return false, nil
  end

  introspectBSSForBasicEgg()

  local startRJ, latestStats = AutoBuyRJ.fetchFreshRJ(statsEvent)
  if not startRJ then return false, nil end
  local targetRJ = startRJ + exactQty
  local curRJ = startRJ
  local lastReply = ""

  -- Layer 1: EXACT LIVE-CAPTURED Silent Remote ({Type="RoyalJelly", Amount=1, Category="Eggs"}) — ZERO movement!
  if curRJ < targetRJ then
    setStatus("Buying " .. tostring(exactQty) .. " RJ (Remote)...")
    local newRJ, fr, rep = AutoBuyRJ.trySilentRemoteBuy(targetRJ, curRJ, itemEvent, toyEvent, statsEvent)
    if fr then latestStats = fr end
    curRJ = newRJ or curRJ
    lastReply = rep or ""
    if curRJ >= targetRJ then
      AutoBuyRJ.lastFailTime = 0
      setStatus("Bought " .. tostring(curRJ - startRJ) .. " RJ -> Blending!")
      return true, latestStats
    end
  end

  -- Pure Remote Mode (default): NEVER fly to 15-Bee RJ Pad / UI!
  if not CONFIG.ALLOW_SHOP_PAD_FALLBACK then
    if curRJ < targetRJ then AutoBuyRJ.lastFailTime = os.time() end
    return (curRJ > startRJ), latestStats
  end

  -- Layer 2: Saved 15-Bee Zone Royal Jelly Dispenser Pad
  if AutoBuyRJ.cachedPadCF and curRJ < targetRJ then
    setStatus("Tween->RJ Shop (" .. tostring(targetRJ - curRJ) .. " RJ)...")
    local newRJ, fr, sawBtn, diagBtn = AutoBuyRJ.attemptBuyAtPadCF(AutoBuyRJ.cachedPadCF, targetRJ, curRJ, itemEvent, statsEvent)
    if fr then latestStats = fr end
    curRJ = newRJ or curRJ
    if curRJ >= targetRJ then
      AutoBuyRJ.workingMethod = "pad"
      AutoBuyRJ.lastFailTime = 0
      setStatus("Bought " .. tostring(curRJ - startRJ) .. " RJ -> Blending!")
      return true, latestStats
    end
    if sawBtn then
      AutoBuyRJ.lastFailTime = os.time()
      AutoBuyRJ.dumpDebugOnce(lastReply, diagBtn)
      return (curRJ > startRJ), latestStats
    end
    AutoBuyRJ.cachedPadCF = nil
    savedState.rjPadPos = nil
    saveState()
  end

  -- Layer 3: Locate 15-Bee Zone Royal Jelly Dispenser Pad (max 3 candidates)
  local targets = AutoBuyRJ.getPrecisionRJTargets()
  local lastBtn = "Hidden"
  for i = 1, math.min(#targets, 3) do
    local t = targets[i]
    setStatus("Tween->RJ Pad (" .. tostring(t.name) .. ")...")
    local newRJ, fr, sawBtn, diagBtn = AutoBuyRJ.attemptBuyAtPadCF(t.cf, targetRJ, curRJ, itemEvent, statsEvent)
    if fr then latestStats = fr end
    curRJ = newRJ or curRJ
    if diagBtn ~= "Hidden" then lastBtn = diagBtn end

    if sawBtn then
      AutoBuyRJ.workingMethod = "pad"
      AutoBuyRJ.cachedPadCF = t.cf
      AutoBuyRJ.cachedModelName = t.name
      savedState.rjPadPos = { x = t.cf.Position.X, y = t.cf.Position.Y, z = t.cf.Position.Z }
      savedState.rjModelName = t.name
      saveState()

      if curRJ >= targetRJ then
        AutoBuyRJ.lastFailTime = 0
        setStatus("Bought " .. tostring(curRJ - startRJ) .. " RJ -> Blending!")
        return true, latestStats
      else
        AutoBuyRJ.lastFailTime = os.time()
        AutoBuyRJ.dumpDebugOnce(lastReply, diagBtn)
        return (curRJ > startRJ), latestStats
      end
    end
  end

  AutoBuyRJ.lastFailTime = os.time()
  AutoBuyRJ.dumpDebugOnce(lastReply, lastBtn)
  return (curRJ > startRJ), latestStats
end

AutoBuyRJ.planAndBuyExact = true

-- Safe BSS Basic Egg cost floors (100% Pure Remote auto-buys the exact second Honey is enough; caps at 10,000,000 Honey at 25+ bees!)
local BASIC_EGG_COSTS_BY_BEES = {
  [0] = 1000, [1] = 1000, [2] = 1000, [3] = 1500,
  [4] = 2000, [5] = 3500, [6] = 5500, [7] = 8500,
  [8] = 13000, [9] = 20000, [10] = 30000, [11] = 45000,
  [12] = 70000, [13] = 110000, [14] = 170000, [15] = 260000,
  [16] = 400000, [17] = 600000, [18] = 900000, [19] = 1400000,
  [20] = 2100000, [21] = 3200000, [22] = 4800000, [23] = 7000000,
  [24] = 9000000,
}

function EggShopState.setDynamicCost(val)
  local v = tonumber(val) or 0
  EggShopState.dynamicCost = v
  EggShopState.dynamicCostSetAt = (v > 0) and os.time() or 0
end

function EggShopState.getMinCost(filledBees)
  local b = math.floor(tonumber(filledBees) or 0)
  local now = os.time()
  -- Auto-reset dynamicCost whenever bee count changes OR after 90s (prevents transient lag from locking egg floor high!)
  if EggShopState.dynamicCostBees ~= b then
    EggShopState.dynamicCostBees = b
    EggShopState.dynamicCost = 0
    EggShopState.dynamicCostSetAt = 0
    EggShopState.failCount = 0
  elseif (EggShopState.dynamicCost or 0) > 0 and (EggShopState.dynamicCostSetAt or 0) > 0 and (now - EggShopState.dynamicCostSetAt) >= 90 then
    EggShopState.dynamicCost = 0
    EggShopState.dynamicCostSetAt = 0
  end
  -- 25+ bees (buying 26th+ bee): Basic Egg is ALWAYS 10,000,000 Honey (exact BSS cap!)
  local baseCost = (b >= 25) and 10000000 or (BASIC_EGG_COSTS_BY_BEES[b] or 1000)
  return math.min(10000000, math.max(baseCost, EggShopState.dynamicCost or 0))
end

function EggShopState.findOpenEggShopFrame()
  local pg = LocalPlayer:FindFirstChild("PlayerGui")
  if not pg then return nil end

  local sg = pg:FindFirstChild("ScreenGui")
  if sg and sg.Enabled ~= false then
    for _, name in ipairs({ "Shop", "ShopFrame", "Shops", "ShopGui" }) do
      local f = sg:FindFirstChild(name)
      if f and isGuiOnScreen(f, 90, 70) then
        for _, d in ipairs(f:GetDescendants()) do
          if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 14, 14) then
            return f
          end
        end
      end
    end
  end

  for _, screen in ipairs(pg:GetChildren()) do
    if screen:IsA("ScreenGui") and screen.Enabled ~= false and screen.Name ~= "CustomProgHUD" then
      for _, child in ipairs(screen:GetChildren()) do
        if child:IsA("GuiObject") and child.Name ~= "ActivateButton" and isGuiOnScreen(child, 90, 70) then
          local hasEgg = false
          local hasBtn = false
          for _, d in ipairs(child:GetDescendants()) do
            if d:IsA("TextLabel") and isGuiOnScreen(d, 10, 8) then
              if string.find(normStr(d.Text), "basicegg", 1, true) then hasEgg = true end
            elseif (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 14, 14) then
              hasBtn = true
            end
            if hasEgg and hasBtn then return child end
          end
        end
      end
    end
  end
  return nil
end

function EggShopState.isShowingBasicEgg(shopFrame)
  if not shopFrame then return false end
  for _, d in ipairs(shopFrame:GetDescendants()) do
    if d:IsA("TextLabel") and isGuiOnScreen(d, 10, 8) then
      local nt = normStr(d.Text)
      if (nt == "basicegg" or (string.find(nt, "basicegg", 1, true) and #nt <= 18))
        and not isOtherEggType(nt)
        and not string.find(nt, "shop", 1, true) then
        return true
      end
    end
  end
  return false
end

local function hatchOneBasicEggAtHive(hive, hatchEvent, emptyCell, beforeBees)
  if not (CONFIG.AUTO_HATCH_EGG and emptyCell and hatchEvent) then return false end

  local okHatch = runAtHive(hive, "Tween->Hive Hatch #" .. tostring(beforeBees + 1) .. "...", function()
    pcall(callRemote, hatchEvent, emptyCell.x, emptyCell.y, "Basic", 1, false)
    task.wait(1.4)
    local _, _, afterBees = getHiveData()
    if afterBees > beforeBees then return true end

    pcall(callRemote, hatchEvent, emptyCell.x, emptyCell.y, "Basic")
    task.wait(1.4)
    local _, _, afterBees2 = getHiveData()
    return afterBees2 > beforeBees
  end)

  if not okHatch then
    local cKey = tostring(emptyCell.x) .. "," .. tostring(emptyCell.y)
    invalidEmptyCells[cKey] = os.time() + 120
  end
  return okHatch
end

local function didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney)
  local ok, fresh = pcall(function() return statsEvent:InvokeServer() end)
  local newEggs = ok and getBasicEggCount(fresh and fresh.Eggs) or beforeEggs
  local newHoney = getCoreStats(ok and fresh or nil)
  if newEggs > beforeEggs then return true end
  if newHoney <= (beforeHoney - 900) and newEggs > 0 then return true end
  return false
end

local function buildEggPayloadList()
  if workingEggPayload then return { workingEggPayload } end
  -- EXACT LIVE-CAPTURED BSS BASIC EGG PAYLOADS ONLY (zero 14-payload spam!)
  return {
    { Type = "Basic", Amount = 1, Category = "Eggs" },
    { Mute = true, Type = "Basic", Amount = 1, Category = "Eggs" },
  }
end

local function tryEggRemotes(itemEvent, toyEvent, statsEvent, beforeEggs, beforeHoney)
  local lastReply = ""
  local sawNotEnough = false
  local needPadFallback = false

  for _, payload in ipairs(buildEggPayloadList()) do
    local okCall, res = pcall(function()
      return itemEvent:InvokeServer("Purchase", payload)
    end)
    if okCall and res ~= nil then
      lastReply = tostring(res)
      local lr = string.lower(lastReply)
      if string.find(lr, "not enough", 1, true) or string.find(lr, "afford", 1, true) or string.find(lr, "honey", 1, true) then
        sawNotEnough = true
        local digits = string.gsub(lastReply, "[^%d]", "")
        local val = tonumber(digits)
        if val and val > beforeHoney and val <= 10000000 then
          EggShopState.setDynamicCost(val)
        else
          EggShopState.setDynamicCost(math.min(10000000, math.max(EggShopState.dynamicCost or 0, math.floor(beforeHoney * 1.15))))
        end
        break
      elseif string.find(lr, "far", 1, true) or string.find(lr, "near", 1, true) or string.find(lr, "range", 1, true) or string.find(lr, "shop", 1, true) then
        needPadFallback = true
      end
    end
    task.wait(0.28)

    if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then
      workingEggPayload = payload
      return true, "ok", false, false
    end
  end

  if sawNotEnough then
    return false, lastReply, true, false
  end

  return false, lastReply, false, needPadFallback
end

-- Live upvalue payload extractor for Basic Egg Shop buy button
function EggShopState.extractAndTryLiveEggPayload(buyBtn, itemEvent, statsEvent, beforeEggs, beforeHoney)
  if not (buyBtn and itemEvent and getconnections) then return false, "" end
  local getUpv = (debug and debug.getupvalues) or getupvalues
  if not getUpv then return false, "" end

  local candidates = {}
  local seen = {}
  local function pushPayload(tbl)
    if type(tbl) ~= "table" then return end
    local cat = rawget(tbl, "Category") or rawget(tbl, "ItemCategory")
    local typ = rawget(tbl, "Type") or rawget(tbl, "ItemType") or rawget(tbl, "Name")
    if type(cat) == "string" and type(typ) == "string" then
      local nt = normStr(typ)
      if (nt == "basic" or string.find(nt, "basicegg", 1, true)) and not isOtherEggType(nt) then
        local k = cat .. "|" .. typ
        if not seen[k] then
          seen[k] = true
          table.insert(candidates, { Mute = true, Category = cat, Type = typ })
        end
      end
    end
  end

  local function scanTbl(tbl, depth, vis)
    if type(tbl) ~= "table" or depth > 3 or vis[tbl] then return end
    vis[tbl] = true
    pushPayload(tbl)
    local n = 0
    for _, v in pairs(tbl) do
      n = n + 1
      if n > 80 then break end
      if type(v) == "table" and depth < 3 then
        scanTbl(v, depth + 1, vis)
      end
    end
  end

  local vis = {}
  for _, sn in ipairs({ "MouseButton1Click", "MouseButton1Down", "Activated", "TouchTap", "InputBegan" }) do
    local okS, sig = pcall(function() return buyBtn[sn] end)
    if okS and sig then
      local okC, conns = pcall(getconnections, sig)
      if okC and type(conns) == "table" then
        for _, conn in ipairs(conns) do
          if conn.Function then
            local okU, upvs = pcall(getUpv, conn.Function)
            if okU and type(upvs) == "table" then
              for _, uv in pairs(upvs) do
                if type(uv) == "table" then scanTbl(uv, 0, vis) end
              end
            end
          end
        end
      end
    end
  end

  local lastRep = ""
  for _, payload in ipairs(candidates) do
    local okR, res = pcall(function() return itemEvent:InvokeServer("Purchase", payload) end)
    if okR and res ~= nil then lastRep = tostring(res) end
    task.wait(0.35)
    if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then
      workingEggPayload = payload
      return true, "ok"
    end
  end
  return false, lastRep
end

-- Opens BSS Basic Egg Shop UI from "Tap to Open Shop" on the pad, finds Basic Egg (18-step bidirectional scan), buys via 7-stage Cloud Phone pipeline, & closes Shop!
function EggShopState.openAndBuyBasicEgg(btn, itemEvent, statsEvent, beforeEggs, beforeHoney)
  local shopFrame = EggShopState.findOpenEggShopFrame()

  if not shopFrame then
    pressEKey()
    task.wait(0.5)
    shopFrame = EggShopState.findOpenEggShopFrame()
  end
  if not shopFrame then
    fireGuiSignalsOnce(btn)
    task.wait(0.5)
    shopFrame = EggShopState.findOpenEggShopFrame()
  end
  if not shopFrame then
    selectAndReturnClick(btn)
    task.wait(0.5)
    shopFrame = EggShopState.findOpenEggShopFrame()
  end
  if not shopFrame then
    tapGuiButtonScreen(btn, true)
    task.wait(0.6)
    shopFrame = EggShopState.findOpenEggShopFrame()
  end

  if not shopFrame then
    return false, false, "EggShopNotOpened"
  end

  local nextBtn, prevBtn = MTopShopUI.findShopArrowButtons(shopFrame)
  local usePrev = (prevBtn ~= nil)
  local flippedDir = false
  local stuckCount = 0
  local bought = false
  local notEnough = false
  local diag = "NoBasicEggItem"

  for stepIdx = 1, 18 do
    if not isGuiOnScreen(shopFrame, 80, 60) then
      diag = "ShopClosedEarly"
      break
    end

    if EggShopState.isShowingBasicEgg(shopFrame) then
      setStatus("Egg Shop -> Buying Basic Egg...")
      task.wait(0.5)

      local buyBtn, buyTxt = MTopShopUI.findShopPurchaseButton(shopFrame)
      local lbt = string.lower(buyTxt or "")

      if string.find(lbt, "cannot afford", 1, true)
        or string.find(lbt, "can't afford", 1, true)
        or string.find(lbt, "not enough", 1, true) then
        notEnough = true
        local parsedPrice = nil
        local bDigits = string.gsub(buyTxt or "", "[^%d]", "")
        local bVal = tonumber(bDigits)
        if bVal and bVal >= 1000 and bVal <= 10000000 then
          parsedPrice = bVal
        end
        if not parsedPrice then
          for _, d in ipairs(shopFrame:GetDescendants()) do
            if d:IsA("TextLabel") and isGuiOnScreen(d, 8, 6) then
              local raw = d.Text or ""
              if string.find(string.lower(raw), "honey", 1, true) then
                local digits = string.gsub(raw, "[^%d]", "")
                local val = tonumber(digits)
                if val and val >= 1000 and val <= 10000000 then
                  parsedPrice = val
                  break
                end
              end
            end
          end
        end
        if parsedPrice and parsedPrice > beforeHoney then
          EggShopState.setDynamicCost(parsedPrice)
          diag = "Need " .. fmtNum(parsedPrice)
        else
          EggShopState.setDynamicCost(math.min(10000000, math.max(EggShopState.dynamicCost or 0, math.floor(beforeHoney * 1.15))))
          diag = "NeedHoney(" .. string.sub(buyTxt, 1, 12) .. ")"
        end
      elseif buyBtn then
        local function checkBoughtOrConfirm()
          if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end
          if clickConfirmPurchaseButton(buyBtn) then
            task.wait(0.5)
            if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end
          end
          return false
        end

        local cxRaw, cyRaw = getGuiButtonCenter(buyBtn, false)
        local cxIn, cyIn = getGuiButtonCenter(buyBtn, true)

        -- Stage 1: Native Roblox C++ Selection + Return
        selectAndReturnClick(buyBtn)
        task.wait(0.5)
        if checkBoughtOrConfirm() then bought = true; diag = "ok" end

        -- Stage 2: MouseButton1Click (conn:Fire, then direct conn.Function)
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Click" }, false)
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Click" }, true)
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 3: Activated & TouchTap with mock InputObject/Touch args
        if not bought then
          local mockTouch = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.End, Position = Vector3.new(cxRaw or 0, cyRaw or 0, 0) }
          MTopShopUI.fireSignalList(buyBtn, { "Activated" }, false, { mockTouch, 1 })
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "TouchTap" }, false, { { Vector2.new(cxRaw or 0, cyRaw or 0) }, false })
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 4: MouseButton1Down->Up & InputBegan->Ended
        if not bought then
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Down" }, false)
          task.wait(0.06)
          MTopShopUI.fireSignalList(buyBtn, { "MouseButton1Up" }, false)
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought then
          local mBegin = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.Begin, Position = Vector3.new(cxRaw or 0, cyRaw or 0, 0) }
          local mEnd = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.End, Position = Vector3.new(cxRaw or 0, cyRaw or 0, 0) }
          MTopShopUI.fireSignalList(buyBtn, { "InputBegan" }, false, { mBegin })
          task.wait(0.06)
          MTopShopUI.fireSignalList(buyBtn, { "InputEnded" }, false, { mEnd })
          task.wait(0.45)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 5: Separated Android Touch (raw & inset) + clean Mouse click (repeatCount=0)
        if not bought and cxRaw and cyRaw then
          sendCleanTouchAt(cxRaw, cyRaw)
          task.wait(0.5)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought and cxIn and cyIn and cyIn ~= cyRaw then
          sendCleanTouchAt(cxIn, cyIn)
          task.wait(0.5)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end
        if not bought and cxIn and cyIn then
          sendCleanMouseClickAt(cxIn, cyIn)
          task.wait(0.5)
          if checkBoughtOrConfirm() then bought = true; diag = "ok" end
        end

        -- Stage 6: Live upvalue payload extraction
        if not bought then
          local okLive, repLive = EggShopState.extractAndTryLiveEggPayload(buyBtn, itemEvent, statsEvent, beforeEggs, beforeHoney)
          if okLive then
            bought = true; diag = "ok"
          elseif repLive and repLive ~= "" then
            diag = "EggLive:" .. string.sub(repLive, 1, 10)
          end
        end

        -- Stage 7: Parent/child wrapper button check
        if not bought then
          local altBtn = (buyBtn.Parent and (buyBtn.Parent:IsA("TextButton") or buyBtn.Parent:IsA("ImageButton")) and buyBtn.Parent)
            or buyBtn:FindFirstChildWhichIsA("TextButton", true)
            or buyBtn:FindFirstChildWhichIsA("ImageButton", true)
          if altBtn and altBtn ~= buyBtn then
            selectAndReturnClick(altBtn)
            task.wait(0.45)
            if checkBoughtOrConfirm() then
              bought = true; diag = "ok"
            else
              MTopShopUI.fireSignalList(altBtn, { "MouseButton1Click", "MouseButton1Down", "Activated", "TouchTap" }, false)
              task.wait(0.45)
              if checkBoughtOrConfirm() then bought = true; diag = "ok" end
            end
          end
        end

        if not bought and diag == "NoBasicEggItem" then
          diag = "EggBuyClick(" .. string.sub(buyTxt, 1, 10) .. ")"
        end
      else
        diag = "NoEggBuyBtn"
      end
      break
    end

    local curSig = MTopShopUI.getShopStateSignature(shopFrame)
    local arrow = usePrev and (prevBtn or nextBtn) or (nextBtn or prevBtn)
    if not arrow then break end

    fireGuiSignalsOnce(arrow)
    task.wait(0.28)
    if MTopShopUI.getShopStateSignature(shopFrame) == curSig then
      selectAndReturnClick(arrow)
      task.wait(0.28)
    end
    if MTopShopUI.getShopStateSignature(shopFrame) == curSig then
      tapGuiButtonScreen(arrow, true)
      task.wait(0.3)
    end

    if MTopShopUI.getShopStateSignature(shopFrame) == curSig then
      stuckCount = stuckCount + 1
      if stuckCount >= 2 then
        if not flippedDir and nextBtn and prevBtn then
          usePrev = not usePrev
          flippedDir = true
          stuckCount = 0
        else
          break
        end
      end
    else
      stuckCount = 0
    end
  end

  MTopShopUI.closeShop(shopFrame)
  return bought, notEnough, diag
end

local function attemptBuyAtEggPadCF(padCF, modelName, itemEvent, toyEvent, statsEvent, beforeEggs, beforeHoney)
  local sawBasicEggBtn = false
  local notEnoughHoney = false
  local diagBtn = ""
  local diagReply = ""

  local bought = tweenToAndHold(padCF, 0.85, function()
    local btn, btnText, vis = getActivateButtonInfo()
    diagBtn = vis and ((#btnText > 18) and string.sub(btnText, 1, 18) or btnText) or "Hidden"
    local lowerBtn = string.lower(btnText)
    local normBtn = normStr(btnText)

    -- Accept "Tap to Open Shop" OR direct "Purchase Basic Egg" button!
    local isOpenShop = (vis ~= false) and (
      string.find(lowerBtn, "open shop", 1, true) ~= nil
      or (string.find(lowerBtn, "shop", 1, true) ~= nil and string.find(lowerBtn, "open", 1, true) ~= nil)
    )
    local isDirectEggBtn = (vis ~= false) and (
      string.find(normBtn, "basicegg", 1, true)
      or (string.find(lowerBtn, "egg", 1, true)
        and (string.find(lowerBtn, "purchase", 1, true) or string.find(lowerBtn, "buy", 1, true))
        and not isOtherEggType(normBtn))
    )

    if isOpenShop then
      if itemEvent then
        pcall(function()
          itemEvent:InvokeServer("Purchase", { Type = "Basic", Amount = 1, Category = "Eggs" })
        end)
        task.wait(0.35)
        if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then
          sawBasicEggBtn = true
          diagReply = "ok"
          return true
        end
      end
      local okBuy, isShort, shopDiag = EggShopState.openAndBuyBasicEgg(btn, itemEvent, statsEvent, beforeEggs, beforeHoney)
      notEnoughHoney = isShort
      diagReply = shopDiag or ""
      -- NEVER cache this pad if the opened shop did NOT contain Basic Egg (e.g. Noob Shop)!
      if shopDiag ~= "NoBasicEggItem" then
        sawBasicEggBtn = true
      end
      return okBuy
    end

    if isDirectEggBtn then
      sawBasicEggBtn = true
      if string.find(lowerBtn, "not enough", 1, true) or string.find(lowerBtn, "afford", 1, true) then
        notEnoughHoney = true
        return false
      end

      pressEKey()
      task.wait(0.55)
      if clickConfirmPurchaseButton() then task.wait(0.55) end
      if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end

      fireGuiSignalsOnce(btn)
      task.wait(0.55)
      if clickConfirmPurchaseButton() then task.wait(0.55) end
      if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end

      selectAndReturnClick(btn)
      task.wait(0.55)
      if clickConfirmPurchaseButton() then task.wait(0.55) end
      if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end

      tapGuiButtonScreen(btn, true)
      task.wait(0.55)
      if clickConfirmPurchaseButton() then task.wait(0.55) end
      if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end

      if toyEvent and modelName then
        local cleanName = string.match(modelName, "^([^/~]+)") or modelName
        pcall(callRemote, toyEvent, cleanName)
        task.wait(0.6)
        if didBuyBasicEgg(statsEvent, beforeEggs, beforeHoney) then return true end
      end
    end

    return false
  end, 0.2)

  return bought, sawBasicEggBtn, notEnoughHoney, diagBtn, diagReply
end

local function buyBasicEggClean(itemEvent, toyEvent, statsEvent, beforeEggs, beforeHoney)
  introspectBSSForBasicEgg()

  -- 1. EXACT LIVE-CAPTURED Silent Remote ({Type="Basic", Amount=1, Category="Eggs"}) — ZERO movement!
  local lastRemReply = ""
  setStatus("Buying Basic Egg (Remote)...")
  local okRem, rep, sawNotEnough, needPad = tryEggRemotes(itemEvent, toyEvent, statsEvent, beforeEggs, beforeHoney)
  lastRemReply = rep or ""
  if okRem then
    return true, "ok", false
  end
  if sawNotEnough then
    return false, "Need " .. fmtNum(EggShopState.dynamicCost > 0 and EggShopState.dynamicCost or beforeHoney), true
  end
  -- Pure Remote Mode (default): NEVER tween to Basic Egg Shop Pad or open Shop UI!
  if not CONFIG.ALLOW_SHOP_PAD_FALLBACK then
    EggShopState.setDynamicCost(math.min(10000000, math.max(EggShopState.dynamicCost or 0, math.floor(beforeHoney * 1.12))))
    return false, "", true
  end
  if (not needPad) and EggShopState.failCount < 1 then
    EggShopState.setDynamicCost(math.min(10000000, math.max(EggShopState.dynamicCost or 0, math.floor(beforeHoney * 1.15))))
    return false, "", true
  end

  -- 2. Saved Basic Egg Shop pad (1-shot smooth Tween -> Open Shop -> Buy Basic Egg -> Leave Shop!)
  if cachedEggPadCF then
    setStatus("Tween->Basic Egg Shop...")
    local bought, sawBtn, isShort, diagBtn, diagReply = attemptBuyAtEggPadCF(
      cachedEggPadCF, cachedEggModelName, itemEvent, toyEvent, statsEvent, beforeEggs, beforeHoney
    )
    if bought then
      return true, "ok", false
    end
    if sawBtn then
      return false, (isShort and diagReply ~= "" and diagReply) or ("EggShop(" .. string.sub(diagReply ~= "" and diagReply or diagBtn, 1, 14) .. ")"), isShort
    end
    cachedEggPadCF = nil
    savedState.eggPadPos = nil
    saveState()
  end

  -- 3. Surgical Basic Egg red pad targets (starts with verified BasicEggPad!)
  local targets = getPrecisionBasicEggTargets()
  local lastBtn = "Hidden"
  local limit = math.min(#targets, 3)

  for i = 1, limit do
    local t = targets[i]
    setStatus("Tween->Egg Shop (" .. tostring(t.name) .. ")...")
    local bought, sawBtn, isShort, diagBtn, diagReply = attemptBuyAtEggPadCF(
      t.cf, t.name, itemEvent, toyEvent, statsEvent, beforeEggs, beforeHoney
    )
    if diagBtn ~= "Hidden" then lastBtn = diagBtn end
    if diagReply ~= "" then lastRemReply = diagReply end

    if sawBtn then
      cachedEggPadCF = t.cf
      cachedEggModelName = t.name
      savedState.eggPadPos = { x = t.cf.Position.X, y = t.cf.Position.Y, z = t.cf.Position.Z }
      savedState.eggModelName = t.name
      saveState()

      if bought then
        return true, "ok", false
      else
        if not isShort then dumpEggDebugOnce(lastRemReply, diagBtn) end
        return false, (isShort and diagReply ~= "" and diagReply) or ("EggShop(" .. string.sub(diagReply ~= "" and diagReply or diagBtn, 1, 14) .. ")"), isShort
      end
    end
  end

  dumpEggDebugOnce(lastRemReply, lastBtn)
  if lastRemReply ~= "" then
    return false, "R:" .. string.sub(lastRemReply, 1, 20), false
  end
  return false, "NoEggPad(B:" .. string.sub(lastBtn, 1, 12) .. ")", false
end

local function buyAndHatchOneBasicEgg(hive, itemEvent, toyEvent, hatchEvent, statsEvent, stats, emptyCell, filledBees, honey)
  if not emptyCell then return false end

  local basicEggs = getBasicEggCount(stats and stats.Eggs)
  if basicEggs > 0 then
    if hatchOneBasicEggAtHive(hive, hatchEvent, emptyCell, filledBees) then
      lastEggAttemptTime = 0
      EggShopState.failCount = 0
      EggShopState.setDynamicCost(0)
      lastEggDiag = ""
      return true
    end
    return false
  end

  -- Cost floor + live-learned Basic Egg price -> ZERO overnight fly-loops when saving up Honey!
  local minEggCost = EggShopState.getMinCost(filledBees)
  if honey < minEggCost then
    lastEggDiag = ""
    return false
  end

  -- Pure Remote Mode uses fast 12s silent check (0 movement!); pad fallback uses 60s/120s backoff
  local now = os.time()
  local cd = CONFIG.ALLOW_SHOP_PAD_FALLBACK and ((EggShopState.failCount >= 2) and 120 or 60) or 12
  if (now - lastEggAttemptTime) < cd then
    return false
  end
  lastEggAttemptTime = now

  local boughtEgg, diag, isShort = buyBasicEggClean(itemEvent, toyEvent, statsEvent, basicEggs, honey)

  if boughtEgg then
    lastEggAttemptTime = 0
    EggShopState.failCount = 0
    EggShopState.setDynamicCost(0)
    lastEggDiag = ""
    return hatchOneBasicEggAtHive(hive, hatchEvent, emptyCell, filledBees)
  else
    EggShopState.failCount = EggShopState.failCount + 1
    lastEggAttemptTime = os.time()
    lastEggDiag = isShort and "" or diag
    if diag ~= "" then
      setStatus("Egg: " .. diag)
    end
    return false
  end
end

-- ==========================================
-- SILVER / GOLD EGGS & EVENT BEE EGGS (TABBY -> COBALT -> FESTIVE)
-- 1. Empty Hive Slot priority: Event Bee Eggs -> Gold Egg -> Silver Egg (Diamond Eggs 100% PROTECTED!)
-- 2. Ticket Tent auto-buy strict order: Tabby (500T) -> Cobalt (250T) -> Festive (500T)
-- ==========================================
local eventBuyCooldown = {}
local specialHatchCooldown = {}

local function getTicketCount(eggs)
  if type(eggs) ~= "table" then return 0 end
  return math.max(tonumber(eggs.Ticket) or 0, tonumber(eggs.Tickets) or 0)
end

local function findOwnedEggKey(eggs, keyList)
  if type(eggs) ~= "table" then return nil, 0 end
  for _, k in ipairs(keyList) do
    local cnt = tonumber(eggs[k]) or 0
    if cnt > 0 then
      return k, cnt
    end
  end
  return nil, 0
end

-- Hatch any egg/jelly key into target cell (emptyCell OR non-gifted Basic cell) via Smooth Tween to Hive
local function hatchEggKeyAtHive(hive, hatchEvent, targetCell, eggKey, label, isReplacingBee)
  if not (targetCell and hatchEvent and eggKey) then return false end

  local _, _, beforeBees = getHiveData()
  local beforeType = (targetCell.cell and targetCell.cell:FindFirstChild("CellType") and targetCell.cell.CellType.Value) or "Empty"

  return runAtHive(hive, "Tween->Hive " .. label .. "...", function()
    pcall(callRemote, hatchEvent, targetCell.x, targetCell.y, eggKey, 1, false)
    task.wait(1.4)

    if isReplacingBee then
      local ct = targetCell.cell and targetCell.cell:FindFirstChild("CellType")
      if ct and ct.Value ~= beforeType then return true end
    else
      local _, _, afterBees = getHiveData()
      if afterBees > beforeBees then return true end
    end

    pcall(callRemote, hatchEvent, targetCell.x, targetCell.y, eggKey)
    task.wait(1.4)

    if isReplacingBee then
      local ct = targetCell.cell and targetCell.cell:FindFirstChild("CellType")
      return (ct and ct.Value ~= beforeType) or false
    else
      local _, _, afterBees2 = getHiveData()
      local ok2 = afterBees2 > beforeBees
      if not ok2 then
        local cKey = tostring(targetCell.x) .. "," .. tostring(targetCell.y)
        invalidEmptyCells[cKey] = os.time() + 120
      end
      return ok2
    end
  end)
end

local function buyEventBeeEgg(itemEvent, statsEvent, ev, beforeTickets)
  if not V48.isTicketBuyAllowed(ev and ev.id) then return false end
  local now = os.time()
  if (eventBuyCooldown[ev.id] or 0) > now then return false end

  setStatus("Buying " .. ev.display .. " Egg (" .. tostring(ev.ticketCost) .. "T)...")
  local _, beforeCount = nil, 0
  local ok0, st0 = pcall(function() return statsEvent:InvokeServer() end)
  if ok0 and type(st0) == "table" then
    _, beforeCount = findOwnedEggKey(st0.Eggs, ev.eggKeys)
  end

  local payloads = {}
  for _, t in ipairs(ev.buyTypes) do
    table.insert(payloads, { Category = "Eggs", Type = t, Amount = 1 })
  end
  for _, t in ipairs(ev.buyTypes) do
    table.insert(payloads, { Mute = true, Category = "Eggs", Type = t })
  end
  for _, t in ipairs(ev.buyTypes) do
    table.insert(payloads, { Mute = true, Category = "TicketTent", Type = t })
  end
  table.insert(payloads, { Mute = true, Category = "Event", Type = ev.id })

  for _, payload in ipairs(payloads) do
    local okEv, resEv = pcall(function() return itemEvent:InvokeServer("Purchase", payload) end)
    if okEv and type(resEv) == "string" then
      local lre = string.lower(resEv)
      if string.find(lre, "not enough", 1, true) or string.find(lre, "afford", 1, true)
        or string.find(lre, "already", 1, true) or string.find(lre, "owned", 1, true) then
        break
      end
    end
    task.wait(0.5)
    local okF, fresh = pcall(function() return statsEvent:InvokeServer() end)
    if okF and type(fresh) == "table" then
      local _, afterCount = findOwnedEggKey(fresh.Eggs, ev.eggKeys)
      local afterTickets = getTicketCount(fresh.Eggs)
      if afterCount > beforeCount or afterTickets <= (beforeTickets - ev.ticketCost) then
        eventBuyCooldown[ev.id] = nil
        setStatus("Bought " .. ev.display .. " Egg!")
        return true
      end
    end
  end

  eventBuyCooldown[ev.id] = now + 25
  return false
end

local function findNonGiftedBasicTarget(stats, basicCells)
  for _, bc in ipairs(basicCells) do
    local key = tostring(bc.x) .. "," .. tostring(bc.y)
    if not giftedBasicCache[key] then
      local verified, isGifted = verifyBasicCellGifted(stats, bc.x, bc.y, bc.cell)
      if verified and not isGifted then
        return bc
      end
    end
  end
  return nil
end

-- Priority:
-- 1) Hatch any owned Event Bee Egg in Tabby -> Cobalt -> Festive order (empty slot first, else non-gifted Basic)
-- 2) Buy next missing Event Bee Egg in strict Tabby -> Cobalt -> Festive order when Tickets are enough
-- 3) Hatch Gold Egg / Silver Egg into any empty hive slot (Diamond Eggs 100% untouched!)
local function handleEventAndSpecialEggs(hive, itemEvent, hatchEvent, statsEvent, stats, emptyCell, basicCells, presentBees)
  if not (hatchEvent and type(stats) == "table") then return false end
  local eggs = stats.Eggs or {}
  local now = os.time()

  -- A. EVENT BEE EGGS (Tabby -> Cobalt -> Festive)
  if CONFIG.AUTO_EVENT_BEES then
    -- A1. Kung may Event Bee Egg na sa bag (at wala pa sa hive), i-hatch agad sa empty slot (or non-gifted Basic if full)
    for _, ev in ipairs(EVENT_BEE_ORDER) do
      if not presentBees[ev.id] then
        local ownedKey = findOwnedEggKey(eggs, ev.eggKeys)
        if ownedKey and (specialHatchCooldown[ev.id] or 0) <= now then
          local targetCell = emptyCell
          local replacing = false
          if not targetCell and CONFIG.EVENT_REPLACE_BASIC then
            targetCell = findNonGiftedBasicTarget(stats, basicCells)
            replacing = (targetCell ~= nil)
          end
          if targetCell then
            if hatchEggKeyAtHive(hive, hatchEvent, targetCell, ownedKey, ev.display, replacing) then
              setStatus("Hatched " .. ev.display .. "!")
              return true
            else
              specialHatchCooldown[ev.id] = now + 20
            end
          end
        end
      end
    end

    -- A2. Strict Ticket Tent Buy Order: Tabby (500T) -> Cobalt (250T) -> Festive (500T)
    local tickets = getTicketCount(eggs)
    for _, ev in ipairs(EVENT_BEE_ORDER) do
      local ownedKey = findOwnedEggKey(eggs, ev.eggKeys)
      local alreadyHas = presentBees[ev.id] or (ownedKey ~= nil)
      if not alreadyHas then
        if tickets >= ev.ticketCost then
          if buyEventBeeEgg(itemEvent, statsEvent, ev, tickets) then
            return true -- Next cycle will immediately hatch it at the hive!
          end
        end
        -- Strict order: hintayin munang mabili ito bago ang kasunod na Event Bee
        break
      end
    end
  end

  -- B. SILVER & GOLD EGGS (ONLY into Empty Hive Slots — NEVER overwrites bees, NEVER touches Diamond Eggs!)
  if CONFIG.AUTO_HATCH_SILVER_GOLD and emptyCell then
    for _, sp in ipairs(SPECIAL_EMPTY_SLOT_EGGS) do
      local ownedKey = findOwnedEggKey(eggs, sp.keys)
      if ownedKey and (specialHatchCooldown[sp.label] or 0) <= now then
        if hatchEggKeyAtHive(hive, hatchEvent, emptyCell, ownedKey, sp.label, false) then
          setStatus("Hatched " .. sp.label .. "!")
          return true
        else
          specialHatchCooldown[sp.label] = now + 20
        end
      end
    end
  end

  return false
end

-- Auto-RJ sa NON-GIFTED Basic Bee SA SARILI MONG HIVE (Gifted Basic = AS IS!)
local function isStillBasicCell(cell)
  local ct = cell and cell:FindFirstChild("CellType")
  if not ct then return false end
  local n = normStr(ct.Value)
  return (n == "basic" or n == "basicbee" or string.find(n, "basic", 1, true) ~= nil)
end

local function waitForCellToLeaveBasic(cell, maxWait)
  local t0 = os.clock()
  while (os.clock() - t0) < (maxWait or 1.8) do
    if not isStillBasicCell(cell) then
      return true
    end
    task.wait(0.2)
  end
  return not isStillBasicCell(cell)
end

local function getBagRoyalJellyCount(stats)
  local best = 0
  local function scanEggs(eggs)
    if type(eggs) ~= "table" then return end
    local c1 = tonumber(eggs.RoyalJelly) or 0
    local c2 = tonumber(eggs["Royal Jelly"]) or 0
    if c1 > best then best = c1 end
    if c2 > best then best = c2 end
    if best == 0 then
      for k, v in pairs(eggs) do
        if normStr(k) == "royaljelly" then
          local n = tonumber(v) or 0
          if n > best then best = n end
        end
      end
    end
  end
  if type(stats) == "table" then
    scanEggs(stats.Eggs)
    if best == 0 then
      for _, sub in pairs(stats) do
        if type(sub) == "table" and (sub.RoyalJelly ~= nil or sub["Royal Jelly"] ~= nil) then
          scanEggs(sub)
        end
      end
    end
  end
  if best == 0 then
    local cs = getClientCacheStats()
    if cs then scanEggs(cs.Eggs) end
  end
  return best
end

local function autoRJBasicBees(hive, hatchEvent, statsEvent, stats, basicCells)
  if not (CONFIG.AUTO_RJ_BASIC_BEES and #basicCells > 0) then return false end
  if not hatchEvent then
    EggShopState.lastRJDiag = "RJ?:NoHatchEvent"
    EggShopState.lastRJTime = os.time()
    return false
  end

  local rjCount = getBagRoyalJellyCount(stats)
  local usableRJ = rjCount - (CONFIG.RJ_KEEP_RESERVE or 0)
  if usableRJ <= 0 then return false end

  local now = os.time()
  local targets = {}
  for _, bc in ipairs(basicCells) do
    local key = tostring(bc.x) .. "," .. tostring(bc.y)
    if not giftedBasicCache[key] and ((rjFailCooldown[key] or 0) <= now) then
      local verified, isGifted = verifyBasicCellGifted(stats, bc.x, bc.y, bc.cell, hatchEvent)
      if verified and not isGifted then
        table.insert(targets, bc)
        if #targets >= usableRJ or #targets >= 6 then break end
      end
    end
  end

  if #targets == 0 then return false end

  local changedCount = 0
  local lastErr = ""
  local firstKey = tostring(targets[1].x) .. "," .. tostring(targets[1].y)

  runAtHive(hive, "Tween->Hive RJ (" .. tostring(#targets) .. " Basic)...", function()
    local curRJ = rjCount
    local function didSpendRJ()
      if not statsEvent then return false end
      local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
      if okF and type(fr) == "table" then
        local nowRJ = getBagRoyalJellyCount(fr)
        if nowRJ < curRJ then
          curRJ = nowRJ
          return true
        end
      end
      return false
    end

    for _, bc in ipairs(targets) do
      if isStillBasicCell(bc.cell) then
        local key = tostring(bc.x) .. "," .. tostring(bc.y)
        local okCell = false
        setStatus("Using RJ on Basic (" .. key .. ")...")

        -- Variant 1: Standard BSS Royal Jelly remote (autoJelly = false -> uses ONLY 1 RJ!)
        local ok1, r1 = pcall(callRemote, hatchEvent, bc.x, bc.y, "RoyalJelly", 1, false)
        if not ok1 then lastErr = tostring(r1) elseif r1 ~= nil then lastErr = tostring(r1) end
        if waitForCellToLeaveBasic(bc.cell, 1.8) or didSpendRJ() then okCell = true end

        -- Variant 2: 4-arg signature (x, y, "RoyalJelly", 1)
        if not okCell then
          local ok2, r2 = pcall(callRemote, hatchEvent, bc.x, bc.y, "RoyalJelly", 1)
          if not ok2 then lastErr = tostring(r2) elseif r2 ~= nil then lastErr = tostring(r2) end
          if waitForCellToLeaveBasic(bc.cell, 1.5) or didSpendRJ() then okCell = true end
        end

        -- Variant 3: 3-arg signature (x, y, "RoyalJelly")
        if not okCell then
          local ok3, r3 = pcall(callRemote, hatchEvent, bc.x, bc.y, "RoyalJelly")
          if not ok3 then lastErr = tostring(r3) elseif r3 ~= nil then lastErr = tostring(r3) end
          if waitForCellToLeaveBasic(bc.cell, 1.5) or didSpendRJ() then okCell = true end
        end

        -- Variant 4: Spaced key ("Royal Jelly", 1, false)
        if not okCell then
          local ok4, r4 = pcall(callRemote, hatchEvent, bc.x, bc.y, "Royal Jelly", 1, false)
          if not ok4 then lastErr = tostring(r4) elseif r4 ~= nil then lastErr = tostring(r4) end
          if waitForCellToLeaveBasic(bc.cell, 1.5) or didSpendRJ() then okCell = true end
        end

        if okCell then
          changedCount = changedCount + 1
          local ct = bc.cell and bc.cell:FindFirstChild("CellType")
          setStatus("RJ Success -> " .. tostring(ct and ct.Value or "New Bee") .. "!")
          task.wait(0.25)
        else
          rjFailCooldown[key] = os.time() + 25
          dumpRJDebugOnce(stats, bc.x, bc.y, bc.cell, "RemoteNoChange:" .. tostring(lastErr), hatchEvent)
        end
      end
    end
    return changedCount > 0
  end)

  if changedCount > 0 then
    EggShopState.lastRJDiag = ""
    EggShopState.lastRJTime = 0
    return true
  else
    EggShopState.lastRJDiag = "RJFail(" .. firstKey .. "):" .. string.sub(lastErr ~= "" and lastErr or "NoChg", 1, 12)
    EggShopState.lastRJTime = os.time()
    setStatus(EggShopState.lastRJDiag)
    return false
  end
end

-- PURE TWEEN First-Egg Convert Stuck Recovery (WALANG RESTART/RESPAWN)
local function handleFirstEggConvertStuck(hive, hiveCmd, filledBees, pollen, capacity)
  if not CONFIG.FIX_FIRST_EGG_STUCK then return false end
  if filledBees == 0 or filledBees > 5 then
    fullPollenStart = 0
    lastFullPollenVal = -1
    return false
  end

  local isFull = (capacity > 0) and (pollen >= capacity * 0.98)
  if not isFull then
    fullPollenStart = 0
    lastFullPollenVal = -1
    return false
  end

  local now = os.time()
  if fullPollenStart == 0 or pollen < lastFullPollenVal then
    fullPollenStart = now
    lastFullPollenVal = pollen
    return false
  end

  local stuckSec = now - fullPollenStart
  if stuckSec < 12 then return false end

  local btn, btnText, btnVis = getActivateButtonInfo()
  local lowerBtn = string.lower(btnText)
  if btnVis and string.find(lowerBtn, "stop", 1, true) then
    return false -- Nagko-convert na!
  end

  local char = LocalPlayer.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  local hiveCF = getHiveCFrame(hive)
  if root and hiveCF and (root.Position - hiveCF.Position).Magnitude > 40 then
    return false
  end

  if stuckSec >= 24 and (now - lastTweenRefresh >= 20) then
    lastTweenRefresh = now
    setStatus("Tween Hive Refresh (Convert)...")
    tweenRefreshHivePad(hive, hiveCmd)
    return true
  end

  if hiveCmd and (now - lastToggleFire >= 12) then
    lastToggleFire = now
    runAtHive(hive, "Tween->Hive Convert...", function()
      local b2, t2 = getActivateButtonInfo()
      if b2 and string.find(string.lower(t2), "make honey", 1, true) then
        clickActivateButton(b2, false)
      end
      pcall(callRemote, hiveCmd, "ToggleHoneyMaking")
      return true
    end)
    return true
  end

  return false
end

-- ==========================================
-- AUTO-FIELD SYNC WITH ATLAS v1.0 (LIVE MEMORY + SAVED JSON)
-- Kapag nag-hit ng 5 / 10 / 15 / 35 Bees, kusa nang ia-update ang Atlas field1 & best fields!
-- ==========================================
local atlasLiveCache = {
  autofarm  = {},
  autoquest = {},
  rbc       = {},
  combat    = {},
  collect   = {},
  planters  = {},
  locked    = false,
  lastScan  = 0,
}
local lastSyncedFieldTier = -1
local lastJsonSyncedTier  = -1

local function getFieldTierForBees(beeCount)
  local chosen = FIELD_TIERS[1]
  for _, tier in ipairs(FIELD_TIERS) do
    if beeCount >= tier.minBees then
      chosen = tier
    end
  end
  return chosen
end

local function scanAtlasLiveTables()
  if atlasLiveCache.locked then
    return true
  end

  local now = os.time()
  if (now - atlasLiveCache.lastScan) < 60 then
    return (#atlasLiveCache.autofarm > 0 or #atlasLiveCache.autoquest > 0)
  end
  atlasLiveCache.lastScan = now

  local seen = {}
  local function pushUnique(arr, tbl)
    for _, existing in ipairs(arr) do
      if existing == tbl then return end
    end
    table.insert(arr, tbl)
  end

  local function inspectTable(t)
    if type(t) ~= "table" or seen[t] then return end
    seen[t] = true

    local okF, f1 = pcall(rawget, t, "field1")
    if okF and type(f1) == "string" then
      local okAd, ad = pcall(rawget, t, "autodig")
      local okSp, sp = pcall(rawget, t, "autosprinkler")
      local okPt, pt = pcall(rawget, t, "pattern")
      if okAd and ad ~= nil and okSp and sp ~= nil and okPt and type(pt) == "string" then
        pushUnique(atlasLiveCache.autofarm, t)
        return
      end
    end

    local okB, bf = pcall(rawget, t, "bestbluefield")
    if okB and type(bf) == "string" then
      local okR, rf = pcall(rawget, t, "bestredfield")
      local okW, wf = pcall(rawget, t, "bestwhitefield")
      if okR and type(rf) == "string" and okW and type(wf) == "string" then
        local okSb, sb = pcall(rawget, t, "sciencebear")
        local okBm, bm = pcall(rawget, t, "bluemask")
        if okSb and sb ~= nil then
          pushUnique(atlasLiveCache.autoquest, t)
        elseif okBm and type(bm) == "string" then
          pushUnique(atlasLiveCache.rbc, t)
        end
        return
      end
    end

    if CONFIG.SYNC_ATLAS_ADVANCED then
      -- Atlas combat / mob / boss toggle table
      local okKb, kb = pcall(rawget, t, "kingbeetle")
      local okTb, tb = pcall(rawget, t, "tunnelbear")
      local okCc, cc = pcall(rawget, t, "coconutcrab")
      local okLb, lb = pcall(rawget, t, "ladybug")
      if (okKb and kb ~= nil and okTb and tb ~= nil) or (okCc and cc ~= nil and okLb and lb ~= nil) then
        pushUnique(atlasLiveCache.combat, t)
        return
      end

      -- Atlas dispenser / collect table
      local okWc, wc = pcall(rawget, t, "wealthclock")
      local okGd, gd = pcall(rawget, t, "gluedispenser")
      local okBd, bd = pcall(rawget, t, "blueberrydispenser")
      if (okWc and wc ~= nil) and ((okGd and gd ~= nil) or (okBd and bd ~= nil)) then
        pushUnique(atlasLiveCache.collect, t)
        return
      end

      -- Atlas planter config table
      local okP1, p1 = pcall(rawget, t, "planter1")
      local okPf1, pf1 = pcall(rawget, t, "planterfield1")
      if (okP1 and p1 ~= nil) or (okPf1 and pf1 ~= nil) then
        pushUnique(atlasLiveCache.planters, t)
      end
    end
  end

  -- 1. Bounded getgc(true) scan (capped at 25,000 tables + 60s retry cooldown; locked once autofarm + autoquest found!)
  if getgc then
    pcall(function()
      local checked = 0
      for _, obj in ipairs(getgc(true)) do
        if type(obj) == "table" then
          checked = checked + 1
          if checked > 25000 then break end
          inspectTable(obj)
        end
      end
    end)
  end

  -- 2. Check getgenv() / _G fallback (nil-safe table construction!)
  local roots = {}
  if getgenv then local g = getgenv(); if type(g) == "table" then table.insert(roots, g) end end
  if type(_G) == "table" then table.insert(roots, _G) end
  local subKeys = CONFIG.SYNC_ATLAS_ADVANCED
    and { "autofarm", "autoquest", "rbc", "combat", "mobs", "bosses", "collect", "dispensers", "planters", "planter" }
    or { "autofarm", "autoquest", "rbc" }
  for _, root in ipairs(roots) do
    if type(root) == "table" then
      pcall(function()
        for _, v in pairs(root) do
          if type(v) == "table" then
            inspectTable(v)
            for _, subKey in ipairs(subKeys) do
              local okSub, sub = pcall(rawget, v, subKey)
              if okSub and type(sub) == "table" then
                inspectTable(sub)
              end
            end
          end
        end
      end)
    end
  end

  if #atlasLiveCache.autofarm > 0 and #atlasLiveCache.autoquest > 0 then
    atlasLiveCache.locked = true
    return true
  end

  return (#atlasLiveCache.autofarm > 0 or #atlasLiveCache.autoquest > 0)
end

local function syncAtlasJsonFiles(tier, extraSync)
  if not (CONFIG.SYNC_ATLAS_JSON_FILE and listfiles and readfile and writefile) then
    return false
  end

  local updatedAny = false
  local checkedFiles = 0

  local function setIfKeyExists(tbl, keyList, val)
    if type(tbl) ~= "table" or val == nil then return false end
    local mod = false
    for _, k in ipairs(keyList) do
      local cur = tbl[k]
      if cur ~= nil and type(cur) == type(val) and cur ~= val then
        tbl[k] = val
        mod = true
      end
    end
    return mod
  end

  local function listSafe(dir)
    local okL, res = pcall(listfiles, dir)
    if okL and type(res) == "table" and #res > 0 then return res end
    if dir == "" then
      okL, res = pcall(listfiles)
      if okL and type(res) == "table" and #res > 0 then return res end
      okL, res = pcall(listfiles, ".")
      if okL and type(res) == "table" and #res > 0 then return res end
    end
    return nil
  end

  local function scanDir(dir, depth)
    if depth > 3 or checkedFiles >= 120 then return end
    local entries = listSafe(dir)
    if not entries then return end

    for _, path in ipairs(entries) do
      if checkedFiles >= 120 then break end
      local isDir = false
      if isfolder then
        local okD, dVal = pcall(isfolder, path)
        isDir = okD and dVal == true
      end
      if isDir then
        scanDir(path, depth + 1)
      elseif type(path) == "string" then
        local lowerPath = string.lower(path)
        if string.sub(lowerPath, -5) == ".json"
          and not string.find(lowerPath, "custom_prog_state", 1, true) then
          checkedFiles = checkedFiles + 1
          pcall(function()
            local raw = readfile(path)
            if type(raw) == "string"
              and string.find(raw, '"bestbluefield"', 1, true)
              and string.find(raw, '"field1"', 1, true)
              and string.find(raw, '"progblender"', 1, true) then
              local data = HttpService:JSONDecode(raw)
              if type(data) == "table" and type(data.autofarm) == "table" and type(data.autoquest) == "table" then
                local changed = false
                local targetField = (CONFIG.SYNC_ATLAS_ADVANCED and extraSync and type(extraSync.field1) == "string") and extraSync.field1 or tier.field1
                if type(data.autofarm.field1) == "string" and data.autofarm.field1 ~= targetField then
                  data.autofarm.field1 = targetField
                  changed = true
                end
                if type(data.autoquest.bestbluefield) == "string" and data.autoquest.bestbluefield ~= tier.blue then
                  data.autoquest.bestbluefield = tier.blue
                  changed = true
                end
                if type(data.autoquest.bestredfield) == "string" and data.autoquest.bestredfield ~= tier.red then
                  data.autoquest.bestredfield = tier.red
                  changed = true
                end
                if type(data.autoquest.bestwhitefield) == "string" and data.autoquest.bestwhitefield ~= tier.white then
                  data.autoquest.bestwhitefield = tier.white
                  changed = true
                end
                if type(data.rbc) == "table" then
                  if type(data.rbc.bestbluefield) == "string" and data.rbc.bestbluefield ~= tier.blue then data.rbc.bestbluefield = tier.blue; changed = true end
                  if type(data.rbc.bestredfield) == "string" and data.rbc.bestredfield ~= tier.red then data.rbc.bestredfield = tier.red; changed = true end
                  if type(data.rbc.bestwhitefield) == "string" and data.rbc.bestwhitefield ~= tier.white then data.rbc.bestwhitefield = tier.white; changed = true end
                end
                if CONFIG.SYNC_ATLAS_ADVANCED and extraSync then
                  if setIfKeyExists(data.autofarm, { "convertat", "convertpct", "convertpercent", "bagpercent" }, extraSync.convertPct) then changed = true end
                  if setIfKeyExists(data.autofarm, { "maxgather", "maxgathertime", "gathermins", "maxgathermin", "timeinfield" }, extraSync.maxGatherMin) then changed = true end
                  if extraSync.anchor and setIfKeyExists(data.autofarm, { "anchor", "fieldanchor", "startlocation", "driftcorner" }, extraSync.anchor) then changed = true end
                  if type(extraSync.quests) == "table" then
                    for qk, qv in pairs(extraSync.quests) do
                      local curQ = data.autoquest[qk]
                      if curQ ~= nil and type(curQ) == type(qv) and curQ ~= qv then
                        data.autoquest[qk] = qv
                        changed = true
                      end
                    end
                  end
                  if type(extraSync.toggles) == "table" then
                    for _, secName in ipairs({ "combat", "mobs", "bosses", "collect", "dispensers", "autofarm", "autoquest" }) do
                      local sec = data[secName]
                      if type(sec) == "table" then
                        for tk, tv in pairs(extraSync.toggles) do
                          local curT = sec[tk]
                          if curT ~= nil and type(curT) == type(tv) and curT ~= tv then
                            sec[tk] = tv
                            changed = true
                          end
                        end
                      end
                    end
                  end
                  if type(extraSync.planterSlots) == "table" then
                    local pSec = data.planters or data.planter
                    if type(pSec) == "table" then
                      for idx, ps in ipairs(extraSync.planterSlots) do
                        local pk = "planter" .. tostring(idx)
                        local fk = "planterfield" .. tostring(idx)
                        if pSec[pk] ~= nil and type(pSec[pk]) == type(ps.planter) and pSec[pk] ~= ps.planter then pSec[pk] = ps.planter; changed = true end
                        if pSec[fk] ~= nil and type(pSec[fk]) == type(ps.field) and pSec[fk] ~= ps.field then pSec[fk] = ps.field; changed = true end
                      end
                    end
                  end
                end
                if changed then
                  writefile(path, HttpService:JSONEncode(data))
                  updatedAny = true
                end
              end
            end
          end)
        end
      end
    end
  end

  scanDir("", 0)
  return updatedAny
end

local function syncAtlasFieldsForBees(filledBees, extraSync)
  if not CONFIG.AUTO_FIELD_UPGRADE then return end
  local tier = getFieldTierForBees(filledBees)
  if not tier then return end

  local function setLiveIfExists(tbl, keyList, val)
    if type(tbl) ~= "table" or val == nil then return false end
    local mod = false
    for _, k in ipairs(keyList) do
      local okG, cur = pcall(rawget, tbl, k)
      if okG and cur ~= nil and type(cur) == type(val) and cur ~= val then
        pcall(function() tbl[k] = val end)
        mod = true
      end
    end
    return mod
  end

  -- 1. Live Atlas memory update (default SYNC_ATLAS_ADVANCED=false -> ONLY the 4 proven string field keys!)
  local liveFound = scanAtlasLiveTables()
  local liveChanged = false
  local targetField = (CONFIG.SYNC_ATLAS_ADVANCED and extraSync and type(extraSync.field1) == "string") and extraSync.field1 or tier.field1
  if liveFound then
    for _, af in ipairs(atlasLiveCache.autofarm) do
      local okF1, curF1 = pcall(rawget, af, "field1")
      if okF1 and type(curF1) == "string" and curF1 ~= targetField then
        pcall(function() af.field1 = targetField end)
        liveChanged = true
      end
      if CONFIG.SYNC_ATLAS_ADVANCED and extraSync then
        if setLiveIfExists(af, { "convertat", "convertpct", "convertpercent", "bagpercent" }, extraSync.convertPct) then liveChanged = true end
        if setLiveIfExists(af, { "maxgather", "maxgathertime", "gathermins", "maxgathermin", "timeinfield" }, extraSync.maxGatherMin) then liveChanged = true end
        if extraSync.anchor and setLiveIfExists(af, { "anchor", "fieldanchor", "startlocation", "driftcorner" }, extraSync.anchor) then liveChanged = true end
      end
    end
    for _, aq in ipairs(atlasLiveCache.autoquest) do
      if setLiveIfExists(aq, { "bestbluefield" }, tier.blue) then liveChanged = true end
      if setLiveIfExists(aq, { "bestredfield" }, tier.red) then liveChanged = true end
      if setLiveIfExists(aq, { "bestwhitefield" }, tier.white) then liveChanged = true end
      if CONFIG.SYNC_ATLAS_ADVANCED and extraSync and type(extraSync.quests) == "table" then
        for qk, qv in pairs(extraSync.quests) do
          local okQ, curQ = pcall(rawget, aq, qk)
          if okQ and curQ ~= nil and type(curQ) == type(qv) and curQ ~= qv then
            pcall(function() aq[qk] = qv end)
            liveChanged = true
          end
        end
      end
    end
    for _, rbc in ipairs(atlasLiveCache.rbc) do
      setLiveIfExists(rbc, { "bestbluefield" }, tier.blue)
      setLiveIfExists(rbc, { "bestredfield" }, tier.red)
      setLiveIfExists(rbc, { "bestwhitefield" }, tier.white)
    end
    if CONFIG.SYNC_ATLAS_ADVANCED and extraSync then
      if type(extraSync.toggles) == "table" then
        for _, group in ipairs({ atlasLiveCache.combat, atlasLiveCache.collect, atlasLiveCache.autofarm }) do
          for _, tbl in ipairs(group) do
            for tk, tv in pairs(extraSync.toggles) do
              local okT, curT = pcall(rawget, tbl, tk)
              if okT and curT ~= nil and type(curT) == type(tv) and curT ~= tv then
                pcall(function() tbl[tk] = tv end)
                liveChanged = true
              end
            end
          end
        end
      end
      if type(extraSync.planterSlots) == "table" then
        for _, pTbl in ipairs(atlasLiveCache.planters) do
          for idx, ps in ipairs(extraSync.planterSlots) do
            setLiveIfExists(pTbl, { "planter" .. tostring(idx) }, ps.planter)
            setLiveIfExists(pTbl, { "planterfield" .. tostring(idx) }, ps.field)
          end
        end
      end
    end
  end

  -- 2. Saved Atlas JSON update (only syncs tier key when SYNC_ATLAS_ADVANCED=false -> zero unwanted JSON mutations!)
  local liveSig = (CONFIG.SYNC_ATLAS_ADVANCED and extraSync and extraSync.liveSig) or tostring(tier.minBees)
  local jsonSig = (CONFIG.SYNC_ATLAS_ADVANCED and extraSync and extraSync.jsonSig) or tostring(tier.minBees)
  local jsonChanged = false
  if lastJsonSyncedTier ~= tier.minBees or V48.state.lastJsonAtlasSig ~= jsonSig then
    lastJsonSyncedTier = tier.minBees
    V48.state.lastJsonAtlasSig = jsonSig
    jsonChanged = syncAtlasJsonFiles(tier, CONFIG.SYNC_ATLAS_ADVANCED and extraSync or nil)
  end

  if (liveChanged or jsonChanged) and (lastSyncedFieldTier ~= tier.minBees or V48.state.lastLiveAtlasSig ~= liveSig) then
    lastSyncedFieldTier = tier.minBees
    V48.state.lastLiveAtlasSig = liveSig
    setStatus("Atlas Sync -> " .. targetField .. " (" .. tostring(tier.minBees) .. "B+)")
  end
end

-- 1x-Per-Account Starter Codes (FIXED: detects BSS timestamp/number entries in ALL *code* tables + stops immediately if already redeemed!)
local function claimStarterCodesOnce(promoEvent, statsEvent)
  if savedState.codesClaimed or not (CONFIG.AUTO_CLAIM_CODES and promoEvent) then
    return
  end

  local redeemed = {}
  if type(savedState.redeemedCodes) == "table" then
    for k, v in pairs(savedState.redeemedCodes) do
      if v then redeemed[normStr(k)] = true end
    end
  end

  local function collectRedeemedTable(tbl, depth)
    if type(tbl) ~= "table" or depth > 2 then return end
    for k, v in pairs(tbl) do
      if type(k) == "string" and v ~= false and v ~= nil and v ~= 0 then
        redeemed[normStr(k)] = true
      end
      if type(v) == "string" then
        redeemed[normStr(v)] = true
      elseif type(v) == "table" and depth < 2 then
        collectRedeemedTable(v, depth + 1)
      end
    end
  end

  local ok, stats = pcall(function() return statsEvent:InvokeServer() end)
  if ok and type(stats) == "table" then
    -- Scan ALL stats subtables whose key contains "code" (catches Codes, PromoCodes, RedeemedCodes, UsedCodes — including Unix timestamps!)
    for statKey, tbl in pairs(stats) do
      if type(tbl) == "table" and string.find(string.lower(tostring(statKey)), "code", 1, true) then
        collectRedeemedTable(tbl, 0)
      end
    end
  end

  local toClaim = {}
  for _, code in ipairs(STARTER_CODES) do
    if not redeemed[normStr(code)] then
      table.insert(toClaim, code)
    end
  end

  if #toClaim > 0 then
    setStatus("Claiming " .. tostring(#toClaim) .. " Starter Codes...")
    local alreadyStreak = 0
    for _, code in ipairs(toClaim) do
      local okCall, res = pcall(callRemote, promoEvent, code)
      savedState.redeemedCodes[normStr(code)] = true

      if okCall and type(res) == "string" then
        local lr = string.lower(res)
        if string.find(lr, "already", 1, true) or string.find(lr, "used", 1, true) then
          alreadyStreak = alreadyStreak + 1
          -- Account already redeemed starter codes manually -> stop immediately so we don't spam!
          if alreadyStreak >= 2 then
            break
          end
        else
          alreadyStreak = 0
        end
      end
      task.wait(0.65)
    end
  end

  savedState.codesClaimed = true
  saveState()
end


-- ==========================================
-- v59 MODULES 2, 3, 5 & 6 CONTROLLERS (ZERO TOP-LEVEL LOCALS ADDED!)
-- ==========================================
function V48.cooldownReady(key, sec)
  local now = os.time()
  if (V48.state.cooldowns[key] or 0) > now then return false end
  V48.state.cooldowns[key] = now + (sec or 30)
  return true
end

-- v58 Bounded 1-time GC lookup (capped at 75,000 tables) for exact BSS Sprinkler { Category, Type } payloads (strictly skips Eggs!)
function V48.findSprinklerPayloads(itemName)
  if V48.state.sprinklerPayloads == nil then
    local map = {}
    local spKeywords = { "basicsprinkler", "silversoakers", "goldengushers", "diamonddrenchers", "supremesaturator", "thesupremesaturator" }
    if getgc then
      pcall(function()
        local checked = 0
        for _, obj in ipairs(getgc(true)) do
          if type(obj) == "table" then
            checked = checked + 1
            if checked > 75000 then break end
            local okC, cVal = pcall(rawget, obj, "Category")
            if okC and type(cVal) == "string" and normStr(cVal) ~= "eggs" then
              local okT, tVal = pcall(rawget, obj, "Type")
              local okN, nVal = pcall(rawget, obj, "Name")
              local okDN, dnVal = pcall(rawget, obj, "DisplayName")
              local hasAnyName = (okT and type(tVal) == "string") or (okN and type(nVal) == "string") or (okDN and type(dnVal) == "string")
              if hasAnyName then
                local probe = normStr(tostring(nVal or "") .. " " .. tostring(tVal or "") .. " " .. tostring(dnVal or "") .. " " .. tostring(cVal))
                local matchedKey = nil
                for _, kw in ipairs(spKeywords) do
                  if string.find(probe, kw, 1, true) then
                    matchedKey = kw
                    break
                  end
                end
                if matchedKey then
                  local realType = (okT and type(tVal) == "string" and tVal)
                    or (okN and type(nVal) == "string" and nVal)
                    or dnVal
                  map[matchedKey] = map[matchedKey] or {}
                  table.insert(map[matchedKey], { Category = cVal, Type = realType, Amount = 1 })
                  table.insert(map[matchedKey], { Mute = true, Category = cVal, Type = realType })
                end
              end
            end
          end
        end
      end)
    end
    V48.state.sprinklerPayloads = map
  end
  if type(itemName) ~= "string" then return nil end
  local nk = normStr(itemName)
  local direct = V48.state.sprinklerPayloads[nk]
  if direct then return direct end
  if nk == "thesupremesaturator" then
    return V48.state.sprinklerPayloads["supremesaturator"]
  end
  return nil
end

-- Early-Gear Soft Wax Reserve Formula (Blue Port-O-Hive 2 + Mondo Belt Bag 1 + Porcelain Port-O-Hive 3 = max 6 Soft Wax!)
function V48.getEarlySoftWaxNeeded(stats)
  local n = 0
  if not hasOwnedItem(stats, "Blue Port-O-Hive", "Container", "Container") then n = n + 2 end
  if not hasOwnedItem(stats, "Mondo Belt Bag", "Accessory", "Belt") then n = n + 1 end
  if not hasOwnedItem(stats, "Porcelain Port-O-Hive", "Container", "Container") then n = n + 3 end
  return n
end

-- Critical #3: Exact NextQueueHoneyCost (NO unbounded fallbackMidCost leak! Pre-SSA 40B+: 5B if unowned Diamond Mask & <38G, else 10B at >=38G or 2B at <38G; Post-SSA mat grinds: 0!)
function V48.computeNextQueueHoneyCost(stats, eggs, filledBees, totalSlots, emptyCell, hiveInfo, questInfo, hasPopStar)
  local hasDiamondMask  = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")
  local hasPetalBelt    = hasOwnedItem(stats, "Petal Belt", "Accessory", "Belt")
  local hasCocoCanister = hasOwnedItem(stats, "Coconut Canister", "Container", "Container")
  local hasCocoClogs    = hasOwnedItem(stats, "Coconut Clogs", "Accessory", "Boots")

  for _, step in ipairs(PROGRESSION) do
    local stepSkipped = false
    if step.optionalCobalt and CONFIG.SKIP_COBALT_FOR_DIAMOND then
      stepSkipped = true
    elseif step.type == "item" and step.needDiamondMask and (not hasDiamondMask) then
      stepSkipped = true
    elseif step.needViciousBeforeStinger and (not hiveInfo.hasVicious) then
      stepSkipped = true
    elseif step.needPetalBelt and (not hasPetalBelt) then
      stepSkipped = true
    elseif step.needCocoSet and not (hasCocoCanister and hasCocoClogs) then
      stepSkipped = true
    elseif step.minBuckoQuests and questInfo.buckoDone < step.minBuckoQuests then
      stepSkipped = true
    end

    if not stepSkipped then
      if step.type == "ssa_popstar" then
        local ssaDone = (CONFIG.ONE_ROLL_PER_STAR_AMULET and V48.state.hasAnySSA) or hasPopStar
        if (not ssaDone) and hasDiamondMask and hiveInfo.giftedTypesDiscovered >= (step.minGiftedTypes or 40) then
          return step.cost or 10000000000
        end
      elseif step.type == "item" then
        if not hasOwnedItem(stats, step.name, step.cat, step.slot) then
          local cost = step.cost or 0
          local missingMats = hasMissingMats(eggs, step.mats)
          local skipBlock = (step.nonBlockingOnMats == true and missingMats)
          if not skipBlock then
            return cost
          end
        end
      elseif step.type == "bees" then
        if filledBees < step.target and not (step.needPopStar and not hasPopStar) and not (step.needDiamondMask and not hasDiamondMask) then
          if (not emptyCell) and totalSlots < step.target then
            local nextS = totalSlots + 1
            return math.max(SLOT_MIN_COST[nextS] or 0, dynamicSlotCost[nextS] or 0)
          else
            return EggShopState.getMinCost(filledBees)
          end
        end
      end
    end
  end

  local ssaDoneTail = (CONFIG.ONE_ROLL_PER_STAR_AMULET and V48.state.hasAnySSA) or hasPopStar
  if filledBees >= 40 and not ssaDoneTail then
    local giftedDisc = hiveInfo.giftedTypesDiscovered or 0
    if not hasDiamondMask then
      return 5000000000
    end
    return (giftedDisc >= 38) and 10000000000 or 2000000000
  end
  return 0
end

-- Module 2.2 / 2.3: Active 3-Slot Planter Rotation & Nectar Condenser Auto-Vials
function V48.Planters.getNectarHours(stats, nectarName)
  local target = normStr(nectarName)
  local bestHours = 0
  local function parseVal(v)
    local n = tonumber(v)
    if not n or n <= 0 then return 0 end
    if n <= 1.01 then return n * 24
    elseif n > 48 then return n / 3600
    else return n end
  end
  local function scanContainer(tbl, depth)
    if type(tbl) ~= "table" or depth > 3 then return end
    for k, v in pairs(tbl) do
      local nk = normStr(k)
      if string.find(nk, target, 1, true) then
        if type(v) == "number" then
          local h = parseVal(v)
          if h > bestHours then bestHours = h end
        elseif type(v) == "table" then
          for _, fk in ipairs({ "Amount", "Time", "Duration", "Hours", "Percent", "Fill", "Value" }) do
            local h = parseVal(v[fk])
            if h > bestHours then bestHours = h end
          end
        end
      elseif type(v) == "table" and depth < 3 then
        if string.find(nk, "nectar", 1, true) or string.find(nk, "buff", 1, true) or string.find(nk, "pot", 1, true) then
          scanContainer(v, depth + 1)
        end
      end
    end
  end
  if type(stats) == "table" then scanContainer(stats, 0) end
  if bestHours == 0 then
    local cStats = getClientCacheStats()
    if type(cStats) == "table" then scanContainer(cStats, 0) end
  end
  return bestHours
end

-- Medium #2 & Minor #2: Gate Pine Tree Forest behind 15B+ AND only emit planters the bot actually owns!
function V48.Planters.getTargetRotation(stats, eggs, filledBees)
  local hasBubbleMask   = hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat")
  local hasPesticide    = hasOwnedItem(stats, "Pesticide Planter", "Planter")
  local comfortingVials = getItemCount(eggs, "ComfortingVial")
  local refreshingVials = getItemCount(eggs, "RefreshingVial")

  local earlyBlueField = (filledBees >= 15) and "Pine Tree Forest" or ((filledBees >= 5) and "Bamboo Field" or "Blue Flower Field")
  local desired
  if not hasBubbleMask then
    desired = {
      { planter = "Plastic Planter", field = earlyBlueField },
      { planter = "Candy Planter",   field = (filledBees >= 5) and "Spider Field" or "Sunflower Field" },
    }
  else
    local blueClayField = (filledBees >= 35 and comfortingVials >= 1 and refreshingVials < 3)
      and "Blue Flower Field" or earlyBlueField
    if filledBees >= 40 and hasPesticide then
      desired = {
        { planter = "Blue Clay Planter", field = blueClayField },
        { planter = "Tacky Planter",     field = "Sunflower Field" },
        { planter = "Pesticide Planter", field = "Spider Field" },
      }
    else
      desired = {
        { planter = "Blue Clay Planter", field = blueClayField },
        { planter = "Candy Planter",     field = "Spider Field" },
        { planter = "Tacky Planter",     field = "Sunflower Field" },
      }
    end
  end

  local ownedSlots = {}
  for _, slot in ipairs(desired) do
    if hasOwnedItem(stats, slot.planter, "Planter") then
      table.insert(ownedSlots, slot)
    end
  end
  return ownedSlots
end

-- Minor #1: Cleanly delegate Nectar Condenser execution to Atlas v1.0 (returns desired nectar flavor when >= 12h for Atlas sync & HUD!)
function V48.Planters.getDesiredNectarVial(stats, eggs, filledBees)
  if not CONFIG.AUTO_NECTAR_VIALS or filledBees < 35 then return nil end
  local hasDiamondMask  = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")
  local hasCocoCanister = hasOwnedItem(stats, "Coconut Canister", "Container", "Container")
  local hasCocoClogs    = hasOwnedItem(stats, "Coconut Clogs", "Accessory", "Boots")

  if (not hasDiamondMask) and getItemCount(eggs, "ComfortingVial") < 1 then
    if V48.Planters.getNectarHours(stats, "Comforting") >= 12 then
      return "Comforting"
    end
  elseif (not hasCocoCanister or not hasCocoClogs) and getItemCount(eggs, "RefreshingVial") < 3 then
    if V48.Planters.getNectarHours(stats, "Refreshing") >= 12 then
      return "Refreshing"
    end
  end
  return nil
end

-- Module 5: Full Hive Analyzer, Server Entry Name Reader, Protected Slot Classifier & Gifted Discovery Counter
function V48.Hive.normalizeBeeName(rawType)
  local s = tostring(rawType or "")
  s = string.gsub(s, "^%s*[Gg]ifted%s*", "")
  s = string.gsub(s, "%s*[Bb]ee$", "")
  s = string.match(s, "^%s*(.-)%s*$") or s
  return s
end

-- Critical #2/#3/#4 helper: Reads bee name from server entry FIRST (NEVER lets numeric Bond entry.B mask entry.T!), falls back to workspace cell
function V48.Hive.getEntryBeeName(sEntry, cell)
  if type(sEntry) == "string" and #sEntry > 0 then
    return V48.Hive.normalizeBeeName(sEntry)
  elseif type(sEntry) == "table" then
    local tVal = sEntry.T or sEntry.t or sEntry.Type or sEntry.type or sEntry.BeeType
      or sEntry.Bee or sEntry.bee or sEntry.CellType or sEntry.Name
    if type(tVal) == "string" and #tVal > 0 then
      return V48.Hive.normalizeBeeName(tVal)
    end
    if type(sEntry.B) == "string" and #sEntry.B > 0 then
      return V48.Hive.normalizeBeeName(sEntry.B)
    end
  end
  local ct = cell and cell:FindFirstChild("CellType")
  if ct and ct.Value ~= nil then
    return V48.Hive.normalizeBeeName(ct.Value)
  end
  return ""
end

function V48.Hive.readAnyStatsCell(stats, x, y, cellName)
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
  local c = grid[x] or grid[tostring(x)]
  if type(c) == "table" then
    local e = c[y] or c[tostring(y)]
    if type(e) == "table" or type(e) == "string" then return e end
  end
  local slotIdx = (y - 1) * 5 + x
  return (cellName and grid[cellName]) or grid["C" .. tostring(x) .. "," .. tostring(y)] or grid[slotIdx]
end

-- Critical #1: Separate seenNames and seenIds tables, return math.max(nameCount, idCount) — NEVER double-count!
function V48.Hive.countDiscoveredGiftedTypes(stats, activeUniqueGiftedSet)
  local seenNames = {}
  local seenIds   = {}
  if type(activeUniqueGiftedSet) == "table" then
    for k in pairs(activeUniqueGiftedSet) do
      local nk = normStr(V48.Hive.normalizeBeeName(k))
      if #nk > 0 then seenNames[nk] = true end
    end
  end

  local sources = {}
  if type(stats) == "table" then table.insert(sources, stats) end
  local cs = getClientCacheStats()
  if type(cs) == "table" then table.insert(sources, cs) end

  for _, srcTbl in ipairs(sources) do
    for statK, v in pairs(srcTbl) do
      if type(v) == "table" then
        local lk = string.lower(tostring(statK))
        -- STRICT: NEVER match Beesmas GiftBoxes / eggs / quests / boosts!
        if string.find(lk, "gifted", 1, true)
          and not string.find(lk, "box", 1, true)
          and not string.find(lk, "egg", 1, true)
          and not string.find(lk, "quest", 1, true)
          and not string.find(lk, "boost", 1, true)
          and not string.find(lk, "jelly", 1, true)
          and not string.find(lk, "treat", 1, true) then
          -- Medium #4: Detect sequential array of distinct bee IDs (1..#v) vs ID->count/bool map so {[1]=1,[2]=1,[3]=1} never collapses to 1!
          local numKeyCount = 0
          local hasNonSeqOrDupVal = false
          local valSeenLocal = {}
          for k, val in pairs(v) do
            if type(k) == "number" then
              numKeyCount = numKeyCount + 1
              if type(val) ~= "number" or val <= 0 then
                hasNonSeqOrDupVal = true
              elseif valSeenLocal[val] then
                hasNonSeqOrDupVal = true
              else
                valSeenLocal[val] = true
              end
            end
          end
          local isDistinctIdArray = (numKeyCount > 0) and (not hasNonSeqOrDupVal) and (#v == numKeyCount)
          if isDistinctIdArray then
            for idx = 1, numKeyCount do
              if v[idx] == nil then
                isDistinctIdArray = false
                break
              end
            end
          end

          for k, val in pairs(v) do
            if val == true or (type(val) == "number" and val > 0) then
              if type(k) == "string" then
                local nk = normStr(V48.Hive.normalizeBeeName(k))
                if #nk > 0 then seenNames[nk] = true end
              elseif type(k) == "number" then
                if isDistinctIdArray and type(val) == "number" then
                  seenIds[val] = true
                else
                  seenIds[k] = true
                end
              end
            elseif type(val) == "string" and #val > 0 then
              local nv = normStr(V48.Hive.normalizeBeeName(val))
              if #nv > 0 then seenNames[nv] = true end
            end
          end
        end
      end
    end
  end

  local numericCount = 0
  local function scanNumericGifted(tbl)
    if type(tbl) ~= "table" then return end
    for k, v in pairs(tbl) do
      if type(v) == "number" and v > 0 and v <= 60 then
        local nk = normStr(k)
        if string.find(nk, "giftedbees", 1, true)
          or string.find(nk, "giftedtypes", 1, true)
          or string.find(nk, "discoveredgifted", 1, true)
          or string.find(nk, "uniquegifted", 1, true) then
          if v > numericCount then numericCount = math.floor(v) end
        end
      end
    end
  end
  for _, srcTbl in ipairs(sources) do
    scanNumericGifted(srcTbl)
    if type(srcTbl.Totals) == "table" then
      scanNumericGifted(srcTbl.Totals)
    end
  end

  local nameCount, idCount = 0, 0
  for _ in pairs(seenNames) do nameCount = nameCount + 1 end
  for _ in pairs(seenIds) do idCount = idCount + 1 end
  local result = math.max(nameCount, idCount, numericCount)
  if V48.state.hasAnySSA or V48.state.hasPopStar then
    result = math.max(result, 40)
  end
  return result
end

function V48.Hive.analyzeHive(stats, hive, eggs)
  local info = {
    cells                      = {},
    byType                     = {},
    giftedCounts               = {},
    totalCounts                = {},
    activeGifted29Set          = {},
    activeGifted29Count        = 0,
    serverVerifiedGifted29Set  = {},
    serverVerifiedGifted29Count = 0,
    activeUniqueGiftedSet      = {},
    giftedTypesDiscovered      = 0,
    hasGiftedBasic             = false,
    hasVicious                 = false,
    hasGummy                   = false,
    viciousLevel               = 0,
    viciousCell                = nil,
  }
  if not hive then return info end
  local cellsFolder = hive:FindFirstChild("Cells")
  if not cellsFolder then return info end

  local starEggCount = getItemCount(eggs, "StarEgg")

  for _, cell in ipairs(cellsFolder:GetChildren()) do
    local ct = cell:FindFirstChild("CellType")
    if ct then
      local rawCt = tostring(ct.Value or "")
      if rawCt ~= "" and rawCt ~= "Empty" and rawCt ~= "Locked" and rawCt ~= "None" then
        local cx = cell:FindFirstChild("CellX")
        local cy = cell:FindFirstChild("CellY")
        local x = (cx and tonumber(cx.Value)) or tonumber(cell:GetAttribute("CellX"))
        local y = (cy and tonumber(cy.Value)) or tonumber(cell:GetAttribute("CellY"))
        if (not x or not y) then
          local sx, sy = string.match(cell.Name, "(%d+)[,_](%d+)")
          x, y = tonumber(sx), tonumber(sy)
        end
        if x and y then
          local sEntry = V48.Hive.readAnyStatsCell(stats, x, y, cell.Name)
          local beeName = V48.Hive.getEntryBeeName(sEntry, cell)
          if beeName == "" then beeName = V48.Hive.normalizeBeeName(rawCt) end

          local serverGifted = false
          local gifted = false
          local giftedCertain = false
          local level = 1
          local levelKnown = false

          if type(sEntry) == "table" or type(sEntry) == "string" then
            serverGifted = isEntryGifted(sEntry)
            gifted = serverGifted
            giftedCertain = true
            if type(sEntry) == "table" then
              local rawLvl = tonumber(sEntry.L or sEntry.Lvl or sEntry.Level)
              if rawLvl and rawLvl >= 1 then
                level = math.floor(rawLvl)
                levelKnown = true
              end
            end
          end
          local wsG, wsExpFalse = isWorkspaceCellGifted(cell)
          if wsG then
            gifted = true
            giftedCertain = true
          elseif wsExpFalse then
            giftedCertain = true
          end
          if beeName == "Basic" then
            local vOk, vG = verifyBasicCellGifted(stats, x, y, cell)
            if vOk then
              gifted = vG
              giftedCertain = true
            end
          end

          local rec = {
            x = x, y = y, cell = cell,
            beeType = beeName,
            gifted = gifted,
            serverGifted = serverGifted,
            giftedCertain = giftedCertain,
            level = level,
            levelKnown = levelKnown,
            protected = false,
          }
          table.insert(info.cells, rec)
          info.totalCounts[beeName] = (info.totalCounts[beeName] or 0) + 1
          info.byType[beeName] = info.byType[beeName] or {}
          table.insert(info.byType[beeName], rec)

          if gifted then
            info.giftedCounts[beeName] = (info.giftedCounts[beeName] or 0) + 1
            info.activeUniqueGiftedSet[beeName] = true
            if beeName == "Basic" then info.hasGiftedBasic = true end
            if V48.NON_MYTHIC_29_SET[beeName] and not info.activeGifted29Set[beeName] then
              info.activeGifted29Set[beeName] = true
              info.activeGifted29Count = info.activeGifted29Count + 1
            end
          end
          -- Medium #8: Server-verified 29/29 counter ONLY from server sEntry (NEVER workspace visuals!)
          if serverGifted and V48.NON_MYTHIC_29_SET[beeName] and not info.serverVerifiedGifted29Set[beeName] then
            info.serverVerifiedGifted29Set[beeName] = true
            info.serverVerifiedGifted29Count = info.serverVerifiedGifted29Count + 1
          end

          if beeName == "Vicious" then
            info.hasVicious = true
            if level > info.viciousLevel then
              info.viciousLevel = level
              info.viciousCell = rec
            elseif not info.viciousCell then
              info.viciousCell = rec
            end
          elseif beeName == "Gummy" then
            info.hasGummy = true
          end
        end
      end
    end
  end

  info.giftedTypesDiscovered = V48.Hive.countDiscoveredGiftedTypes(stats, info.activeUniqueGiftedSet)

  table.sort(info.cells, function(a, b)
    if a.y == b.y then return a.x < b.x end
    return a.y < b.y
  end)

  -- v59 Protect ONLY copy #1 (highest-level Gifted copy per beeType) & flag extra duplicate Gifteds (isDupGifted = true)
  local bestGiftedCopy = {}
  for _, rec in ipairs(info.cells) do
    if rec.gifted == true then
      local cur = bestGiftedCopy[rec.beeType]
      if (not cur) or (rec.level > cur.level) then
        bestGiftedCopy[rec.beeType] = rec
      end
    end
  end

  for _, rec in ipairs(info.cells) do
    rec.isDupGifted = false
    if V48.EVENT_BEES_SET[rec.beeType]
      or V48.MYTHIC_BEES_SET[rec.beeType]
      or (not rec.giftedCertain) then
      rec.protected = true
    elseif rec.beeType == "Basic" and rec.gifted then
      if bestGiftedCopy["Basic"] == rec then
        rec.protected = true
      else
        rec.protected = false
        rec.isDupGifted = true
      end
    elseif rec.gifted and V48.NON_MYTHIC_29_SET[rec.beeType] then
      if bestGiftedCopy[rec.beeType] == rec then
        if info.giftedTypesDiscovered < 40 or starEggCount > 0 then
          rec.protected = true
        end
      else
        -- Extra duplicate Gifted copy (#2, #3, #4...): NEVER protected, flagged for immediate re-roll!
        rec.protected = false
        rec.isDupGifted = true
      end
    end
  end

  return info
end

-- v56 Strict 1-Buy-Per-Tier Star Amulet Ladder Definitions (Bronze -> Silver -> Gold -> Diamond -> 1x Supreme, ZERO rerolls!)
V48.Hive.STAR_AMULET_TIERS = {
  { rank = 1, minGifted = 5,  minBees = 25, cost = 25000000,    key = "bronze",  needBluePortOHive = true,      label = "Bronze Star Amulet" },
  { rank = 2, minGifted = 10, minBees = 30, cost = 50000000,    key = "silver",  needPorcelainDipper = true,    label = "Silver Star Amulet" },
  { rank = 3, minGifted = 20, minBees = 35, cost = 250000000,   key = "gold",    needBubbleAndPorcelain = true, label = "Gold Star Amulet" },
  { rank = 4, minGifted = 30, minBees = 35, cost = 1000000000,  key = "diamond", needPorcelainHive = true,      label = "Diamond Star Amulet" },
  { rank = 5, minGifted = 40, minBees = 40, cost = 10000000000, key = "supreme", needDiamondMask = true,        label = "Supreme Star Amulet" },
}

-- Strictly matches ONLY targetKey AND explicitly rejects all other 4 Star Amulet tier keywords!
function V48.Hive.matchesOnlyStarTier(normTxt, targetKey)
  if type(normTxt) ~= "string" or #normTxt == 0 then return false end
  local tk = normStr(targetKey or "supreme")
  if not string.find(normTxt, tk, 1, true) then return false end
  for _, otherKey in ipairs({ "bronze", "silver", "gold", "diamond", "supreme" }) do
    if otherKey ~= tk and string.find(normTxt, otherKey, 1, true) then
      return false
    end
  end
  return true
end

-- Detects Star Amulet tier (1..5) from normalized text. ONLY popstar/starsaw/gummystar/scorchingstar are 100% SSA-exclusive (NEVER guidingstar/starshower!).
function V48.Hive.detectStarTierFromText(normTxt, allowBareTierWords)
  if type(normTxt) ~= "string" or #normTxt == 0 then return 0 end
  -- 100% SSA-exclusive passives
  if string.find(normTxt, "popstar", 1, true)
    or string.find(normTxt, "starsaw", 1, true)
    or string.find(normTxt, "gummystar", 1, true)
    or string.find(normTxt, "scorchingstar", 1, true) then
    return 5
  end
  local isStarCtx = allowBareTierWords
    or (normTxt == "ssa")
    or (string.find(normTxt, "star", 1, true) ~= nil)
    or (string.find(normTxt, "amulet", 1, true) ~= nil)
  if not isStarCtx then return 0 end
  if string.find(normTxt, "supreme", 1, true) or normTxt == "ssa" then return 5 end
  if string.find(normTxt, "diamond", 1, true) then return 4 end
  if string.find(normTxt, "gold", 1, true) then return 3 end
  if string.find(normTxt, "silver", 1, true) then return 2 end
  if string.find(normTxt, "bronze", 1, true) then return 1 end
  return 0
end

-- v56 Returns 4 values: hasSSA, hasAnySSA, currentTier (0..5), amuletStatsReadable
function V48.Hive.checkEquippedSSA(stats)
  local persistedTier = math.floor(tonumber(savedState.starAmuletTier) or 0)
  if savedState.hasAnySSA == true or savedState.hasPopStar == true then
    persistedTier = math.max(persistedTier, 5)
  end
  local amuletStatsReadable = (persistedTier > 0)
  local detectedTier = 0
  local hasPopStarBlue = (savedState.hasPopStar == true)

  if type(stats) == "table" then
    for k, v in pairs(stats) do
      if type(v) == "table" and string.find(string.lower(tostring(k)), "amulet", 1, true) then
        amuletStatsReadable = true
        break
      end
    end

    local function inspectStarEntry(starVal, keyName)
      local tier = V48.Hive.detectStarTierFromText(normStr(keyName), true)
      if type(starVal) == "string" then
        tier = math.max(tier, V48.Hive.detectStarTierFromText(normStr(starVal), true))
        return tier, false
      end
      if type(starVal) ~= "table" then return tier, false end

      local hasPop, hasBlue = false, false
      for _, tk in ipairs({ "Type", "Name", "Kind", "Rarity", "Title" }) do
        local rv = starVal[tk]
        if type(rv) == "string" and #rv > 0 then
          tier = math.max(tier, V48.Hive.detectStarTierFromText(normStr(rv), true))
        end
      end
      local tierNum = tonumber(starVal.Tier or starVal.Rank)
      if tierNum and tierNum == math.floor(tierNum) and tierNum >= 1 and tierNum <= 5 then
        tier = math.max(tier, tierNum)
      elseif tierNum and tierNum >= 6 and tierNum <= 10 then
        tier = math.max(tier, 5)
      end

      local function scanSingle(tbl, depth)
        if type(tbl) ~= "table" or depth > 4 then return end
        for k, v in pairs(tbl) do
          local nk = normStr(k)
          if type(v) == "string" then
            local nv = normStr(v)
            local isTitleField = (nk == "type" or nk == "name" or nk == "rarity" or nk == "tier" or nk == "title" or nk == "kind")
            tier = math.max(tier, V48.Hive.detectStarTierFromText(nv, isTitleField))
            if string.find(nv, "popstar", 1, true) then hasPop = true end
            if string.find(nv, "bluepollen", 1, true) then hasBlue = true end
          elseif type(v) == "number" and v > 0 then
            if string.find(nk, "bluepollen", 1, true) then hasBlue = true end
            if string.find(nk, "popstar", 1, true) then hasPop = true; tier = math.max(tier, 5) end
            if string.find(nk, "starsaw", 1, true) or string.find(nk, "gummystar", 1, true) or string.find(nk, "scorchingstar", 1, true) then
              tier = math.max(tier, 5)
            end
          elseif type(v) == "boolean" and v == true then
            if string.find(nk, "popstar", 1, true) then hasPop = true; tier = math.max(tier, 5) end
            if string.find(nk, "bluepollen", 1, true) then hasBlue = true end
            if string.find(nk, "starsaw", 1, true) or string.find(nk, "gummystar", 1, true) or string.find(nk, "scorchingstar", 1, true) then
              tier = math.max(tier, 5)
            end
          elseif type(v) == "table" and depth < 4 then
            scanSingle(v, depth + 1)
          end
        end
      end

      scanSingle(starVal, 0)
      if hasPop then tier = math.max(tier, 5) end
      return tier, (tier >= 5 and hasPop and hasBlue)
    end

    local function isNonStarAmuletKey(nk)
      return string.find(nk, "moon", 1, true) ~= nil
        or string.find(nk, "ant", 1, true) ~= nil
        or string.find(nk, "kingbeetle", 1, true) ~= nil
        or string.find(nk, "shell", 1, true) ~= nil
        or string.find(nk, "stickbug", 1, true) ~= nil
        or string.find(nk, "cog", 1, true) ~= nil
    end

    -- Collect ONLY explicit Star Amulet entries (ignore Moon, Ant, KingBeetle, Shell, StickBug, Cog!)
    local starCandidates = {}
    if stats.StarAmulet ~= nil then table.insert(starCandidates, { val = stats.StarAmulet, key = "StarAmulet" }) end
    if stats.SupremeStarAmulet ~= nil then table.insert(starCandidates, { val = stats.SupremeStarAmulet, key = "SupremeStarAmulet" }) end
    for statKey, container in pairs(stats) do
      if type(container) == "table" and string.find(string.lower(tostring(statKey)), "amulet", 1, true) then
        local nStat = normStr(statKey)
        if not isNonStarAmuletKey(nStat) then
          if string.find(nStat, "star", 1, true) or nStat == "ssa" then
            table.insert(starCandidates, { val = container, key = tostring(statKey) })
          else
            for k, v in pairs(container) do
              local nk = normStr(k)
              if not isNonStarAmuletKey(nk) then
                if nk == "star" or nk == "staramulet" or nk == "ssa" or string.find(nk, "staramulet", 1, true)
                  or (string.find(nk, "star", 1, true) and (type(v) == "table" or type(v) == "string")) then
                  table.insert(starCandidates, { val = v, key = tostring(k) })
                elseif type(v) == "table" then
                  local vn = normStr(v.Type or v.Name or v.Category or "")
                  if (not isNonStarAmuletKey(vn)) and (string.find(vn, "staramulet", 1, true) or string.find(vn, "supremestar", 1, true)) then
                    table.insert(starCandidates, { val = v, key = tostring(k) })
                  end
                elseif type(v) == "string" then
                  local vn = normStr(v)
                  if (not isNonStarAmuletKey(vn)) and string.find(vn, "staramulet", 1, true) then
                    table.insert(starCandidates, { val = v, key = tostring(k) })
                  end
                end
              end
            end
          end
        end
      end
    end

    for _, cand in ipairs(starCandidates) do
      local tRank, popBlue = inspectStarEntry(cand.val, cand.key)
      if tRank > detectedTier then detectedTier = tRank end
      if popBlue then hasPopStarBlue = true end
    end
  end

  -- v57 PlayerGui fallback ONLY when detectedTier == 0: 30s cooldown, ScreenGui ONLY, Amulets ancestors ONLY (strictly excludes Shop/ShopFrame/CustomProgHUD/Atlas!)
  if detectedTier == 0 and V48.cooldownReady("ssa_gui_fallback", 30) then
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local sg = pg and pg:FindFirstChild("ScreenGui")
    if sg and sg:IsA("ScreenGui") then
      local function isExcludedGui(obj)
        local cur = obj
        for _ = 1, 12 do
          if not cur or cur == pg then break end
          local cn = cur.Name
          if cn == "Shop" or cn == "ShopFrame" or cn == "CustomProgHUD" then
            return true
          end
          cur = cur.Parent
        end
        return false
      end
      local function isInsideMenusOrAmulets(obj)
        local cur = obj
        for _ = 1, 12 do
          if not cur or cur == pg then break end
          local ln = normStr(cur.Name)
          if ln == "amulets" or string.find(ln, "amulet", 1, true) then
            return true
          end
          cur = cur.Parent
        end
        return false
      end
      for _, d in ipairs(sg:GetDescendants()) do
        if d:IsA("TextLabel") and (not isExcludedGui(d)) and isInsideMenusOrAmulets(d) then
          local okT, raw = pcall(function() return d.Text end)
          if okT and type(raw) == "string" and #raw > 0 then
            local nt = normStr(raw)
            local guiTier = 0
            if string.find(nt, "supremestaramulet", 1, true) then guiTier = 5
            elseif string.find(nt, "diamondstaramulet", 1, true) then guiTier = 4
            elseif string.find(nt, "goldstaramulet", 1, true) then guiTier = 3
            elseif string.find(nt, "silverstaramulet", 1, true) then guiTier = 2
            elseif string.find(nt, "bronzestaramulet", 1, true) then guiTier = 1
            end
            if guiTier > detectedTier then
              detectedTier = guiTier
              amuletStatsReadable = true
            end
          end
        end
      end
    end
  end

  local currentTier = math.max(detectedTier, persistedTier)
  local hasAnySSA = (currentTier >= 5) or (savedState.hasAnySSA == true) or (savedState.hasPopStar == true)

  local needSave = false
  if currentTier > (tonumber(savedState.starAmuletTier) or 0) then
    savedState.starAmuletTier = currentTier
    needSave = true
  end
  if currentTier >= 5 and savedState.hasAnySSA ~= true then
    savedState.hasAnySSA = true
    needSave = true
  end
  if hasPopStarBlue and savedState.hasPopStar ~= true then
    savedState.hasPopStar = true
    needSave = true
  end
  if needSave then saveState() end

  local hasSSA = CONFIG.ONE_ROLL_PER_STAR_AMULET and hasAnySSA or (hasPopStarBlue or savedState.hasPopStar == true)
  return hasSSA, hasAnySSA, currentTier, amuletStatsReadable
end

-- Critical #3: Support strictAvoid = true (hard-skip any bee in avoidTypesSet; returns nil if none available!)
function V48.Hive.pickUnprotectedSlot(hiveInfo, preferBasic, avoidTypesSet, strictAvoid)
  local best = nil
  local bestScore = -999
  for _, rec in ipairs(hiveInfo.cells) do
    if not rec.protected then
      local avoided = (avoidTypesSet ~= nil and avoidTypesSet[rec.beeType] == true)
      if not (strictAvoid and avoided) then
        local sc = 0
        if rec.isDupGifted and not V48.BLUE_META_SET[rec.beeType] then
          sc = sc + 250
        elseif rec.isDupGifted then
          sc = sc + 150
        end
        if preferBasic and rec.beeType == "Basic" and not rec.gifted then sc = sc + 100 end
        if not rec.gifted then sc = sc + 40 end
        if (hiveInfo.totalCounts[rec.beeType] or 0) > 1 then sc = sc + 20 end
        if avoided then sc = sc - 60 end
        if sc > bestScore then
          bestScore = sc
          best = rec
        end
      end
    end
  end
  return best
end

-- Medium #1: Gifted Basic Bee Auto-Roller (BASIC_EGG_MODE) — Enforces 1.25x NextQueueHoneyCost floor at ALL bee counts + skips Basic Egg hatch if slot is already Basic!
function V48.Hive.runGiftedBasicRoller(hive, hiveInfo, itemEvent, hatchEvent, statsEvent, stats, filledBees, honey)
  if not (CONFIG.AUTO_GIFTED_BASIC_ROLL and hatchEvent and itemEvent) then return false end
  if filledBees < 35 or hiveInfo.hasGiftedBasic then return false end
  if not hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat") then return false end
  if not hasOwnedItem(stats, "Porcelain Port-O-Hive", "Container", "Container") then return false end
  local minStartHoney = math.max(500000000, math.floor((V48.state.nextQueueHoneyCost or 0) * 1.25))
  if honey <= minStartHoney then return false end

  local slot = V48.Hive.pickUnprotectedSlot(hiveInfo, true, nil, false)
  if not slot then return false end
  if not V48.cooldownReady("basic_egg_mode", 45) then return false end

  local lockedGifted = false
  runAtHive(hive, "BASIC_EGG_MODE -> Rolling Gifted Basic...", function()
    for iter = 1, 12 do
      local curH = getCoreStats(nil)
      if curH < 200000000 then break end

      local okS, fr = pcall(function() return statsEvent:InvokeServer() end)
      if not (okS and type(fr) == "table") then break end
      local fr2 = fr

      -- Medium #1: If slot is ALREADY an ungifted Basic Bee on iteration 1, skip buying/hatching Basic Egg and RJ it first!
      if iter == 1 and isStillBasicCell(slot.cell) then
        local v0, isG0 = verifyBasicCellGifted(fr, slot.x, slot.y, slot.cell, hatchEvent)
        if v0 and isG0 then
          giftedBasicCache[tostring(slot.x) .. "," .. tostring(slot.y)] = true
          lockedGifted = true
          setStatus("LOCKED Gifted Basic Bee!")
          return true
        end
      else
        -- 1. Verify Basic Egg in inventory (buy 1 if needed, fail-closed if still 0!)
        local curEggs = fr.Eggs or {}
        if getBasicEggCount(curEggs) <= 0 then
          pcall(function() itemEvent:InvokeServer("Purchase", { Type = "Basic", Amount = 1, Category = "Eggs" }) end)
          task.wait(0.3)
          local okB, frB = pcall(function() return statsEvent:InvokeServer() end)
          if not (okB and type(frB) == "table") then break end
          curEggs = frB.Eggs or {}
          if getBasicEggCount(curEggs) <= 0 then break end
        end

        -- 2. Hatch Basic Egg on the slot
        pcall(callRemote, hatchEvent, slot.x, slot.y, "Basic", 1, false)
        task.wait(0.85)

        local okChk, frChk = pcall(function() return statsEvent:InvokeServer() end)
        if not (okChk and type(frChk) == "table") then break end
        fr2 = frChk
        local vOk, isG = verifyBasicCellGifted(fr2, slot.x, slot.y, slot.cell, hatchEvent)
        if vOk and isG then
          giftedBasicCache[tostring(slot.x) .. "," .. tostring(slot.y)] = true
          lockedGifted = true
          setStatus("LOCKED Gifted Basic Bee!")
          return true
        end
      end

      -- 3. Not Gifted Basic -> apply 1 Royal Jelly (autoJelly = false) so Basic Egg can be re-hatched
      local curEggs2 = fr2.Eggs or {}
      if AutoBuyRJ.getRJCount(curEggs2) <= 0 then
        pcall(function() itemEvent:InvokeServer("Purchase", { Type = "RoyalJelly", Amount = 1, Category = "Eggs" }) end)
        task.wait(0.25)
        local okR, frR = pcall(function() return statsEvent:InvokeServer() end)
        if not (okR and type(frR) == "table") or AutoBuyRJ.getRJCount(frR.Eggs) <= 0 then break end
      end
      pcall(callRemote, hatchEvent, slot.x, slot.y, "RoyalJelly", 1, false)
      task.wait(0.75)

      -- Fail-closed server check immediately after intermediate RJ! NEVER overwrite newly rolled Mythic or unowned Gifted!
      local okPost, frPost = pcall(function() return statsEvent:InvokeServer() end)
      if not (okPost and type(frPost) == "table") then break end
      local postEntry = V48.Hive.readAnyStatsCell(frPost, slot.x, slot.y, slot.cell and slot.cell.Name)
      if postEntry == nil then break end
      local postName = V48.Hive.getEntryBeeName(postEntry, slot.cell)
      local postGifted = isEntryGifted(postEntry) or isWorkspaceCellGifted(slot.cell)
      if V48.MYTHIC_BEES_SET[postName] or V48.EVENT_BEES_SET[postName] then
        setStatus("BASIC_MODE: Saved " .. postName .. " Bee!")
        break
      end
      if postGifted and (postName == "Basic" or (V48.NON_MYTHIC_29_SET[postName] and not hiveInfo.activeGifted29Set[postName])) then
        setStatus("BASIC_MODE: Saved Gifted " .. postName .. "!")
        break
      end
    end
    return lockedGifted
  end)
  return true
end

-- Critical / Medium #8: Star Egg Hard Lock (STAR_EGG_GUARD) — STRICTLY requires serverVerifiedGifted29Count >= 29!
function V48.Hive.runStarEggGuardHatch(hive, hiveInfo, hatchEvent, eggs)
  if not (CONFIG.AUTO_STAR_EGG_HATCH and hatchEvent) then return false end
  local starEggs = getItemCount(eggs, "StarEgg")
  if starEggs <= 0 then return false end
  -- HARD LOCK: NEVER hatch Star Egg unless ALL 29 bees in NON_MYTHIC_29 are SERVER-VERIFIED Gifted in hive!
  if hiveInfo.serverVerifiedGifted29Count < 29 then return false end

  local dupSlot = V48.Hive.pickUnprotectedSlot(hiveInfo, false, nil, false)
  if not dupSlot then return false end
  if not V48.cooldownReady("star_egg_hatch", 30) then return false end

  local starKey = findOwnedEggKey(eggs, ITEM_KEY_ALIASES.StarEgg) or "Star"
  if hatchEggKeyAtHive(hive, hatchEvent, dupSlot, starKey, "Star Egg (29/29)", true) then
    setStatus("Hatched Star Egg (29/29 Guaranteed Gifted Mythic)!")
    return true
  end
  return false
end

-- v57 Whole-Hive Regular Treat Leveler (STRICTLY regular "Treat" ONLY — ZERO fruits!)
function V48.Hive.runHiveTreatLeveler(hive, hiveInfo, itemEvent, hatchEvent, statsEvent, stats, eggs, filledBees, honey)
  if not (CONFIG.AUTO_LEVEL_HIVE and hatchEvent) then return false end
  if filledBees < 30 then return false end

  local hasDiamondMask = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")
  local hasSSA = V48.state.hasAnySSA or V48.state.hasPopStar
  local hasGiftedPuppy = (hiveInfo.giftedCounts["Puppy"] or 0) > 0

  local targetLv = 9
  if filledBees >= 35 then targetLv = 10 end
  if hasDiamondMask then targetLv = math.max(targetLv, 12) end
  if hasSSA then targetLv = math.max(targetLv, 14) end
  if filledBees >= 45 and hasGiftedPuppy then targetLv = 15 end

  -- Pick lowest-level bee with server-verified level strictly below targetLv
  local lowestRec = nil
  for _, rec in ipairs(hiveInfo.cells) do
    if rec.levelKnown and rec.level < targetLv then
      if (not lowestRec) or rec.level < lowestRec.level then
        lowestRec = rec
      end
    end
  end
  if not lowestRec then return false end

  local floorH = math.floor((V48.state.nextQueueHoneyCost or 0) * 1.25)
  local treats = getItemCount(eggs, "Treat")
  if treats < 100 and (not itemEvent or honey < (floorH + 10000000)) then
    return false
  end
  if not V48.cooldownReady("hive_treat_leveler", 60) then return false end

  if treats < 1000 and itemEvent and honey >= (floorH + 10000000) then
    local buyQty = (honey >= (floorH + 100000000)) and 10000 or 1000
    local boughtOK, freshTreats = V48.Tickets.buyTreats(buyQty, itemEvent, statsEvent)
    if boughtOK and freshTreats then
      treats = freshTreats
    end
  end
  if treats < 100 then return false end

  local feedQty = math.min(treats, 10000)
  runAtHive(hive, "Leveling " .. lowestRec.beeType .. " (Lv" .. tostring(lowestRec.level) .. "->" .. tostring(targetLv) .. ", " .. tostring(feedQty) .. "T)...", function()
    pcall(callRemote, hatchEvent, lowestRec.x, lowestRec.y, "Treat", feedQty, false)
    task.wait(0.6)
    return true
  end)
  return true
end

-- Critical #4: Auto-RJ 29-Type Collector (GIFTED_COLLECT_MODE) — Permanent 25+10 Petal SJ reserve + fail-closed server check!
function V48.Hive.runGifted29Collector(hive, hiveInfo, itemEvent, toyEvent, hatchEvent, statsEvent, stats, eggs, filledBees, honey)
  if not (CONFIG.AUTO_GIFTED_29_COLLECT and hatchEvent) then return false end
  if V48.state.hasPopStar or (CONFIG.ONE_ROLL_PER_STAR_AMULET and V48.state.hasAnySSA) then return false end
  if filledBees < 35 or hiveInfo.giftedTypesDiscovered >= 40 then return false end
  if hiveInfo.activeGifted29Count >= 29 then return false end
  local floorH = math.floor((V48.state.nextQueueHoneyCost or 0) * 1.3)
  if honey <= floorH then return false end

  local slot = V48.Hive.pickUnprotectedSlot(hiveInfo, true, nil, false)
  if not slot then return false end
  if not V48.cooldownReady("gifted_29_collect", 60) then return false end

  -- Step 1: Spend free Star Jellies ONLY above permanent Petal Belt (25) + Petal Wand (10) reserve!
  local sjCount = getItemCount(eggs, "StarJelly")
  local sjReserve = (hasOwnedItem(stats, "Petal Belt", "Accessory", "Belt") and 0 or 25)
    + (hasOwnedItem(stats, "Petal Wand", "Collector", "Collector") and 0 or 10)
  if sjCount > sjReserve then
    if hatchEggKeyAtHive(hive, hatchEvent, slot, "StarJelly", "StarJelly (29-Type)", true) then
      setStatus("GIFTED_COLLECT: StarJelly (" .. tostring(hiveInfo.activeGifted29Count) .. "/29)")
      return true
    end
  end

  -- Step 2: Bounded 1-by-1 RJ roll (autoJelly = false!) with AutoBuyRJ fallback + fail-closed server stats verification
  local rjCount = AutoBuyRJ.getRJCount(eggs)
  if rjCount < 15 and itemEvent then
    local needRJ = 15 - rjCount
    local unitCost = CONFIG.RJ_UNIT_COST or 1000000
    if honey >= (floorH + (needRJ * unitCost)) then
      local boughtOK, frRJ = AutoBuyRJ.buyExactAmount(needRJ, itemEvent, toyEvent, statsEvent, filledBees, honey)
      if boughtOK and type(frRJ) == "table" then
        rjCount = AutoBuyRJ.getRJCount(frRJ.Eggs)
      end
    end
  end
  if rjCount <= 0 then return false end

  local rolls = math.min(rjCount, 15)
  runAtHive(hive, "GIFTED_COLLECT (" .. tostring(hiveInfo.activeGifted29Count) .. "/29)...", function()
    for _ = 1, rolls do
      pcall(callRemote, hatchEvent, slot.x, slot.y, "RoyalJelly", 1, false)
      task.wait(0.65)
      local okS, fr = pcall(function() return statsEvent:InvokeServer() end)
      -- Fail-closed on server lag or missing grid entry!
      if not (okS and type(fr) == "table") then return true end
      local e = V48.Hive.readAnyStatsCell(fr, slot.x, slot.y, slot.cell and slot.cell.Name)
      if e == nil then return true end
      local newName = V48.Hive.getEntryBeeName(e, slot.cell)
      local isG = isEntryGifted(e) or isWorkspaceCellGifted(slot.cell)
      if V48.MYTHIC_BEES_SET[newName] or V48.EVENT_BEES_SET[newName] then
        return true
      end
      if isG and (newName == "Basic" or (V48.NON_MYTHIC_29_SET[newName] and not hiveInfo.activeGifted29Set[newName])) then
        setStatus("Collected Gifted " .. newName .. "!")
        return true
      end
    end
    return true
  end)
  return true
end

-- Critical #11: Favorite Fruit Mythic Gifting Guard (40B+ & target gear owned so Oil/Enzymes/RedExt/BlueExt are NEVER starved!)
function V48.Hive.runFavFruitMythicGifting(hive, hiveInfo, hatchEvent, stats, eggs, filledBees, protectedMats)
  if not (CONFIG.AUTO_FAV_FRUIT_MYTHIC and hatchEvent) then return false end
  if V48.state.hasPopStar or (CONFIG.ONE_ROLL_PER_STAR_AMULET and V48.state.hasAnySSA) then return false end
  if filledBees < 40 or hiveInfo.giftedTypesDiscovered >= 40 then return false end
  if not V48.cooldownReady("fav_fruit_mythic", 45) then return false end

  local hasDiamond  = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")
  local hasCocoCan  = hasOwnedItem(stats, "Coconut Canister", "Container", "Container")
  local hasCocoClog = hasOwnedItem(stats, "Coconut Clogs", "Accessory", "Boots")
  local hasCobalt   = hasOwnedItem(stats, "Cobalt Guard", "Accessory", "LeftGuard")
  local hasCrimson  = hasOwnedItem(stats, "Crimson Guard", "Accessory", "RightGuard")
  local hasPetalW   = hasOwnedItem(stats, "Petal Wand", "Collector", "Collector")
  local hasEliteRed = hasOwnedItem(stats, "Elite Red Guard", "Accessory", "RightGuard")

  local fruitMap = {}
  if hasCobalt and hasPetalW then
    table.insert(fruitMap, { bee = "Fuzzy", fruit = "Pineapple" })
  end
  if hasEliteRed and hasCocoCan and hasCrimson then
    table.insert(fruitMap, { bee = "Spicy",   fruit = "Strawberry" })
    table.insert(fruitMap, { bee = "Precise", fruit = "Strawberry" })
  end
  if hasDiamond and hasCocoClog and hasCrimson then
    table.insert(fruitMap, { bee = "Vector", fruit = "SunflowerSeed" })
  end
  if hasDiamond and hasCocoCan then
    table.insert(fruitMap, { bee = "Buoyant", fruit = "Blueberry" })
    table.insert(fruitMap, { bee = "Tadpole", fruit = "Blueberry" })
  end

  for _, entry in ipairs(fruitMap) do
    local list = hiveInfo.byType[entry.bee]
    if list then
      for _, rec in ipairs(list) do
        if not rec.gifted then
          local owned = getItemCount(eggs, entry.fruit)
          local res = getReserve(stats, entry.fruit, protectedMats, filledBees)
          local spare = owned - res
          if spare >= 50 then
            local feedAmt = math.min(spare, 50)
            runAtHive(hive, "Feeding " .. tostring(feedAmt) .. " " .. entry.fruit .. " -> " .. entry.bee .. "...", function()
              pcall(callRemote, hatchEvent, rec.x, rec.y, entry.fruit, feedAmt, false)
              task.wait(0.6)
              return true
            end)
            return true
          end
        end
      end
    end
  end
  return false
end

-- v56 Generalized Star Amulet ToyEvent Name Finder (strictly matches targetKey and rejects the other 4 tier names!)
function V48.Hive.findStarAmuletToyName(targetKey)
  local tk = normStr(targetKey or "supreme")
  for _, folderName in ipairs({ "Toys", "Shops", "Activatables" }) do
    local f = workspace:FindFirstChild(folderName)
    if f then
      for _, child in ipairs(f:GetChildren()) do
        local ln = normStr(child.Name)
        if V48.Hive.matchesOnlyStarTier(ln, tk)
          and (string.find(ln, "star", 1, true) or string.find(ln, "amulet", 1, true) or string.find(ln, "generator", 1, true)) then
          return child.Name, true
        end
      end
    end
  end
  local canonical = {
    bronze  = "Bronze Star Amulet Generator",
    silver  = "Silver Star Amulet Generator",
    gold    = "Gold Star Amulet Generator",
    diamond = "Diamond Star Amulet Generator",
    supreme = "Supreme Star Amulet Generator",
  }
  return canonical[tk] or "Supreme Star Amulet Generator", false
end

-- v56 Generalized Star Amulet Generator Pad Finder (strictly matches targetKey and rejects all other 4 tier names!)
function V48.Hive.findStarAmuletPadCF(targetKey)
  local tk = normStr(targetKey or "supreme")
  for _, obj in ipairs(workspace:GetDescendants()) do
    if not isExcludedFolder(obj) then
      if obj:IsA("Model") or obj:IsA("Folder") then
        local ln = normStr(obj.Name)
        if V48.Hive.matchesOnlyStarTier(ln, tk) and (string.find(ln, "star", 1, true) or string.find(ln, "amulet", 1, true)) then
          local pad = findPadInContainer(obj, 0, 260, 45)
          if pad then return getPartStandCFrame(pad) end
        end
      elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        local okT, raw = pcall(function() return obj.Text end)
        if okT and type(raw) == "string" then
          local nt = normStr(raw)
          if V48.Hive.matchesOnlyStarTier(nt, tk) and string.find(nt, "staramulet", 1, true) then
            local sp = obj:FindFirstAncestorWhichIsA("BasePart")
            if sp then
              local nearby = findNearbyFlatPads(sp.Position, math.max(0, sp.Position.Y - 15), sp.Position.Y + 10, 24)
              if nearby[1] then return getPartStandCFrame(nearby[1].part) end
              return getPartStandCFrame(sp)
            end
          end
        end
      end
    end
  end
  return nil
end

-- v56 Strict Keep/Replace Star Amulet Modal Handler (reads BOTH Old & New card tiers; fails-closed with modalOpen=true; ZERO rerolls under ONE_ROLL_PER_STAR_AMULET!)
-- Returns: handled, tookReplace, modalOpen, oldTier, newTier
function V48.Hive.handleStarAmuletModal(targetRank)
  local pg = LocalPlayer:FindFirstChild("PlayerGui")
  if not pg then return false, false, false, 0, 0 end

  local replaceBtn, keepBtn = nil, nil
  for _, sg in ipairs(pg:GetChildren()) do
    if sg:IsA("ScreenGui") and sg.Enabled ~= false and sg.Name ~= "CustomProgHUD" then
      for _, d in ipairs(sg:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiOnScreen(d, 20, 14) then
          local lt = string.lower(MTopShopUI.getButtonText(d))
          if string.find(lt, "replace", 1, true) then
            replaceBtn = d
          elseif string.find(lt, "keep", 1, true) then
            keepBtn = d
          end
        end
      end
    end
  end
  if not (replaceBtn and keepBtn) then return false, false, false, 0, 0 end

  local function isStatOrTierLabel(txt)
    local lt = string.lower(tostring(txt or ""))
    return (string.find(lt, "pollen", 1, true) ~= nil)
      or (string.find(lt, "capacity", 1, true) ~= nil)
      or (string.find(lt, "convert", 1, true) ~= nil)
      or (string.find(lt, "passive", 1, true) ~= nil)
      or (string.find(lt, "star amulet", 1, true) ~= nil)
  end

  local rootContainer = nil
  local cur = replaceBtn.Parent
  for _ = 1, 10 do
    if not cur then break end
    if (cur:IsA("GuiObject") or cur:IsA("ScreenGui")) and keepBtn:IsDescendantOf(cur) then
      local foundStat = false
      for _, lbl in ipairs(cur:GetDescendants()) do
        if lbl:IsA("TextLabel") and isGuiOnScreen(lbl, 8, 6) and isStatOrTierLabel(lbl.Text) then
          foundStat = true
          break
        end
      end
      if foundStat then
        rootContainer = cur
        break
      end
    end
    if cur:IsA("ScreenGui") then break end
    cur = cur.Parent
  end

  -- Fail-closed: modalOpen = true prevents runner from firing another purchase!
  if not rootContainer then
    if (not V48.state.ssaDebugDumped) and writefile then
      V48.state.ssaDebugDumped = true
      pcall(writefile, "CUSTOM_PROG_SSA_DEBUG.txt",
        "=== CUSTOM_PROG v59 STAR AMULET MODAL DEBUG ===\nAborting modal click: 0 stat/tier TextLabels found in LCA of Replace/Keep!\nReplace=" .. replaceBtn:GetFullName() .. "\nKeep=" .. keepBtn:GetFullName())
    end
    setStatus("AMULET_MODAL: Unreadable (Aborted Safely)")
    if V48.cooldownReady("wh_amulet_modal_err", 1800) then
      V48.Webhook.send("AMULET_MODAL Unreadable", "Aborted modal click safely (0 stat/tier labels in LCA).", 15158332)
    end
    return false, false, true, 0, 0
  end

  local repX = replaceBtn.AbsolutePosition.X + (replaceBtn.AbsoluteSize.X * 0.5)
  local keepX = keepBtn.AbsolutePosition.X + (keepBtn.AbsoluteSize.X * 0.5)
  local midX = (repX + keepX) * 0.5
  local replaceOnRight = (repX >= keepX)

  local oldTier, newTier = 0, 0
  local oldStatLabels, newStatLabels = 0, 0
  local newHasPop, newHasBlue = false, false

  for _, lbl in ipairs(rootContainer:GetDescendants()) do
    if lbl:IsA("TextLabel") and isGuiOnScreen(lbl, 8, 6) then
      local rawTxt = lbl.Text or ""
      local nt = normStr(rawTxt)
      local lx = lbl.AbsolutePosition.X + (lbl.AbsoluteSize.X * 0.5)
      local inNewCard = (replaceOnRight and lx >= midX) or ((not replaceOnRight) and lx <= midX)
      local tDetected = V48.Hive.detectStarTierFromText(nt, false)
      local isStat = isStatOrTierLabel(rawTxt)
      if inNewCard then
        if isStat then newStatLabels = newStatLabels + 1 end
        if tDetected > newTier then newTier = tDetected end
        if string.find(nt, "popstar", 1, true) then newHasPop = true end
        if string.find(nt, "bluepollen", 1, true) then newHasBlue = true end
      else
        if isStat then oldStatLabels = oldStatLabels + 1 end
        if tDetected > oldTier then oldTier = tDetected end
      end
    end
  end

  -- Fail-closed if EITHER card tier or New card stats could not be parsed cleanly (modalOpen = true -> ZERO re-rolls!)
  if oldTier == 0 or newTier == 0 or newStatLabels == 0 or oldStatLabels == 0 then
    if (not V48.state.ssaDebugDumped) and writefile then
      V48.state.ssaDebugDumped = true
      pcall(writefile, "CUSTOM_PROG_SSA_DEBUG.txt",
        "=== CUSTOM_PROG v59 STAR AMULET MODAL DEBUG ===\nAborting modal click: Unreadable Old/New tier! oldTier="
        .. tostring(oldTier) .. " newTier=" .. tostring(newTier)
        .. " oldStats=" .. tostring(oldStatLabels) .. " newStats=" .. tostring(newStatLabels)
        .. "\nRoot=" .. rootContainer:GetFullName())
    end
    setStatus("AMULET_MODAL: Card Unreadable (Aborted)")
    if V48.cooldownReady("wh_amulet_modal_err", 1800) then
      V48.Webhook.send("AMULET_MODAL Card Unreadable", "oldTier=" .. tostring(oldTier) .. " newTier=" .. tostring(newTier), 15158332)
    end
    return false, false, true, oldTier, newTier
  end

  local takeReplace = false
  if newTier > oldTier then
    -- Genuine tier upgrade (e.g. Bronze->Silver, Gold->Diamond, Diamond->first Supreme): accept ANY stats/passive!
    takeReplace = true
  elseif (not CONFIG.ONE_ROLL_PER_STAR_AMULET) and oldTier == 5 and newTier == 5 and (targetRank or 5) == 5 then
    -- Optional reroll mode (only if user explicitly set ONE_ROLL_PER_STAR_AMULET = false)
    takeReplace = (newHasPop and newHasBlue)
  else
    -- oldTier >= newTier under strict 1-buy-per-tier -> ALWAYS click Keep and lock tier permanently!
    takeReplace = false
  end

  local chosen = takeReplace and replaceBtn or keepBtn
  selectAndReturnClick(chosen)
  task.wait(0.35)
  if isGuiOnScreen(chosen, 20, 14) then
    fireGuiSignalsOnce(chosen)
    task.wait(0.35)
  end
  if isGuiOnScreen(chosen, 20, 14) then
    tapGuiButtonScreen(chosen, true)
    task.wait(0.35)
  end

  local finalTier = takeReplace and newTier or oldTier
  savedState.starAmuletTier = math.max(tonumber(savedState.starAmuletTier) or 0, finalTier)
  if finalTier >= 5 then
    savedState.hasAnySSA = true
    if takeReplace and newHasPop and newHasBlue then
      savedState.hasPopStar = true
    end
  end
  saveState()

  V48.state.starAmuletTier = math.max(V48.state.starAmuletTier or 0, savedState.starAmuletTier)
  V48.state.amuletStatsReadable = true
  if savedState.hasAnySSA then
    V48.state.hasAnySSA = true
    if CONFIG.ONE_ROLL_PER_STAR_AMULET then
      V48.state.hasPopStar = true
    end
  end
  if savedState.hasPopStar then
    V48.state.hasPopStar = true
  end

  return true, takeReplace, true, oldTier, newTier
end

-- v56 Unified Strict 1-Buy-Per-Tier Star Amulet Ladder (Bronze -> Silver -> Gold -> Diamond -> 1x Supreme; Pure Remote FIRST -> Pad Fallback!)
function V48.Hive.runStarAmuletLadder(toyEvent, statsEvent, stats, hiveInfo, filledBees, honey, forceSupremeOnly)
  -- 1. HARD STOP: Never roll again once the account owns 1 Supreme Star Amulet (under default ONE_ROLL_PER_STAR_AMULET=true)!
  if CONFIG.ONE_ROLL_PER_STAR_AMULET then
    if V48.state.hasAnySSA or (V48.state.starAmuletTier or 0) >= 5 or (tonumber(savedState.starAmuletTier) or 0) >= 5 then
      return false
    end
  else
    if V48.state.hasPopStar then return false end
  end

  if forceSupremeOnly then
    if not CONFIG.AUTO_SSA_ROLL then return false end
  else
    if not CONFIG.AUTO_STAR_AMULET_LADDER then return false end
  end

  -- Never open a new purchase if a Keep/Replace modal is already on screen!
  local preHandled, preReplace, preOpen = V48.Hive.handleStarAmuletModal(forceSupremeOnly and 5 or 0)
  if preOpen then
    if preHandled then
      task.wait(0.5)
      local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
      if okF and type(fr) == "table" then
        local hSSA, hAny, cTier, readable = V48.Hive.checkEquippedSSA(fr)
        V48.state.hasPopStar = hSSA
        V48.state.hasAnySSA = hAny
        V48.state.starAmuletTier = cTier
        V48.state.amuletStatsReadable = readable
      end
      setStatus(preReplace and "Upgraded Star Amulet!" or "Kept Higher Star Amulet!")
      return true
    end
    return false
  end

  -- 2. FAIL-CLOSED: Never buy blindly if amulet stats couldn't be read AND no persisted tier exists!
  if (not V48.state.amuletStatsReadable) and (tonumber(savedState.starAmuletTier) or 0) == 0 then
    return false
  end

  local curTier = math.max(V48.state.starAmuletTier or 0, tonumber(savedState.starAmuletTier) or 0)
  local hasBluePortOHive   = hasOwnedItem(stats, "Blue Port-O-Hive", "Container", "Container")
  local hasPorcelainDipper = hasOwnedItem(stats, "Porcelain Dipper", "Collector", "Collector")
  local hasBubbleMask      = hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat")
  local hasPorcelainHive   = hasOwnedItem(stats, "Porcelain Port-O-Hive", "Container", "Container")
  local hasDiamondMask     = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")

  -- 3. Find the HIGHEST unlocked tier strictly above curTier (NEVER buy same or lower tier!)
  local chosen = nil
  for _, t in ipairs(V48.Hive.STAR_AMULET_TIERS) do
    local tierEligible = false
    if forceSupremeOnly then
      tierEligible = (t.rank == 5) and (CONFIG.ONE_ROLL_PER_STAR_AMULET and (t.rank > curTier) or (not V48.state.hasPopStar))
    else
      tierEligible = (t.rank > curTier)
    end
    if tierEligible and filledBees >= t.minBees and hiveInfo.giftedTypesDiscovered >= t.minGifted then
      local gearOK = ((not t.needBluePortOHive) or hasBluePortOHive)
        and ((not t.needPorcelainDipper) or hasPorcelainDipper)
        and ((not t.needBubbleAndPorcelain) or (hasBubbleMask and hasPorcelainHive))
        and ((not t.needPorcelainHive) or hasPorcelainHive)
        and ((not t.needDiamondMask) or hasDiamondMask)
      if gearOK then
        chosen = t -- Iterated ascending (1..5), so last match is ALWAYS the highest unlocked tier!
      end
    end
  end
  if not chosen then return false end

  -- 4. Honey safety gate
  if chosen.rank < 5 then
    local minHoney = math.max(math.floor(chosen.cost * 1.5), math.floor((V48.state.nextQueueHoneyCost or 0) * 1.25) + chosen.cost)
    if honey < minHoney then return false end
  else
    if (not hasDiamondMask) or honey < 10000000000 then return false end
  end

  -- 5. Tier-specific cooldown (120s Bronze..Diamond / 30s first Supreme)
  local cdKey = (chosen.rank < 5) and "star_amulet_ladder" or "ssa_roll"
  local cdSec = (chosen.rank < 5) and 120 or 30
  if not V48.cooldownReady(cdKey, cdSec) then return false end

  local beforeHoney = getCoreStats(stats)

  local function finalizeAutoEquipNoModal()
    savedState.starAmuletTier = math.max(tonumber(savedState.starAmuletTier) or 0, chosen.rank)
    if chosen.rank >= 5 then
      savedState.hasAnySSA = true
    end
    saveState()
    V48.state.starAmuletTier = math.max(V48.state.starAmuletTier or 0, savedState.starAmuletTier)
    V48.state.amuletStatsReadable = true
    if savedState.hasAnySSA then
      V48.state.hasAnySSA = true
      if CONFIG.ONE_ROLL_PER_STAR_AMULET then V48.state.hasPopStar = true end
    end
    task.wait(0.4)
    local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
    if okF and type(fr) == "table" then
      local hSSA, hAny, cTier, readable = V48.Hive.checkEquippedSSA(fr)
      V48.state.hasPopStar = hSSA
      V48.state.hasAnySSA = hAny
      V48.state.starAmuletTier = math.max(V48.state.starAmuletTier or 0, cTier)
      V48.state.amuletStatsReadable = readable
    end
    setStatus("Equipped " .. chosen.label .. "!")
  end

  -- Polls up to maxSec for Keep/Replace modal OR Honey drop >= 75% cost (first-ever auto-equip has no modal!)
  local function pollAmuletPurchase(maxSec)
    local t0 = os.clock()
    while (os.clock() - t0) < (maxSec or 1.5) do
      task.wait(0.3)
      local h, rep, isOpen = V48.Hive.handleStarAmuletModal(chosen.rank)
      if isOpen then
        return h, rep, true, false
      end
      local curH = getCoreStats(nil)
      if (beforeHoney - curH) >= (chosen.cost * 0.75) then
        -- Brief 0.6s grace check in case modal opens right after Honey deduction
        for _ = 1, 2 do
          task.wait(0.3)
          local h2, rep2, isOpen2 = V48.Hive.handleStarAmuletModal(chosen.rank)
          if isOpen2 then
            return h2, rep2, true, true
          end
        end
        return true, true, false, true
      end
    end
    return false, false, false, false
  end

  -- Layer 1: Pure Remote FIRST (ZERO movement!)
  if toyEvent then
    local toyName = V48.Hive.findStarAmuletToyName(chosen.key)
    setStatus("Buying " .. chosen.label .. " (Remote)...")
    pcall(callRemote, toyEvent, toyName)
    local handled, tookReplace, modalOpen, spentHoney = pollAmuletPurchase(1.5)
    if modalOpen then
      if handled then
        task.wait(0.5)
        local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
        if okF and type(fr) == "table" then
          local hSSA, hAny, cTier, readable = V48.Hive.checkEquippedSSA(fr)
          V48.state.hasPopStar = hSSA
          V48.state.hasAnySSA = hAny
          V48.state.starAmuletTier = cTier
          V48.state.amuletStatsReadable = readable
        end
        setStatus(tookReplace and ("Equipped " .. chosen.label .. "!") or ("Kept Existing Star Amulet (" .. tostring(V48.state.starAmuletTier) .. ")"))
        return true
      end
      -- Modal open but unreadable -> fail-closed! NEVER fall back to Layer 2 or re-roll!
      return false
    elseif spentHoney then
      finalizeAutoEquipNoModal()
      return true
    end
  end

  -- Layer 2: Star Hall Pad Fallback ONLY if Layer 1 neither opened modal nor spent Honey!
  local padCF = V48.Hive.findStarAmuletPadCF(chosen.key)
  if not padCF then
    setStatus(chosen.label .. ": Star Hall Pad Not Found")
    return false
  end

  local upgraded = false
  tweenToAndHold(padCF, 0.85, function()
    local btn, btnText, vis = getActivateButtonInfo()
    if vis and V48.Hive.matchesOnlyStarTier(normStr(btnText), chosen.key) then
      setStatus("Generating " .. chosen.label .. " (Pad)...")
      pressEKey()
      local handled, tookReplace, modalOpen, spentHoney = pollAmuletPurchase(1.5)
      if not modalOpen and not spentHoney then
        fireGuiSignalsOnce(btn)
        handled, tookReplace, modalOpen, spentHoney = pollAmuletPurchase(1.5)
      end
      if not modalOpen and not spentHoney then
        tapGuiButtonScreen(btn, true)
        handled, tookReplace, modalOpen, spentHoney = pollAmuletPurchase(1.5)
      end
      if modalOpen then
        if handled then
          task.wait(0.5)
          local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
          if okF and type(fr) == "table" then
            local hSSA, hAny, cTier, readable = V48.Hive.checkEquippedSSA(fr)
            V48.state.hasPopStar = hSSA
            V48.state.hasAnySSA = hAny
            V48.state.starAmuletTier = cTier
            V48.state.amuletStatsReadable = readable
          end
          setStatus(tookReplace and ("Equipped " .. chosen.label .. "!") or ("Kept Existing Star Amulet (" .. tostring(V48.state.starAmuletTier) .. ")"))
          upgraded = true
        end
        return handled
      elseif spentHoney then
        finalizeAutoEquipNoModal()
        upgraded = true
        return true
      end
    end
    return false
  end, 0.25)

  return upgraded
end

-- Critical #3: Hive Composition Targets — strictAvoid = true, fail-closed server check, NEVER chases Mythics 1-by-1!
function V48.Hive.runHiveComp(hive, hiveInfo, itemEvent, toyEvent, hatchEvent, statsEvent, eggs, filledBees, honey)
  if not (CONFIG.AUTO_HIVE_COMP and hatchEvent) then return false end
  if filledBees < 30 then return false end
  local floorH = math.floor((V48.state.nextQueueHoneyCost or 0) * 1.5)
  if honey <= floorH then return false end

  local hasPopStar = V48.state.hasPopStar
  -- ONLY non-Mythic targets in 1-by-1 RJ mode (Mythics are never chased 1-by-1!)
  local targets
  if hasPopStar then
    local giftedTads = hiveInfo.giftedCounts["Tadpole"] or 0
    local babyTarget = math.max(0, 4 - math.max(0, giftedTads - 2))
    targets = { Music = 4, Baby = babyTarget }
  else
    targets = { Music = 4, Baby = 4, Frosty = 7, Bubble = 5, Carpenter = 3, Diamond = 1, Ninja = 1 }
  end

  local needMore = false
  for bName, want in pairs(targets) do
    if (hiveInfo.totalCounts[bName] or 0) < want then
      needMore = true
      break
    end
  end
  if not needMore then return false end

  -- Strict keepSet: NEVER re-roll a bee whose count is at or below its target cap!
  local keepSet = {}
  for bName, want in pairs(targets) do
    if want > 0 and (hiveInfo.totalCounts[bName] or 0) <= want then
      keepSet[bName] = true
    end
  end
  local slot = V48.Hive.pickUnprotectedSlot(hiveInfo, true, keepSet, true)
  if not slot then return false end
  if not V48.cooldownReady("hive_comp_roll", 90) then return false end

  local rjCount = AutoBuyRJ.getRJCount(eggs)
  if rjCount <= 0 and itemEvent then
    local buyQty = (honey >= (floorH + 12000000)) and 12 or ((honey >= (floorH + 5000000)) and 5 or 0)
    if buyQty > 0 then
      local boughtOK, frRJ = AutoBuyRJ.buyExactAmount(buyQty, itemEvent, toyEvent, statsEvent, filledBees, honey)
      if boughtOK and type(frRJ) == "table" then
        rjCount = AutoBuyRJ.getRJCount(frRJ.Eggs)
      end
    end
  end
  if rjCount <= 0 then return false end

  local rolls = math.min(rjCount, 12)
  runAtHive(hive, (hasPopStar and "Post-SSA" or "Pre-SSA") .. " Hive Comp Roll...", function()
    for _ = 1, rolls do
      pcall(callRemote, hatchEvent, slot.x, slot.y, "RoyalJelly", 1, false)
      task.wait(0.65)
      -- Fail-closed server check after every roll!
      local okS, fr = pcall(function() return statsEvent:InvokeServer() end)
      if not (okS and type(fr) == "table") then return true end
      local e = V48.Hive.readAnyStatsCell(fr, slot.x, slot.y, slot.cell and slot.cell.Name)
      if e == nil then return true end
      local newName = V48.Hive.getEntryBeeName(e, slot.cell)
      local isG = isEntryGifted(e) or isWorkspaceCellGifted(slot.cell)
      if V48.MYTHIC_BEES_SET[newName] or V48.EVENT_BEES_SET[newName] then return true end
      if isG and (newName == "Basic" or (V48.NON_MYTHIC_29_SET[newName] and not hiveInfo.activeGifted29Set[newName])) then
        return true
      end
      if targets[newName] and (hiveInfo.totalCounts[newName] or 0) < targets[newName] then
        return true
      end
    end
    return true
  end)
  return true
end

-- Critical #2: Dynamic Shadow Bear / Onett NPC live anchor for 30B Lid Diamond Egg (NEVER uses wrong coords or falsely marks claimed when NPC missing!)
function V48.Tickets.findLidDiamondEggAnchor()
  local shadowPos, onettPos = nil, nil
  local function getObjPos(obj)
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
      local okP, piv = pcall(function() return obj:GetPivot().Position end)
      if okP and piv then return piv end
      local bp = obj:FindFirstChildWhichIsA("BasePart", true)
      if bp then return bp.Position end
    end
    return nil
  end

  local searchRoots = {}
  local npcs = workspace:FindFirstChild("NPCs")
  if npcs then table.insert(searchRoots, npcs) end
  table.insert(searchRoots, workspace)

  for _, root in ipairs(searchRoots) do
    for _, obj in ipairs(root:GetChildren()) do
      local ln = normStr(obj.Name)
      if (not shadowPos) and string.find(ln, "shadowbear", 1, true) then
        shadowPos = getObjPos(obj)
      elseif (not onettPos) and (ln == "onett" or string.find(ln, "onett", 1, true)) then
        onettPos = getObjPos(obj)
      end
    end
    if shadowPos then break end
  end

  if shadowPos then
    return shadowPos, "ShadowBear"
  elseif onettPos then
    -- Shadow Bear & the Diamond Egg token sit directly beneath Onett's 30-Bee Lid platform
    return onettPos + Vector3.new(0, -32, 0), "OnettUnder"
  end
  return nil, nil
end

-- v53 StreamingEnabled-safe 30B Lid pickup — stages on-site, sweeps up to 5 distance-sorted alcove tokens within 35 studs, breaks immediately on Diamond Egg pickup!
function V48.Tickets.tryClaimFreeLidDiamondEgg(eggs, filledBees, statsEvent)
  if savedState.lidDiamondEggClaimed or filledBees < 30 then return false end
  if not V48.cooldownReady("lid_diamond_egg", 90) then return false end

  local beforeD = getItemCount(eggs, "Diamond")
  local preAnchor, preSrc = V48.Tickets.findLidDiamondEggAnchor()
  local stagePos = preAnchor or Vector3.new(-8, 205, -518)

  -- 1. Tween to 30-Bee Lid staging point FIRST so StreamingEnabled loads Shadow Bear, Onett & alcove Collectibles
  setStatus("Streaming 30B Lid (" .. tostring(preSrc or "Stage") .. ")...")
  local staged = tweenToAndHold(CFrame.new(stagePos + Vector3.new(0, 2.0, 0)), 0.8, function()
    return true
  end, 0.15)
  if not staged then return false end

  -- 2. Re-resolve live NPC anchor while standing ON-SITE
  local liveAnchor, anchorSrc = V48.Tickets.findLidDiamondEggAnchor()
  if not liveAnchor then
    -- Still not streamed in -> retry later instead of falsely marking claimed
    return false
  end

  -- 3. Collect ALL qualifying alcove Collectibles within 35 studs, sorted by distance (capped at 5)
  local function findAlcoveTokens()
    local collectibles = workspace:FindFirstChild("Collectibles")
    if not collectibles then return {} end
    local found = {}
    for _, tok in ipairs(collectibles:GetChildren()) do
      local bp = tok:IsA("BasePart") and tok or tok:FindFirstChildWhichIsA("BasePart", true)
      if bp and bp.Transparency < 0.95 then
        local d = (bp.Position - liveAnchor).Magnitude
        if d < 35 then
          if anchorSrc ~= "OnettUnder" or bp.Position.Y <= (liveAnchor.Y + 18) then
            table.insert(found, { part = bp, dist = d })
          end
        end
      end
    end
    table.sort(found, function(a, b) return a.dist < b.dist end)
    local capped = {}
    for i = 1, math.min(#found, 5) do
      table.insert(capped, found[i].part)
    end
    return capped
  end

  local alcoveTokens = findAlcoveTokens()
  local claimedEgg = false
  for idx, tokPart in ipairs(alcoveTokens) do
    if tokPart and tokPart.Parent and tokPart.Transparency < 0.95 then
      setStatus("Claiming 30B Lid Token " .. tostring(idx) .. "/" .. tostring(#alcoveTokens) .. " (" .. tostring(anchorSrc) .. ")...")
      tweenToAndHold(CFrame.new(tokPart.Position + Vector3.new(0, 1.5, 0)), 0.85, function()
        task.wait(0.3)
        return true
      end, 0.2)

      local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
      local afterD = (okF and type(fr) == "table") and getItemCount(fr.Eggs, "Diamond") or beforeD
      if afterD > beforeD then
        claimedEgg = true
        break
      end
    end
  end

  -- 4. Mark claimed ONLY after completing the verified on-site alcove token sweep
  savedState.lidDiamondEggClaimed = true
  saveState()

  if claimedEgg then
    setStatus("Claimed Free 30B Diamond Egg!")
    return true
  end
  return false
end

-- v57 Regular Treat Buyer (tries qty, then Power-of-10 fallback: 10000 -> 1000 -> 100)
function V48.Tickets.buyTreats(qty, itemEvent, statsEvent)
  qty = math.floor(tonumber(qty) or 0)
  if qty <= 0 or not (itemEvent and statsEvent) then return false, nil end
  local ok0, st0 = pcall(function() return statsEvent:InvokeServer() end)
  local beforeT = (ok0 and type(st0) == "table") and getItemCount(st0.Eggs, "Treat") or 0

  local tries = { qty }
  for _, pk in ipairs({ 10000, 1000, 100 }) do
    if pk < qty then table.insert(tries, pk) end
  end
  for _, n in ipairs(tries) do
    pcall(function() itemEvent:InvokeServer("Purchase", { Type = "Treat", Amount = n, Category = "Eggs" }) end)
    task.wait(0.35)
    local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
    if okF and type(fr) == "table" then
      local afterT = getItemCount(fr.Eggs, "Treat")
      if afterT > beforeT then
        return true, afterT
      end
    end
  end
  return false, beforeT
end

-- Module 3: Vicious Bee + Gummy Bee (Pure-Remote ToyEvent) + Post-SSA Puppy Bee + Ticket Tent Steps 4-5
function V48.Tickets.runTicketAndVicious(hive, hiveInfo, itemEvent, toyEvent, hatchEvent, statsEvent, stats, emptyCell, presentBees, filledBees, honey)
  if type(stats) ~= "table" then return false end
  local eggs = stats.Eggs or {}
  local tickets = getTicketCount(eggs)
  local vicKeys = { "Vicious", "ViciousBee", "ViciousEgg", "ViciousBeeJelly", "ViciousJelly" }
  local gumKeys = { "Gummy", "GummyBee", "GummyEgg", "GummyBeeJelly", "GummyJelly" }

  -- A. Vicious Bee Priority (250 Stingers BEFORE Cobalt/Crimson Guards! Pure-remote ToyEvent("Vicious Bee Claimer"), ZERO pad tweening!)
  if CONFIG.AUTO_VICIOUS_BEE and not hiveInfo.hasVicious then
    local vicKey = findOwnedEggKey(eggs, vicKeys)
    if vicKey then
      V48.state.viciousDiag = ""
      local targetCell = emptyCell or V48.Hive.pickUnprotectedSlot(hiveInfo, true, nil, false)
      if targetCell and V48.cooldownReady("hatch_vicious", 20) then
        if hatchEggKeyAtHive(hive, hatchEvent, targetCell, vicKey, "Vicious Bee", emptyCell == nil) then
          setStatus("Hatched Vicious Bee!")
          V48.Webhook.notifyOnce("vicious_bee", "Vicious Bee Hatched", "Claimed & hatched Vicious Bee (" .. tostring(filledBees) .. "B).", 3447003)
          return true
        end
      end
    else
      local beforeStingers = getItemCount(eggs, "Stinger")
      if beforeStingers >= 250 and toyEvent and V48.cooldownReady("buy_vicious", (V48.state.viciousBuyFails >= 3) and 180 or 30) then
        setStatus("Claiming Vicious Bee (250 Stingers)...")
        pcall(callRemote, toyEvent, "Vicious Bee Claimer")
        task.wait(0.6)
        local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
        local claimedOK = false
        if okF and type(fr) == "table" then
          local frEggs = fr.Eggs or {}
          if findOwnedEggKey(frEggs, vicKeys) or getItemCount(frEggs, "Stinger") < beforeStingers then
            claimedOK = true
          end
        end
        if claimedOK then
          V48.state.viciousBuyFails = 0
          V48.state.viciousDiag = ""
          setStatus("Claimed Vicious Bee Egg!")
          return true
        end
        V48.state.viciousBuyFails = V48.state.viciousBuyFails + 1
        V48.state.viciousDiag = "ViciousFail"
        setStatus("ViciousFail (250+ Stingers)")
      end
    end
  else
    V48.state.viciousDiag = ""
  end

  -- A2. Gummy Bee Auto-Claim (2,500 Gumdrops via Pure-Remote ToyEvent, ZERO tweening!)
  if CONFIG.AUTO_GUMMY_BEE and not hiveInfo.hasGummy then
    local gumKey = findOwnedEggKey(eggs, gumKeys)
    if gumKey then
      local targetCell = emptyCell or V48.Hive.pickUnprotectedSlot(hiveInfo, true, nil, false)
      if targetCell and V48.cooldownReady("hatch_gummy", 20) then
        if hatchEggKeyAtHive(hive, hatchEvent, targetCell, gumKey, "Gummy Bee", emptyCell == nil) then
          setStatus("Hatched Gummy Bee!")
          V48.Webhook.notifyOnce("gummy_bee", "Gummy Bee Hatched", "Claimed & hatched Gummy Bee (" .. tostring(filledBees) .. "B).", 15277667)
          return true
        end
      end
    else
      local beforeGumdrops = getItemCount(eggs, "Gumdrops")
      if beforeGumdrops >= 2500 and toyEvent and V48.cooldownReady("buy_gummy", (V48.state.gummyBuyFails >= 3) and 180 or 45) then
        local gumToyName = "Gummy Bee Claimer"
        local toysFolder = workspace:FindFirstChild("Toys")
        if toysFolder then
          for _, child in ipairs(toysFolder:GetChildren()) do
            local ln = normStr(child.Name)
            if string.find(ln, "gummy", 1, true) and (string.find(ln, "claim", 1, true) or string.find(ln, "bee", 1, true)) then
              gumToyName = child.Name
              break
            end
          end
        end
        setStatus("Claiming Gummy Bee (2500 Gumdrops)...")
        pcall(callRemote, toyEvent, gumToyName)
        task.wait(0.6)
        local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
        local claimedGum = false
        if okF and type(fr) == "table" then
          local frEggs = fr.Eggs or {}
          if findOwnedEggKey(frEggs, gumKeys) or getItemCount(frEggs, "Gumdrops") < beforeGumdrops then
            claimedGum = true
          end
        end
        if claimedGum then
          V48.state.gummyBuyFails = 0
          setStatus("Claimed Gummy Bee Egg!")
          return true
        end
        V48.state.gummyBuyFails = V48.state.gummyBuyFails + 1
      end
    end
  end

  -- B. Vicious Bee Lv 12 Treat Ramp (Medium #6: buy up to 10,000 Treats/trip + 60s cooldown -> 10x fewer hive interruptions!)
  if CONFIG.AUTO_LEVEL_VICIOUS and filledBees >= 35 and hiveInfo.hasVicious and hiveInfo.viciousLevel < 12 and hiveInfo.viciousCell and hatchEvent then
    local floorH = math.floor((V48.state.nextQueueHoneyCost or 0) * 1.15)
    if V48.cooldownReady("level_vicious", 60) then
      local treats = getItemCount(eggs, "Treat")
      if treats < 1000 and itemEvent then
        local buyQty = (honey >= (floorH + 100000000)) and 10000 or ((honey >= (floorH + 10000000)) and 1000 or 0)
        if buyQty > 0 then
          local okT, freshT = V48.Tickets.buyTreats(buyQty, itemEvent, statsEvent)
          if okT and freshT then treats = freshT end
        end
      end
      if treats >= 100 then
        local feedQty = math.min(treats, 10000)
        runAtHive(hive, "Leveling Vicious (Lv" .. tostring(hiveInfo.viciousLevel) .. "->12, " .. tostring(feedQty) .. "T)...", function()
          pcall(callRemote, hatchEvent, hiveInfo.viciousCell.x, hiveInfo.viciousCell.y, "Treat", feedQty, false)
          task.wait(0.6)
          return true
        end)
        return true
      end
    end
  end

  -- C. Ticket Tent Strict Steps 4-5 ONLY after Steps 1-3 (Tabby, Cobalt, Festive) are all owned!
  for _, ev in ipairs(EVENT_BEE_ORDER) do
    if not (presentBees[ev.id] or findOwnedEggKey(eggs, ev.eggKeys)) then
      return false
    end
  end

  -- Step 4: Diamond Egg (400T each) — Critical #6: physical lid check unlocks cap=5 + sold-out exit unblocks Star Treats!
  local hasDiamondMask = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")
  local diamondEggs = getItemCount(eggs, "Diamond")
  if CONFIG.AUTO_DIAMOND_EGG_TICKETS and (not hasDiamondMask) and (not savedState.diamondEggTentSoldOut) and diamondEggs < 5 then
    if filledBees >= 30 and not savedState.lidDiamondEggClaimed then
      if V48.Tickets.tryClaimFreeLidDiamondEgg(eggs, filledBees, statsEvent) then
        return true
      end
    end
    local maxTicketCap = savedState.lidDiamondEggClaimed and 5 or 4
    if diamondEggs < maxTicketCap and tickets >= 400 and itemEvent and V48.isTicketBuyAllowed("DiamondEgg") and V48.cooldownReady("buy_diamond_egg_t", 30) then
      setStatus("Buying Diamond Egg (400T)...")
      for _, p in ipairs({
        { Category = "Eggs", Type = "Diamond", Amount = 1 },
        { Category = "Eggs", Type = "DiamondEgg", Amount = 1 },
        { Mute = true, Category = "TicketTent", Type = "Diamond Egg" },
      }) do
        local okD, resD = pcall(function() return itemEvent:InvokeServer("Purchase", p) end)
        if okD and type(resD) == "string" then
          local lrd = string.lower(resD)
          if string.find(lrd, "sold out", 1, true) or string.find(lrd, "out of stock", 1, true)
            or string.find(lrd, "limit", 1, true) or string.find(lrd, "max", 1, true) then
            savedState.diamondEggTentSoldOut = true
            saveState()
            break
          end
        end
        task.wait(0.45)
        local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
        if okF and type(fr) == "table" and getItemCount(fr.Eggs, "Diamond") > diamondEggs then
          setStatus("Bought Diamond Egg (" .. tostring(getItemCount(fr.Eggs, "Diamond")) .. "/5)!")
          return true
        end
      end
    end
    if not savedState.diamondEggTentSoldOut then
      return false -- Hold Tickets for Diamond Eggs before Star Treats!
    end
  end

  -- Step 4B: Post-SSA Puppy Bee (500T) AFTER Tabby/Cobalt/Festive + Diamond Mask + SSA, BEFORE Star Treats!
  if CONFIG.AUTO_PUPPY_BEE_POST_SSA and hasDiamondMask and (V48.state.hasAnySSA or V48.state.hasPopStar) and not presentBees["Puppy"] then
    local puppyEv = {
      id = "Puppy",
      display = "Puppy Bee",
      ticketCost = 500,
      eggKeys = { "Puppy", "PuppyBee", "PuppyEgg", "PuppyBeeJelly", "PuppyJelly" },
      buyTypes = { "Puppy", "PuppyBee", "Puppy Bee Egg", "Puppy Egg" },
    }
    local ownedPuppy = findOwnedEggKey(eggs, puppyEv.eggKeys)
    if ownedPuppy then
      local targetCell = emptyCell or V48.Hive.pickUnprotectedSlot(hiveInfo, true, nil, false)
      if targetCell and V48.cooldownReady("hatch_puppy", 20) then
        if hatchEggKeyAtHive(hive, hatchEvent, targetCell, ownedPuppy, "Puppy Bee", emptyCell == nil) then
          setStatus("Hatched Puppy Bee!")
          return true
        end
      end
      return false
    elseif tickets >= 500 and itemEvent then
      if buyEventBeeEgg(itemEvent, statsEvent, puppyEv, tickets) then
        return true
      end
      return false
    else
      return false -- Hold Tickets for Post-SSA Puppy Bee before Star Treats!
    end
  end

  -- Step 5: Star Treat (1000T each) -> feed ONLY to ungifted Event Bees in exact order: Tabby -> Festive -> Vicious -> Cobalt -> Puppy -> Gummy -> Photon
  if CONFIG.AUTO_STAR_TREAT and hatchEvent then
    local starTreats = getItemCount(eggs, "StarTreat")
    if starTreats > 0 and V48.cooldownReady("feed_star_treat", 20) then
      for _, evName in ipairs(V48.STAR_TREAT_ORDER) do
        local list = hiveInfo.byType[evName]
        if list then
          for _, rec in ipairs(list) do
            if not rec.gifted then
              runAtHive(hive, "Star Treat -> " .. evName .. " Bee...", function()
                pcall(callRemote, hatchEvent, rec.x, rec.y, "StarTreat", 1, false)
                task.wait(0.8)
                return true
              end)
              return true
            end
          end
        end
      end
    elseif tickets >= 1000 and itemEvent and V48.cooldownReady("buy_star_treat", 30) then
      local hasUngiftedTarget = false
      for _, evName in ipairs(V48.STAR_TREAT_ORDER) do
        local list = hiveInfo.byType[evName]
        if list then
          for _, rec in ipairs(list) do
            if not rec.gifted then hasUngiftedTarget = true; break end
          end
        end
        if hasUngiftedTarget then break end
      end
      if hasUngiftedTarget and V48.isTicketBuyAllowed("StarTreat") then
        setStatus("Buying Star Treat (1000T)...")
        for _, p in ipairs({
          { Category = "Eggs", Type = "StarTreat", Amount = 1 },
          { Mute = true, Category = "TicketTent", Type = "Star Treat" },
        }) do
          pcall(function() return itemEvent:InvokeServer("Purchase", p) end)
          task.wait(0.45)
          local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
          if okF and type(fr) == "table" and getItemCount(fr.Eggs, "StarTreat") > starTreats then
            setStatus("Bought Star Treat!")
            return true
          end
        end
      end
    end
  end

  return false
end

-- Medium #1 & Minor #1: Verified Black Bear Diamond Egg Cap ("Quest Of Legends" & post-Diamond Egg milestones), Bucko Counter, & Goo Hotshot (>= 5,000,000 Goo)!
function V48.Quests.analyzeQuests(stats)
  local qInfo = {
    blackBearDone = 0,
    buckoDone     = 0,
    buckoActive   = false,
    pandaActive   = false,
    hasGooHotshot = false,
  }
  if type(stats) ~= "table" then return qInfo end

  local qTbl = stats.Quests or stats.QuestData
  if type(qTbl) == "table" then
    local completed = qTbl.Completed or qTbl.CompletedQuests
    if type(completed) == "table" then
      for k, v in pairs(completed) do
        local name = (type(v) == "string" and v) or (type(k) == "string" and k) or ""
        local nn = string.gsub(normStr(name), "[^%w]", "")
        if V48.BLACK_BEAR_CAP_QUESTS[nn] then
          -- Completed Black Bear's Diamond Egg finale ("Quest Of Legends") or later -> stop Black Bear before Star Jelly / Mythic quests!
          qInfo.blackBearDone = math.max(qInfo.blackBearDone, 35)
        elseif string.find(nn, "blackbear", 1, true) then
          qInfo.blackBearDone = qInfo.blackBearDone + 1
        elseif string.find(nn, "bucko", 1, true) or string.find(nn, "bluehq", 1, true) then
          qInfo.buckoDone = qInfo.buckoDone + 1
        end
      end
    end
    local active = qTbl.Active or qTbl.ActiveQuests
    if type(active) == "table" then
      for k, v in pairs(active) do
        local s = normStr(tostring(k) .. " " .. tostring(type(v) == "table" and (v.Name or v.NPC or v.Pool or "") or v))
        if string.find(s, "panda", 1, true) then
          qInfo.pandaActive = true
        end
        if string.find(s, "bucko", 1, true) or string.find(s, "bluehq", 1, true) then
          qInfo.buckoActive = true
        end
      end
    end
    -- Check repeatable / NPC pool counters inside stats.Quests
    for _, subKey in ipairs({ "CompletedCount", "Counts", "NPCCounts", "Repeatable", "Pools" }) do
      local sub = qTbl[subKey]
      if type(sub) == "table" then
        for sk, sv in pairs(sub) do
          local nsk = normStr(sk)
          local nsv = tonumber(sv)
          if nsv and nsv > 0 then
            if string.find(nsk, "bucko", 1, true) and nsv > qInfo.buckoDone then qInfo.buckoDone = nsv end
            if string.find(nsk, "blackbear", 1, true) and nsv > qInfo.blackBearDone then qInfo.blackBearDone = nsv end
          end
        end
      end
    end
  end

  -- Check stats.Totals / NPCQuests counters + Goo Hotshot threshold (5,000,000 Goo!)
  for _, tKey in ipairs({ "Totals", "QuestTotals", "NPCQuests", "QuestCounts" }) do
    local tbl = stats[tKey]
    if type(tbl) == "table" then
      for k, v in pairs(tbl) do
        local nk = normStr(k)
        local nv = tonumber(v)
        if nv and nv > 0 then
          if string.find(nk, "blackbear", 1, true) and nv > qInfo.blackBearDone then qInfo.blackBearDone = nv end
          if (string.find(nk, "bucko", 1, true) or nk == "bluequests") and nv > qInfo.buckoDone then qInfo.buckoDone = nv end
        end
      end
      local totalGoo = tonumber(tbl.Goo or tbl.TotalGoo) or 0
      if totalGoo >= 5000000 then
        qInfo.hasGooHotshot = true
      end
    end
  end

  -- Also check stats.Badges.Goo (handles both numeric tier >= 2 AND string tier names like "Hotshot"/"Ace"/"Master"/"Grandmaster")
  local badges = stats.Badges
  if type(badges) == "table" then
    local gVal = badges.Goo or badges.GooBadge
    local gNum = tonumber(gVal)
    if gNum and gNum >= 2 then
      qInfo.hasGooHotshot = true
    elseif type(gVal) == "string" then
      local lg = string.lower(gVal)
      if string.find(lg, "hotshot", 1, true) or string.find(lg, "ace", 1, true) or string.find(lg, "master", 1, true) then
        qInfo.hasGooHotshot = true
      end
    end
  end

  -- Auto-infer Bucko Translator already given from live Bucko quest progress
  if (qInfo.buckoDone > 0 or qInfo.buckoActive) and not savedState.translatorsGiven["Bucko Bee"] then
    savedState.translatorsGiven["Bucko Bee"] = true
    saveState()
  end

  return qInfo
end

-- Critical #6: Verified remotes only (Translator delivery delegated to Atlas; WindShrineDonation verified by inventory drop; GiveQuestFromPool for Bucko Bee only!)
function V48.Quests.runQuestAndKeyItemRouting(stats, eggs, events, statsEvent)
  if not CONFIG.AUTO_QUEST_ROUTING then return false end

  -- 1. Spirit Petal #3 -> Wind Shrine (ONLY after Petal Belt & Petal Wand owned; verify SpiritPetal inventory decreased!)
  local pBelt, pWand, pShrine = V48.PETAL_ORDER[1], V48.PETAL_ORDER[2], V48.PETAL_ORDER[3]
  local petals = getItemCount(eggs, "SpiritPetal")
  if petals > 0
    and hasOwnedItem(stats, pBelt, "Accessory", "Belt")
    and hasOwnedItem(stats, pWand, "Collector", "Collector")
    and (not savedState.petalsUsed[pShrine])
    and V48.cooldownReady("petal_wind_shrine", 120) then
    local shrineEv = events and events:FindFirstChild("WindShrineDonation")
    if shrineEv then
      pcall(callRemote, shrineEv, "SpiritPetal", 1)
      task.wait(0.55)
      local okF, fr = pcall(function() return statsEvent:InvokeServer() end)
      if okF and type(fr) == "table" and getItemCount(fr.Eggs, "SpiritPetal") < petals then
        savedState.petalsUsed[pShrine] = true
        saveState()
        setStatus("Spirit Petal #3 -> " .. pShrine .. "!")
        return true
      end
    end
  end

  -- 2. Verified GiveQuestFromPool ONLY for real BSS pool NPCs (Bucko Bee post-Translator #1; storyline bears delegated to Atlas!)
  if V48.cooldownReady("quest_pool_pass", 90) then
    local poolEv = events and events:FindFirstChild("GiveQuestFromPool")
    if poolEv and (savedState.translatorsGiven["Bucko Bee"] or V48.state.buckoQuests > 0) then
      pcall(callRemote, poolEv, "Bucko Bee")
    end
  end
  return false
end

-- Module 6.1 & 6.2 (Medium #3): Split liveSig (volatile memory) vs jsonSig (persistent disk milestones only!)
function V48.Atlas.buildSyncPayload(stats, eggs, filledBees, hiveInfo, questInfo)
  local hasPopStar = V48.state.hasPopStar
  local tier = getFieldTierForBees(filledBees)
  local field1 = tier.field1
  local anchor = tier.anchor
  local convertPct = tier.convertPct or 95
  local maxGatherMin = tier.maxGatherMin or 10

  if filledBees >= 15 then
    field1 = "Pine Tree Forest"
    anchor = "UpperLeft"
    if hasPopStar then
      convertPct = 100
      maxGatherMin = 10
    else
      convertPct = 95
      maxGatherMin = 12
    end
  end

  local playerCount = #Players:GetPlayers()
  local cocoCrabOn = (filledBees >= 35) and hiveInfo.hasVicious and (hiveInfo.viciousLevel >= 12)
  local mondoOn = (filledBees >= 25) and (not hasPopStar) and (playerCount >= 5)
  local blackBearActive = (questInfo.blackBearDone < 35)
  local buckoActive = (savedState.translatorsGiven["Bucko Bee"] == true) or (questInfo.buckoDone > 0) or questInfo.buckoActive

  local toggles = {
    ladybug             = not hasPopStar,
    rhino               = not hasPopStar,
    rhinobeetle         = not hasPopStar,
    mantis              = filledBees >= 15,
    werewolf            = filledBees >= 15,
    kingbeetle          = filledBees >= 15,
    tunnelbear          = filledBees >= 15,
    vicious             = filledBees >= 15,
    roguevicious        = filledBees >= 15,
    viciousbee          = filledBees >= 15,
    coconutcrab         = cocoCrabOn,
    stumpsnail          = false,
    mondochick          = mondoOn,
    wealthclock         = true,
    blueberrydispenser  = true,
    gluedispenser       = questInfo.hasGooHotshot,
    antchallenge        = questInfo.pandaActive,
    nectarcondenser     = (V48.Planters.getDesiredNectarVial(stats, eggs, filledBees) ~= nil),
  }

  local quests = {
    blackbear   = blackBearActive,
    motherbear  = true,
    dapperbear  = true,
    sciencebear = true,
    pandabear   = true,
    spiritbear  = filledBees >= 35,
    buckobee    = buckoActive,
    onett       = filledBees >= 30,
  }

  local planterSlots = V48.Planters.getTargetRotation(stats, eggs, filledBees)
  local pSigParts = {}
  for _, ps in ipairs(planterSlots) do
    table.insert(pSigParts, ps.planter .. "@" .. ps.field)
  end
  local pSig = table.concat(pSigParts, ",")

  local jsonSig = table.concat({
    field1, tostring(convertPct), tostring(maxGatherMin), tostring(hasPopStar),
    tostring(cocoCrabOn), tostring(blackBearActive), tostring(buckoActive),
    tostring(questInfo.hasGooHotshot), pSig,
  }, "|")
  local liveSig = jsonSig .. "|" .. tostring(mondoOn) .. "|" .. tostring(questInfo.pandaActive) .. "|" .. tostring(toggles.nectarcondenser)

  return {
    field1       = field1,
    anchor       = anchor,
    convertPct   = convertPct,
    maxGatherMin = maxGatherMin,
    toggles      = toggles,
    quests       = quests,
    planterSlots = planterSlots,
    liveSig      = liveSig,
    jsonSig      = jsonSig,
  }
end

-- ==========================================
-- v57 CLEAN-ACCOUNT PURE-REMOTE DISPENSERS (ZERO GROUP REQUIRED!) & 49-BOT DISCORD WEBHOOK
-- ==========================================
function V48.Dispensers.runCleanDispensers(toyEvent, filledBees, hiveInfo, questInfo)
  if not (CONFIG.AUTO_FREE_DISPENSERS and toyEvent) then return false end
  if not V48.cooldownReady("clean_dispensers_tick", 15) then return false end

  local now = os.time()
  local toysFolder = workspace:FindFirstChild("Toys")

  local function resolveToyName(matchFn, fallbackName)
    if toysFolder then
      for _, child in ipairs(toysFolder:GetChildren()) do
        local ln = normStr(child.Name)
        -- Strictly reject any group-locked dispensers!
        if not (string.find(ln, "blueberry", 1, true) or string.find(ln, "strawberry", 1, true)
          or string.find(ln, "honeydispenser", 1, true) or string.find(ln, "treatdispenser", 1, true)) then
          if matchFn(ln) then
            return child.Name
          end
        end
      end
    end
    return fallbackName
  end

  local entries = {
    {
      key = "wealth_clock",
      ready = (filledBees >= 5),
      cd = 3660,
      match = function(ln) return string.find(ln, "wealthclock", 1, true) ~= nil end,
      fallback = "Wealth Clock",
      label = "Wealth Clock",
    },
    {
      key = "free_rj_dispenser",
      ready = (filledBees >= 15) and ((hiveInfo.giftedTypesDiscovered or 0) >= 1),
      cd = 79300,
      match = function(ln) return string.find(ln, "royaljelly", 1, true) ~= nil and string.find(ln, "free", 1, true) ~= nil end,
      fallback = "Free Royal Jelly Dispenser",
      label = "Free RJ Dispenser",
    },
    {
      key = "glue_dispenser",
      ready = (questInfo and questInfo.hasGooHotshot == true),
      cd = 79300,
      match = function(ln) return string.find(ln, "glue", 1, true) ~= nil and string.find(ln, "dispenser", 1, true) ~= nil end,
      fallback = "Glue Dispenser",
      label = "Glue Dispenser",
    },
    {
      key = "coconut_dispenser",
      ready = (filledBees >= 35) and hiveInfo.hasVicious and ((hiveInfo.viciousLevel or 0) >= 12),
      cd = 14500,
      match = function(ln) return string.find(ln, "coconut", 1, true) ~= nil and string.find(ln, "dispenser", 1, true) ~= nil end,
      fallback = "Coconut Dispenser",
      label = "Coconut Dispenser",
    },
  }

  for _, d in ipairs(entries) do
    local lastT = tonumber(savedState.dispenserLast[d.key]) or 0
    if d.ready and (now - lastT) >= d.cd then
      local toyName = resolveToyName(d.match, d.fallback)
      pcall(callRemote, toyEvent, toyName)
      savedState.dispenserLast[d.key] = now
      saveState()
      setStatus("Claimed " .. d.label .. " (Remote)")
      return true -- At most 1 dispenser claim per tick!
    end
  end
  return false
end

function V48.Webhook.send(title, desc, color)
  local url = CONFIG.DISCORD_WEBHOOK
  if type(url) ~= "string" or #url < 20 then return end
  local reqFn = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
  if type(reqFn) ~= "function" then return end

  local payload = HttpService:JSONEncode({
    embeds = {
      {
        title = "[" .. tostring(LocalPlayer.Name) .. "] " .. tostring(title or "BSS Update"),
        description = tostring(desc or ""),
        color = tonumber(color) or 3066993,
      },
    },
  })
  task.spawn(function()
    pcall(reqFn, {
      Url = url,
      Method = "POST",
      Headers = { ["Content-Type"] = "application/json" },
      Body = payload,
    })
  end)
end

function V48.Webhook.notifyOnce(key, title, desc, color)
  if type(key) ~= "string" or #key == 0 then return end
  if savedState.notified[key] then return end
  savedState.notified[key] = true
  saveState()
  V48.Webhook.send(title, desc, color)
end

function V48.Webhook.checkMilestones(stats, filledBees, hiveInfo)
  if hiveInfo.hasVicious then
    V48.Webhook.notifyOnce("vicious_bee", "Milestone: Vicious Bee", "Vicious Bee active (" .. tostring(filledBees) .. "B).", 3447003)
  end
  if hiveInfo.hasGummy then
    V48.Webhook.notifyOnce("gummy_bee", "Milestone: Gummy Bee", "Gummy Bee active (" .. tostring(filledBees) .. "B).", 15277667)
  end
  if hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat") then
    V48.Webhook.notifyOnce("bubble_mask", "Milestone: Bubble Mask", "Owned Bubble Mask (" .. tostring(filledBees) .. "B).", 3447003)
  end
  if hasOwnedItem(stats, "Porcelain Port-O-Hive", "Container", "Container") then
    V48.Webhook.notifyOnce("porcelain_hive", "Milestone: Porcelain Port-O-Hive", "Owned Porcelain Port-O-Hive (" .. tostring(filledBees) .. "B).", 16776960)
  end
  if hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat") then
    V48.Webhook.notifyOnce("diamond_mask", "Milestone: Diamond Mask", "Owned Diamond Mask (" .. tostring(filledBees) .. "B).", 3447003)
  end
  if V48.state.hasAnySSA or V48.state.hasPopStar then
    V48.Webhook.notifyOnce("supreme_star_amulet", "Milestone: Supreme Star Amulet", "Equipped Supreme Star Amulet (" .. tostring(filledBees) .. "B | " .. tostring(hiveInfo.giftedTypesDiscovered) .. "G).", 15844367)
  end
  if hasOwnedItem(stats, "Petal Belt", "Accessory", "Belt") then
    V48.Webhook.notifyOnce("petal_belt", "Milestone: Petal Belt", "Owned Petal Belt (" .. tostring(filledBees) .. "B).", 15277667)
  end
  if hasOwnedItem(stats, "Coconut Canister", "Container", "Container") then
    V48.Webhook.notifyOnce("coconut_canister", "Milestone: Coconut Canister", "Owned Coconut Canister (" .. tostring(filledBees) .. "B).", 3066993)
  end
  if hasOwnedItem(stats, "Tide Popper", "Collector", "Collector") then
    V48.Webhook.notifyOnce("tide_popper", "Milestone: Tide Popper", "Owned Tide Popper (" .. tostring(filledBees) .. "B).", 1752220)
  end
  if filledBees >= 40 then
    V48.Webhook.notifyOnce("bees_40", "Milestone: 40 Bees", "Reached 40 Bees (" .. tostring(hiveInfo.giftedTypesDiscovered) .. "G).", 3066993)
  end
  if filledBees >= 45 then
    V48.Webhook.notifyOnce("bees_45", "Milestone: 45 Bees", "Reached 45 Bees (" .. tostring(hiveInfo.giftedTypesDiscovered) .. "G).", 3066993)
  end
  if filledBees >= 50 then
    V48.Webhook.notifyOnce("bees_50", "Milestone: 50 Bees", "Reached 50 Bees (" .. tostring(hiveInfo.giftedTypesDiscovered) .. "G).", 15844367)
  end
end

function V48.Webhook.checkStuckWatchdog(honey, filledBees, hiveInfo)
  local now = os.time()
  local curH = math.floor(tonumber(honey) or 0)
  if V48.state.lastHoneyVal ~= curH or V48.state.lastHoneyMoveAt == 0 then
    V48.state.lastHoneyVal = curH
    V48.state.lastHoneyMoveAt = now
    return
  end
  local limitSec = math.max(60, (tonumber(CONFIG.STUCK_ALERT_MIN) or 60) * 60)
  if (now - V48.state.lastHoneyMoveAt) >= limitSec and V48.cooldownReady("wh_stuck_watchdog", 3600) then
    local mins = math.floor((now - V48.state.lastHoneyMoveAt) / 60)
    V48.Webhook.send(
      "Stuck-Bot Watchdog Alert",
      "Honey unchanged at **" .. fmtNum(curH) .. "** for **" .. tostring(mins) .. " min** (" .. tostring(filledBees) .. "B | " .. tostring(hiveInfo.giftedTypesDiscovered) .. "G).",
      15158332
    )
  end
end

task.spawn(function()
  local events       = ReplicatedStorage:WaitForChild("Events", 30)
  local itemEvent    = events and events:WaitForChild("ItemPackageEvent", 30)
  local statsEvent   = events and events:WaitForChild("RetrievePlayerStats", 30)
  local hatchEvent   = events and (events:FindFirstChild("ConstructHiveCellFromEgg") or events:WaitForChild("ConstructHiveCellFromEgg", 10))
  local hiveCmd      = events and events:FindFirstChild("PlayerHiveCommand")
  local toyEvent     = events and events:FindFirstChild("ToyEvent")
  local blenderEvent = events and events:FindFirstChild("BlenderCommand")
  local promoEvent   = events and events:FindFirstChild("PromoCodeEvent")
  if not (itemEvent and statsEvent) then
    setStatus("Error: BSS Events missing")
    return
  end

  -- PASSIVE WAIT FOR ATLAS: Huwag mag-claim ng hive! Hintayin lang makapag-claim si Atlas sa START_DELAY niya.
  local hive = nil
  while not hive and env.BSS_MACRO_BLUE_PROG_GEN == V48.state.gen do
    hive = getHiveData()
    if not hive then
      setStatus("Waiting for Atlas Hive...")
      task.wait(2)
    end
  end
  if env.BSS_MACRO_BLUE_PROG_GEN ~= V48.state.gen then return end

  -- Safe workspace toy/shop name scan (skipped in default Pure Remote Mode)
  introspectBSSForBasicEgg()

  local lastBlenderCheck = 0
  local codesDoneThisRun = false

  while env.BSS_MACRO_BLUE_PROG_GEN == V48.state.gen and task.wait(CONFIG.CHECK_INTERVAL) do
    local okLoop, errLoop = pcall(function()
      local ok, stats = pcall(function() return statsEvent:InvokeServer() end)
      if not ok or type(stats) ~= "table" then return end

      local curHive, totalSlots, filledBees, emptyCell, basicCells, presentBees = getHiveData(stats)
      if not curHive then
        setStatus("Waiting for Atlas Hive...")
        return
      end

      local honey, pollen, capacity = getCoreStats(stats)
      local eggs = stats.Eggs or {}

      -- 0A. Fresh account (0 bees): hatch 1st Basic Egg agad sa sariling hive
      if filledBees == 0 and emptyCell then
        buyAndHatchOneBasicEgg(curHive, itemEvent, toyEvent, hatchEvent, statsEvent, stats, emptyCell, filledBees, honey)
        return
      end

      -- Claim starter codes 1x per account pagkatapos ma-hatch ang 1st bee
      if not codesDoneThisRun then
        codesDoneThisRun = true
        claimStarterCodesOnce(promoEvent, statsEvent)
      end

      -- v57 Ordering Fix: Check equipped SSA FIRST so countDiscoveredGiftedTypes sees hasAnySSA/hasPopStar!
      local hasPopStar, hasAnySSA, currentStarTier, amuletStatsReadable = V48.Hive.checkEquippedSSA(stats)
      V48.state.filledBees = filledBees
      V48.state.hasPopStar = hasPopStar
      V48.state.hasAnySSA = hasAnySSA
      V48.state.starAmuletTier = currentStarTier
      V48.state.amuletStatsReadable = amuletStatsReadable

      local hiveInfo = V48.Hive.analyzeHive(stats, curHive, eggs)
      local questInfo = V48.Quests.analyzeQuests(stats)
      local hasPetalBelt = hasOwnedItem(stats, "Petal Belt", "Accessory", "Belt")
      local hasPetalWand = hasOwnedItem(stats, "Petal Wand", "Collector", "Collector")

      V48.state.hasGummy = hiveInfo.hasGummy
      V48.state.hasPetalBelt = hasPetalBelt
      V48.state.hasPetalWand = hasPetalWand
      V48.state.buckoQuests = questInfo.buckoDone
      V48.state.nextQueueHoneyCost = V48.computeNextQueueHoneyCost(
        stats, eggs, filledBees, totalSlots, emptyCell, hiveInfo, questInfo, hasPopStar
      )

      -- One-time SSA/Gifted stats diagnostic dump if unreadable or 40B+ stuck below 40G
      if (not V48.state.ssaStatsDebugDumped) and writefile
        and ((filledBees >= 25 and not amuletStatsReadable)
          or (filledBees >= 40 and not hasAnySSA and hiveInfo.giftedTypesDiscovered < 40)) then
        V48.state.ssaStatsDebugDumped = true
        pcall(function()
          local dLines = {
            "=== CUSTOM_PROG v59 SSA/GIFTED STATS DEBUG ===",
            "Bees=" .. tostring(filledBees) .. " GiftedDisc=" .. tostring(hiveInfo.giftedTypesDiscovered)
              .. " Tier=" .. tostring(currentStarTier) .. " Readable=" .. tostring(amuletStatsReadable),
          }
          for k, v in pairs(stats) do
            local lk = string.lower(tostring(k))
            if string.find(lk, "amulet", 1, true) or string.find(lk, "gifted", 1, true) or string.find(lk, "discover", 1, true) then
              if type(v) == "table" then
                local sub = {}
                local n = 0
                for sk, sv in pairs(v) do
                  n = n + 1
                  if n <= 20 then table.insert(sub, tostring(sk) .. "=" .. tostring(sv)) end
                end
                table.insert(dLines, tostring(k) .. ": {" .. table.concat(sub, ", ") .. "}")
              else
                table.insert(dLines, tostring(k) .. " = " .. tostring(v))
              end
            end
          end
          writefile("CUSTOM_PROG_SSA_STATS_DEBUG.txt", table.concat(dLines, "\n"))
        end)
      end

      -- 49-Bot Discord Milestones & Stuck-Bot Watchdog
      V48.Webhook.checkMilestones(stats, filledBees, hiveInfo)
      V48.Webhook.checkStuckWatchdog(honey, filledBees, hiveInfo)

      -- 0A-2. Atlas v1.0 Field Sync (default SYNC_ATLAS_ADVANCED=false -> ONLY proven 4 field string keys!)
      local atlasPayload = CONFIG.SYNC_ATLAS_ADVANCED and V48.Atlas.buildSyncPayload(stats, eggs, filledBees, hiveInfo, questInfo) or nil
      syncAtlasFieldsForBees(filledBees, atlasPayload)

      -- 0A-3. Event Bee Eggs (Tabby -> Cobalt -> Festive) & Silver/Gold Eggs sa REAL Empty Hive Slots lang
      local safeEmptyCell = (filledBees < totalSlots) and emptyCell or nil
      if handleEventAndSpecialEggs(curHive, itemEvent, hatchEvent, statsEvent, stats, safeEmptyCell, basicCells, presentBees) then
        return
      end

      -- 0A-4. Module 3: Vicious Bee (250 Stingers + 10K Treat Ramp) & Ticket Tent Steps 4-5 (Diamond Egg -> Star Treat)
      if V48.Tickets.runTicketAndVicious(curHive, hiveInfo, itemEvent, toyEvent, hatchEvent, statsEvent, stats, safeEmptyCell, presentBees, filledBees, honey) then
        return
      end

      -- 0B. Auto-RJ sa lahat ng non-gifted Basic Bee SA SARILING HIVE (Gifted Basic = AS IS!)
      if not hatchEvent and events then
        hatchEvent = events:FindFirstChild("ConstructHiveCellFromEgg")
      end
      if autoRJBasicBees(curHive, hatchEvent, statsEvent, stats, basicCells) then
        return
      end

      -- 0C. Pure Tween First-Egg Convert Fix (NO RESTART!)
      if handleFirstEggConvertStuck(curHive, hiveCmd, filledBees, pollen, capacity) then
        return
      end

      -- 0C-2. Clean-Account Pure-Remote Dispensers (NO group required) & Module 6.3 Quest/Petal #3 Routing
      V48.Dispensers.runCleanDispensers(toyEvent, filledBees, hiveInfo, questInfo)
      V48.Quests.runQuestAndKeyItemRouting(stats, eggs, events, statsEvent)

      local mainGearBlenderNeeds = {}
      local planterBlenderNeeds = {}
      local hasBubbleMask = hasOwnedItem(stats, "Bubble Mask", "Accessory", "Hat")
      local hasBluePortOHive = hasOwnedItem(stats, "Blue Port-O-Hive", "Container", "Container")
      local hasPorcelainDipper = hasOwnedItem(stats, "Porcelain Dipper", "Collector", "Collector")
      local hasPorcelainHive = hasOwnedItem(stats, "Porcelain Port-O-Hive", "Container", "Container")
      local hasDiamondMask = hasOwnedItem(stats, "Diamond Mask", "Accessory", "Hat")
      local hasCocoCanister = hasOwnedItem(stats, "Coconut Canister", "Container", "Container")
      local hasCocoClogs = hasOwnedItem(stats, "Coconut Clogs", "Accessory", "Boots")
      local earlySoftWaxNeeded = V48.getEarlySoftWaxNeeded(stats)

      -- Compute live Blender tag + ViciousFail diagnostic once for ALL HUD views
      local bStateHud = stats.BlenderState or stats.Blender
      local bCntHud = (type(bStateHud) == "table") and (tonumber(bStateHud.Count) or tonumber(bStateHud.count) or 0) or 0
      local bRecHud = (bCntHud > 0) and tostring(bStateHud.Recipe or bStateHud.recipe or "") or ""
      local bShortHud = (bRecHud ~= "") and (BLENDER_SHORT[bRecHud] or string.sub(bRecHud, 1, 7)) or ""
      local vicTag = (V48.state.viciousDiag ~= "") and (" | " .. V48.state.viciousDiag) or ""
      local liveBlendTag = ((bCntHud > 0 and bShortHud ~= "") and (" | B:" .. tostring(bCntHud) .. "x" .. bShortHud) or "") .. vicTag

      -- 0D. Parallel Auto-Buy Sprinklers (v58 Milestone-Gated, NO 1.15x Honey Deadlock, Badge-Cooldown Break!)
      if CONFIG.BUY_SPRINKLERS then
        local hasPortOHive = hasOwnedItem(stats, "Port-O-Hive", "Container", "Container")
        local hasMondoBelt = hasOwnedItem(stats, "Mondo Belt Bag", "Accessory", "Belt")
        local nowSp = os.time()
        for _, sp in ipairs(SPRINKLERS) do
          local holdForSSA = sp.holdPreSSA38 and (not hasPopStar) and ((hiveInfo.giftedTypesDiscovered or 0) >= 38)
          local gateOK = (filledBees >= sp.minBees)
            and ((not sp.needPortOHive) or hasPortOHive)
            and ((not sp.needBluePortOHive) or hasBluePortOHive)
            and ((not sp.needMondoBelt) or hasMondoBelt)
            and ((not sp.needPorcelain) or hasPorcelainHive)
            and ((not sp.needBubbleMask) or hasBubbleMask)
            and ((not sp.needDiamondMask) or hasDiamondMask)
            and ((not sp.needPopStar) or hasPopStar)
            and ((not sp.needPetalBelt) or hasPetalBelt)
            and (not holdForSSA)
          if gateOK and not hasOwnedItem(stats, sp.name, sp.cat, sp.slot) then
            if (itemFailCooldown[sp.name] or 0) <= nowSp and honey >= (sp.cost or 0) then
              if buyItem(itemEvent, statsEvent, sp.name, sp.cat, sp.slot, sp.cost or 0) then
                setStatus("Bought " .. sp.name .. "!")
                return
              end
            end
            break
          end
        end
      end

      -- 1. Parallel Green-Arrow Planters (Module 2: Exact Gates; CausticWax banned pre-48B!)
      if CONFIG.BUY_GREEN_PLANTERS then
        local seenPlanterMat = {}
        local curSoftWax = getItemCount(eggs, "SoftWax")
        local curBlueExt = getItemCount(eggs, "BlueExtract")
        for _, p in ipairs(GREEN_ARROW_PLANTERS) do
          if filledBees >= p.minBees and not hasOwnedItem(stats, p.name, p.cat) then
            local gateOK = ((not p.needPorcelain) or hasPorcelainHive)
              and ((not p.needBubbleMask) or hasBubbleMask)
              and ((not p.needBubbleOrBlueExt65) or hasBubbleMask or (curBlueExt >= 65))
            local swReq = (p.mats and tonumber(p.mats.SoftWax)) or 0
            local softWaxOK = p.exemptSoftWaxGuard or (not p.useSoftWaxGuard) or (curSoftWax >= (swReq + earlySoftWaxNeeded))

            if gateOK and softWaxOK and honey >= (p.cost or 0) and not hasMissingMats(eggs, p.mats) then
              if buyItem(itemEvent, statsEvent, p.name, p.cat) then
                setStatus("Bought " .. p.name)
                return
              end
            end

            if gateOK and p.mats and hasMissingCraftableMats(eggs, p.mats) then
              local pKeys = {}
              for mat in pairs(p.mats) do
                if V48.isRecipeAllowed(mat, eggs, filledBees) then table.insert(pKeys, mat) end
              end
              table.sort(pKeys)
              for _, mat in ipairs(pKeys) do
                local reqAmt = p.mats[mat]
                if getItemCount(eggs, mat) < reqAmt and not seenPlanterMat[mat] then
                  seenPlanterMat[mat] = true
                  table.insert(planterBlenderNeeds, { mat = mat, target = reqAmt, allowBuyRJ = (filledBees >= 30 and hasPorcelainDipper) })
                end
              end
            end
          end
        end
      end

      -- 2. Main Ordered Progression (tracks cumulative protectedMats)
      local seenGearMat = {}
      local cumulativeProtected = {}
      local statusShown = false
      local fallbackStatus = nil

      local function copyProtTable(tbl)
        local out = {}
        for k, v in pairs(tbl) do out[k] = v end
        return out
      end

      for _, step in ipairs(PROGRESSION) do
        local stepSkipped = false
        if step.optionalCobalt and CONFIG.SKIP_COBALT_FOR_DIAMOND then
          stepSkipped = true
        elseif step.type == "item" and step.needDiamondMask and (not hasDiamondMask) then
          stepSkipped = true
        elseif step.needViciousBeforeStinger and (not hiveInfo.hasVicious) then
          stepSkipped = true
        elseif step.needPetalBelt and (not hasPetalBelt) then
          stepSkipped = true
        elseif step.needCocoSet and not (hasCocoCanister and hasCocoClogs) then
          stepSkipped = true
        elseif step.minBuckoQuests and questInfo.buckoDone < step.minBuckoQuests then
          stepSkipped = true
        end

        if not stepSkipped then
          if step.type == "ssa_popstar" then
            local ssaDone = (CONFIG.ONE_ROLL_PER_STAR_AMULET and hasAnySSA) or hasPopStar
            if (not ssaDone) and hasDiamondMask and hiveInfo.giftedTypesDiscovered >= (step.minGiftedTypes or 40) then
              if not statusShown then
                statusShown = true
                setStatus("Supreme Star Amulet (" .. tostring(hiveInfo.giftedTypesDiscovered) .. "/40G) | " .. fmtNum(honey) .. "/10.0B" .. liveBlendTag)
              end
              if V48.Hive.runStarAmuletLadder(toyEvent, statsEvent, stats, hiveInfo, filledBees, honey, true) then
                return
              end
              break
            end

          elseif step.type == "item" then
            if not hasOwnedItem(stats, step.name, step.cat, step.slot) then
              local cost = step.cost or 0
              local missingMats = hasMissingMats(eggs, step.mats)
              local skipBlock = (step.nonBlockingOnMats == true and missingMats)

              if not statusShown then
                local rjTag = (EggShopState.lastRJDiag ~= "" and (os.time() - (EggShopState.lastRJTime or 0)) < 45)
                  and (" | " .. EggShopState.lastRJDiag) or ""
                local lineTxt
                if missingMats then
                  lineTxt = step.name .. " (Mats) | " .. fmtNum(honey) .. "/" .. fmtNum(cost) .. liveBlendTag .. rjTag
                elseif lastItemDiag[step.name] then
                  lineTxt = step.name .. " | " .. lastItemDiag[step.name] .. liveBlendTag .. rjTag
                else
                  lineTxt = step.name .. " | " .. fmtNum(honey) .. "/" .. fmtNum(cost) .. liveBlendTag .. rjTag
                end
                if skipBlock then
                  fallbackStatus = fallbackStatus or lineTxt
                else
                  statusShown = true
                  setStatus(lineTxt)
                end
              end

              -- Auto-buy missing direct RoyalJelly requirement (e.g. Elite Blue/Red Guard needs 5 RJ) if all other mats & Honey are ready!
              if missingMats and step.mats and step.mats.RoyalJelly and filledBees >= 15 and CONFIG.AUTO_BUY_RJ_FOR_BLENDER and (itemFailCooldown[step.name] or 0) <= os.time() then
                local needRJ = step.mats.RoyalJelly - AutoBuyRJ.getRJCount(eggs)
                if needRJ > 0 then
                  local otherMissing = false
                  for mK, mV in pairs(step.mats) do
                    if mK ~= "RoyalJelly" and getItemCount(eggs, mK) < mV then
                      otherMissing = true
                      break
                    end
                  end
                  local rjCost = needRJ * (CONFIG.RJ_UNIT_COST or 1000000)
                  if (not otherMissing) and honey >= (cost + rjCost) then
                    local boughtRJ, frRJ = AutoBuyRJ.buyExactAmount(needRJ, itemEvent, toyEvent, statsEvent, filledBees, honey)
                    if boughtRJ and type(frRJ) == "table" then
                      stats = frRJ
                      eggs = frRJ.Eggs or eggs
                      honey = getCoreStats(frRJ)
                      missingMats = hasMissingMats(eggs, step.mats)
                      skipBlock = (step.nonBlockingOnMats == true and missingMats)
                    end
                  end
                end
              end

              if honey >= cost and not missingMats then
                if buyItem(itemEvent, statsEvent, step.name, step.cat, step.slot) then
                  setStatus("Bought " .. step.name .. "!")
                  return
                end
              end

              local stageAllowed = ((step.phase ~= "late") or (filledBees >= 48))
                and ((not step.blendMinBees) or (filledBees >= step.blendMinBees))
                and ((not step.blendNeedBubbleMask) or hasBubbleMask)
              if stageAllowed and step.mats and hasMissingCraftableMats(eggs, step.mats) then
                local stepProt = copyProtTable(cumulativeProtected)
                for sm, sa in pairs(step.mats) do
                  if (stepProt[sm] or 0) < sa then
                    stepProt[sm] = sa
                  end
                end
                local matKeys = {}
                for mat in pairs(step.mats) do
                  if V48.isRecipeAllowed(mat, eggs, filledBees) then table.insert(matKeys, mat) end
                end
                table.sort(matKeys)
                for _, mat in ipairs(matKeys) do
                  local reqAmt = step.mats[mat]
                  if getItemCount(eggs, mat) < reqAmt and not seenGearMat[mat] then
                    seenGearMat[mat] = true
                    local blockedByNonRJ = false
                    if step.nonBlockingOnMats and not hasPorcelainHive then
                      for mk, mv in pairs(step.mats) do
                        local curCnt = getItemCount(eggs, mk)
                        if curCnt < mv and mk ~= "RoyalJelly" then
                          local rec = RECIPES[mk]
                          if not rec or not V48.isRecipeAllowed(mk, eggs, filledBees) then
                            blockedByNonRJ = true
                            break
                          elseif (tonumber(rec.RoyalJelly) or 0) == 0 and maxCraftable(stats, eggs, mk, stepProt) < (mv - curCnt) then
                            blockedByNonRJ = true
                            break
                          end
                        end
                      end
                    end
                    local canBuyRJForStep = (filledBees >= 30) and hasPorcelainDipper and (not blockedByNonRJ)
                    table.insert(mainGearBlenderNeeds, { mat = mat, target = reqAmt, allowBuyRJ = canBuyRJForStep, protectedMats = stepProt })
                  end
                end
              end

              if (stageAllowed or step.phase == "early") and step.mats then
                for pm, pa in pairs(step.mats) do
                  if (RECIPES[pm] or step.phase == "early") and (cumulativeProtected[pm] or 0) < pa then
                    cumulativeProtected[pm] = pa
                  end
                end
              end

              if (step.phase == "early" or CONFIG.STRICT_MIDGAME or (step.phase == "mid" and not missingMats)) and not skipBlock then
                break
              end
            end

          elseif step.type == "bees" then
            if filledBees < step.target then
              if step.needPopStar and not hasPopStar then
                if not statusShown then
                  fallbackStatus = fallbackStatus or ("Hold " .. tostring(step.target) .. "B for SSA Pop Star (" .. tostring(hiveInfo.giftedTypesDiscovered) .. "/40G)" .. liveBlendTag)
                end
              elseif step.needDiamondMask and not hasDiamondMask then
                if not statusShown then
                  fallbackStatus = fallbackStatus or ("Hold " .. tostring(step.target) .. "B for Diamond Mask" .. liveBlendTag)
                end
              else
                if not statusShown then
                  statusShown = true
                  if (not emptyCell) and totalSlots < step.target then
                    local nextSlot = totalSlots + 1
                    local needH = math.max(SLOT_MIN_COST[nextSlot] or 0, dynamicSlotCost[nextSlot] or 0)
                    if lastSlotDiag ~= "" then
                      setStatus("Slot #" .. tostring(nextSlot) .. " (" .. tostring(filledBees) .. "/" .. tostring(step.target) .. ") | " .. lastSlotDiag .. liveBlendTag)
                    else
                      setStatus("Slot #" .. tostring(nextSlot) .. " (" .. tostring(filledBees) .. "/" .. tostring(step.target) .. ") | " .. fmtNum(honey) .. "/" .. fmtNum(needH) .. liveBlendTag)
                    end
                  elseif lastEggDiag ~= "" then
                    setStatus("Bees " .. tostring(filledBees) .. "/" .. tostring(step.target) .. " | " .. lastEggDiag .. liveBlendTag)
                  else
                    local needEggH = EggShopState.getMinCost(filledBees)
                    local rjSuffix = (EggShopState.lastRJDiag ~= "" and (os.time() - (EggShopState.lastRJTime or 0)) < 45)
                      and (" | " .. EggShopState.lastRJDiag) or ""
                    setStatus("Bees " .. tostring(filledBees) .. "/" .. tostring(step.target) .. " | Egg: " .. fmtNum(honey) .. "/" .. fmtNum(needEggH) .. liveBlendTag .. rjSuffix)
                  end
                end

                if emptyCell and filledBees < totalSlots then
                  if buyAndHatchOneBasicEgg(curHive, itemEvent, toyEvent, hatchEvent, statsEvent, stats, emptyCell, filledBees, honey) then
                    return
                  end
                elseif totalSlots < step.target then
                  if buyHiveSlot(itemEvent, toyEvent, statsEvent, totalSlots, filledBees, honey) then
                    return
                  end
                end

                if step.phase == "early" or CONFIG.STRICT_MIDGAME then
                  break
                end
              end
            end
          end
        end
      end

      if not statusShown then
        if fallbackStatus then
          setStatus(fallbackStatus)
        else
          setStatus("All Steps Done! (" .. tostring(filledBees) .. "B | " .. tostring(hiveInfo.giftedTypesDiscovered) .. "G)" .. liveBlendTag)
        end
      end

      -- 2B. Module 5 Star Amulet Ladder (1x/tier, Bronze->Silver->Gold->Diamond->1x Supreme) & Hive Automation
      if V48.Hive.runStarAmuletLadder(toyEvent, statsEvent, stats, hiveInfo, filledBees, honey, false) then return end
      if V48.Hive.runStarEggGuardHatch(curHive, hiveInfo, hatchEvent, eggs) then return end
      if V48.Hive.runHiveTreatLeveler(curHive, hiveInfo, itemEvent, hatchEvent, statsEvent, stats, eggs, filledBees, honey) then return end
      if V48.Hive.runGiftedBasicRoller(curHive, hiveInfo, itemEvent, hatchEvent, statsEvent, stats, filledBees, honey) then return end
      if V48.Hive.runGifted29Collector(curHive, hiveInfo, itemEvent, toyEvent, hatchEvent, statsEvent, stats, eggs, filledBees, honey) then return end
      if V48.Hive.runFavFruitMythicGifting(curHive, hiveInfo, hatchEvent, stats, eggs, filledBees, cumulativeProtected) then return end
      if V48.Hive.runHiveComp(curHive, hiveInfo, itemEvent, toyEvent, hatchEvent, statsEvent, eggs, filledBees, honey) then return end

      -- 3. Auto-Blender + Exact Auto-Buy RJ (tuwing 12s; Main Gear -> Planters -> Bubble Mask pre-craft -> 35B+ Bubble+Porcelain Excess Craft!)
      local now = os.time()
      if now - lastBlenderCheck >= 12 then
        lastBlenderCheck = now
        local blenderNeeds = {}
        local planterProt = copyProtTable(cumulativeProtected)
        for _, item in ipairs(mainGearBlenderNeeds) do table.insert(blenderNeeds, item) end
        for _, item in ipairs(planterBlenderNeeds) do
          item.protectedMats = planterProt
          table.insert(blenderNeeds, item)
        end
        if filledBees >= 25 and not hasBubbleMask then
          local bgPre = {
            { mat = "BlueExtract", target = 50 },
            { mat = "Oil",         target = 25 },
            { mat = "Glitter",     target = 15 },
          }
          for _, bg in ipairs(bgPre) do
            if getItemCount(eggs, bg.mat) < bg.target and not seenGearMat[bg.mat] then
              table.insert(blenderNeeds, { mat = bg.mat, target = bg.target, allowBuyRJ = false, protectedMats = planterProt })
            end
          end
        end
        -- Critical #10: Gate excess Blender crafting strictly behind 35B+ AND Bubble Mask AND Porcelain Port-O-Hive!
        if filledBees >= 35 and hasBubbleMask and hasPorcelainHive then
          local excessRecipes = { "BlueExtract", "Oil", "Glitter", "Enzymes", "Glue", "RedExtract" }
          for _, recKey in ipairs(excessRecipes) do
            if not seenGearMat[recKey] then
              local canExcess = maxCraftable(stats, eggs, recKey, planterProt)
              if canExcess > 0 then
                local curOwned = getItemCount(eggs, recKey)
                table.insert(blenderNeeds, { mat = recKey, target = curOwned + canExcess, allowBuyRJ = false, protectedMats = planterProt })
              end
            end
          end
        end
        runAutoBlender(blenderEvent, itemEvent, toyEvent, statsEvent, stats, blenderNeeds, filledBees, honey)
      end
    end)
    if not okLoop and errLoop then
      local errStr = tostring(errLoop)
      setStatus("Err: " .. string.sub(errStr, 1, 28))
      if V48.cooldownReady("wh_loop_err", 1800) then
        V48.Webhook.send("Main Loop Runtime Error", "```" .. string.sub(errStr, 1, 400) .. "```", 15158332)
      end
    end
  end
end)
