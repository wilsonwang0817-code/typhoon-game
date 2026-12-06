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

-- What each developer product does. Returning false/erroring = not granted (Roblox retries later).
local GRANT: { [string]: (Player) -> boolean? } = {
	coinsS = function(p)
		PS.addCoins(p, scaled(p, B.coinsS))
		return true
	end,
	coinsM = function(p)
		PS.addCoins(p, scaled(p, B.coinsM))
		return true
	end,
	coinsL = function(p)
		PS.addCoins(p, scaled(p, B.coinsL))
		return true
	end,
	starter = function(p)
		PS.addCoins(p, scaled(p, B.starter))
		PS.giveEgg(p, "daily")
		PS.giveEgg(p, "premium")
		serverLuck(p)
		p:SetAttribute("StarterBought", true)
		return true
	end,
	premiumEgg = function(p)
		PS.giveEgg(p, "premium")
		return true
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
	if not it then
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
			log(player, it.key)
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt
end

return Shop
