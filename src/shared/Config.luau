-- Game-wide tuning, pigeon catalogue, upgrades, store items and all player-facing text (English + 繁體中文).
local Config = {}

Config.Flight = {
	Radius = 1.2, -- collision sphere of the pigeon (studs)
	WalkSpeed = 16,
	TurnGround = 2.6,
	TurnAir = 1.9,
	TakeoffVY = 22,
	TakeoffSpeed = 30,
	BaseSpeed = 38,
	MinSpeed = 18,
	MaxSpeed = 64,
	DiveMax = 84,
	Gravity = 34,
	GlideSink = -7,
	FlapVY = 15,
	FlapBoost = 3,
	DiveVY = -50,
	PullUp = 60,
	Ceiling = 320,
	FlapCost = 9,
	StaminaGround = 28,
	StaminaAir = 3,
	CarrySlow = 0.85, -- speed multiplier per carried pigeon
}

-- Rarity tiers: weight = spawn weight, income = coins per second in a coop, price = coins to recruit.
Config.Rarities = {
	{ key = "common", weight = 600, income = 1, price = 0, color = Color3.fromRGB(190, 196, 204) },
	{ key = "uncommon", weight = 250, income = 3, price = 40, color = Color3.fromRGB(96, 214, 120) },
	{ key = "rare", weight = 100, income = 9, price = 250, color = Color3.fromRGB(84, 160, 255) },
	{ key = "epic", weight = 38, income = 28, price = 1500, color = Color3.fromRGB(176, 108, 255) },
	{ key = "legendary", weight = 10, income = 90, price = 9000, color = Color3.fromRGB(255, 196, 40) },
	{ key = "mythic", weight = 2, income = 320, price = 60000, color = Color3.fromRGB(255, 92, 170) },
}

-- Breeds per rarity. Visual extras are interpreted by PigeonModel.
Config.Breeds = {
	street = { rarity = 1, body = Color3.fromRGB(143, 151, 165), neck = Color3.fromRGB(78, 143, 128) },
	rock = { rarity = 1, body = Color3.fromRGB(92, 98, 110), neck = Color3.fromRGB(70, 110, 120) },
	homer = { rarity = 2, body = Color3.fromRGB(122, 140, 170), neck = Color3.fromRGB(90, 130, 150), bars = true },
	tumbler = { rarity = 2, body = Color3.fromRGB(236, 232, 224), neck = Color3.fromRGB(150, 98, 70), spots = true },
	fantail = { rarity = 3, body = Color3.fromRGB(248, 248, 244), neck = Color3.fromRGB(220, 220, 214), fan = true },
	jacobin = { rarity = 3, body = Color3.fromRGB(150, 52, 44), neck = Color3.fromRGB(240, 236, 228), frill = true },
	pouter = { rarity = 4, body = Color3.fromRGB(180, 186, 200), neck = Color3.fromRGB(150, 160, 190), pouch = true },
	crowned = { rarity = 4, body = Color3.fromRGB(96, 130, 196), neck = Color3.fromRGB(70, 96, 170), crest = true },
	golden = { rarity = 5, body = Color3.fromRGB(240, 196, 70), neck = Color3.fromRGB(220, 150, 40), crest = true },
	royal = { rarity = 5, body = Color3.fromRGB(110, 70, 170), neck = Color3.fromRGB(230, 190, 60), crown = true },
	cosmic = { rarity = 6, body = Color3.fromRGB(30, 30, 60), neck = Color3.fromRGB(120, 60, 220), crown = true, glow = true },
	-- event-only breeds (never in normal spawns)
	dove = { rarity = 4, body = Color3.fromRGB(252, 252, 250), neck = Color3.fromRGB(245, 245, 240), fan = true, event = true },
	storm = { rarity = 5, body = Color3.fromRGB(70, 82, 104), neck = Color3.fromRGB(90, 220, 255), crest = true, glow = true, glowColor = Color3.fromRGB(90, 220, 255), event = true },
	-- world-boss egg exclusives
	cyber = { rarity = 5, body = Color3.fromRGB(150, 158, 170), neck = Color3.fromRGB(60, 230, 255), glow = true, glowColor = Color3.fromRGB(60, 230, 255), metal = true, event = true },
	phoenix = { rarity = 6, body = Color3.fromRGB(230, 90, 40), neck = Color3.fromRGB(255, 210, 70), crest = true, fan = true, glow = true, glowColor = Color3.fromRGB(255, 140, 40), event = true },
}
Config.BreedOrder = { "street", "rock", "homer", "tumbler", "fantail", "jacobin", "pouter", "crowned", "golden", "royal", "cosmic", "dove", "storm", "cyber", "phoenix" }

-- Mutations multiply income. chance = base chance per spawn (luck multiplies it).
Config.Mutations = {
	{ key = "gold", mult = 2, chance = 0.04 },
	{ key = "neon", mult = 3, chance = 0.015 },
	{ key = "rainbow", mult = 5, chance = 0.004 },
	{ key = "soaked", mult = 2.5, chance = 0 }, -- only from the typhoon event
}

-- Upgrades bought with coins. cost(level) = base * growth^level.
Config.Upgrades = {
	{ key = "speed", max = 5, base = 120, growth = 3 },
	{ key = "wing", max = 5, base = 90, growth = 3 },
	{ key = "slots", max = 6, base = 200, growth = 2.6 },
	{ key = "carry", max = 2, base = 600, growth = 8 },
	{ key = "beak", max = 5, base = 150, growth = 2.8 },
	{ key = "lock", max = 6, base = 250, growth = 2.6 }, -- egg vault lock HP
}
Config.BaseSlots = 6
Config.MaxSlots = 12
Config.BaseCarry = 1

function Config.UpgradeCost(key: string, level: number): number
	for _, u in Config.Upgrades do
		if u.key == key then
			return math.floor(u.base * u.growth ^ level)
		end
	end
	return math.huge
end

