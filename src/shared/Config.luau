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
	{ key = "uncommon", weight = 250, income = 2, price = 40, color = Color3.fromRGB(96, 214, 120) },
	{ key = "rare", weight = 100, income = 5, price = 250, color = Color3.fromRGB(84, 160, 255) },
	{ key = "epic", weight = 38, income = 17, price = 1500, color = Color3.fromRGB(176, 108, 255) },
	{ key = "legendary", weight = 10, income = 54, price = 9000, color = Color3.fromRGB(255, 196, 40) },
	{ key = "mythic", weight = 2, income = 192, price = 60000, color = Color3.fromRGB(255, 92, 170) },
	{ key = "divine", weight = 0.5, income = 660, price = 400000, color = Color3.fromRGB(255, 244, 170) },
	{ key = "celestial", weight = 0.12, income = 2400, price = 2500000, color = Color3.fromRGB(120, 230, 255) },
	{ key = "cosmic", weight = 0.03, income = 9000, price = 15000000, color = Color3.fromRGB(130, 80, 255) },
	{ key = "galactic", weight = 0.008, income = 33000, price = 100000000, color = Color3.fromRGB(255, 100, 240) },
	{ key = "secret", weight = 0.002, income = 132000, price = 700000000, color = Color3.fromRGB(60, 255, 140) },
	{ key = "og", weight = 0, income = 600000, price = 5000000000, color = Color3.fromRGB(255, 120, 30) },
}

-- Breeds per rarity. Visual extras are interpreted by PigeonModel.
Config.Breeds = {
	street = { rarity = 1, body = Color3.fromRGB(143, 151, 165), neck = Color3.fromRGB(78, 143, 128) },
	rock = { rarity = 1, body = Color3.fromRGB(92, 98, 110), neck = Color3.fromRGB(70, 110, 120) },
	dusty = { rarity = 1, body = Color3.fromRGB(150, 128, 104), neck = Color3.fromRGB(120, 140, 110) },
	sooty = { rarity = 1, body = Color3.fromRGB(62, 64, 70), neck = Color3.fromRGB(60, 90, 96) },
	pied = { rarity = 1, body = Color3.fromRGB(210, 210, 206), neck = Color3.fromRGB(90, 120, 120), spots = true },
	homer = { rarity = 2, body = Color3.fromRGB(122, 140, 170), neck = Color3.fromRGB(90, 130, 150), bars = true },
	tumbler = { rarity = 2, body = Color3.fromRGB(236, 232, 224), neck = Color3.fromRGB(150, 98, 70), spots = true },
	checker = { rarity = 2, body = Color3.fromRGB(110, 116, 128), neck = Color3.fromRGB(80, 120, 110), bars = true, wing = Color3.fromRGB(70, 74, 84) },
	redbar = { rarity = 2, body = Color3.fromRGB(176, 110, 90), neck = Color3.fromRGB(140, 90, 80), bars = true },
	pizza = { rarity = 2, body = Color3.fromRGB(240, 170, 80), neck = Color3.fromRGB(200, 60, 40), spots = true, tip = Color3.fromRGB(230, 200, 120) },
	bagel = { rarity = 2, body = Color3.fromRGB(214, 170, 110), neck = Color3.fromRGB(160, 120, 80), head = Color3.fromRGB(240, 230, 210) },
	fantail = { rarity = 3, body = Color3.fromRGB(248, 248, 244), neck = Color3.fromRGB(220, 220, 214), fan = true },
	jacobin = { rarity = 3, body = Color3.fromRGB(150, 52, 44), neck = Color3.fromRGB(240, 236, 228), frill = true },
	magpie = { rarity = 3, body = Color3.fromRGB(30, 30, 34), neck = Color3.fromRGB(240, 240, 240), wing = Color3.fromRGB(240, 240, 240), tip = Color3.fromRGB(30, 30, 34) },
	hotdog = { rarity = 3, body = Color3.fromRGB(200, 70, 50), neck = Color3.fromRGB(250, 210, 60), tip = Color3.fromRGB(250, 210, 60) },
	subway = { rarity = 3, body = Color3.fromRGB(120, 124, 130), neck = Color3.fromRGB(255, 200, 40), mask = Color3.fromRGB(30, 30, 30) },
	owl = { rarity = 3, body = Color3.fromRGB(170, 140, 100), neck = Color3.fromRGB(120, 96, 70), eye = Color3.fromRGB(255, 220, 60), frill = true },
	pouter = { rarity = 4, body = Color3.fromRGB(180, 186, 200), neck = Color3.fromRGB(150, 160, 190), pouch = true },
	crowned = { rarity = 4, body = Color3.fromRGB(96, 130, 196), neck = Color3.fromRGB(70, 96, 170), crest = true },
	punk = { rarity = 4, body = Color3.fromRGB(60, 60, 70), neck = Color3.fromRGB(255, 80, 180), mohawk = Color3.fromRGB(255, 80, 180) },
	lavender = { rarity = 4, body = Color3.fromRGB(190, 160, 230), neck = Color3.fromRGB(150, 120, 210), fan = true },
	jade = { rarity = 4, body = Color3.fromRGB(90, 190, 140), neck = Color3.fromRGB(60, 150, 110), mat = "Glass" },
	hipster = { rarity = 4, body = Color3.fromRGB(150, 110, 80), neck = Color3.fromRGB(90, 70, 60), mask = Color3.fromRGB(20, 20, 20), crest = true },
	golden = { rarity = 5, body = Color3.fromRGB(240, 196, 70), neck = Color3.fromRGB(220, 150, 40), crest = true },
	royal = { rarity = 5, body = Color3.fromRGB(110, 70, 170), neck = Color3.fromRGB(230, 190, 60), crown = true },
	ninja = { rarity = 5, body = Color3.fromRGB(28, 28, 34), neck = Color3.fromRGB(60, 60, 70), mask = Color3.fromRGB(200, 40, 40) },
	viking = { rarity = 5, body = Color3.fromRGB(150, 120, 90), neck = Color3.fromRGB(200, 180, 140), horns = Color3.fromRGB(235, 225, 200) },
	diamond = { rarity = 5, body = Color3.fromRGB(190, 230, 255), neck = Color3.fromRGB(140, 210, 255), mat = "Glass" },
	disco = { rarity = 5, body = Color3.fromRGB(220, 220, 230), neck = Color3.fromRGB(255, 60, 200), mat = "Foil", sparkle = Color3.fromRGB(255, 120, 220) },
	cosmic = { rarity = 6, body = Color3.fromRGB(30, 30, 60), neck = Color3.fromRGB(120, 60, 220), crown = true, glow = true },
	dragon = { rarity = 6, body = Color3.fromRGB(170, 40, 40), neck = Color3.fromRGB(250, 150, 40), horns = Color3.fromRGB(60, 30, 20), crest = true, glow = true, glowColor = Color3.fromRGB(255, 120, 40) },
	ghost = { rarity = 6, body = Color3.fromRGB(220, 230, 255), neck = Color3.fromRGB(190, 210, 255), ghost = true },
	angel = { rarity = 6, body = Color3.fromRGB(255, 255, 250), neck = Color3.fromRGB(255, 240, 200), halo = Color3.fromRGB(255, 220, 90), fan = true },
	demon = { rarity = 6, body = Color3.fromRGB(60, 20, 30), neck = Color3.fromRGB(200, 30, 50), horns = Color3.fromRGB(30, 10, 10), glow = true, glowColor = Color3.fromRGB(255, 40, 60) },
	seraph = { rarity = 7, body = Color3.fromRGB(255, 250, 235), neck = Color3.fromRGB(255, 220, 120), halo = Color3.fromRGB(255, 230, 120), glow = true, glowColor = Color3.fromRGB(255, 220, 120), fan = true },
	zeus = { rarity = 7, body = Color3.fromRGB(230, 230, 240), neck = Color3.fromRGB(255, 240, 90), crest = true, glow = true, glowColor = Color3.fromRGB(255, 240, 90), sparkle = Color3.fromRGB(255, 250, 150) },
	sunbird = { rarity = 7, body = Color3.fromRGB(255, 150, 40), neck = Color3.fromRGB(255, 220, 80), glow = true, glowColor = Color3.fromRGB(255, 180, 40), sparkle = Color3.fromRGB(255, 200, 80), crest = true },
	moonlight = { rarity = 7, body = Color3.fromRGB(200, 210, 230), neck = Color3.fromRGB(150, 170, 220), mat = "Glass", halo = Color3.fromRGB(200, 220, 255) },
	nebula = { rarity = 8, body = Color3.fromRGB(90, 40, 140), neck = Color3.fromRGB(255, 100, 200), glow = true, glowColor = Color3.fromRGB(255, 100, 220), sparkle = Color3.fromRGB(200, 140, 255) },
	starlight = { rarity = 8, body = Color3.fromRGB(20, 30, 70), neck = Color3.fromRGB(255, 255, 200), glow = true, glowColor = Color3.fromRGB(255, 255, 200), sparkle = Color3.fromRGB(255, 255, 220), crown = true },
	aurora = { rarity = 8, body = Color3.fromRGB(40, 90, 110), neck = Color3.fromRGB(80, 255, 190), glow = true, glowColor = Color3.fromRGB(80, 255, 190), fan = true },
	comet = { rarity = 8, body = Color3.fromRGB(170, 200, 255), neck = Color3.fromRGB(120, 220, 255), glow = true, glowColor = Color3.fromRGB(140, 230, 255), sparkle = Color3.fromRGB(180, 240, 255), crest = true },
	blackhole = { rarity = 9, body = Color3.fromRGB(8, 8, 12), neck = Color3.fromRGB(140, 60, 255), glow = true, glowColor = Color3.fromRGB(160, 80, 255), sparkle = Color3.fromRGB(120, 60, 255), halo = Color3.fromRGB(160, 80, 255) },
	quasar = { rarity = 9, body = Color3.fromRGB(40, 60, 160), neck = Color3.fromRGB(120, 255, 255), glow = true, glowColor = Color3.fromRGB(120, 255, 255), sparkle = Color3.fromRGB(150, 255, 255), horns = Color3.fromRGB(120, 255, 255) },
	supernova = { rarity = 9, body = Color3.fromRGB(255, 90, 40), neck = Color3.fromRGB(255, 255, 180), glow = true, glowColor = Color3.fromRGB(255, 200, 90), sparkle = Color3.fromRGB(255, 160, 60), crown = true },
	galaxy = { rarity = 10, body = Color3.fromRGB(30, 20, 70), neck = Color3.fromRGB(255, 120, 240), glow = true, glowColor = Color3.fromRGB(255, 120, 240), sparkle = Color3.fromRGB(255, 255, 255), fan = true, halo = Color3.fromRGB(255, 160, 255) },
	andromeda = { rarity = 10, body = Color3.fromRGB(10, 40, 80), neck = Color3.fromRGB(90, 200, 255), glow = true, glowColor = Color3.fromRGB(90, 200, 255), sparkle = Color3.fromRGB(200, 240, 255), crown = true, mat = "Glass" },
	timewarp = { rarity = 10, body = Color3.fromRGB(200, 170, 90), neck = Color3.fromRGB(120, 255, 200), mat = "Foil", glow = true, glowColor = Color3.fromRGB(120, 255, 200), halo = Color3.fromRGB(120, 255, 200), mask = Color3.fromRGB(30, 30, 30) },
	glitch = { rarity = 11, body = Color3.fromRGB(20, 255, 120), neck = Color3.fromRGB(255, 0, 200), mat = "ForceField", glow = true, glowColor = Color3.fromRGB(20, 255, 120), sparkle = Color3.fromRGB(255, 0, 200) },
	pigeonzilla = { rarity = 11, body = Color3.fromRGB(60, 90, 60), neck = Color3.fromRGB(120, 255, 120), horns = Color3.fromRGB(40, 60, 40), mohawk = Color3.fromRGB(120, 255, 120), glow = true, glowColor = Color3.fromRGB(120, 255, 120) },
	kingpigeon = { rarity = 11, body = Color3.fromRGB(130, 20, 40), neck = Color3.fromRGB(255, 215, 80), crown = true, halo = Color3.fromRGB(255, 215, 80), fan = true, mat = "Foil", sparkle = Color3.fromRGB(255, 230, 120) },
	og = { rarity = 12, body = Color3.fromRGB(143, 151, 165), neck = Color3.fromRGB(78, 143, 128), halo = Color3.fromRGB(255, 255, 255), crown = true, sparkle = Color3.fromRGB(255, 255, 255), glow = true, glowColor = Color3.fromRGB(255, 255, 255), event = true },
	dove = { rarity = 4, body = Color3.fromRGB(252, 252, 250), neck = Color3.fromRGB(245, 245, 240), fan = true, event = true },
	storm = { rarity = 5, body = Color3.fromRGB(70, 82, 104), neck = Color3.fromRGB(90, 220, 255), crest = true, glow = true, glowColor = Color3.fromRGB(90, 220, 255), event = true },
	cyber = { rarity = 5, body = Color3.fromRGB(150, 158, 170), neck = Color3.fromRGB(60, 230, 255), glow = true, glowColor = Color3.fromRGB(60, 230, 255), metal = true, event = true },
	phoenix = { rarity = 6, body = Color3.fromRGB(230, 90, 40), neck = Color3.fromRGB(255, 210, 70), crest = true, fan = true, glow = true, glowColor = Color3.fromRGB(255, 140, 40), event = true },
	turkey = { rarity = 5, body = Color3.fromRGB(120, 80, 50), neck = Color3.fromRGB(200, 40, 40), fan = true, tip = Color3.fromRGB(230, 160, 60), event = true, weekly = true },
	snowpuff = { rarity = 6, body = Color3.fromRGB(250, 252, 255), neck = Color3.fromRGB(180, 220, 255), mat = "Ice", sparkle = Color3.fromRGB(220, 240, 255), event = true, weekly = true },
	pumpkin = { rarity = 5, body = Color3.fromRGB(240, 130, 30), neck = Color3.fromRGB(40, 120, 40), mask = Color3.fromRGB(30, 20, 10), glow = true, glowColor = Color3.fromRGB(255, 160, 40), event = true, weekly = true },
	lovebird = { rarity = 6, body = Color3.fromRGB(255, 150, 180), neck = Color3.fromRGB(255, 60, 110), halo = Color3.fromRGB(255, 90, 140), sparkle = Color3.fromRGB(255, 150, 200), event = true, weekly = true },
	shamrock = { rarity = 5, body = Color3.fromRGB(60, 170, 80), neck = Color3.fromRGB(255, 215, 80), crest = true, sparkle = Color3.fromRGB(120, 255, 120), event = true, weekly = true },
	firework = { rarity = 7, body = Color3.fromRGB(30, 30, 80), neck = Color3.fromRGB(255, 60, 60), glow = true, glowColor = Color3.fromRGB(255, 80, 80), sparkle = Color3.fromRGB(255, 230, 90), mohawk = Color3.fromRGB(80, 160, 255), event = true, weekly = true },
	jellyfish = { rarity = 7, body = Color3.fromRGB(150, 200, 255), neck = Color3.fromRGB(255, 140, 230), ghost = true, glow = true, glowColor = Color3.fromRGB(255, 140, 230), event = true, weekly = true },
	taco = { rarity = 6, body = Color3.fromRGB(240, 200, 90), neck = Color3.fromRGB(80, 170, 60), spots = true, tip = Color3.fromRGB(200, 60, 40), event = true, weekly = true },
}
Config.BreedOrder = { "street", "rock", "dusty", "sooty", "pied", "homer", "tumbler", "checker", "redbar", "pizza", "bagel", "fantail", "jacobin", "magpie", "hotdog", "subway", "owl", "pouter", "crowned", "punk", "lavender", "jade", "hipster", "golden", "royal", "ninja", "viking", "diamond", "disco", "cosmic", "dragon", "ghost", "angel", "demon", "seraph", "zeus", "sunbird", "moonlight", "nebula", "starlight", "aurora", "comet", "blackhole", "quasar", "supernova", "galaxy", "andromeda", "timewarp", "glitch", "pigeonzilla", "kingpigeon", "og", "dove", "storm", "cyber", "phoenix", "turkey", "snowpuff", "pumpkin", "lovebird", "shamrock", "firework", "jellyfish", "taco" }
-- one weekly limited breed rotates every Monday (UTC); see WeeklyService
Config.WeeklyBreeds = { "turkey", "snowpuff", "pumpkin", "lovebird", "shamrock", "firework", "jellyfish", "taco" }

