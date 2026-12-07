-- All the numbers of the game in one place.
-- Loop: aim down the lane, fire a net at an animal, roll the luck dice, keep the catch on your plot
-- (it earns cash every second), train on the dummy to raise Range so farther (richer) zones open up.
local Data = {}

Data.Rarities = {
	{ key = "common", color = Color3.fromRGB(200, 200, 200) },
	{ key = "rare", color = Color3.fromRGB(80, 170, 255) },
	{ key = "epic", color = Color3.fromRGB(190, 90, 255) },
	{ key = "legendary", color = Color3.fromRGB(255, 190, 40) },
}

-- shape: legs (0/2/4), neck, trunk, horns, mane, fins, wings, tail, stripes, s = body scale
local C = Color3.fromRGB
Data.Zones = {
	{
		key = "farm", z0 = 34, z1 = 110, need = 0, ground = C(120, 190, 90),
		animals = {
			{ key = "chicken", r = 1, base = 2, s = 0.6, body = C(250, 250, 245), accent = C(230, 60, 50), legs = 2, wings = true },
			{ key = "pig", r = 2, base = 4, s = 0.9, body = C(250, 170, 180), accent = C(230, 130, 150), legs = 4 },
			{ key = "sheep", r = 3, base = 8, s = 0.9, body = C(245, 245, 240), accent = C(40, 40, 40), legs = 4, mane = true },
			{ key = "cow", r = 4, base = 20, s = 1.2, body = C(250, 250, 250), accent = C(30, 30, 30), legs = 4, horns = true, stripes = true },
		},
	},
	{
		key = "savanna", z0 = 110, z1 = 190, need = 750, ground = C(220, 190, 110),
		animals = {
			{ key = "zebra", r = 1, base = 14, s = 1.1, body = C(245, 245, 245), accent = C(25, 25, 25), legs = 4, stripes = true, tail = true },
			{ key = "lion", r = 2, base = 28, s = 1.1, body = C(220, 170, 80), accent = C(150, 90, 40), legs = 4, mane = true, tail = true },
			{ key = "giraffe", r = 3, base = 56, s = 1.3, body = C(240, 190, 80), accent = C(150, 90, 40), legs = 4, neck = 3.5, stripes = true },
			{ key = "elephant", r = 4, base = 140, s = 1.8, body = C(150, 150, 160), accent = C(240, 240, 230), legs = 4, trunk = true },
		},
	},
	{
		key = "jungle", z0 = 190, z1 = 270, need = 3000, ground = C(60, 140, 60),
		animals = {
			{ key = "monkey", r = 1, base = 100, s = 0.8, body = C(140, 90, 50), accent = C(230, 190, 150), legs = 2, tail = true },
			{ key = "toucan", r = 2, base = 200, s = 0.7, body = C(30, 30, 35), accent = C(255, 150, 30), legs = 2, wings = true, trunk = true },
			{ key = "tiger", r = 3, base = 400, s = 1.2, body = C(240, 140, 40), accent = C(30, 30, 30), legs = 4, stripes = true, tail = true },
			{ key = "gorilla", r = 4, base = 1000, s = 1.6, body = C(50, 50, 55), accent = C(110, 110, 120), legs = 2 },
		},
	},
	{
		key = "desert", z0 = 270, z1 = 350, need = 15000, ground = C(235, 205, 140),
		animals = {
			{ key = "scorpion", r = 1, base = 700, s = 0.7, body = C(60, 40, 30), accent = C(200, 60, 40), legs = 4, tail = true },
			{ key = "fennec", r = 2, base = 1400, s = 0.7, body = C(240, 200, 140), accent = C(255, 255, 255), legs = 4, horns = true, tail = true },
			{ key = "camel", r = 3, base = 2800, s = 1.5, body = C(200, 150, 90), accent = C(160, 110, 60), legs = 4, neck = 1.5 },
			{ key = "sphinx_cat", r = 4, base = 7000, s = 1.2, body = C(240, 210, 130), accent = C(60, 120, 220), legs = 4, mane = true },
		},
	},
	{
		key = "snow", z0 = 350, z1 = 430, need = 60000, ground = C(240, 245, 255),
		animals = {
			{ key = "penguin", r = 1, base = 5000, s = 0.8, body = C(30, 30, 40), accent = C(255, 255, 255), legs = 2, wings = true },
			{ key = "arctic_fox", r = 2, base = 10000, s = 0.8, body = C(250, 250, 255), accent = C(180, 200, 230), legs = 4, tail = true },
			{ key = "polar_bear", r = 3, base = 20000, s = 1.6, body = C(250, 250, 245), accent = C(30, 30, 30), legs = 4 },
			{ key = "yeti", r = 4, base = 50000, s = 2, body = C(220, 235, 255), accent = C(80, 160, 255), legs = 2, horns = true, mane = true },
		},
	},
	{
		key = "ocean", z0 = 430, z1 = 520, need = 250000, ground = C(60, 140, 220),
		animals = {
			{ key = "dolphin", r = 1, base = 35000, s = 1.2, body = C(120, 150, 190), accent = C(220, 230, 240), legs = 0, fins = true },
			{ key = "shark", r = 2, base = 70000, s = 1.6, body = C(110, 120, 135), accent = C(230, 230, 235), legs = 0, fins = true },
			{ key = "orca", r = 3, base = 140000, s = 1.9, body = C(25, 25, 30), accent = C(255, 255, 255), legs = 0, fins = true, stripes = true },
			{ key = "whale", r = 4, base = 350000, s = 2.8, body = C(70, 110, 170), accent = C(200, 220, 240), legs = 0, fins = true },
		},
	},
	{
		key = "dino", z0 = 520, z1 = 620, need = 1000000, ground = C(140, 110, 80),
		animals = {
			{ key = "raptor", r = 1, base = 250000, s = 1.1, body = C(90, 140, 70), accent = C(230, 200, 80), legs = 2, tail = true },
			{ key = "ptero", r = 2, base = 500000, s = 1.2, body = C(170, 110, 80), accent = C(230, 180, 140), legs = 2, wings = true, horns = true },
			{ key = "trike", r = 3, base = 1000000, s = 1.9, body = C(120, 150, 90), accent = C(230, 220, 190), legs = 4, horns = true, tail = true },
			{ key = "trex", r = 4, base = 2500000, s = 2.6, body = C(70, 110, 60), accent = C(220, 60, 50), legs = 2, tail = true },
		},
	},
}
Data.Animal = {} -- key -> def (with .zone)
for zi, z in Data.Zones do
	z.index = zi
	for _, a in z.animals do
		a.zone = zi
		Data.Animal[a.key] = a
	end