-- Store. Create the items in Creator Dashboard (Monetization) and paste their IDs here.
-- An ID of 0 shows the button as "coming soon".
Config.Store = {
	{ key = "luck", kind = "product", id = 0, robux = 49 },
	{ key = "coins", kind = "product", id = 0, robux = 99 },
	{ key = "vip", kind = "pass", id = 0, robux = 249 },
	{ key = "bag", kind = "pass", id = 0, robux = 149 },
}
Config.LuckMinutes = 15
Config.CoinPack = 5000

Config.Wild = { Max = 26, Lifetime = 150, SpawnEvery = 3 }
Config.Raid = { FirstAt = 180, Every = 360, Warning = 25, Duration = 90, LockHPPerPlayer = 60, Peck = 5, Drop = 8 }
Config.InteractRange = 10
-- Food pays base + this many seconds of your coop income, so it stays useful as you grow.
Config.Food = {
	crumb = { base = 5, secs = 2 },
	fries = { base = 12, secs = 4 },
	pizza = { base = 30, secs = 10 },
	hotdog = { base = 40, secs = 12 },
	suit = { base = 15, secs = 3 },
	coin = { base = 0, secs = 0 },
	-- nature
	seed = { base = 4, secs = 1.5 },
	berry = { base = 6, secs = 2 },
	apple = { base = 15, secs = 4 },
	worm = { base = 10, secs = 3 },
	grasshopper = { base = 18, secs = 5 },
	beetle = { base = 22, secs = 6 },
	butterfly = { base = 30, secs = 8 },
	goldbeetle = { base = 150, secs = 30 },
}
-- How many bugs roam at once, and how long fruit takes to grow back.
Config.Bugs = { grasshopper = 12, beetle = 10, butterfly = 9, worm = 3 }
Config.GoldBeetleChance = 0.06
Config.BugLifetime = 90
Config.Regrow = { tree = 40, bush = 45, feeder = 30 }
Config.TrashCooldown = 45
Config.MaxPizza = 8

-- Fairness: free rewards for everyone, and protection for small coops.
Config.GiftEvery = 600 -- seconds online between free gifts
Config.GiftSecs = 90 -- a gift pays this many seconds of income (minimum GiftMin)
Config.GiftMin = 150
Config.DailyBase = 250 -- daily login reward x streak day (max 7)
Config.ProtectIncome = 20 -- coops earning less than this per second can't be robbed
Config.ProtectRatio = 3 -- nor can coops earning 3x less than the thief
Config.RaidLuckSeconds = 180 -- winning a raid gives everyone free Server Luck
Config.VIPMult = 1.5

-- Combat
Config.PeckDamage = 10
Config.PeckPerLevel = 5 -- per "beak" upgrade level
Config.PeckRange = 8
Config.PeckCooldown = 0.45
Config.DropDamage = 15
Config.DropHoming = 12 -- air drops curve toward targets within this many studs
Config.DropHitRadius = 4
Config.Combat = {
	DartCharges = 3,
	DartRegen = 1.5, -- seconds per charge
	DartSpeed = 150,
	DartLife = 1.6,
	DartRange = 90,
	DartCone = 40, -- degrees: targets inside this cone get homed onto
	DartDamage = 12,
	DartPerBeak = 3,
	GustCooldown = 6,
	GustRadius = 14,
	GustDamage = 18,
	GustPerBeak = 4,
	DiveSpeed = 62, -- studs/s needed for a dive bomb
	DiveDown = 18,
	DiveDamage = 30,
	DivePerBeak = 6,
	RestTime = 3.5, -- flying creatures rest low after attacking
	RestDamageMult = 1.5,
}

-- Creatures you can defeat and recruit as coop guards. Ordered easy -> hard.
-- hp = health when challenged, range/cd = how they attack, guardRange/guardCd = as a coop guard,
-- flies = can chase pigeons in the air, scale = model size, reward = coins for helping defeat it.
Config.Creatures = {
	{ key = "rat", hp = 50, speed = 16, range = 5, cd = 1.8, guardRange = 7, guardCd = 2.0, flies = false, reward = 120, duty = 600 },
	{ key = "raccoon", hp = 110, speed = 18, range = 6, cd = 1.6, guardRange = 8, guardCd = 1.6, flies = false, reward = 300, duty = 720 },
	{ key = "goose", hp = 200, speed = 20, range = 7, cd = 1.3, guardRange = 10, guardCd = 1.2, flies = false, reward = 700, duty = 900 },
	{ key = "crow", hp = 160, speed = 30, range = 6, cd = 1.4, guardRange = 10, guardCd = 1.4, flies = true, scale = 1.3, reward = 600, duty = 900 },
	{ key = "seagull", hp = 260, speed = 34, range = 7, cd = 1.2, guardRange = 12, guardCd = 1.1, flies = true, scale = 1.6, reward = 1500, duty = 1200 },
	{ key = "hawk", hp = 600, speed = 44, range = 9, cd = 1.0, guardRange = 16, guardCd = 0.9, flies = true, scale = 2.4, reward = 5000, duty = 1500 },
}
Config.CreatureRespawn = 90
-- duty = seconds a tamed creature guards your coop before it leaves (beat it again to re-hire)

-- Eggs: creatures sometimes drop one when defeated (hold E to grab, like boss eggs).
Config.CreatureEggs = {
	rat = { tier = 1, chance = 0.12, eggMin = 1, eggMax = 2 },
	raccoon = { tier = 2, chance = 0.15, eggMin = 1, eggMax = 3 },
	goose = { tier = 3, chance = 0.18, eggMin = 2, eggMax = 3 },
	crow = { tier = 2, chance = 0.15, eggMin = 2, eggMax = 3 },
	seagull = { tier = 3, chance = 0.2, eggMin = 2, eggMax = 4 },
	hawk = { tier = 4, chance = 0.3, eggMin = 3, eggMax = 4 },
}
-- Eggs brought home go into the coop's egg vault and incubate (seconds, by egg tier).
-- Other players can break the vault lock by pecking it and steal eggs; the owner is alerted.
Config.EggHatch = { 60, 90, 180, 300, 480, 720 }
Config.Vault = { slots = 3, lockHP = 150, hpPerLevel = 80, regenDelay = 12, regenRate = 12, openTime = 20, alertCd = 12 }

