-- Robux store. Catalogue + IDs: Shared/Products.luau. Tuning: Config.Boost.
--  * Passes are checked on join and when bought; while owned the item's `attr` is set on the player.
--  * Developer product receipts are granted exactly once: each PurchaseId is recorded in a DataStore
--    before Roblox is told it was granted (the official pattern), so a crash or rejoin can't double-
--    or under-grant.
--  * Paid random items (premium egg, luck) are refused and hidden where PolicyService says they are
--    restricted, and their odds are written in the item description.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local PolicyService = game:GetService("PolicyService")
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local Shop = {}
local PS: any
local deps: any = {}
local B = Config.Boost

local receiptStore: DataStore? = nil
pcall(function()
	receiptStore = DataStoreService:GetDataStore("PigeonEmpire_Receipts_v1")
end)
local granted: { [string]: boolean } = {} -- fallback when DataStores are off (Studio without API access)

local function itemById(id: number, kind: string)
	for _, it in Config.Store do
		if it.id == id and id ~= 0 and it.kind == kind then
			return it
		end
	end
	return nil
end

local function itemByKey(key: string)
	for _, it in Config.Store do
		if it.key == key then
			return it
		end
	end
	return nil
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function toastAll(key: string, ...: any)
	for _, p in Players:GetPlayers() do
		Net.toast(p, key, ...)
	end
end

local function scaled(player: Player, spec: { min: number, secs: number }): number
	return math.max(spec.min, math.floor(PS.attrN(player, "Income", 0) * spec.secs))
end

-- Coin packs: the very first one pays double.
local function coinPack(player: Player, spec: { min: number, secs: number }): boolean
	local v = scaled(player, spec)
	if not player:GetAttribute("FirstCoinsDone") then
		v *= Config.FirstCoinsMult
		player:SetAttribute("FirstCoinsDone", true)
		Net.toast(player, "tFirstBuy", Config.Short(v))
	end
	PS.addCoins(player, v)
	return true
end

local function extendAttr(player: Player, attr: string, secs: number)
	local cur = PS.attrN(player, attr, 0)
	player:SetAttribute(attr, math.max(cur, now()) + secs)
end

local function serverLuck(player: Player)
	local t = now()
	local cur = workspace:GetAttribute("LuckUntil")
	local base = if typeof(cur) == "number" and cur > t then cur else t
	workspace:SetAttribute("LuckUntil", base + Config.LuckMinutes * 60)
	toastAll("tLuck", player.DisplayName)
end

------------------------------------------------------------------ egg draws
local rng = Random.new()

local function rollTier(odds: { [number]: number }, minTier: number?): number
	local total = 0
	for tier, w in odds do
		if not minTier or tier >= minTier then
			total += w
		end
	end
	local r = rng:NextNumber() * total
	local best = minTier or 1
	for tier = 1, #Config.Rarities do
		local w = odds[tier]
		if w and (not minTier or tier >= minTier) then
			best = tier
			r -= w
			if r <= 0 then
				return tier
			end
		end
	end
	return best
end

local function rollBird(tier: number): { b: string, m: string }
	local pool = {}
	for _, k in Config.BreedOrder do
		local b = Config.Breeds[k]
		if b.rarity == tier and not b.event then
			table.insert(pool, k)
		end
	end
	local breed = if #pool > 0 then pool[rng:NextInteger(1, #pool)] else "street"
	local mut = ""
	local r = rng:NextNumber() * 100
	local acc = 0
	for _, k in { "rainbow", "diamond", "neon", "gold" } do
		acc += Config.Gacha.mutations[k]
		if r < acc then
			mut = k
			break
		end
	end
	return { b = breed, m = mut }
end

-- Draw n pigeons, put them somewhere safe and show the reveal screen.
local function draw(player: Player, which: string): boolean
	local g = Config.Gacha[which]
	if not g then
		return false
	end
	local results = {}
	local n = g.count or 1
	for i = 1, n do
		local tier = rollTier(g.odds, if g.guarantee and i == n then g.guarantee else nil)
		table.insert(results, rollBird(tier))
	end
	-- if the 10-pack already rolled a guaranteed-or-better earlier, the last one was still forced: fine
	for _, rec in results do
		PS.giveBird(player, rec)
	end
	local remote = Net.Remotes:WaitForChild("Gacha") :: RemoteEvent
	remote:FireClient(player, which, results)
	for _, rec in results do
		local b = Config.Breeds[rec.b]
		if b and b.rarity >= 7 then
			toastAll("tGachaBig", player.DisplayName, rec)
		end
	end
	return true
end

