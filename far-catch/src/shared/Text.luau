-- English + Traditional Chinese text (picked from the player's Roblox language).
local LocalizationService = game:GetService("LocalizationService")

local S = {
	en = {
		farm = "Farm", savanna = "Savanna", jungle = "Jungle", desert = "Desert", snow = "Snow", ocean = "Ocean", dino = "Dino Land",
		chicken = "Chicken", pig = "Pig", sheep = "Sheep", cow = "Cow", zebra = "Zebra", lion = "Lion", giraffe = "Giraffe", elephant = "Elephant",
		monkey = "Monkey", toucan = "Toucan", tiger = "Tiger", gorilla = "Gorilla", scorpion = "Scorpion", fennec = "Fennec Fox", camel = "Camel", sphinx_cat = "Sphinx Cat",
		penguin = "Penguin", arctic_fox = "Arctic Fox", polar_bear = "Polar Bear", yeti = "Yeti", dolphin = "Dolphin", shark = "Shark", orca = "Orca", whale = "Whale",
		raptor = "Raptor", ptero = "Pterodactyl", trike = "Triceratops", trex = "T-Rex",
		common = "Common", rare = "Rare", epic = "Epic", legendary = "Legendary",
		big = "Big", large = "Large", huge = "Huge", colossal = "Colossal", gold = "Gold", ruby = "Ruby", rainbow = "Rainbow",
		wood = "Wood", straw = "Straw", candy = "Candy", ice = "Ice", coral = "Coral", fire = "Fire", samurai = "Samurai",
		popper = "Net Popper", blaster = "Net Blaster", mega = "Mega Netter", cosmic = "Cosmic Netter",
		cash = "Cash", range = "Range", perSec = "/s",
		nextZone = "%s  %s / %s",
		allZones = "All zones open!",
		shoot = "SHOOT", scope = "SCOPE", backpack = "Backpack", upgrades = "Upgrades",
		aimHint = "Go to the glowing ledge, aim at an animal and click / tap SHOOT",
		maxRange = "MAX RANGE", locked = "Need %s Range",
		notOnLedge = "Stand on the glowing ledge to shoot",
		tooFar = "Too far! Train on your dummy for more Range",
		reloading = "Reloading...",
		missed = "Someone else caught it!",
		full = "Backpack full! Sell or place animals",
		equipBest = "Equip best", sellAll = "Sell all (%s)", placed = "On plot %d/%d", inBag = "Backpack %d/%d",
		dummy = "Training dummy: %s (+%s Range / shot)", gun = "Net gun: %s (%d dice)", slots = "Plot slots: %d",
		buy = "Buy %s", maxed = "MAX", notEnough = "Not enough cash",
		training = "Training... +%s Range",
		trainHere = "Stand here to train Range",
		yourPlot = "Your plot",
		oddsFmt = "1 in %s",
		luck = "Luck x%s",
		zoneOpen = "%s is open! Go catch bigger animals",
	},
	zh = {
		farm = "農場", savanna = "草原", jungle = "叢林", desert = "沙漠", snow = "雪地", ocean = "海洋", dino = "恐龍谷",
		chicken = "雞", pig = "豬", sheep = "羊", cow = "乳牛", zebra = "斑馬", lion = "獅子", giraffe = "長頸鹿", elephant = "大象",
		monkey = "猴子", toucan = "大嘴鳥", tiger = "老虎", gorilla = "大猩猩", scorpion = "蠍子", fennec = "耳廓狐", camel = "駱駝", sphinx_cat = "人面獅貓",
		penguin = "企鵝", arctic_fox = "北極狐", polar_bear = "北極熊", yeti = "雪怪", dolphin = "海豚", shark = "鯊魚", orca = "虎鯨", whale = "鯨魚",
		raptor = "迅猛龍", ptero = "翼龍", trike = "三角龍", trex = "暴龍",
		common = "普通", rare = "稀有", epic = "史詩", legendary = "傳說",
		big = "大", large = "很大", huge = "巨大", colossal = "超巨大", gold = "黃金", ruby = "紅寶石", rainbow = "彩虹",
		wood = "木頭", straw = "稻草", candy = "糖果", ice = "冰塊", coral = "珊瑚", fire = "火焰", samurai = "武士",
		popper = "網子槍", blaster = "網子炮", mega = "超級網槍", cosmic = "宇宙網槍",
		cash = "錢", range = "射程", perSec = "/秒",
		nextZone = "%s  %s / %s",
		allZones = "所有區域都開放了！",
		shoot = "射擊", scope = "瞄準鏡", backpack = "背包", upgrades = "升級",
		aimHint = "站上發光的平台，對準動物，點擊或按「射擊」",
		maxRange = "最遠射程", locked = "需要射程 %s",
		notOnLedge = "要站在發光平台上才能射",
		tooFar = "太遠了！去打訓練假人提升射程",
		reloading = "裝填中…",
		missed = "被別人搶先抓走了！",
		full = "背包滿了！先賣掉或放到地盤",
		equipBest = "放最好的", sellAll = "全部賣掉（%s）", placed = "地盤 %d/%d", inBag = "背包 %d/%d",
		dummy = "訓練假人：%s（每發 +%s 射程）", gun = "網槍：%s（%d 顆骰子）", slots = "地盤格數：%d",
		buy = "購買 %s", maxed = "已滿級", notEnough = "錢不夠",
		training = "訓練中… +%s 射程",
		trainHere = "站這裡訓練射程",
		yourPlot = "你的地盤",
		oddsFmt = "%s 分之 1",
		luck = "幸運 x%s",
		zoneOpen = "%s 開放了！去抓更大的動物",
	},
}

local Text = {}
local lang = "en"
pcall(function()
	if string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2) == "zh" then
		lang = "zh"
	end
end)

function Text.T(key: string, ...: any): string
	local s = S[lang][key] or S.en[key] or key
	if select("#", ...) > 0 then
		return string.format(s, ...)
	end
	return s
end

return Text