-- World bosses: rare, long-interval, server-wide fights. Defeating one drops eggs that players
-- grab by holding E (an attack interrupts the grab). Eggs hatch at your coop.
-- base = model to scale up, eggMin/eggMax = rarity range of the chick, special = exclusive breed + chance.
Config.WorldBosses = {
	{ key = "ratking", tier = 3, weight = 50, base = "rat", scale = 3.5, flies = false, hpPer = 450, speed = 18, range = 9, cd = 1.4, reward = 1500, eggMin = 2, eggMax = 4 },
	{ key = "goosezilla", tier = 4, weight = 30, base = "goose", scale = 3, flies = false, hpPer = 800, speed = 20, range = 12, cd = 1.2, reward = 4000, eggMin = 3, eggMax = 5 },
	{ key = "thunderhawk", tier = 5, weight = 15, base = "hawk", scale = 4.5, flies = true, hpPer = 1400, speed = 38, range = 12, cd = 1.1, reward = 12000, eggMin = 4, eggMax = 5, special = "cyber", specialChance = 0.25 },
	{ key = "kaijugull", tier = 6, weight = 5, base = "seagull", scale = 6.5, flies = true, hpPer = 2400, speed = 36, range = 15, cd = 1.0, reward = 40000, eggMin = 4, eggMax = 6, special = "phoenix", specialChance = 0.2 },
}
Config.WorldBossFirst = 600 -- seconds after the server starts
Config.WorldBossGap = { 900, 1500 }
Config.WorldBossWarning = 45
Config.WorldBossLife = 300 -- leaves if not defeated in time
Config.BossEggLife = 120
Config.GrabTime = 2.5 -- seconds holding E to grab a boss egg

-- Levels and talents: XP from fighting, hunting, hatching, raids and bosses.
Config.XP = { perDamage = 0.2, bug = 3, hatch = 25, raid = 60, boss = 200, creatureKill = 40 }
function Config.XPNeed(level: number): number
	return math.floor(100 * level ^ 1.4)
end
Config.Talents = {
	{ key = "power", max = 10, per = 0.08 }, -- +8% damage on every attack
	{ key = "wings", max = 10, per = 3 }, -- +3 max speed, -4% flap cost
	{ key = "tough", max = 10, per = 0.06 }, -- lose 6% fewer coins when hit
	{ key = "quick", max = 10, per = 0.06 }, -- dart regen and gust cooldown 6% faster
	{ key = "greed", max = 10, per = 0.05 }, -- food is worth 5% more
}

-- Egg info for any egg source (world boss or creature): tier, eggMin, eggMax, special?, specialChance?
function Config.EggInfo(key: string)
	for _, b in Config.WorldBosses do
		if b.key == key then
			return b
		end
	end
	return Config.CreatureEggs[key]
end

function Config.Talent(key: string)
	for _, t in Config.Talents do
		if t.key == key then
			return t
		end
	end
	return nil
end

-- Competition. Boss damage ranking: #1 (MVP) gets a guaranteed top-rarity egg straight to their feet,
-- top 3 get bonus coins. The richest coop owner wears the Bounty crown: anyone may hit them, and
-- whoever knocks them out claims the bounty. Flying in someone's wake is faster (chase / race).
Config.BossRankBonus = { 1.0, 0.5, 0.25 } -- extra share of the boss reward for ranks 1..3
Config.Bounty = { min = 500, pct = 0.1, minPlayers = 2, refresh = 20 }
Config.Draft = { range = 16, cone = 0.8, speed = 1.2, stamina = 12 }

-- Rotating server events
Config.Events = {
	{ key = "typhoon", dur = 120, weight = 3 },
	{ key = "golden", dur = 90, weight = 2 },
	{ key = "breadrain", dur = 60, weight = 2 },
	{ key = "bosshawk", dur = 150, weight = 1 },
	{ key = "wedding", dur = 90, weight = 2 },
}
Config.EventFirstAt = 75
Config.EventGap = { 150, 240 }
Config.SoakChance = 0.05 -- per coop pigeon, every 15 s during a typhoon
Config.BossHPPerPlayer = 700
Config.BossReward = 1000

