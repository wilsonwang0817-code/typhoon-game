-- Game-wide tuning, mission list, perks and all player-facing text (English + 繁體中文).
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
}

Config.Missions = {
	{ key = "Roof" },
	{ key = "Crumbs", n = 10 },
	{ key = "Hotdogs", n = 1 },
	{ key = "Suits", n = 3 },
	{ key = "Cage" },
}

Config.Perks = {
	{ k = "wing", path = "general", max = 1 },
	{ k = "dive", path = "fighter", max = 1 },
	{ k = "thief", path = "thief", max = 1 },
	{ k = "sneak", path = "thief", max = 1 },
	{ k = "big", path = "leader", max = 1 },
	{ k = "coo", path = "leader", max = 2 },
}

Config.PathColor = {
	general = Color3.fromRGB(75, 94, 107),
	fighter = Color3.fromRGB(196, 80, 47),
	thief = Color3.fromRGB(47, 143, 91),
	leader = Color3.fromRGB(138, 107, 255),
}

Config.MaxFeathers = 3
Config.BaseAmmo = 5

function Config.XPNeed(level: number): number
	return 50 + level * 30
end

local S = {}
S.en = {
	title = "Pigeon Breakout",
	welcomeTitle = "They took the whole flock!",
	welcomeBody = "Pest Control trapped every pigeon in the park inside a giant cage. You're the only one who got away. Survive the city, evolve, and bust your friends out.",
	welcomeKeys = "Fly: Space to take off / flap · A/D turn · W speed up · S slow down (pull up when fast)\nShift dive · E air drop · Q coo",
	play = "Let's fly!",
	mission = "Mission %d/%d",
	m1 = "Land on any rooftop",
	m1tip = "Press Space to take off, keep flapping to climb, then land on a roof",
	m2 = "Eat 10 bread crumbs",
	m2tip = "Walk over the glowing crumbs in the park and on sidewalks",
	m3 = "Knock a hot dog out of someone's hand and eat it",
	m3tip = "Fly right past a person holding a hot dog",
	m4 = "Air-drop on 3 people in suits",
	m4tip = "Hover over a suit and press E. Eating refills your ammo",
	m5 = "Find the captured flock",
	m5tip = "Follow the arrow to the PEST CONTROL rooftop",
	freeFly = "Chapter 1 complete! Free flight",
	freeFlyTip = "Chapter 2: The Breakout (in development)",
	hunger = "Food",
	stamina = "Stamina",
	feathers = "Feathers",
	ammo = "Drops %d",
	level = "Lv %d",
	levelUp = "Level up! Lv %d",
	levelUpSub = "Pick an evolution.",
	chapterTitle = "Chapter 1 complete!",
	chapterBody = "You found the flock locked in a cage on the Pest Control roof. There's a huge padlock on it...\nChapter 2 is coming: steal the key, distract the guards, open the cage.",
	keepFlying = "Keep flying",
	tStart = "Try taking off: press Space!",
	tTired = "Too tired... land somewhere to rest",
	tNoAmmo = "Out of ammo. Go eat something",
	tMission = "Mission complete! Next: %s",
	tFaint = "You fainted... woke up back in the park",
	tPerk = "Evolved: %s",
	tCooFlock = "Flock, assemble!",
	path_general = "General",
	path_fighter = "Fighter",
	path_thief = "Thief",
	path_leader = "Leader",
	perk_wing = "Strong Wings",
	perk_wing_d = "Flapping costs 35% less stamina",
	perk_dive = "Cannonball Dive",
	perk_dive_d = "High-speed dives knock people over. Dive speed +20%",
	perk_thief = "Sticky Beak",
	perk_thief_d = "Bigger pickup range, food is 50% stronger",
	perk_sneak = "Low Profile",
	perk_sneak_d = "Cats notice you from half the distance",
	perk_big = "Mega Drop",
	perk_big_d = "Bigger splash radius, +2 max ammo",
	perk_coo = "Rally Coo",
	perk_coo_d = "Press Q to call 3 wild pigeons to fly with you",
	btnFlap = "Flap",
	btnDive = "Dive",
	btnPoop = "Drop",
	btnCoo = "Coo",
}
S.zh = {
	title = "鴿子大劫獄",
	welcomeTitle = "整群鴿子被抓走了！",
	welcomeBody = "PEST CONTROL 把公園的鴿子全部關進了大鳥籠，只有你逃了出來。在城市裡活下去、進化變強，然後把大家救出來。",
	welcomeKeys = "飛行：空白鍵起飛／拍翅 · A／D 轉彎 · W 加速 · S 減速（高速時拉升）\nShift 俯衝 · E 空投 · Q 咕咕",
	play = "起飛！",
	mission = "任務 %d/%d",
	m1 = "降落在任一棟大樓的屋頂",
	m1tip = "按空白鍵起飛，連按拍翅爬升，再降落在屋頂上",
	m2 = "吃掉 10 份麵包屑",
	m2tip = "走過公園和人行道上發光的麵包屑",
	m3 = "撞掉路人的熱狗，再把它吃掉",
	m3tip = "從拿熱狗的路人身邊飛過去",
	m4 = "在 3 個西裝上班族頭上空投",
	m4tip = "飛到西裝族頭頂按 E；吃東西可以補彈藥",
	m5 = "找到被抓走的鴿群",
	m5tip = "跟著箭頭飛到 PEST CONTROL 的屋頂",
	freeFly = "第一章完成！自由飛行中",
	freeFlyTip = "第二章：劫獄計畫（開發中）",
	hunger = "飽足",
	stamina = "體力",
	feathers = "羽毛",
	ammo = "空投 %d",
	level = "Lv %d",
	levelUp = "升級！Lv %d",
	levelUpSub = "選一個進化方向。",
	chapterTitle = "第一章完成！",
	chapterBody = "你在 PEST CONTROL 的屋頂找到了被關起來的鴿群，籠子上掛著一把大鎖⋯⋯\n第二章即將推出：偷鑰匙、引開警衛、打開鳥籠。",
	keepFlying = "繼續飛",
	tStart = "先試試起飛：按空白鍵！",
	tTired = "好累⋯⋯先找地方降落休息",
	tNoAmmo = "沒彈藥了，去吃點東西",
	tMission = "任務完成！下一個：%s",
	tFaint = "你昏倒了⋯⋯在公園醒來",
	tPerk = "獲得進化：%s",
	tCooFlock = "鴿群集合！",
	path_general = "通用",
	path_fighter = "戰鬥鴿",
	path_thief = "小偷鴿",
	path_leader = "領袖鴿",
	perk_wing = "強健翅膀",
	perk_wing_d = "拍翅消耗的體力減少 35%",
	perk_dive = "砲彈俯衝",
	perk_dive_d = "高速俯衝會把人撞倒，俯衝速度 +20%",
	perk_thief = "神偷之喙",
	perk_thief_d = "吃東西範圍變大，食物效果 +50%",
	perk_sneak = "低調行事",
	perk_sneak_d = "貓咪發現你的距離減半",
	perk_big = "超大坨",
	perk_big_d = "空投範圍變大，彈藥上限 +2",
	perk_coo = "咕咕號召",
	perk_coo_d = "按 Q 召喚 3 隻野鴿跟著你飛",
	btnFlap = "拍翅",
	btnDive = "俯衝",
	btnPoop = "空投",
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

return Config