-- Mutations multiply income. chance = base chance per spawn (luck multiplies it).
Config.Mutations = {
	{ key = "gold", mult = 2, chance = 0.04 },
	{ key = "neon", mult = 3, chance = 0.015 },
	{ key = "diamond", mult = 4, chance = 0.006 },
	{ key = "rainbow", mult = 5, chance = 0.004 },
	{ key = "galaxy", mult = 8, chance = 0.001 },
	{ key = "soaked", mult = 2.5, chance = 0 },
	{ key = "candy", mult = 4, chance = 0 },
	{ key = "frozen", mult = 3, chance = 0 },
	{ key = "lava", mult = 6, chance = 0 },
	{ key = "shadow", mult = 10, chance = 0 },
}

-- Upgrades bought with coins. cost(level) = base * growth^level.
Config.Upgrades = {
	{ key = "speed", max = 5, base = 120, growth = 3 },
	{ key = "wing", max = 5, base = 90, growth = 3 },
	{ key = "slots", max = 6, base = 200, growth = 2.6 },
	{ key = "carry", max = 2, base = 600, growth = 8 },
	{ key = "beak", max = 5, base = 150, growth = 2.8 },
	{ key = "lock", max = 6, base = 250, growth = 2.6 }, -- egg vault lock HP
	{ key = "bombs", max = 6, base = 160, growth = 2.5 }, -- +1 air-drop charge each
	{ key = "bombDmg", max = 5, base = 220, growth = 2.7 }, -- stronger air drops
	{ key = "skill", max = 5, base = 450, growth = 3 }, -- signature skill: power, cooldown and effect colour
}
-- Air drops now use charges that refill over time (they were too strong as an unlimited spam).
Config.Bomb = { base = 3, per = 1, regen = 4, dmgPer = 0.25 }
-- Skill upgrade: per level -6% cooldown, +15% damage, +6% radius; effect colour changes per level
Config.SkillUp = { cd = 0.06, dmg = 0.15, radius = 0.06 }
Config.SkillFx = {
	Color3.fromRGB(120, 230, 255),
	Color3.fromRGB(120, 255, 150),
	Color3.fromRGB(200, 110, 255),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(255, 60, 120),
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
-- (IDs now live in Shared/Products.luau)
-- Robux store switch: false hides every Robux button, store, offer card and egg draw in the game
Config.StoreEnabled = false
Config.Store = require(script.Parent:WaitForChild("Products"))
Config.LuckMinutes = 15
-- What each Robux item does (see server/Shop.luau)
Config.Boost = {
	coinsS = { min = 5000, secs = 600 }, -- max(min, your income x secs)
	coinsM = { min = 30000, secs = 3600 },
	coinsL = { min = 120000, secs = 4 * 3600 },
	starter = { min = 10000, secs = 1800 }, -- + Daily Egg + Premium Egg
	koShield = 600, -- seconds of no coin loss when hit
	grabBoost = 600, -- seconds of faster egg grabbing
	grabMult = 0.6,
	lockShield = 300, -- seconds your vault lock can't be damaged after a repair
	guardExtend = 1800, -- seconds added to every active guard
	hatchSpeed = 1.5, -- incubation speed with the pass
	vaultPlus = 2, -- extra vault slots with the pass
	offlineRate = 1, -- offline income rate with the pass
	offlineCapHours = 12,
	starterOfferAfter = 600, -- seconds into the first sessions before the starter pack pops up
}

Config.Wild = { Max = 26, Lifetime = 150, SpawnEvery = 3 }
Config.Raid = { FirstAt = 180, Every = 360, Warning = 25, Duration = 90, LockHPPerPlayer = 60, Peck = 5, Drop = 8 }
Config.InteractRange = 10
-- Food pays base + this many seconds of your coop income, so it stays useful as you grow.
Config.Food = {
	crumb = { base = 4, secs = 1 },
	fries = { base = 8, secs = 2 },
	pizza = { base = 21, secs = 5 },
	hotdog = { base = 28, secs = 6 },
	donut = { base = 24, secs = 5 },
	popcorn = { base = 18, secs = 4 },
	burger = { base = 31, secs = 7 },
	suit = { base = 10, secs = 1.5 },
	coin = { base = 1, secs = 0 },
	-- nature
	seed = { base = 3, secs = 0.75 },
	berry = { base = 4, secs = 1 },
	apple = { base = 10, secs = 2 },
	worm = { base = 7, secs = 1.5 },
	grasshopper = { base = 13, secs = 2.5 },
	beetle = { base = 15, secs = 3 },
	butterfly = { base = 21, secs = 4 },
	goldbeetle = { base = 105, secs = 15 },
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
Config.GiftSecs = 50 -- a gift pays this many seconds of income (minimum GiftMin)
Config.GiftMin = 80
Config.DailyBase = 150 -- daily login reward x streak day (max 7)
Config.ProtectIncome = 20 -- coops earning less than this per second can't be robbed
Config.ProtectRatio = 3 -- nor can coops earning 3x less than the thief
Config.RaidLuckSeconds = 180 -- winning a raid gives everyone free Server Luck
Config.VIPMult = 1.5

-- Combat
Config.PeckDamage = 10
Config.PeckPerLevel = 5 -- per "beak" upgrade level
Config.PeckRange = 8
Config.PeckCooldown = 0.45
Config.DropDamage = 12
Config.DropHoming = 18 -- air drops curve toward targets within this many studs
Config.DropRepeat = 0.35 -- hold the drop key to keep dropping
Config.DropHitRadius = 4.5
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
	{ key = "rat", hp = 50, speed = 16, range = 5, cd = 1.8, guardRange = 7, guardCd = 2.0, flies = false, reward = 84, duty = 600 },
	{ key = "raccoon", hp = 110, speed = 18, range = 6, cd = 1.6, guardRange = 8, guardCd = 1.6, flies = false, reward = 210, duty = 720 },
	{ key = "goose", hp = 200, speed = 20, range = 7, cd = 1.3, guardRange = 10, guardCd = 1.2, flies = false, reward = 490, duty = 900 },
	{ key = "crow", hp = 160, speed = 30, range = 6, cd = 1.4, guardRange = 10, guardCd = 1.4, flies = true, scale = 1.3, reward = 420, duty = 900 },
	{ key = "seagull", hp = 260, speed = 34, range = 7, cd = 1.2, guardRange = 12, guardCd = 1.1, flies = true, scale = 1.6, reward = 1050, duty = 1200 },
	{ key = "hawk", hp = 600, speed = 44, range = 9, cd = 1.0, guardRange = 16, guardCd = 0.9, flies = true, scale = 2.4, reward = 3500, duty = 1500 },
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
-- common 1m · uncommon 1.5m · rare 3m · epic 5m · legendary 8m · mythic 12m · divine 30m · celestial 1h
-- · cosmic 2h · galactic 4h · secret 8h · og 12h (vault eggs keep incubating while you're offline)
Config.EggHatch = { 60, 90, 180, 300, 480, 720, 1800, 3600, 7200, 14400, 28800, 43200 }
Config.Vault = { slots = 3, lockHP = 150, hpPerLevel = 80, regenDelay = 12, regenRate = 12, openTime = 20, alertCd = 12 }

-- World bosses: rare, long-interval, server-wide fights. Defeating one drops eggs that players
-- grab by holding E (an attack interrupts the grab). Eggs hatch at your coop.
-- base = model to scale up, eggMin/eggMax = rarity range of the chick, special = exclusive breed + chance.
Config.WorldBosses = {
	{ key = "ratking", tier = 3, weight = 50, base = "rat", scale = 3.5, flies = false, hpPer = 450, speed = 18, range = 9, cd = 1.4, reward = 1050, eggMin = 2, eggMax = 5 },
	{ key = "goosezilla", tier = 4, weight = 30, base = "goose", scale = 3, flies = false, hpPer = 800, speed = 20, range = 12, cd = 1.2, reward = 2800, eggMin = 3, eggMax = 6 },
	{ key = "thunderhawk", tier = 5, weight = 15, base = "hawk", scale = 4.5, flies = true, hpPer = 1400, speed = 38, range = 12, cd = 1.1, reward = 8400, eggMin = 4, eggMax = 7, special = "cyber", specialChance = 0.25 },
	{ key = "kaijugull", tier = 6, weight = 5, base = "seagull", scale = 6.5, flies = true, hpPer = 2400, speed = 36, range = 15, cd = 1.0, reward = 28000, eggMin = 5, eggMax = 9, special = "phoenix", specialChance = 0.2 },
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
	{ key = "power", max = 10, per = 0.08, pvp = true }, -- +8% damage on every attack
	{ key = "wings", max = 10, per = 3 }, -- +3 max speed, -4% flap cost
	{ key = "tough", max = 10, per = 0.06, pvp = true }, -- lose 6% fewer coins when hit
	{ key = "quick", max = 10, per = 0.06, pvp = true }, -- dart regen and gust cooldown 6% faster
	{ key = "greed", max = 10, per = 0.05 }, -- food is worth 5% more
}
-- Combat talents (pvp) stop at 10 so veterans can't become unbeatable. The others get +1 cap
-- per rebirth, up to 20. Points earned after everything is maxed are kept for later caps.
Config.TalentRebirthCap = 10
function Config.TalentCap(t: any, rebirths: number): number
	if t.pvp then
		return t.max
	end
	return t.max + math.min(rebirths, Config.TalentRebirthCap)
end

-- Egg info for any egg source (world boss or creature): tier, eggMin, eggMax, special?, specialChance?
-- Eggs given as rewards (tutorial, daily quests, playtime, AFK lounge, weekly party).
Config.SpecialEggs = {
	starter = { tier = 3, eggMin = 3, eggMax = 3 },
	daily = { tier = 4, eggMin = 3, eggMax = 6 },
	playtime = { tier = 3, eggMin = 2, eggMax = 5 },
	nap = { tier = 2, eggMin = 1, eggMax = 4 },
	party = { tier = 6, eggMin = 5, eggMax = 8, special = "og", specialChance = 0.002 },
	-- Robux egg: shown odds are 25% each Legendary / Mythic / Divine / Celestial
	premium = { tier = 6, eggMin = 5, eggMax = 8 },
	museum = { tier = 5, eggMin = 4, eggMax = 7 }, -- the museum's golden egg exhibit
}

function Config.EggInfo(key: string)
	for _, b in Config.WorldBosses do
		if b.key == key then
			return b
		end
	end
	return Config.CreatureEggs[key] or Config.SpecialEggs[key]
end

Config.Version = "1.9.4"
-- Signature skill (V / phone "Skill" button) depends on the rarity of the pigeon you wear (Style menu).
-- Rarer pigeons also fly a little faster (+SkillSpeedPer max speed per tier above Common).
Config.SkillByTier = { "magnet", "magnet", "dash", "fan", "shield", "quake", "meteor", "meteor", "vortex", "vortex", "blink", "blink" }
Config.Skills = {
	magnet = { cd = 30, radius = 30 }, -- eat all street food around you
	dash = { cd = 14, speed = 1.7, time = 1.2 }, -- burst of speed
	fan = { cd = 18, darts = 5, spread = 0.5 }, -- 5 feather darts in a fan
	shield = { cd = 40, time = 4 }, -- can't be hit for a moment
	quake = { cd = 32, radius = 18, damage = 70 }, -- shockwave: hurts creatures, knocks hostile pigeons
	meteor = { cd = 40, radius = 22, damage = 130 }, -- fiery blast around you
	vortex = { cd = 50, radius = 24, damage = 45, ticks = 3 }, -- black hole that pulses damage
	blink = { cd = 12, dist = 36 }, -- teleport forward
}
Config.SkillSpeedPer = 1.5
-- comfort camera: turn = how fast it swings behind the pigeon (lower = calmer), lift = height follow
Config.Cam = { turn = 2.2, lift = 3, fov = 70, airDist = 30, groundDist = 20, height = 9, shake = false }
-- wall bumps: two bumps within BonkWindow seconds turn on BonkGuard seconds of bumper mode
Config.BonkWindow = 3
Config.BonkGuard = 3
-- Experience Notification string asset ids (Creator Dashboard > Engagement > Notifications); "" = off
Config.Notify = { egg = "", coins = "", party = "" }
-- In-game offers: at most one popup every this many seconds, each kind at most every OfferEach
Config.OfferGap = 300
Config.OfferEach = 900
-- First coin purchase gives double coins
Config.FirstCoinsMult = 2
Config.FeedbackMax = 300
Config.FeedbackCooldown = 60

-- Controls help: { key label, what it does } (string keys)
Config.HelpKeys = {
	{ "hk_space", "hd_flap" }, { "hk_wasd", "hd_steer" }, { "hk_shift", "hd_dive" }, { "hk_e", "hd_e" },
	{ "hk_r", "hd_peck" }, { "hk_t", "hd_dart" }, { "hk_g", "hd_gust" }, { "hk_f", "hd_drop" },
	{ "hk_v", "hd_skill" }, { "hk_q", "hd_coo" }, { "hk_mouse", "hd_cam" },
}
Config.HelpTouch = {
	{ "ht_stick", "hd_steer" }, { "ht_stickBack", "hd_dive" }, { "btnFlap", "hd_flapTouch" }, { "btnAttack", "hd_attack" },
	{ "btnDrop", "hd_dropTouch" }, { "btnSkill", "hd_skill" }, { "btnInteract", "hd_e" },
	{ "ht_drag", "hd_cam" },
}

-- Robux egg draws (paid random items: odds are shown in the store and the result screen).
-- rarity weights in percent; mutation chances are rolled separately.
Config.Gacha = {
	rare = { robuxKey = "eggRare", odds = { [3] = 50, [4] = 35, [5] = 12, [6] = 3 } },
	premium = { robuxKey = "premiumEgg", odds = { [5] = 40, [6] = 35, [7] = 18, [8] = 6, [9] = 1 } },
	-- 10 premium draws; the 10th is at least Divine
	premium10 = { robuxKey = "premiumEgg10", odds = { [5] = 40, [6] = 35, [7] = 18, [8] = 6, [9] = 1 }, count = 10, guarantee = 7 },
	mutations = { gold = 8, neon = 3, diamond = 1, rainbow = 0.5 },
}

-- "Rare 50% · Epic 35% · ..." in the player's language (also shown on the result screen).
function Config.GachaOddsText(which: string): string
	local g = Config.Gacha[which]
	if not g then
		return ""
	end
	local parts = {}
	for tier = 1, #Config.Rarities do
		local o = g.odds[tier]
		if o then
			table.insert(parts, Config.T("r_" .. Config.Rarities[tier].key) .. " " .. o .. "%")
		end
	end
	local muts = {}
	for _, k in { "gold", "neon", "diamond", "rainbow" } do
		table.insert(muts, Config.T("m_" .. k) .. " " .. Config.Gacha.mutations[k] .. "%")
	end
	local txt = table.concat(parts, " · ") .. "\n" .. Config.T("mutChance") .. ": " .. table.concat(muts, " · ")
	if g.guarantee then
		txt ..= "\n" .. Config.T("gachaGuarantee", Config.T("r_" .. Config.Rarities[g.guarantee].key))
	end
	return txt
end

-- Enterable buildings (ground floor shells on city lots, door facing the street). Each has hostile
-- staff, loot and/or a special function. pos = lot centre (Layout lots at block +-26).
Config.Buildings = {
	{ key = "pizza", pos = Vector3.new(186, 0, 26), food = "pizza", foodN = 6, staff = { "chef", "chef" }, color = Color3.fromRGB(200, 60, 40) },
	{ key = "burger", pos = Vector3.new(186, 0, -26), food = "burger", foodN = 6, staff = { "chef", "chef" }, color = Color3.fromRGB(240, 170, 40) },
	{ key = "mart", pos = Vector3.new(26, 0, -186), food = "fries", foodN = 10, staff = { "janitor", "janitor", "guard" }, color = Color3.fromRGB(60, 150, 90) },
	{ key = "donut", pos = Vector3.new(-26, 0, -186), food = "donut", foodN = 8, staff = { "cop", "cop", "cop" }, color = Color3.fromRGB(240, 130, 180) },
	{ key = "bank", pos = Vector3.new(-186, 0, -26), special = "vaultCoins", staff = { "guard", "guard", "guard" }, lasers = 4, color = Color3.fromRGB(70, 90, 130) },
	{ key = "museum", pos = Vector3.new(-26, 0, 186), special = "goldenEgg", staff = { "guard", "guard", "guard" }, lasers = 5, color = Color3.fromRGB(200, 190, 160) },
	{ key = "petshop", pos = Vector3.new(-186, 0, 186), special = "cages", staff = { "keeper", "guard" }, color = Color3.fromRGB(120, 200, 220) },
	{ key = "gym", pos = Vector3.new(186, 0, -186), special = "bags", staff = { "lifter", "lifter" }, color = Color3.fromRGB(60, 60, 70) },
	{ key = "lab", pos = Vector3.new(-186, 0, -186), special = "mutator", staff = { "scientist", "scientist" }, lasers = 3, color = Color3.fromRGB(180, 230, 210) },
	{ key = "library", pos = Vector3.new(-26, 0, 134), special = "study", staff = { "librarian", "librarian" }, color = Color3.fromRGB(140, 100, 70) },
	{ key = "cinema", pos = Vector3.new(-134, 0, -26), food = "popcorn", foodN = 8, staff = { "usher", "usher" }, color = Color3.fromRGB(150, 40, 60) },
	{ key = "subway", pos = Vector3.new(186, 0, 186), food = "crumb", foodN = 12, staff = { "subrat", "subrat", "subrat", "subrat" }, color = Color3.fromRGB(90, 96, 104) },
}
Config.BuildingSize = Vector3.new(50, 24, 50) -- interior shell
Config.FoodRespawn = 70
-- Street food: a cap on how much lies around (grows a little per player), uneaten food rots away,
-- and nothing new spawns while the cap is reached.
Config.FoodCap = { base = 28, perPlayer = 5 }
Config.FoodLife = 150
Config.CrumbRespawn = 45
Config.AMBIENT_FOOD = { crumb = true, fries = true, pizza = true, hotdog = true }
Config.VaultCoins = { n = 6, secs = 10, min = 25, every = 300 } -- each coin = max(min, income x secs)
Config.GoldenEggEvery = 900
Config.CageEvery = 480 -- per cage
Config.StudyXP = 40
Config.StudyEvery = 120
Config.BagXP = 3
Config.Mutator = { pct = 0.5, min = 500, odds = { gold = 40, neon = 20, diamond = 10, rainbow = 5, galaxy = 1 } } -- cost = max(min, pigeon price x pct)
Config.LaserSpeed = 1.1

-- Hostile building staff (humans) and subway rats. Stats like creatures; they never leave their building.
Config.Staff = {
	chef = { hp = 180, speed = 17, range = 6, cd = 1.6, reward = 150, outfit = { Color3.fromRGB(245, 245, 245), Color3.fromRGB(60, 60, 70), Color3.fromRGB(255, 255, 255) } },
	janitor = { hp = 150, speed = 15, range = 7, cd = 1.8, reward = 120, outfit = { Color3.fromRGB(70, 130, 90), Color3.fromRGB(50, 80, 60), Color3.fromRGB(240, 200, 60) } },
	cop = { hp = 330, speed = 21, range = 7, cd = 1.3, reward = 360, outfit = { Color3.fromRGB(40, 60, 120), Color3.fromRGB(30, 35, 60), Color3.fromRGB(30, 40, 90) } },
	guard = { hp = 390, speed = 21, range = 7, cd = 1.2, reward = 480, outfit = { Color3.fromRGB(50, 50, 60), Color3.fromRGB(30, 30, 36), Color3.fromRGB(20, 20, 24) } },
	keeper = { hp = 210, speed = 18, range = 6, cd = 1.5, reward = 210, outfit = { Color3.fromRGB(240, 170, 60), Color3.fromRGB(60, 80, 120), Color3.fromRGB(120, 200, 220) } },
	lifter = { hp = 600, speed = 13, range = 8, cd = 2.0, reward = 540, scale = 1.4, outfit = { Color3.fromRGB(220, 40, 40), Color3.fromRGB(30, 30, 30), Color3.fromRGB(230, 180, 140) } },
	scientist = { hp = 270, speed = 19, range = 6, cd = 1.4, reward = 360, outfit = { Color3.fromRGB(250, 250, 250), Color3.fromRGB(70, 70, 90), Color3.fromRGB(120, 255, 200) } },
	librarian = { hp = 180, speed = 15, range = 9, cd = 1.6, reward = 180, outfit = { Color3.fromRGB(150, 80, 120), Color3.fromRGB(80, 60, 50), Color3.fromRGB(200, 200, 210) } },
	usher = { hp = 195, speed = 18, range = 6, cd = 1.5, reward = 180, outfit = { Color3.fromRGB(150, 30, 40), Color3.fromRGB(30, 30, 30), Color3.fromRGB(230, 190, 60) } },
	subrat = { hp = 90, speed = 20, range = 5, cd = 1.6, reward = 90, base = "rat" },
}

-- Tutorial: one step at a time, each pays out; the last step's egg is a guaranteed Epic.
-- stat = what to do (counted by PlayerService.track), n = how many, coins = reward.
Config.Tutorial = {
	{ stat = "eat", n = 3, coins = 50 },
	{ stat = "recruit", n = 1, coins = 100 },
	{ stat = "deposit", n = 1, coins = 150 },
	{ stat = "upgrade", n = 1, coins = 200 },
	{ stat = "defeat", n = 1, coins = 300, egg = "starter" },
	{ stat = "hatch", n = 1, coins = 500 },
}
Config.NewPlayerSafe = 900 -- seconds new players can't be hit or robbed (and can't hit others)

-- Daily quests: 3 per day picked from this pool; finishing all 3 gives a daily egg.
-- reward = coins = max(base, your income x secs)
Config.DailyPool = {
	{ stat = "eat", n = 40, base = 300, secs = 60 },
	{ stat = "bug", n = 10, base = 400, secs = 90 },
	{ stat = "recruit", n = 5, base = 400, secs = 90 },
	{ stat = "deposit", n = 5, base = 400, secs = 90 },
	{ stat = "defeat", n = 4, base = 600, secs = 120 },
	{ stat = "steal", n = 2, base = 800, secs = 150 },
	{ stat = "stealEgg", n = 1, base = 1200, secs = 240 },
	{ stat = "hatch", n = 3, base = 800, secs = 150 },
	{ stat = "grab", n = 1, base = 1000, secs = 180 },
	{ stat = "hitPlayer", n = 5, base = 600, secs = 120 },
	{ stat = "lockDmg", n = 300, base = 800, secs = 150 },
	{ stat = "breed", n = 1, base = 600, secs = 120 },
	{ stat = "drop", n = 10, base = 300, secs = 60 },
}

-- Playtime gifts (also while AFK): minutes in this session -> reward.
Config.Playtime = {
	{ min = 5, secs = 30 },
	{ min = 10, secs = 45 },
	{ min = 20, secs = 60 },
	{ min = 30, egg = "playtime" },
	{ min = 45, secs = 120 },
	{ min = 60, egg = "playtime" },
	{ min = 90, secs = 240 },
	{ min = 120, egg = "daily" },
	{ min = 180, egg = "daily" },
}
Config.PlaytimeMinCoins = 100

-- AFK Lounge around the park fountain: coins + XP every minute, and a nap egg roll every 10 minutes.
Config.Lounge = { radius = 26, maxY = 14, every = 60, secs = 15, minCoins = 20, xp = 5, eggEvery = 600, eggChance = 0.35 }

-- Offline earnings: coop income keeps going while you're away (at a reduced rate, capped).
Config.Offline = { rate = 0.5, capHours = 2, vipCapHours = 6 }

-- Rebirth: reset coins, upgrades and coop pigeons for a permanent income multiplier.
-- Need: coins >= cost and a pigeon of at least the required rarity in your coop.
Config.Rebirth = { base = 250000, growth = 4, incomePer = 0.5, startCoins = 1000, max = 25 }
function Config.RebirthCost(n: number): number
	return math.floor(Config.Rebirth.base * Config.Rebirth.growth ^ n)
end
function Config.RebirthNeed(n: number): number
	return math.min(4 + n, 11)
end

-- Weekly Pigeon Party: every Saturday, 18:00-19:00 UTC. Luck x3, Shadow mutation, a world boss
-- every 8 minutes, the weekly breed spawns 5x as often and everyone online gets a Party Egg.
Config.Weekly = { day = 6, hour = 18, minutes = 60, luck = 3, shadowChance = 0.01, bossEvery = 480, featuredChance = 0.004, partyMult = 5 }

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
-- PvP tuning: player hitboxes are bigger than creature ones, revenge lasts 2 minutes,
-- each stolen pigeon / egg you carry slows you down an extra 12%.
Config.PvP = { revengeSecs = 120, dartRadius = 5.5, diveRadius = 7, peckBonus = 2.5, stolenSlow = 0.88, revengeHoming = 1.6 }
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
	bonk = { id = "rbxasset://sounds/action_jump_land.mp3", vol = 0.25, pitch = 1.3 },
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
Config.DexMutations = { "", "gold", "neon", "diamond", "rainbow", "galaxy", "soaked", "candy", "frozen", "lava", "shadow" }
Config.DexBonus = 0.002 -- +0.2% coop income per index entry
Config.DexMilestones = { { n = 10, coins = 1000 }, { n = 25, coins = 5000 }, { n = 50, coins = 25000 }, { n = 100, coins = 150000 }, { n = 200, coins = 1500000 }, { n = 350, coins = 20000000 }, { n = 500, coins = 300000000 } }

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
	if secs >= 86400 then
		return string.format("%dd %dh", secs // 86400, (secs % 86400) // 3600)
	end
	if secs >= 3600 then
		return string.format("%d:%02d:%02d", secs // 3600, (secs % 3600) // 60, secs % 60)
	end
	return string.format("%d:%02d", secs // 60, secs % 60)
end

-- Getting hit costs coins (they scatter on the ground for anyone to grab).
-- When your coins hit zero you're knocked out and respawn at your coop.
Config.HitLossPct = 0.04
Config.HitLossMin = 10
Config.HitMult = { laser = 1.25, npc = 1.25, car = 1.5, creature = 1.5, guard = 1, cat = 1, peck = 1.25, dart = 1.25, dive = 1.5, gust = 1, splat = 0.75 }
-- Bosses take a straight percentage of your coins (no minimum, so they can't knock you out).
Config.BossHitPct = 0.08
-- Hit by another player: what you carry (recruited pigeons, grabbed eggs) drops as loot anyone can
-- hold E to grab for LootLife seconds; stolen goods still fly back to their owner.
Config.LootLife = 60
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
	welcomeBody = "Fly around the city, recruit wild pigeons and raid the shops (pizza, bank, museum...). Bring them home to your rooftop coop, where they earn coins every second. Rare pigeons hide on high rooftops. Steal from other coops, guard your own, and team up when Pest Control raids the city.",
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
	r_common = "Common",
	r_uncommon = "Uncommon",
	r_rare = "Rare",
	r_epic = "Epic",
	r_legendary = "Legendary",
	r_mythic = "Mythic",
	r_divine = "Divine",
	r_celestial = "Celestial",
	r_cosmic = "Cosmic",
	r_galactic = "Galactic",
	r_secret = "Secret",
	r_og = "OG",
	b_street = "Street Pigeon",
	b_rock = "Rock Dove",
	b_dusty = "Dusty Pigeon",
	b_sooty = "Sooty Pigeon",
	b_pied = "Pied Pigeon",
	b_homer = "Racing Homer",
	b_tumbler = "Tumbler",
	b_checker = "Checker Pigeon",
	b_redbar = "Red Bar",
	b_pizza = "Pizza Pigeon",
	b_bagel = "Bagel Pigeon",
	b_fantail = "Fantail",
	b_jacobin = "Jacobin",
	b_magpie = "Magpie Pigeon",
	b_hotdog = "Hot Dog Pigeon",
	b_subway = "Subway Pigeon",
	b_owl = "Owl Pigeon",
	b_pouter = "Pouter",
	b_crowned = "Crowned Pigeon",
	b_punk = "Punk Pigeon",
	b_lavender = "Lavender Pigeon",
	b_jade = "Jade Pigeon",
	b_hipster = "Hipster Pigeon",
	b_golden = "Golden Dove",
	b_royal = "Royal Pigeon",
	b_ninja = "Ninja Pigeon",
	b_viking = "Viking Pigeon",
	b_diamond = "Diamond Pigeon",
	b_disco = "Disco Pigeon",
	b_cosmic = "Cosmic Pigeon",
	b_dragon = "Dragon Pigeon",
	b_ghost = "Ghost Pigeon",
	b_angel = "Angel Pigeon",
	b_demon = "Demon Pigeon",
	b_seraph = "Seraph Pigeon",
	b_zeus = "Thunder God Pigeon",
	b_sunbird = "Sunbird",
	b_moonlight = "Moonlight Pigeon",
	b_nebula = "Nebula Pigeon",
	b_starlight = "Starlight Pigeon",
	b_aurora = "Aurora Pigeon",
	b_comet = "Comet Pigeon",
	b_blackhole = "Black Hole Pigeon",
	b_quasar = "Quasar Pigeon",
	b_supernova = "Supernova Pigeon",
	b_galaxy = "Galaxy Pigeon",
	b_andromeda = "Andromeda Pigeon",
	b_timewarp = "Time Warp Pigeon",
	b_glitch = "Glitch Pigeon",
	b_pigeonzilla = "Pigeonzilla",
	b_kingpigeon = "The Pigeon King",
	b_og = "OG Pigeon",
	b_dove = "Wedding Dove",
	b_storm = "Storm Pigeon",
	b_cyber = "Cyber Pigeon",
	b_phoenix = "Phoenix Pigeon",
	b_turkey = "Turkey Pigeon",
	b_snowpuff = "Snowpuff Pigeon",
	b_pumpkin = "Pumpkin Pigeon",
	b_lovebird = "Lovebird",
	b_shamrock = "Lucky Shamrock Pigeon",
	b_firework = "Firework Pigeon",
	b_jellyfish = "Jellyfish Pigeon",
	b_taco = "Taco Pigeon",
	m_gold = "Gold",
	m_neon = "Neon",
	m_diamond = "Diamond",
	m_rainbow = "Rainbow",
	m_galaxy = "Galaxy",
	m_soaked = "Soaked",
	m_candy = "Candy",
	m_frozen = "Frozen",
	m_lava = "Lava",
	m_shadow = "Shadow",
	tTutDone = "Step complete! +%s",
	tTutAll = "Tutorial done! Daily quests unlocked: check the quest panel",
	tDailyDone = "Daily quest done: %s · +%s",
	tDailyAll = "All daily quests done! A Daily Egg is yours",
	tPlayEgg = "Playtime gift (%d min): an egg!",
	tPlayGift = "Playtime gift (%d min): +%s",
	tNapEgg = "You napped in the lounge and found an egg!",
	tPartyOn = "PIGEON PARTY! Luck x3, Shadow mutation, world bosses and a free Party Egg!",
	tPartyOff = "The Pigeon Party is over. See you next Saturday!",
	tPartyEgg = "Party Egg added to your vault!",
	tEggGift = "You got a %s egg! Fly it home",
	tEggCoins = "Your vault and feet are full, so you got +%s instead",
	tOffline = "While you were away (%s) your pigeons earned +%s",
	tRebirthNo = "You don't meet the rebirth requirements yet",
	tRebirthAll = "%s rebirthed! (Rebirth %d)",
	c_starter = "Starter",
	c_daily = "Daily",
	c_playtime = "Playtime",
	c_nap = "Nap",
	c_party = "Party",
	safeOn = "New player shield %s",
	questTitle = "Quest",
	dailyTitle = "Daily quests",
	chestDone = "Daily egg claimed ✓",
	chestTodo = "Finish all 3 for a Daily Egg",
	playNext = "Next playtime gift in %s",
	lounge = "AFK Lounge: earning while you rest zzz",
	weeklyBreed = "This week: %s",
	partyNext = "Pigeon Party in %s",
	partyNow = "PIGEON PARTY! %s left",
	btnRebirth = "Rebirth",
	rebirthTitle = "Rebirth %d",
	rebirthBody = "Rebirth resets your coins, upgrades and coop pigeons. You keep your Index, level, talents, guards, vault eggs and style. Each rebirth: +50% coop income forever.",
	rebirthCost = "Coins: %s / %s",
	rebirthNeed = "Own a %s (or rarer) pigeon in your coop",
	rebirthGo = "REBIRTH",
	rebirthMax = "Max rebirth reached",
	rebirthNow = "Current bonus: +%d%% income",
	q_eat = "Eat food",
	q_bug = "Catch bugs",
	q_recruit = "Recruit pigeons",
	q_deposit = "Bring pigeons home",
	q_defeat = "Defeat creatures",
	q_steal = "Steal pigeons",
	q_stealEgg = "Steal an egg",
	q_hatch = "Hatch eggs",
	q_grab = "Grab a boss egg",
	q_hitPlayer = "Hit thieves / rivals",
	q_lockDmg = "Damage vault locks",
	q_breed = "Breed pigeons",
	q_drop = "Splat people",
	q_upgrade = "Buy an upgrade",
	q_storeEgg = "Store an egg",
	q_bossDmg = "Damage a boss",
	tut_eat = "Eat crumbs on the street (fly close)",
	tut_recruit = "Recruit a wild pigeon (E)",
	tut_deposit = "Fly it home to your coop",
	tut_upgrade = "Buy an upgrade (Upgrades menu)",
	tut_defeat = "Defeat a creature (R peck, T dart)",
	tut_hatch = "Wait for the egg in your vault to hatch",
	store_vip = "VIP Coop",
	store_vip_d = "Coop income +50% forever, offline earnings up to 6h",
	store_bag = "Pigeon Backpack",
	store_bag_d = "Carry +1 pigeon forever",
	store_vaultPlus = "Bigger Egg Vault",
	store_vaultPlus_d = "+2 egg vault slots forever",
	store_offline = "Night Shift",
	store_offline_d = "Offline income at full speed, up to 12 hours",
	store_hatchSpeed = "Warm Nest",
	store_hatchSpeed_d = "Eggs hatch 1.5x faster forever",
	store_trail = "Rainbow Trail",
	store_trail_d = "Your pigeon leaves a rainbow trail",
	store_starter = "Starter Pack",
	store_starter_d = "Lots of coins + a Daily Egg + a Premium Egg + server luck. Best value!",
	store_luck = "Server Luck x2",
	store_luck_d = "15 min of rarer spawns and mutations for everyone. Odds: rare-or-better spawn chance x2",
	store_instantHatch = "Instant Hatch",
	store_instantHatch_d = "Every egg in your vault finishes now",
	store_lockRepair = "Lock Repair",
	store_lockRepair_d = "Vault lock back to full and unbreakable for 5 min",
	store_guardExtend = "Overtime Pay",
	store_guardExtend_d = "+30 min duty for all your guards",
	store_koShield = "Bubble Shield",
	store_koShield_d = "10 min: getting hit costs no coins",
	store_grabBoost = "Quick Claws",
	store_grabBoost_d = "10 min: grab eggs and loot 40% faster",
	store_partyRain = "Bread Rain",
	store_partyRain_d = "Starts a bread rain for the whole server (everyone sees who paid)",
	store_summonBoss = "Summon a Boss",
	store_summonBoss_d = "Calls a world boss right now (or right after the current one)",
	store_coinsS = "Coin Pouch",
	store_coinsS_d = "10 min of your income (at least 5K)",
	store_coinsM = "Coin Sack",
	store_coinsM_d = "1 hour of your income (at least 30K)",
	store_coinsL = "Coin Vault",
	store_coinsL_d = "4 hours of your income (at least 120K)",
	tab_featured = "Featured",
	tab_passes = "Passes",
	tab_boosts = "Boosts",
	tab_coins = "Coins",
	oddsTag = "ODDS",
	restricted = "Not available in your region",
	tBoughtItem = "Thanks! %s activated",
	tBoughtAll = "%s bought %s for everyone!",
	offerTitle = "Special offer",
	offerLater = "Maybe later",
	offerVault = "Vault full? Get +2 slots forever",
	offerKO = "Ouch! A Bubble Shield stops coin loss for 10 min",
	offerStarter = "One-time Starter Pack: the best deal in the game",
	shieldOn = "Shield %s",
	grabBoostOn = "Quick Claws %s",
	bossQueued = "Boss summoned! It arrives right after the current fight",
	store_eggRare = "Rare Egg Draw",
	store_eggRare_d = "Hatches right away into a Rare-or-better pigeon",
	store_premiumEgg = "Premium Egg Draw",
	store_premiumEgg_d = "Hatches right away into a Legendary-or-better pigeon",
	store_premiumEgg10 = "Premium Egg x10",
	store_premiumEgg10_d = "10 premium draws in one go",
	tab_eggs = "Eggs",
	mutChance = "Mutation",
	gachaGuarantee = "The 10th is at least %s",
	gachaTitle = "Egg hatched!",
	gachaAgain = "Draw again",
	tGachaBig = "%s hatched a %s from the store!",
	tBirdInVault = "Your coop is full, so the pigeon waits in your egg vault",
	bld_pizza = "Pizza Palace",
	bld_burger = "Big Bun Burgers",
	bld_mart = "SuperMart",
	bld_donut = "Donut Precinct",
	bld_bank = "First Crumb Bank",
	bld_museum = "Museum of Pigeon History",
	bld_petshop = "Paws & Claws Pets",
	bld_gym = "Iron Feather Gym",
	bld_lab = "Mutation Lab",
	bld_library = "Quiet Library",
	bld_cinema = "Pop Cinema",
	bld_subway = "Subway Station",
	c_chef = "Angry Chef",
	c_janitor = "Janitor",
	c_cop = "Donut Cop",
	c_guard = "Security Guard",
	c_keeper = "Shopkeeper",
	c_lifter = "Gym Bro",
	c_scientist = "Mad Scientist",
	c_librarian = "Librarian",
	c_usher = "Usher",
	c_subrat = "Subway Rat",
	c_museum = "Golden Museum",
	pCage = "Free the pigeon!",
	pCageWait = "Empty cage (refills soon)",
	pStudy = "Study (+XP)",
	pMutator = "Mutation machine: put in the pigeon you carry",
	pBag = "Peck the bag for XP",
	tCage = "You freed a %s! Fly it home",
	tCageCd = "This cage is empty for now",
	tStudy = "You studied hard: +%d XP",
	tStudyCd = "Too tired to study. Try again in %s",
	tMutNoBird = "Carry a pigeon (not stolen) to the machine first",
	tMutCost = "The machine costs %s coins",
	tMutated = "The machine made: %s",
	tGoldenEgg = "The Museum put out its Golden Egg! Beware the lasers",
	btnHelp = "Controls",
	menu = "Menu",
	edgeWarn = "City limits! Turn back",
	btnLang = "Language",
	langTitle = "Language",
	langNext = "Language set! Menus fully switch the next time you join",
	firstBuyTag = "First buy x2",
	tFirstBuy = "First purchase bonus: double coins! +%s",
	tBoughtSocial = "%s got %s!",
	offerParty = "Luck x3 right now: the best moment for a Premium Egg",
	offerBoss = "Boss incoming! Quick Claws grab eggs 40% faster",
	offerHatch = "Don't want to wait? Instant Hatch finishes every egg",
	offerLock = "Someone's pecking your vault! Lock Repair makes it unbreakable for 5 min",
	offerGuard = "Guard left? Overtime Pay keeps all guards 30 min longer",
	offerBag = "Feet full? The Pigeon Backpack carries +1 forever",
	offerRebirth = "Almost ready to rebirth: a Coin Sack gets you there (first buy x2)",
	btnFeedback = "Feedback",
	helpOpen = "How to play (controls)",
	helpTitle = "Controls",
	helpTips = "Tips",
	hk_space = "Space",
	hk_wasd = "W A S D",
	hk_shift = "Shift",
	hk_e = "E (hold)",
	hk_r = "R",
	hk_t = "T",
	hk_g = "G",
	hk_f = "F (hold)",
	hk_q = "Q",
	hk_mouse = "Right mouse / wheel",
	ht_stick = "Left stick",
	ht_drag = "Drag screen",
	hd_flap = "Take off / flap. Hold to keep climbing",
	hd_flapTouch = "Take off / flap. Hold to keep climbing",
	hd_steer = "Turn left/right, speed up/slow down",
	hd_dive = "Dive fast; crash into enemies and thieves",
	hd_e = "Recruit, steal, grab eggs (hold), use machines, open your nest",
	hd_peck = "Peck: hit creatures, staff, thieves and vault locks",
	hd_dart = "Feather dart: auto-aims at the nearest enemy",
	hd_gust = "Wing gust: push everything around you away",
	hd_drop = "Air drop (poop!). Locks onto the target under the red ring; hold to keep dropping",
	hd_dropTouch = "Air drop: auto-locks the target under you, hold to keep dropping",
	hd_coo = "Coo",
	hd_cam = "Turn the camera",
	tip1 = "Fly into the coloured ring on the ground to eat food",
	tip2 = "Bring recruited pigeons home: the arrow shows the way",
	tip3 = "Buildings with signs can be entered: food, gold and eggs inside, but staff will chase you",
	tip4 = "Keep a guard at your coop so thieves get knocked away",
	tip5 = "Getting hit drops what you carry: fly home before rivals catch you",
	tip6 = "The AFK lounge around the fountain pays you while you rest",
	fbTitle = "Send feedback",
	fbBody = "Found a bug or have an idea? Tell us in one line. Your level and device are sent too.",
	fb_bug = "Bug",
	fb_idea = "Idea",
	fb_hard = "Too hard",
	fb_easy = "Too easy",
	fbSend = "Send",
	fbPlaceholder = "What happened / what would make it better?",
	tFbSent = "Thanks! Feedback sent",
	tFbWait = "Please wait a minute before sending more",
	tDropLock = "LOCKED",
	btnSkill = "Skill",
	skillReady = "%s ready",
	skillCd = "%s %s",
	sk_magnet = "Crumb Magnet",
	sk_fan = "Feather Storm",
	sk_shield = "Golden Shield",
	sk_quake = "Shockwave",
	sk_meteor = "Meteor Blast",
	sk_vortex = "Black Hole",
	sk_blink = "Glitch Blink",
	sk_magnet_d = "Eat all street food around you",
	sk_dash_d = "A huge burst of speed",
	sk_fan_d = "Fire 5 feather darts in a fan",
	sk_shield_d = "Nothing can hit you for 4 seconds",
	sk_quake_d = "Shockwave that hurts creatures and knocks back thieves",
	sk_meteor_d = "Fiery blast that hurts everything hostile around you",
	sk_vortex_d = "A black hole that pulses damage 3 times",
	sk_blink_d = "Teleport forward",
	hk_v = "V",
	hd_skill = "Signature skill (changes with the rarity of the pigeon you wear in Style)",
	skillTitle = "Signature skill: %s",
	sk_dash = "Turbo Dash",
	ribBest = "BEST VALUE",
	ribDeal = "DEAL",
	ribHot = "HOT",
	bumper = "Bumper mode!",
	up_bombs = "Poop Pouch",
	up_bombs_d = "+1 air-drop charge",
	up_bombDmg = "Mega Poop",
	up_bombDmg_d = "Air drops hit 25% harder",
	up_skill = "Skill Training",
	up_skill_d = "Signature skill: shorter cooldown, more damage, bigger area and a new effect colour",
	bombsEmpty = "Out of air drops, wait for a refill",
	bombs = "Drops",
	buyCoins = "Get more coins (Robux)",
	btnAttack = "Attack",
	hd_attack = "Pecks whatever is right next to you, otherwise throws a feather dart",
	ht_stickBack = "Stick back (in the air)",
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
	tNoPlot = "All coops are taken here. Your coop is safe in your save, moving you to another server...",
	tLoadFail = "Couldn't load your save (Roblox servers busy). This session won't be saved, please rejoin later",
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
	pGrabBird = "Hold to grab pigeon",
	tLootDrop = "%s got hit and dropped their loot! Hold E to grab it",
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
	myCoop = "YOUR COOP",
	thief = "THIEF!",
	tRevenge = "REVENGE on %s for 2 min: follow the red arrow, you can hit them anywhere and your darts lock on",
	talCapNote = "Power, Tough and Quick stop at Lv 10 (fair fights). Wings and Greedy go +1 higher per rebirth, up to Lv 20.",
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
	tDexNew = "New in the Index: %s (+0.2%% income)",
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
	welcomeBody = "在城市裡飛來飛去招募野鴿、闖進各種店家（披薩店、銀行、博物館……），把牠們帶回你的屋頂鴿舍，牠們每秒都會幫你賺錢。稀有的鴿子常躲在高樓屋頂。偷別人的鴿子、守好自己的鴿舍；PEST CONTROL 來掃蕩時，跟大家合作打破鳥籠！",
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
	r_common = "普通",
	r_uncommon = "罕見",
	r_rare = "稀有",
	r_epic = "史詩",
	r_legendary = "傳說",
	r_mythic = "神話",
	r_divine = "神聖",
	r_celestial = "天界",
	r_cosmic = "宇宙",
	r_galactic = "銀河",
	r_secret = "秘密",
	r_og = "元老",
	b_street = "街頭鴿",
	b_rock = "岩鴿",
	b_dusty = "灰塵鴿",
	b_sooty = "煤灰鴿",
	b_pied = "花斑鴿",
	b_homer = "賽鴿",
	b_tumbler = "翻飛鴿",
	b_checker = "格紋鴿",
	b_redbar = "紅條鴿",
	b_pizza = "披薩鴿",
	b_bagel = "貝果鴿",
	b_fantail = "扇尾鴿",
	b_jacobin = "毛領鴿",
	b_magpie = "喜鵲鴿",
	b_hotdog = "熱狗鴿",
	b_subway = "地鐵鴿",
	b_owl = "貓頭鷹鴿",
	b_pouter = "球胸鴿",
	b_crowned = "鳳冠鴿",
	b_punk = "龐克鴿",
	b_lavender = "薰衣草鴿",
	b_jade = "翡翠鴿",
	b_hipster = "文青鴿",
	b_golden = "黃金鴿",
	b_royal = "皇家鴿",
	b_ninja = "忍者鴿",
	b_viking = "維京鴿",
	b_diamond = "鑽石鴿",
	b_disco = "迪斯可鴿",
	b_cosmic = "宇宙鴿",
	b_dragon = "火龍鴿",
	b_ghost = "幽靈鴿",
	b_angel = "天使鴿",
	b_demon = "惡魔鴿",
	b_seraph = "熾天使鴿",
	b_zeus = "雷神鴿",
	b_sunbird = "太陽鳥",
	b_moonlight = "月光鴿",
	b_nebula = "星雲鴿",
	b_starlight = "星光鴿",
	b_aurora = "極光鴿",
	b_comet = "彗星鴿",
	b_blackhole = "黑洞鴿",
	b_quasar = "類星體鴿",
	b_supernova = "超新星鴿",
	b_galaxy = "銀河鴿",
	b_andromeda = "仙女座鴿",
	b_timewarp = "時空鴿",
	b_glitch = "故障鴿",
	b_pigeonzilla = "鴿吉拉",
	b_kingpigeon = "鴿子之王",
	b_og = "元老鴿",
	b_dove = "婚禮白鴿",
	b_storm = "暴風鴿",
	b_cyber = "機械鴿",
	b_phoenix = "鳳凰鴿",
	b_turkey = "火雞鴿",
	b_snowpuff = "雪球鴿",
	b_pumpkin = "南瓜鴿",
	b_lovebird = "愛情鳥",
	b_shamrock = "幸運草鴿",
	b_firework = "煙火鴿",
	b_jellyfish = "水母鴿",
	b_taco = "塔可鴿",
	m_gold = "金色",
	m_neon = "霓虹",
	m_diamond = "鑽石",
	m_rainbow = "彩虹",
	m_galaxy = "星河",
	m_soaked = "濕透",
	m_candy = "糖果",
	m_frozen = "冰凍",
	m_lava = "熔岩",
	m_shadow = "暗影",
	tTutDone = "完成這一步！+%s",
	tTutAll = "新手教學完成！每日任務開放了，看右邊的任務欄",
	tDailyDone = "每日任務完成：%s · +%s",
	tDailyAll = "每日任務全部完成！獲得一顆每日蛋",
	tPlayEgg = "遊玩禮物（%d 分鐘）：一顆蛋！",
	tPlayGift = "遊玩禮物（%d 分鐘）：+%s",
	tNapEgg = "你在掛機區睡了一覺，撿到一顆蛋！",
	tPartyOn = "鴿子派對開始！幸運 x3、暗影變種、世界 BOSS，還送派對蛋！",
	tPartyOff = "鴿子派對結束了，下週六見！",
	tPartyEgg = "派對蛋放進你的蛋櫃了！",
	tEggGift = "你得到一顆 %s 蛋！帶回家",
	tEggCoins = "蛋櫃和腳都滿了，改給你 +%s",
	tOffline = "你離開的這段時間（%s），鴿子幫你賺了 +%s",
	tRebirthNo = "還沒達到重生條件",
	tRebirthAll = "%s 重生了！（第 %d 次）",
	c_starter = "新手",
	c_daily = "每日",
	c_playtime = "遊玩",
	c_nap = "午睡",
	c_party = "派對",
	safeOn = "新手保護 %s",
	questTitle = "任務",
	dailyTitle = "每日任務",
	chestDone = "每日蛋已領取 ✓",
	chestTodo = "完成 3 個任務可得每日蛋",
	playNext = "下個遊玩禮物 %s",
	lounge = "掛機區：休息也在賺錢 zzz",
	weeklyBreed = "本週限定：%s",
	partyNext = "鴿子派對倒數 %s",
	partyNow = "鴿子派對進行中！剩 %s",
	btnRebirth = "重生",
	rebirthTitle = "重生 %d",
	rebirthBody = "重生會清空金幣、升級和鴿舍裡的鴿子。圖鑑、等級、天賦、保鑣、蛋櫃的蛋和造型都會保留。每重生一次，鴿舍收入永久 +50%。",
	rebirthCost = "金幣：%s / %s",
	rebirthNeed = "鴿舍裡要有一隻%s以上的鴿子",
	rebirthGo = "重生！",
	rebirthMax = "已達最高重生次數",
	rebirthNow = "目前加成：收入 +%d%%",
	q_eat = "吃食物",
	q_bug = "抓蟲",
	q_recruit = "招募鴿子",
	q_deposit = "把鴿子帶回家",
	q_defeat = "打倒生物",
	q_steal = "偷鴿子",
	q_stealEgg = "偷一顆蛋",
	q_hatch = "孵蛋",
	q_grab = "搶 BOSS 蛋",
	q_hitPlayer = "攻擊小偷或對手",
	q_lockDmg = "打蛋櫃鎖",
	q_breed = "配種",
	q_drop = "空投打中路人",
	q_upgrade = "買升級",
	q_storeEgg = "把蛋放進蛋櫃",
	q_bossDmg = "打 BOSS",
	tut_eat = "吃掉街上的麵包屑（飛過去就會吃）",
	tut_recruit = "招募一隻野鴿（按 E）",
	tut_deposit = "把牠帶回你的鴿舍",
	tut_upgrade = "買一個升級（升級選單）",
	tut_defeat = "打倒一隻生物（R 啄、T 羽毛鏢）",
	tut_hatch = "等蛋櫃裡的蛋孵出來",
	store_vip = "VIP 鴿舍",
	store_vip_d = "鴿舍收入永久 +50%，離線收入最多 6 小時",
	store_bag = "鴿子背包",
	store_bag_d = "永久多帶 1 隻鴿子",
	store_vaultPlus = "大蛋櫃",
	store_vaultPlus_d = "蛋櫃永久 +2 格",
	store_offline = "夜班鴿",
	store_offline_d = "離線收入全速，最多 12 小時",
	store_hatchSpeed = "溫暖鳥巢",
	store_hatchSpeed_d = "孵蛋速度永久 1.5 倍",
	store_trail = "彩虹尾跡",
	store_trail_d = "你的鴿子飛過會留下彩虹",
	store_starter = "新手禮包",
	store_starter_d = "大量金幣＋每日蛋＋高級蛋＋全服幸運，最划算！",
	store_luck = "全服幸運 x2",
	store_luck_d = "15 分鐘內全服稀有鴿和變種更常出現。機率：稀有以上出現率 x2",
	store_instantHatch = "立即孵化",
	store_instantHatch_d = "蛋櫃裡的蛋全部立刻孵好",
	store_lockRepair = "修鎖",
	store_lockRepair_d = "蛋櫃鎖立刻回滿，5 分鐘內打不壞",
	store_guardExtend = "加班費",
	store_guardExtend_d = "所有保鑣值勤 +30 分鐘",
	store_koShield = "泡泡護盾",
	store_koShield_d = "10 分鐘內被打不掉鴿子幣",
	store_grabBoost = "快手爪",
	store_grabBoost_d = "10 分鐘內搶蛋、搶東西快 40%",
	store_partyRain = "麵包雨",
	store_partyRain_d = "全服下麵包雨（大家都會看到是誰買的）",
	store_summonBoss = "召喚 BOSS",
	store_summonBoss_d = "馬上叫出世界 BOSS（正在打的話，打完接著來）",
	store_coinsS = "小錢包",
	store_coinsS_d = "你 10 分鐘的收入（最少 5K）",
	store_coinsM = "錢袋",
	store_coinsM_d = "你 1 小時的收入（最少 30K）",
	store_coinsL = "金庫",
	store_coinsL_d = "你 4 小時的收入（最少 120K）",
	tab_featured = "推薦",
	tab_passes = "通行證",
	tab_boosts = "加成",
	tab_coins = "金幣",
	oddsTag = "機率",
	restricted = "你所在的地區無法購買",
	tBoughtItem = "感謝購買！%s 已生效",
	tBoughtAll = "%s 幫全服買了 %s！",
	offerTitle = "限時優惠",
	offerLater = "下次再說",
	offerVault = "蛋櫃滿了？永久 +2 格",
	offerKO = "好痛！泡泡護盾 10 分鐘內被打不掉錢",
	offerStarter = "新手禮包只出現一次：全遊戲最划算",
	shieldOn = "護盾 %s",
	grabBoostOn = "快手爪 %s",
	bossQueued = "BOSS 召喚成功！這場打完馬上出現",
	store_eggRare = "稀有蛋抽獎",
	store_eggRare_d = "當場孵化，至少稀有級",
	store_premiumEgg = "高級蛋抽獎",
	store_premiumEgg_d = "當場孵化，至少傳說級",
	store_premiumEgg10 = "高級蛋 10 連抽",
	store_premiumEgg10_d = "一次抽 10 顆高級蛋",
	tab_eggs = "抽蛋",
	mutChance = "變種",
	gachaGuarantee = "第 10 抽保底%s以上",
	gachaTitle = "蛋孵出來了！",
	gachaAgain = "再抽一次",
	tGachaBig = "%s 在商店孵出了 %s！",
	tBirdInVault = "鴿舍滿了，鴿子先在蛋櫃等空位",
	bld_pizza = "披薩宮殿",
	bld_burger = "大圓麵包漢堡",
	bld_mart = "超級市場",
	bld_donut = "甜甜圈警局",
	bld_bank = "第一麵包屑銀行",
	bld_museum = "鴿子歷史博物館",
	bld_petshop = "爪爪寵物店",
	bld_gym = "鐵羽健身房",
	bld_lab = "變種實驗室",
	bld_library = "安靜圖書館",
	bld_cinema = "爆米花電影院",
	bld_subway = "地鐵站",
	c_chef = "暴怒主廚",
	c_janitor = "清潔工",
	c_cop = "甜甜圈警察",
	c_guard = "保全",
	c_keeper = "店長",
	c_lifter = "健身猛男",
	c_scientist = "瘋狂科學家",
	c_librarian = "圖書館員",
	c_usher = "帶位員",
	c_subrat = "地鐵老鼠",
	c_museum = "博物館黃金",
	pCage = "放出籠子裡的鴿子！",
	pCageWait = "空籠子（稍後補貨）",
	pStudy = "讀書（+經驗）",
	pMutator = "變種機：放入你腳上的鴿子",
	pBag = "啄沙包賺經驗",
	tCage = "你救出了 %s！帶回家",
	tCageCd = "這個籠子暫時空了",
	tStudy = "認真讀書：+%d 經驗",
	tStudyCd = "讀累了，%s 後再來",
	tMutNoBird = "先抓一隻鴿子（不能是偷來的）到機器前",
	tMutCost = "機器要 %s 鴿子幣",
	tMutated = "機器變出了：%s",
	tGoldenEgg = "博物館擺出黃金蛋了！小心雷射",
	btnHelp = "操作說明",
	menu = "選單",
	edgeWarn = "城市邊界！往回飛",
	btnLang = "語言",
	langTitle = "選擇語言",
	langNext = "語言已切換！部分選單下次進遊戲時才會完全換掉",
	firstBuyTag = "首購 x2",
	tFirstBuy = "首購加碼：金幣雙倍！+%s",
	tBoughtSocial = "%s 買了 %s！",
	offerParty = "現在幸運 x3：最適合抽高級蛋的時候",
	offerBoss = "BOSS 要來了！快手爪搶蛋快 40%",
	offerHatch = "不想等？立即孵化讓蛋全部孵好",
	offerLock = "有人在啄你的蛋櫃！修鎖讓它 5 分鐘打不壞",
	offerGuard = "保鑣下班了？加班費讓所有保鑣多值勤 30 分鐘",
	offerBag = "腳滿了？鴿子背包永久多帶 1 隻",
	offerRebirth = "快可以重生了：買一袋錢袋就夠（首購 x2）",
	btnFeedback = "意見回饋",
	helpOpen = "怎麼玩（操作說明）",
	helpTitle = "操作說明",
	helpTips = "小技巧",
	hk_space = "空白鍵",
	hk_wasd = "W A S D",
	hk_shift = "Shift",
	hk_e = "E（可長按）",
	hk_r = "R",
	hk_t = "T",
	hk_g = "G",
	hk_f = "F（可長按）",
	hk_q = "Q",
	hk_mouse = "滑鼠右鍵／滾輪",
	ht_stick = "左邊搖桿",
	ht_drag = "拖曳畫面",
	hd_flap = "起飛／拍翅，按住會一直往上飛",
	hd_flapTouch = "起飛／拍翅，按住會一直往上飛",
	hd_steer = "左右轉彎、前後加減速",
	hd_dive = "俯衝加速，可以撞擊敵人和小偷",
	hd_e = "招募、偷鴿、搶蛋（長按）、用機器、開鳥巢",
	hd_peck = "啄擊：打生物、店員、小偷、蛋櫃鎖",
	hd_dart = "羽毛鏢：自動瞄準最近的敵人",
	hd_gust = "振翅風壓：把身邊的東西推開",
	hd_drop = "空投（鳥屎！）：自動鎖定紅圈下的目標，按住連續空投",
	hd_dropTouch = "空投：自動鎖定你下方的目標，按住連續空投",
	hd_coo = "咕咕叫",
	hd_cam = "轉動鏡頭",
	tip1 = "飛進地上的彩色光圈就會吃到食物",
	tip2 = "把招募的鴿子帶回家，箭頭會指路",
	tip3 = "有招牌的建築可以飛進去：裡面有食物、金幣和蛋，但店員會追你",
	tip4 = "在鴿舍放保鑣，小偷來會被打飛",
	tip5 = "被打中會掉東西：趁對手追上前先飛回家",
	tip6 = "噴水池旁的掛機區，休息也會賺錢",
	fbTitle = "意見回饋",
	fbBody = "遇到 Bug 或有點子？用一句話告訴我們。會一起送出你的等級和裝置。",
	fb_bug = "Bug",
	fb_idea = "點子",
	fb_hard = "太難",
	fb_easy = "太簡單",
	fbSend = "送出",
	fbPlaceholder = "發生了什麼事／怎樣會更好玩？",
	tFbSent = "謝謝！已送出",
	tFbWait = "請等一分鐘再送",
	tDropLock = "鎖定",
	btnSkill = "技能",
	skillReady = "%s 可用",
	skillCd = "%s %s",
	sk_magnet = "麵包屑磁鐵",
	sk_dash = "渦輪衝刺",
	sk_fan = "羽毛風暴",
	sk_shield = "黃金護盾",
	sk_quake = "震波",
	sk_meteor = "流星爆擊",
	sk_vortex = "黑洞",
	sk_blink = "故障瞬移",
	sk_magnet_d = "吃掉身邊所有路上的食物",
	sk_dash_d = "超大爆發加速",
	sk_fan_d = "扇形射出 5 支羽毛鏢",
	sk_shield_d = "4 秒內不會被打中",
	sk_quake_d = "震波打傷生物、震飛小偷",
	sk_meteor_d = "火焰爆炸打傷身邊所有敵人",
	sk_vortex_d = "黑洞連續造成 3 次傷害",
	sk_blink_d = "往前瞬間移動",
	hk_v = "V",
	hd_skill = "招牌技能（依你在造型裡穿的鴿子稀有度而不同）",
	skillTitle = "招牌技能：%s",
	ribBest = "最划算",
	ribDeal = "超值",
	ribHot = "熱賣",
	bumper = "防撞模式！",
	up_bombs = "鳥屎袋",
	up_bombs_d = "空投彈藥 +1 發",
	up_bombDmg = "超級鳥屎",
	up_bombDmg_d = "空投傷害 +25%",
	up_skill = "技能修練",
	up_skill_d = "招牌技能：冷卻更短、傷害更高、範圍更大，特效換新顏色",
	bombsEmpty = "空投用完了，等補充",
	bombs = "空投",
	buyCoins = "用 Robux 買金幣",
	btnAttack = "攻擊",
	hd_attack = "身邊有目標就啄，沒有就射羽毛鏢",
	ht_stickBack = "搖桿往後拉（空中）",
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
	tNoPlot = "這個伺服器的鴿舍都滿了。你的鴿舍資料安全保存著，正在把你移到其他伺服器…",
	tLoadFail = "讀不到你的存檔（Roblox 伺服器忙碌），這次遊玩不會存檔，請稍後重新加入",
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
	pGrabBird = "長按搶鴿子",
	tLootDrop = "%s 被打中，東西掉了！長按 E 搶",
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
	myCoop = "你的鴿舍",
	thief = "小偷！",
	tRevenge = "向 %s 復仇 2 分鐘：跟著紅色箭頭，在哪都能打他，羽毛鏢會自動鎖定",
	talCapNote = "力量、韌性、敏捷最高 10 級（保持 PVP 公平）。翅膀、貪吃每重生一次上限 +1，最高 20 級。",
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
	tDexNew = "圖鑑新登錄：%s（收入 +0.2%%）",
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

-- More languages live in Shared/Lang/<code>.luau (missing keys fall back to English).
Config.Languages = {
	{ code = "en", name = "English" },
	{ code = "zh", name = "繁體中文" },
	{ code = "zhs", name = "简体中文" },
	{ code = "es", name = "Español" },
	{ code = "pt", name = "Português" },
	{ code = "fr", name = "Français" },
	{ code = "de", name = "Deutsch" },
	{ code = "ja", name = "日本語" },
	{ code = "ko", name = "한국어" },
	{ code = "id", name = "Bahasa Indonesia" },
}
local langFolder = script.Parent:WaitForChild("Lang", 5)
if langFolder then
	for _, l in Config.Languages do
		local mod = langFolder:FindFirstChild(l.code)
		if mod and mod:IsA("ModuleScript") then
			local ok, t = pcall(require, mod)
			if ok and typeof(t) == "table" then
				S[l.code] = t
			end
		end
	end
end

local lang = "en"
-- Accepts a Roblox locale ("pt-br", "zh-cn", "ja-jp") or one of our codes ("zhs").
function Config.SetLang(code: string)
	local c = string.lower(code)
	if S[c] then
		lang = c
		return
	end
	if c == "zh-cn" or c == "zh-sg" or c == "zh-hans" or c == "zh-cjv" then
		lang = if S.zhs then "zhs" else "zh"
	elseif string.sub(c, 1, 2) == "zh" then
		lang = "zh"
	elseif S[string.sub(c, 1, 2)] then
		lang = string.sub(c, 1, 2)
	else
		lang = "en"
	end
end

function Config.Lang(): string
	return lang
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
		local mut = Config.T("m_" .. rec.m)
		if S[lang] and S[lang]._mutAfter then
			n = n .. " " .. mut -- Paloma Callejera Dorada
		elseif string.sub(mut, -1) == "-" then
			n = mut .. n -- Neon-Stadttaube
		else
			n = mut .. " " .. n
		end
	end
	return n
end

return Config
