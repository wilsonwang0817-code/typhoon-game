-- Robux store: developer products (consumable) and game passes (permanent).
-- Item IDs live in Config.Store; an ID of 0 means "not set up yet".
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local Shop = {}
local PS: any
local processed: { [string]: boolean } = {}

local PASS_ATTR = { vip = "VIP", bag = "Bag" }

local function itemById(id: number)
	for _, it in Config.Store do
		if it.id == id and id ~= 0 then
			return it
		end
	end
	return nil
end

function Shop.onJoin(player: Player)
	for _, it in Config.Store do
		if it.kind == "pass" and it.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, it.id)
			end)
			if ok and owns then
				player:SetAttribute(PASS_ATTR[it.key], true)
			end
		end
	end
end

local function grant(player: Player, key: string)
	if key == "luck" then
		local t = workspace:GetServerTimeNow()
		local cur = workspace:GetAttribute("LuckUntil")
		local base = if typeof(cur) == "number" and cur > t then cur else t
		workspace:SetAttribute("LuckUntil", base + Config.LuckMinutes * 60)
		for _, p in Players:GetPlayers() do
			Net.toast(p, "tLuck", player.DisplayName)
		end
	elseif key == "coins" then
		PS.addCoins(player, Config.CoinPack)
		Net.toast(player, "tBought")
	end
end

function Shop.start(playerService: any)
	PS = playerService
	local buy = Net.Remotes:WaitForChild("Buy") :: RemoteEvent
	buy.OnServerEvent:Connect(function(player: Player, key: any)
		if typeof(key) ~= "string" then
			return
		end
		for _, it in Config.Store do
			if it.key == key then
				if it.id == 0 then
					Net.toast(player, "soon")
				elseif it.kind == "pass" then
					MarketplaceService:PromptGamePassPurchase(player, it.id)
				else
					MarketplaceService:PromptProductPurchase(player, it.id)
				end
			end
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		local it = itemById(passId)
		if purchased and it and PASS_ATTR[it.key] then
			player:SetAttribute(PASS_ATTR[it.key], true)
			Net.toast(player, "tBought")
		end
	end)
	MarketplaceService.ProcessReceipt = function(info)
		if processed[info.PurchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local it = itemById(info.ProductId)
		if not player or not it then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok = pcall(grant, player, it.key)
		if not ok then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		processed[info.PurchaseId] = true
		task.spawn(PS.save, player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Shop