-- What each developer product does. Returning false/erroring = not granted (Roblox retries later).
local GRANT: { [string]: (Player) -> boolean? } = {
	coinsS = function(p)
		return coinPack(p, B.coinsS)
	end,
	coinsM = function(p)
		return coinPack(p, B.coinsM)
	end,
	coinsL = function(p)
		return coinPack(p, B.coinsL)
	end,
	starter = function(p)
		PS.addCoins(p, scaled(p, B.starter))
		PS.giveEgg(p, "daily")
		PS.giveEgg(p, "premium")
		serverLuck(p)
		p:SetAttribute("StarterBought", true)
		return true
	end,
	eggRare = function(p)
		return draw(p, "rare")
	end,
	premiumEgg = function(p)
		return draw(p, "premium")
	end,
	premiumEgg10 = function(p)
		return draw(p, "premium10")
	end,
	luck = function(p)
		serverLuck(p)
		return true
	end,
	instantHatch = function(p)
		local plot = PS.plotOf(p)
		return plot ~= nil and deps.Vault ~= nil and deps.Vault.finishAll(plot)
	end,
	lockRepair = function(p)
		local plot = PS.plotOf(p)
		return plot ~= nil and deps.Vault ~= nil and deps.Vault.repair(plot, B.lockShield)
	end,
	guardExtend = function(p)
		PS.extendGuards(p, B.guardExtend)
		return true
	end,
	koShield = function(p)
		extendAttr(p, "ShieldUntil", B.koShield)
		return true
	end,
	grabBoost = function(p)
		extendAttr(p, "GrabBoostUntil", B.grabBoost)
		return true
	end,
	partyRain = function(p)
		toastAll("tBoughtAll", p.DisplayName, "store_partyRain")
		deps.Events.queue("breadrain")
		return true
	end,
	summonBoss = function(p)
		toastAll("tBoughtAll", p.DisplayName, "store_summonBoss")
		if not deps.Boss.forceRandom() then
			deps.Boss.queue()
			Net.toast(p, "bossQueued")
		end
		return true
	end,
}

local function log(player: Player, key: string)
	pcall(function()
		(AnalyticsService :: any):LogCustomEvent(player, "Purchase_" .. key, 1)
	end)
end

local function setPolicy(player: Player)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- if the lookup fails, play it safe and treat random items as restricted
	local restricted = not ok or (policy and policy.ArePaidRandomItemsRestricted == true)
	player:SetAttribute("NoPaidRandom", restricted)
end

-- Social proof: everyone else sees "X got VIP Coop!" for passes, bundles and egg draws.
local SHOUT = { pass = true, starter = true, eggRare = true, premiumEgg = true, premiumEgg10 = true }
function Shop.celebrate(player: Player, it: any)
	if it.kind == "pass" or SHOUT[it.key] then
		for _, p in Players:GetPlayers() do
			if p ~= player then
				Net.toast(p, "tBoughtSocial", player.DisplayName, "store_" .. it.key)
			end
		end
		PS.say(player, "★ " .. string.upper(Config.T("store_" .. it.key)) .. " ★", Color3.fromRGB(255, 220, 90))
	end
end

function Shop.onJoin(player: Player)
	task.spawn(setPolicy, player)
	for _, it in Config.Store do
		if it.kind == "pass" and it.id ~= 0 and it.attr then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, it.id)
			end)
			if ok and owns then
				player:SetAttribute(it.attr, true)
			end
		end
	end
end

local function onBuy(player: Player, key: any)
	if typeof(key) ~= "string" then
		return
	end
	if key == "_starterSeen" then
		player:SetAttribute("StarterSeen", true)
		return
	end
	local it = itemByKey(key)
	if not it or not Config.StoreEnabled then
		return
	end
	if it.id == 0 then
		Net.toast(player, "soon")
		return
	end
	if it.random and player:GetAttribute("NoPaidRandom") ~= false then
		Net.toast(player, "restricted")
		return
	end
	if key == "instantHatch" then
		local plot = PS.plotOf(player)
		if not plot or not deps.Vault or deps.Vault.count(plot) == 0 then
			Net.toast(player, "tVaultEmpty")
			return
		end
	end
	if it.kind == "pass" then
		if it.attr and player:GetAttribute(it.attr) then
			Net.toast(player, "owned")
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, it.id)
	else
		MarketplaceService:PromptProductPurchase(player, it.id)
	end
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local it = itemById(info.ProductId, "product")
	if not player or not it or not GRANT[it.key] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = tostring(info.PurchaseId)
	if granted[key] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	-- already granted in an earlier session?
	if receiptStore then
		local okGet, done = pcall(function()
			return (receiptStore :: DataStore):GetAsync(key)
		end)
		if okGet and done then
			granted[key] = true
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		if not okGet then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	local ok, res = pcall(GRANT[it.key], player)
	if not ok or res == false then
		warn("[PigeonEmpire] grant failed", it.key, res)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if receiptStore then
		local okSet = pcall(function()
			(receiptStore :: DataStore):SetAsync(key, { u = info.PlayerId, p = info.ProductId, t = os.time() })
		end)
		if not okSet then
			-- the item is already applied; remember in memory so a retry in this server won't repeat it
			warn("[PigeonEmpire] receipt record failed", key)
		end
	end
	granted[key] = true
	Net.toast(player, "tBoughtItem", "store_" .. it.key)
	Shop.celebrate(player, it)
	log(player, it.key)
	task.spawn(PS.save, player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Shop.start(playerService: any, more: any?)
	PS = playerService
	deps = more or {}
	local buy = Net.Remotes:WaitForChild("Buy") :: RemoteEvent
	buy.OnServerEvent:Connect(onBuy)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		local it = itemById(passId, "pass")
		if purchased and it and it.attr then
			player:SetAttribute(it.attr, true)
			Net.toast(player, "tBoughtItem", "store_" .. it.key)
			Shop.celebrate(player, it)
			log(player, it.key)
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt
end

return Shop
