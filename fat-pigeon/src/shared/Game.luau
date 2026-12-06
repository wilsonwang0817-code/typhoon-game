-- Fat Pigeon: one idea only. Walk around, everything you touch that is small enough gets eaten,
-- you grow, bigger things become edible. Bigger pigeons can eat smaller pigeons.
local LocalizationService = game:GetService("LocalizationService")

local Game = {}

-- size: scale = mass ^ (1/3). need = scale required to eat it, gain = mass it gives, r = its radius,
-- life = seconds before it grows back. Ordered from smallest to biggest.
Game.Items = {
	{ key = "crumb", need = 0, gain = 0.06, r = 0.4, life = 25, icon = "🍞" },
	{ key = "fries", need = 1.2, gain = 0.25, r = 0.6, life = 30, icon = "🍟" },
	{ key = "pizza", need = 1.5, gain = 0.6, r = 0.9, life = 35, icon = "🍕" },
	{ key = "can", need = 2.0, gain = 1.5, r = 1.2, life = 60, icon = "🗑" },
	{ key = "hydrant", need = 2.5, gain = 2.5, r = 1.2, life = 60, icon = "🚒" },
	{ key = "bench", need = 3.0, gain = 4, r = 2.6, life = 60, icon = "🪑" },
	{ key = "tree", need = 4.0, gain = 9, r = 3, life = 80, icon = "🌳" },
	{ key = "car", need = 5.5, gain = 22, r = 4.5, life = 90, icon = "🚗" },
	{ key = "bus", need = 7.5, gain = 70, r = 8, life = 120, icon = "🚌" },
	{ key = "building", need = 10, gain = 260, r = 18, life = 150, icon = "🏢" },
}
Game.ByKey = {}
for i, it in Game.Items do
	it.tier = i
	Game.ByKey[it.key] = it
end

Game.Reach = 1.8 -- eating radius per unit of scale (plus the item's own radius)
Game.EatPlayerRatio = 1.2 -- you can eat a pigeon if you are this many times bigger
Game.EatPlayerGain = 0.6 -- share of the eaten pigeon's mass you get
Game.Shield = 6 -- seconds a freshly (re)spawned pigeon can't be eaten
Game.HipHeight = 1.2
Game.MapHalf = 250

function Game.scale(mass: number): number
	return math.max(1, mass) ^ (1 / 3)
end

-- the size number players see
function Game.sizeText(mass: number): string
	local n = math.floor(mass * 10)
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(n)
end

function Game.walkSpeed(scale: number): number
	return 16 * scale ^ 0.45
end

------------------------------------------------------------------ text (English + Traditional Chinese)
local S = {
	en = {
		size = "SIZE",
		next = "Next: %s %s",
		maxed = "You can eat the whole city!",
		unlocked = "You can now eat: %s %s!",
		tooBig = "Too big! Eat smaller things first",
		ateYou = "%s ate you! Back to tiny...",
		youAte = "You ate %s!",
		hint = "Walk into food to eat it. Get bigger. Eat everything.",
		crumb = "Crumbs", fries = "Fries", pizza = "Pizza", can = "Trash can", hydrant = "Fire hydrant",
		bench = "Bench", tree = "Tree", car = "Car", bus = "Bus", building = "Building",
	},
	zh = {
		size = "體型",
		next = "下一個：%s %s",
		maxed = "整座城市都吃得下了！",
		unlocked = "現在吃得下：%s %s！",
		tooBig = "太大了！先吃小一點的東西",
		ateYou = "%s 把你吃掉了！變回小鴿子…",
		youAte = "你吃掉了 %s！",
		hint = "走過去就會吃掉。越吃越大，把城市吃光！",
		crumb = "麵包屑", fries = "薯條", pizza = "披薩", can = "垃圾桶", hydrant = "消防栓",
		bench = "長椅", tree = "樹", car = "汽車", bus = "公車", building = "大樓",
	},
}
local lang = "en"
function Game.setLocale(locale: string)
	lang = if string.sub(string.lower(locale), 1, 2) == "zh" then "zh" else "en"
end
pcall(function()
	Game.setLocale(LocalizationService.RobloxLocaleId)
end)
function Game.T(key: string, ...: any): string
	local s = S[lang][key] or S.en[key] or key
	if select("#", ...) > 0 then
		return string.format(s, ...)
	end
	return s
end

return Game