end
Data.LaneHalf = 70 -- lane is 140 studs wide
Data.PerZone = 7 -- animals walking in each zone at once

Data.Sizes = {
	{ key = "big", mult = 1, w = 70, scale = 1 },
	{ key = "large", mult = 1.6, w = 20, scale = 1.25 },
	{ key = "huge", mult = 3, w = 8, scale = 1.55 },
	{ key = "colossal", mult = 8, w = 2, scale = 2 },
}
Data.Variants = {
	{ key = "", mult = 1, w = 930 },
	{ key = "gold", mult = 3, w = 50 },
	{ key = "ruby", mult = 6, w = 16 },
	{ key = "rainbow", mult = 15, w = 4 },
}

-- training dummy: Range gained per shot (one shot every TrainEvery seconds while standing in the ring)
Data.TrainEvery = 0.35
Data.Dummies = {
	{ key = "wood", cost = 0, per = 2 },
	{ key = "straw", cost = 1500, per = 5 },
	{ key = "candy", cost = 25000, per = 14 },
	{ key = "ice", cost = 250000, per = 40 },
	{ key = "coral", cost = 2500000, per = 110 },
	{ key = "fire", cost = 25000000, per = 320 },
	{ key = "samurai", cost = 250000000, per = 900 },
}
-- net guns: more dice = bigger luck rolls; reload in seconds
Data.Guns = {
	{ key = "popper", cost = 0, dice = 1, reload = 1.6 },
	{ key = "blaster", cost = 8000, dice = 2, reload = 1.3 },
	{ key = "mega", cost = 400000, dice = 3, reload = 1.0 },
	{ key = "cosmic", cost = 30000000, dice = 4, reload = 0.8 },
}
-- plot slots (only placed animals earn)
Data.Slots = { { n = 6, cost = 0 }, { n = 8, cost = 5000 }, { n = 10, cost = 300000 }, { n = 12, cost = 20000000 }, { n = 14, cost = 2000000000 } }
Data.Backpack = 30
Data.SellMult = 60 -- an animal sells for 60 seconds of its income

------------------------------------------------------------------ rolling a catch
local function pick(weights: { number }): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local r = math.random() * total
	for i, w in weights do
		r -= w
		if r <= 0 then
			return i
		end
	end
	return #weights
end

-- luck boosts rarer outcomes: weight * luck^(k * step)
local function boosted(list: { any }, luck: number, k: number, wOf: (any, number) -> number): { number }
	local out = {}
	for i, it in list do
		out[i] = wOf(it, i) * luck ^ (k * (i - 1))
	end
	return out
end

export type Catch = { a: string, z: number, v: number, inc: number, odds: number }

function Data.roll(zoneIndex: number, luck: number): Catch
	local zone = Data.Zones[zoneIndex]
	local base = { 50, 30, 15, 5 }
	local aw = boosted(zone.animals, luck, 0.18, function(_, i)
		return base[i]
	end)
	local ai = pick(aw)
	local total = 0
	for _, w in aw do
		total += w
	end
	local sw = boosted(Data.Sizes, luck, 0.08, function(s)
		return s.w
	end)
	local si = pick(sw)
	local vw = boosted(Data.Variants, luck, 0.1, function(v)
		return v.w
	end)
	local vi = pick(vw)
	local a = zone.animals[ai]
	return { a = a.key, z = si, v = vi, inc = Data.income(a.key, si, vi), odds = math.max(1, math.floor(total / aw[ai] + 0.5)) }
end

function Data.income(animalKey: string, size: number, variant: number): number
	local a = Data.Animal[animalKey]
	if not a then
		return 0
	end
	return a.base * Data.Sizes[size].mult * Data.Variants[variant].mult
end

------------------------------------------------------------------ number formatting
local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Data.fmt(n: number): string
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local i = 1
	while n >= 1000 and i < #SUFFIX do
		n /= 1000
		i += 1
	end
	return string.format(if n < 10 then "%.2f%s" elseif n < 100 then "%.1f%s" else "%.0f%s", n, SUFFIX[i])
end

return Data