-- Sounds. Built-in Roblox files re-pitched; paste Creator Store IDs ("rbxassetid://123") into
-- the empty ones (pigeon coo, city ambience, rain, music) or replace any of them.
Config.Sounds = {
	flap = { id = "rbxasset://sounds/action_swim.mp3", vol = 0.22, pitch = 1.7 },
	land = { id = "rbxasset://sounds/action_jump_land.mp3", vol = 0.35, pitch = 1.5 },
	bonk = { id = "rbxasset://sounds/oof.ogg", vol = 0.45, pitch = 1.35 },
	hit = { id = "rbxasset://sounds/ouch.ogg", vol = 0.4, pitch = 1.5 },
	coin = { id = "rbxasset://sounds/volume_slider.ogg", vol = 0.45, pitch = 2.2 },
	splat = { id = "rbxasset://sounds/impact_water.mp3", vol = 0.45, pitch = 1.8 },
	thunder = { id = "rbxasset://sounds/impact_explosion_03.mp3", vol = 0.55, pitch = 0.45 },
	alarm = { id = "rbxasset://sounds/volume_slider.ogg", vol = 0.7, pitch = 0.7 },
	dive = { id = "rbxasset://sounds/action_falling.ogg", vol = 0.2, pitch = 1.25 },
	steps = { id = "rbxasset://sounds/action_footsteps_plastic.mp3", vol = 0.25, pitch = 2.2, loop = true },
	win = { id = "rbxasset://sounds/action_get_up.mp3", vol = 0.45, pitch = 1.5 },
	coo = { id = "", vol = 0.6, pitch = 1 },
	city = { id = "", vol = 0.25, pitch = 1, loop = true },
	rain = { id = "", vol = 0.4, pitch = 1, loop = true },
	music = { id = "", vol = 0.18, pitch = 1, loop = true },
}
-- Breeding: two coop pigeons lay an egg. The chick takes after a parent, may inherit a mutation,
-- and sometimes is a rarer breed. Cost = (parents' income) x CostSecs. Time grows with rarity.
Config.Breeding = {
	CostSecs = 30,
	BaseTime = 45,
	TimeMul = 30,
	TimePow = 1.6,
	UpgradeChance = 0.10,
	InheritChance = 0.30,
	SameMutChance = 0.60,
	MutationBoost = 2, -- normal mutation roll x2 for chicks
}

-- Index: every breed x mutation you own at least once. Each discovery = +1% coop income.
Config.DexMutations = { "", "gold", "neon", "rainbow", "soaked" }
Config.DexBonus = 0.01
Config.DexMilestones = { { n = 10, coins = 1000 }, { n = 25, coins = 5000 }, { n = 40, coins = 20000 }, { n = 55, coins = 60000 } }

function Config.BreedCost(a: { b: string, m: string? }, b: { b: string, m: string? }): number
	return (Config.Income(a) + Config.Income(b)) * Config.Breeding.CostSecs
end

function Config.BreedTime(a: { b: string, m: string? }, b: { b: string, m: string? }): number
	local ra = (Config.Breeds[a.b] or Config.Breeds.street).rarity
	local rb = (Config.Breeds[b.b] or Config.Breeds.street).rarity
	local r = math.max(ra, rb)
	return math.floor(Config.Breeding.BaseTime + Config.Breeding.TimeMul * r ^ Config.Breeding.TimePow)
end

function Config.Clock(secs: number): string
	secs = math.max(0, math.ceil(secs))
	if secs >= 3600 then
		return string.format("%d:%02d:%02d", secs // 3600, (secs % 3600) // 60, secs % 60)
	end
	return string.format("%d:%02d", secs // 60, secs % 60)
end

-- Getting hit costs coins (they scatter on the ground for anyone to grab).
-- When your coins hit zero you're knocked out and respawn at your coop.
Config.HitLossPct = 0.04
Config.HitLossMin = 10
Config.HitMult = { car = 1.5, creature = 1.5, guard = 1, cat = 1, peck = 0.75, splat = 0.5 }
Config.CoinLifetime = 30
Config.ComboWindow = 3.5 -- seconds between pickups to keep a combo
Config.ComboStep = 0.1 -- +10% per combo step
Config.ComboMax = 10
Config.GuardShare = 0.15 -- deal at least this share of a creature's health to recruit it

function Config.Creature(key: string)
	for _, c in Config.Creatures do
		if c.key == key then
			return c
		end
	end
	return nil
end

local S = {}
S.en = {
	title = "Pigeon Empire",
	welcomeTitle = "Build your pigeon empire!",
	welcomeBody = "Fly around the city and recruit wild pigeons. Bring them home to your rooftop coop, where they earn coins every second. Rare pigeons hide on high rooftops. Steal from other coops, guard your own, and team up when Pest Control raids the city.",
	welcomeKeys = "Space take off / flap · A/D turn · W/S speed · Shift dive (crash into enemies!) · E interact · R peck · T feather dart · G wing gust · F air drop · Q coo",
	play = "Let's fly!",
	coins = "%s",
	perSec = "+%s/s",
	carry = "Carrying %d/%d",
	stamina = "Stamina",
	coop = "Coop %d/%d",
	up_lock = "Vault Lock",
	up_lock_d = "Your egg vault lock gets +80 HP",
	pVault = "Egg vault %d/%d",
	pVaultLock = "Peck the vault lock! %d/%d",
	pVaultSteal = "Steal an egg!",
	tVaultEmpty = "That vault is empty",
	tVaultHit = "%s is pecking your egg vault! Fly home!",
	tVaultOpen = "%s broke your vault lock! Defend your eggs!",
	tVaultBroke = "Vault lock broken! Grab an egg (E) before it closes",
	tEggStolen = "%s stole your %s egg!",
	tEggStole = "You stole a %s egg! Fly it home",
	tEggBack = "Your stolen egg came back to the vault",
	tVaultStored = "%s egg stored in your vault · hatches in %s",
	tVaultFull = "Your egg vault is full",
	tEggReady = "Egg ready but your coop is full",
	tEggDrop = "The %s dropped an egg! Hold E to grab it",
	tGuardOff = "Your %s guard went off duty. Beat one again to re-hire it",
	tGuardRenew = "%s guard re-hired!",
	guardLeft = "On duty %s",
	vaultTag = "EGG VAULT",
	btnUpgrades = "Upgrades",
	btnStore = "Store",
	close = "Close",
	upTitle = "Upgrades",
	up_speed = "Wing speed",
	up_speed_d = "Max flight speed +6 per level",
	up_wing = "Endurance",
	up_wing_d = "Flapping costs 10% less stamina per level",
	up_slots = "Coop space",
	up_slots_d = "+1 pigeon slot in your coop",
	up_carry = "Strong feet",
	up_carry_d = "Carry one more pigeon at a time",
	lvl = "Lv %d",
	maxed = "MAX",
	buy = "%s coins",
	storeTitle = "Store",
	store_luck = "Server Luck x2",
	store_luck_d = "Rarer pigeons and mutations for everyone in the server for 15 minutes",
	store_coins = "Coin bag",
	store_coins_d = "+5,000 coins",
	store_vip = "VIP Coop",
	store_vip_d = "Your coop earns 50% more coins forever",
	store_bag = "Pigeon backpack",
	store_bag_d = "Carry +1 pigeon forever",
	soon = "Coming soon",
	owned = "Owned",
	pRecruit = "Recruit",
	pRecruitPrice = "Recruit · %s",
	pSteal = "Steal!",
	pSell = "Sell · +%s",
	pSellConfirm = "Press again to sell",
	pPeck = "Peck the lock!",
	tFull = "Your coop is full. Upgrade space or sell a pigeon",
	tCarryFull = "Your feet are full. Fly home first",
	tTired = "Too tired... land somewhere to rest",
	tPoor = "Not enough coins",
	tDeposit = "%s moved into your coop!",
	tStolenFrom = "%s is stealing your %s!",
	tStole = "You stole a %s! Fly home fast",
	tDropped = "You dropped the pigeon!",
	tNoPlot = "All coops are taken in this server",
	tSold = "Sold for %s coins",
	tUpgraded = "Upgraded!",
	tLuck = "%s turned on Server Luck x2!",
	tBought = "Thanks for your purchase!",
	tRareSpawn = "A %s appeared somewhere in the city!",
	pTrash = "Knock over",
	tProtected = "This coop is protected (new player or much smaller than yours)",
	btnGift = "Free gift!",
	btnGiftWait = "Gift %s",
	tGift = "Free gift: +%s coins",
	tDaily = "Day %d login bonus: +%s coins",
	tRaidLuck = "Raid won! Free Server Luck x2 for everyone",
	up_beak = "Sharp beak",
	up_beak_d = "Stronger peck, dart, gust and dive bomb",
	btnPeck = "Peck",
	btnDart = "Dart",
	btnGust = "Gust",
	darts = "Darts",
	gust = "Gust",
	ready = "ready",
	btnGuards = "Guards",
	guardsTitle = "Coop guards",
	guardsBody = "Defeat creatures around the city to hire them. A guard works for a limited time (stronger ones longer), then leaves: beat one again to re-hire. It attacks anyone who comes to steal birds or eggs.",
	guardOn = "On duty",
	guardSet = "Station",
	guardLocked = "Not tamed",
	tTamed = "You tamed a %s! Station it from the Guards menu",
	tGuardSet = "%s is now guarding your coop",
	tDefeated = "%s defeated! +%s coins",
	c_rat = "Rat",
	c_rat_d = "Lives by the trash cans. As a guard: nips thieves on your deck",
	c_raccoon = "Raccoon",
	c_raccoon_d = "Prowls a sidewalk near a coop tower. As a guard: faster, longer reach",
	c_goose = "Goose",
	c_goose_d = "Rules the park. As a guard: big honking knockbacks",
	c_crow = "Crow",
	c_crow_d = "Nests on a rooftop. As a guard: chases thieves into the air",
	c_seagull = "Seagull",
	c_seagull_d = "Circles a high roof. As a guard: fast flyer with long reach",
	c_hawk = "Hawk",
	c_hawk_d = "The boss of the tallest tower. As a guard: almost nobody gets out with your pigeons",
	raidWarn = "PEST CONTROL RAID in %ds",
	raidActive = "RAID! Break the cage lock · %ds",
	raidWin = "The flock broke free! Pigeons are returning home",
	raidFail = "Pest Control got away with the pigeons...",
	raidTaken = "Pest Control grabbed your %s! Break the cage to get it back",
	luckOn = "Server Luck x2 · %s",
	r_common = "Common",
	r_uncommon = "Uncommon",
	r_rare = "Rare",
	r_epic = "Epic",
	r_legendary = "Legendary",
	r_mythic = "Mythic",
	b_street = "Street Pigeon",
	b_rock = "Rock Dove",
	b_homer = "Racing Homer",
	b_tumbler = "Tumbler",
	b_fantail = "Fantail",
	b_jacobin = "Jacobin",
	b_pouter = "Pouter",
	b_crowned = "Crowned Pigeon",
	b_golden = "Golden Dove",
	b_royal = "Royal Pigeon",
	b_cosmic = "Cosmic Pigeon",
	m_gold = "Gold",
	m_neon = "Neon",
	m_rainbow = "Rainbow",
	m_soaked = "Soaked",
	b_dove = "Wedding Dove",
	b_storm = "Storm Pigeon",
	c_bosshawk = "Giant Hawk",
	ev_typhoon = "Typhoon!",
	ev_typhoon_d = "Strong winds and rain. Storm Pigeons appear on rooftops, and coop pigeons may become Soaked (x2.5)",
	ev_golden = "Golden Hour",
	ev_golden_d = "Mutations are 5x more likely",
	ev_breadrain = "Bread Rain",
	ev_breadrain_d = "Crumbs are falling all over the city!",
	ev_bosshawk = "Giant Hawk Attack!",
	ev_bosshawk_d = "Team up and take it down for a big reward",
	ev_wedding = "Wedding in the park",
	ev_wedding_d = "Wedding Doves and rice around the fountain",
	tEvent = "Event: %s",
	tBossDown = "The Giant Hawk was defeated! +%s coins",
	tSoaked = "Your %s got Soaked in the storm! (x2.5)",
	combo = "COMBO x%d",
	tKO = "You got knocked out! Back to your coop",
	b_cyber = "Cyber Pigeon",
	b_phoenix = "Phoenix Pigeon",
	c_ratking = "Rat King",
	c_goosezilla = "Goosezilla",
	c_thunderhawk = "Thunder Hawk",
	c_kaijugull = "Kaiju Gull",
	bossWarn = "WORLD BOSS incoming: %s · %ds",
	bossActive = "WORLD BOSS: %s · %s left",
	bossEggs = "The %s dropped eggs! Hold E to grab one",
	bossGone = "The %s flew off...",
	tBossReward = "You helped defeat the %s! +%s coins",
	pGrab = "Hold to grab egg",
	tGrabbed = "You grabbed a %s egg! Fly it home to hatch",
	tGrabCut = "Grab interrupted!",
	tEggHatch = "Your boss egg hatched: %s!",
	eggTier = "%s egg",
	btnTalents = "Talents",
	talTitle = "Level %d",
	talBody = "Earn XP by fighting, hunting bugs, hatching eggs, raids and world bosses. Each level gives 1 talent point.",
	talPoints = "%d points to spend",
	tal_power = "Power",
	tal_power_d = "+8% damage on every attack",
	tal_wings = "Wings",
	tal_wings_d = "+3 top speed, flapping costs 4% less",
	tal_tough = "Tough",
	tal_tough_d = "Lose 6% fewer coins when hit",
	tal_quick = "Quick",
	tal_quick_d = "Darts recharge and gust cools down 6% faster",
	tal_greed = "Greedy",
	tal_greed_d = "Food is worth 5% more",
	tLevelUp = "Level up! Lv %d · +1 talent point",
	draft = "DRAFTING!",
	tMVP = "MVP! You dealt the most damage to the %s · a rare egg is yours",
	tRank = "Boss damage rank #%d · +%s bonus coins",
	bossRank = "Damage #%d · %s",
	tBountyOn = "You're the richest pigeon: you wear the BOUNTY crown. Anyone can hit you now!",
	tBountyNew = "%s now wears the BOUNTY crown · knock them out for coins",
	tBountyClaim = "%s claimed the bounty on %s! +%s",
	bounty = "BOUNTY",
	lvShort = "Lv %d",
	btnStyle = "Style",
	styleTitle = "Your look",
	styleSkins = "Feathers (unlocked by your Index)",
	styleHats = "Accessories",
	crownLocked = "Own a Legendary or Mythic pigeon to unlock",
	hat_ = "None",
	hat_cap = "Cap",
	hat_tophat = "Top hat",
	hat_shades = "Shades",
	hat_bowtie = "Bow tie",
	hat_headphones = "Headphones",
	hat_party = "Party hat",
	hat_crown = "Crown",
	touchHint = "Left: steer · Right buttons: flap, dive, peck, dart, gust, drop, grab, coo",
	btnDex = "Index",
	dexTitle = "Pigeon Index",
	dexBody = "%d / %d discovered · coop income +%d%%. Discover new breeds and mutations by owning them.",
	normal = "Normal",
	unknown = "???",
	pNest = "Breeding nest",
	pHatch = "Hatch the egg!",
	breedTitle = "Breeding nest",
	breedBody = "Pick two pigeons from your coop. They lay an egg: the chick takes after a parent, may inherit a mutation, and has a 10% chance to be a rarer breed. Parents stay in your coop.",
	breedStart = "Breed · %s coins · %s",
	breedBusy = "Egg warming up · %s left",
	breedReady = "The egg is ready! Press E at your nest",
	breedNeed = "You need at least 2 pigeons in your coop",
	tEgg = "An egg was laid! It hatches in %s",
	tHatched = "It hatched: %s!",
	tDexNew = "New in the Index: %s (+1%% income)",
	tDexMilestone = "Index milestone! +%s coins",
	tNoEgg = "Your nest is already busy",
	pShake = "Shake the tree",
	pPick = "Pick berries",
	pFeeder = "Knock the bird feeder",
	btnInteract = "Grab",
	btnDrop = "Drop",
	btnFlap = "Flap",
	btnDive = "Dive",
	btnCoo = "Coo",
}
S.zh = {
	title = "鴿子帝國",
	welcomeTitle = "打造你的鴿子帝國！",
	welcomeBody = "在城市裡飛來飛去招募野鴿，把牠們帶回你的屋頂鴿舍，牠們每秒都會幫你賺錢。稀有的鴿子常躲在高樓屋頂。偷別人的鴿子、守好自己的鴿舍；PEST CONTROL 來掃蕩時，跟大家合作打破鳥籠！",
	welcomeKeys = "空白鍵 起飛／拍翅 · A／D 轉彎 · W／S 加減速 · Shift 俯衝（可撞擊敵人）· E 互動 · R 啄 · T 羽毛鏢 · G 振翅風壓 · F 空投 · Q 咕咕",
	play = "起飛！",
	coins = "%s",
	perSec = "+%s/秒",
	carry = "攜帶 %d/%d",
	stamina = "體力",
	coop = "鴿舍 %d/%d",
	up_lock = "蛋櫃鎖",
	up_lock_d = "蛋櫃的鎖血量 +80",
	pVault = "蛋櫃 %d/%d",
	pVaultLock = "啄開蛋櫃鎖！%d/%d",
	pVaultSteal = "偷一顆蛋！",
	tVaultEmpty = "這個蛋櫃是空的",
	tVaultHit = "%s 正在啄你的蛋櫃！快回家！",
	tVaultOpen = "%s 打破了你的蛋櫃鎖！快保護你的蛋！",
	tVaultBroke = "蛋櫃鎖打破了！趁關上前按 E 偷蛋",
	tEggStolen = "%s 偷走了你的 %s 蛋！",
	tEggStole = "你偷到一顆 %s 蛋！帶回家",
	tEggBack = "被偷的蛋回到蛋櫃了",
	tVaultStored = "%s 蛋放進蛋櫃 · %s 後孵化",
	tVaultFull = "蛋櫃滿了",
	tEggReady = "蛋孵好了，但鴿舍滿了",
	tEggDrop = "%s 掉了一顆蛋！長按 E 搶",
	tGuardOff = "你的保鑣 %s 下班了，再打敗一隻才能重新僱用",
	tGuardRenew = "保鑣 %s 續約了！",
	guardLeft = "值勤剩 %s",
	vaultTag = "蛋櫃",
	btnUpgrades = "升級",
	btnStore = "商店",
	close = "關閉",
	upTitle = "升級",
	up_speed = "翅膀速度",
	up_speed_d = "每級最高飛行速度 +6",
	up_wing = "耐力",
	up_wing_d = "每級拍翅體力消耗 -10%",
	up_slots = "鴿舍空間",
	up_slots_d = "鴿舍多 1 個位子",
	up_carry = "強壯雙腳",
	up_carry_d = "一次可以多帶 1 隻鴿子",
	lvl = "Lv %d",
	maxed = "已滿級",
	buy = "%s 金幣",
	storeTitle = "商店",
	store_luck = "全伺服器幸運 x2",
	store_luck_d = "15 分鐘內，伺服器裡所有人遇到稀有鴿和變種的機率提高",
	store_coins = "金幣袋",
	store_coins_d = "+5,000 金幣",
	store_vip = "VIP 鴿舍",
	store_vip_d = "鴿舍收入永久 +50%",
	store_bag = "鴿子背包",
	store_bag_d = "永久多帶 1 隻鴿子",
	soon = "即將推出",
	owned = "已擁有",
	pRecruit = "招募",
	pRecruitPrice = "招募 · %s",
	pSteal = "偷走！",
	pSell = "賣掉 · +%s",
	pSellConfirm = "再按一次確認賣掉",
	pPeck = "啄鎖！",
	tFull = "鴿舍滿了，升級空間或賣掉一隻",
	tCarryFull = "腳上已經抓滿了，先飛回家",
	tTired = "好累⋯⋯先找地方降落休息",
	tPoor = "金幣不夠",
	tDeposit = "%s 住進你的鴿舍了！",
	tStolenFrom = "%s 正在偷你的 %s！",
	tStole = "你偷到一隻 %s！快飛回家",
	tDropped = "鴿子被弄掉了！",
	tNoPlot = "這個伺服器的鴿舍都被佔滿了",
	tSold = "賣了 %s 金幣",
	tUpgraded = "升級成功！",
	tLuck = "%s 開啟了全伺服器幸運 x2！",
	tBought = "感謝購買！",
	tRareSpawn = "城市某處出現了一隻 %s！",
	pTrash = "撞倒垃圾桶",
	tProtected = "這個鴿舍受到保護（新玩家，或規模比你小很多）",
	btnGift = "領免費禮物！",
	btnGiftWait = "禮物 %s",
	tGift = "免費禮物：+%s 金幣",
	tDaily = "第 %d 天登入獎勵：+%s 金幣",
	tRaidLuck = "掃蕩勝利！全伺服器免費幸運 x2",
	up_beak = "尖嘴",
	up_beak_d = "提升啄擊、羽毛鏢、風壓和俯衝撞擊的傷害",
	btnPeck = "啄",
	btnDart = "鏢",
	btnGust = "風壓",
	darts = "羽毛鏢",
	gust = "風壓",
	ready = "可用",
	btnGuards = "保鑣",
	guardsTitle = "鴿舍保鑣",
	guardsBody = "打敗城市裡的生物就能僱用牠們當保鑣。保鑣有值勤時間（越強越久），時間到就會離開，要再打敗一次才能續約。有人來偷鴿子或蛋時，牠會攻擊對方。",
	guardOn = "值勤中",
	guardSet = "派駐",
	guardLocked = "尚未收服",
	tTamed = "你收服了 %s！到保鑣選單派駐",
	tGuardSet = "%s 開始守護你的鴿舍",
	tDefeated = "打敗了 %s！+%s 金幣",
	c_rat = "老鼠",
	c_rat_d = "住在垃圾桶附近。當保鑣：會咬甲板上的小偷",
	c_raccoon = "浣熊",
	c_raccoon_d = "在某座鴿舍塔附近的人行道遊蕩。當保鑣：更快、攻擊範圍更大",
	c_goose = "鵝",
	c_goose_d = "公園的霸主。當保鑣：大聲叫、把小偷撞得很遠",
	c_crow = "烏鴉",
	c_crow_d = "在某棟屋頂築巢。當保鑣：會飛上天追小偷",
	c_seagull = "海鷗",
	c_seagull_d = "在高樓頂盤旋。當保鑣：飛得快、攻擊範圍大",
	c_hawk = "老鷹",
	c_hawk_d = "最高那棟樓的頭目。當保鑣：幾乎沒人能帶著你的鴿子逃走",
	raidWarn = "PEST CONTROL 掃蕩倒數 %d 秒",
	raidActive = "掃蕩中！打破鳥籠的鎖 · %d 秒",
	raidWin = "鴿群逃出來了！鴿子正在飛回家",
	raidFail = "PEST CONTROL 把鴿子帶走了⋯⋯",
	raidTaken = "PEST CONTROL 抓走了你的 %s！打破鳥籠把牠救回來",
	luckOn = "全伺服器幸運 x2 · %s",
	r_common = "普通",
	r_uncommon = "少見",
	r_rare = "稀有",
	r_epic = "史詩",
	r_legendary = "傳說",
	r_mythic = "神話",
	b_street = "街頭鴿",
	b_rock = "岩鴿",
	b_homer = "賽鴿",
	b_tumbler = "翻飛鴿",
	b_fantail = "扇尾鴿",
	b_jacobin = "毛領鴿",
	b_pouter = "球胸鴿",
	b_crowned = "冠鳩",
	b_golden = "黃金鴿",
	b_royal = "皇家鴿",
	b_cosmic = "宇宙鴿",
	m_gold = "金色",
	m_neon = "霓虹",
	m_rainbow = "彩虹",
	m_soaked = "濕透",
	b_dove = "婚禮白鴿",
	b_storm = "暴風鴿",
	c_bosshawk = "巨鷹",
	ev_typhoon = "颱風來了！",
	ev_typhoon_d = "強風暴雨。屋頂會出現暴風鴿，鴿舍裡的鴿子可能變成濕透變種（x2.5）",
	ev_golden = "黃金時刻",
	ev_golden_d = "變種機率提高 5 倍",
	ev_breadrain = "麵包雨",
	ev_breadrain_d = "全城都在下麵包屑！",
	ev_bosshawk = "巨鷹來襲！",
	ev_bosshawk_d = "大家合作打倒牠，有大獎",
	ev_wedding = "公園婚禮",
	ev_wedding_d = "噴水池旁出現婚禮白鴿，還有滿地的米",
	tEvent = "事件：%s",
	tBossDown = "巨鷹被打倒了！+%s 金幣",
	tSoaked = "你的 %s 在暴風雨中濕透了！（x2.5）",
	combo = "連擊 x%d",
	tKO = "你被打昏了！回到鴿舍重生",
	b_cyber = "機械鴿",
	b_phoenix = "鳳凰鴿",
	c_ratking = "巨鼠王",
	c_goosezilla = "哥吉拉鵝",
	c_thunderhawk = "雷鷹",
	c_kaijugull = "怪獸海鷗",
	bossWarn = "世界 BOSS 即將出現：%s · %d 秒",
	bossActive = "世界 BOSS：%s · 剩 %s",
	bossEggs = "%s 掉蛋了！長按 E 搶一顆",
	bossGone = "%s 飛走了⋯⋯",
	tBossReward = "你幫忙打倒了 %s！+%s 金幣",
	pGrab = "長按搶蛋",
	tGrabbed = "你搶到一顆 %s 蛋！帶回鴿舍孵化",
	tGrabCut = "搶蛋被打斷了！",
	tEggHatch = "BOSS 蛋孵出來了：%s！",
	eggTier = "%s蛋",
	btnTalents = "天賦",
	talTitle = "等級 %d",
	talBody = "戰鬥、抓蟲、孵蛋、掃蕩和世界 BOSS 都能獲得經驗值。每升 1 級得到 1 點天賦。",
	talPoints = "可用點數 %d",
	tal_power = "力量",
	tal_power_d = "所有攻擊傷害 +8%",
	tal_wings = "翅膀",
	tal_wings_d = "最高速度 +3，拍翅體力 -4%",
	tal_tough = "韌性",
	tal_tough_d = "被打中少掉 6% 金幣",
	tal_quick = "敏捷",
	tal_quick_d = "羽毛鏢回復、風壓冷卻快 6%",
	tal_greed = "貪吃",
	tal_greed_d = "食物價值 +5%",
	tLevelUp = "升級！Lv %d · +1 天賦點",
	draft = "跟飛加速！",
	tMVP = "MVP！你對 %s 造成最多傷害 · 稀有蛋直接給你",
	tRank = "BOSS 傷害第 %d 名 · 額外 +%s 金幣",
	bossRank = "傷害第 %d 名 · %s",
	tBountyOn = "你是全服最有錢的鴿子：頭上戴著懸賞皇冠，任何人都能打你！",
	tBountyNew = "%s 戴上了懸賞皇冠 · 把他打昏就能拿金幣",
	tBountyClaim = "%s 領走了 %s 的懸賞！+%s",
	bounty = "懸賞",
	lvShort = "Lv %d",
	btnStyle = "造型",
	styleTitle = "你的造型",
	styleSkins = "羽色（圖鑑收集到的才能用）",
	styleHats = "配件",
	crownLocked = "擁有過傳說或神話鴿才能解鎖",
	hat_ = "無",
	hat_cap = "棒球帽",
	hat_tophat = "高帽",
	hat_shades = "墨鏡",
	hat_bowtie = "領結",
	hat_headphones = "耳機",
	hat_party = "派對帽",
	hat_crown = "皇冠",
	touchHint = "左邊搖桿控制方向 · 右邊按鈕：拍翅、俯衝、啄、鏢、風壓、空投、抓取、咕咕",
	btnDex = "圖鑑",
	dexTitle = "鴿子圖鑑",
	dexBody = "已發現 %d / %d · 鴿舍收入 +%d%%。擁有過新的品種或變種就會登錄。",
	normal = "一般",
	unknown = "？？？",
	pNest = "孵蛋巢",
	pHatch = "孵蛋！",
	breedTitle = "孵蛋巢",
	breedBody = "從鴿舍選兩隻鴿子。牠們會生一顆蛋：小鴿會像爸爸或媽媽、可能繼承變種，還有 10% 機率是更稀有的品種。爸媽會留在鴿舍。",
	breedStart = "配種 · %s 金幣 · %s",
	breedBusy = "蛋孵化中 · 還要 %s",
	breedReady = "蛋孵好了！到孵蛋巢按 E",
	breedNeed = "鴿舍裡至少要有 2 隻鴿子",
	tEgg = "生蛋了！%s 後孵化",
	tHatched = "孵出來了：%s！",
	tDexNew = "圖鑑新登錄：%s（收入 +1%%）",
	tDexMilestone = "圖鑑里程碑！+%s 金幣",
	tNoEgg = "孵蛋巢裡已經有蛋了",
	pShake = "搖樹",
	pPick = "摘莓果",
	pFeeder = "撞鳥飼料架",
	btnInteract = "抓取",
	btnDrop = "空投",
	btnFlap = "拍翅",
	btnDive = "俯衝",
	btnCoo = "咕咕",
}
Config.Strings = S

local lang = "en"
function Config.SetLang(code: string)
	if string.sub(string.lower(code), 1, 2) == "zh" then
		lang = "zh"
	else
		lang = "en"
	end
end

function Config.T(key: string, ...: any): string
	local s = S[lang][key] or S.en[key] or key
	if select("#", ...) > 0 then
		return string.format(s, ...)
	end
	return s
end

-- 1234567 -> "1.23M"
function Config.Short(n: number): string
	n = math.floor(n)
	if n >= 1e9 then
		return string.format("%.2fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	local s = tostring(n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

-- Income of one pigeon record { b = breed, m = mutation key or "" }.
function Config.Income(rec: { b: string, m: string? }): number
	local breed = Config.Breeds[rec.b]
	local r = Config.Rarities[breed and breed.rarity or 1]
	local mult = 1
	for _, mu in Config.Mutations do
		if mu.key == rec.m then
			mult = mu.mult
		end
	end
	return r.income * mult
end

function Config.Price(rec: { b: string, m: string? }): number
	local breed = Config.Breeds[rec.b]
	local r = Config.Rarities[breed and breed.rarity or 1]
	local mult = 1
	for _, mu in Config.Mutations do
		if mu.key == rec.m then
			mult = mu.mult
		end
	end
	return r.price * mult
end

-- Display name like "Gold Fantail".
function Config.Name(rec: { b: string, m: string? }): string
	local n = Config.T("b_" .. rec.b)
	if rec.m and rec.m ~= "" then
		n = Config.T("m_" .. rec.m) .. " " .. n
	end
	return n
end

return Config
