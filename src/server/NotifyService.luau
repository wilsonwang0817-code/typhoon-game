-- Out-of-game push notifications (Roblox Experience Notifications) that bring players back:
--   egg   : "Your Legendary egg hatched!"        (when the first vault egg finishes after they left)
--   coins : "Your coop is full of coins"          (when offline earnings hit their cap)
--   party : "The Pigeon Party starts now"         (next Saturday party, if they played this week)
-- Roblox rules: max 1 per player per day, only opted-in users 13+, personal + actionable, no fake urgency.
--
-- SETUP (after publishing; the game needs 100+ visits):
--  1. Creator Dashboard > your game > Engagement > Notifications: create 3 strings, e.g.
--       egg:   "Your {rarity} egg hatched in {experienceName}! Come meet it"
--       coins: "Your coop in {experienceName} is overflowing with coins"
--       party: "The Pigeon Party just started in {experienceName}: luck x3 for one hour"
--     and paste their asset ids into Config.Notify.
--  2. Install the "Open Cloud" package from the Creator Store into ServerScriptService.
-- Without the package or ids this service quietly does nothing.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local NotifyService = {}

local queue: OrderedDataStore? = nil
local info: DataStore? = nil
pcall(function()
	queue = DataStoreService:GetOrderedDataStore("PigeonEmpire_NotifyQueue_v1")
	info = DataStoreService:GetDataStore("PigeonEmpire_NotifyInfo_v1")
end)

local function api(): any
	local oc = ServerScriptService:FindFirstChild("OpenCloud")
	local v2 = oc and oc:FindFirstChild("V2")
	local mod = v2 and v2:FindFirstChild("UserNotification")
	if mod and mod:IsA("ModuleScript") then
		local ok, m = pcall(require, mod)
		if ok then
			return m
		end
	end
	return nil
end

local function enabled(kind: string): boolean
	return (Config.Notify[kind] or "") ~= "" and queue ~= nil and info ~= nil
end

local function send(userId: number, kind: string, params: { [string]: string }?): boolean
	local oc = api()
	local messageId = Config.Notify[kind]
	if not oc or not messageId or messageId == "" then
		return false
	end
	local parameters = {}
	if params then
		for k, v in params do
			parameters[k] = { stringValue = v }
		end
	end
	local ok, res = pcall(function()
		return oc.createUserNotification(userId, {
			payload = {
				messageId = messageId,
				type = "MOMENT",
				parameters = parameters,
				joinExperience = { launchData = kind },
			},
			analyticsData = { category = "Notify_" .. kind },
		})
	end)
	return ok and res and res.statusCode == 200
end

-- When a player leaves: queue their next reminder (the earliest one wins; Roblox allows 1 a day).
function NotifyService.schedule(player: Player, eggs: { any }?, income: number)
	if not queue or not info then
		return
	end
	local best: { kind: string, at: number, rarity: string? }? = nil
	local function consider(kind: string, at: number, rarity: string?)
		if enabled(kind) and at > os.time() + 300 and (not best or at < best.at) then
			best = { kind = kind, at = at, rarity = rarity }
		end
	end
	-- the first vault egg to hatch
	for _, e in (eggs or {}) :: { any } do
		local at = tonumber(e.at)
		local egg = Config.EggInfo(tostring(e.k))
		if at and egg then
			consider("egg", at, Config.Rarities[egg.eggMax or egg.tier or 1].key)
		end
	end
	-- offline earnings cap
	if income > 0 then
		local hours = if player:GetAttribute("OfflinePass") then Config.Boost.offlineCapHours elseif player:GetAttribute("VIP") then Config.Offline.vipCapHours else Config.Offline.capHours
		consider("coins", os.time() + hours * 3600)
	end
	-- next Pigeon Party
	local party = workspace:GetAttribute("PartyNext")
	if typeof(party) == "number" and party - os.time() < 6 * 86400 then
		consider("party", party + 60)
	end
	local key = tostring(player.UserId)
	local chosen = best
	task.spawn(function()
		pcall(function()
			if chosen then
				(info :: DataStore):SetAsync(key, { kind = chosen.kind, rarity = chosen.rarity })
				;(queue :: OrderedDataStore):SetAsync(key, chosen.at)
			else
				(queue :: OrderedDataStore):RemoveAsync(key)
			end
		end)
	end)
end

-- A player joined: they're back, cancel their pending reminder.
function NotifyService.cancel(player: Player)
	if queue then
		task.spawn(pcall, function()
			(queue :: OrderedDataStore):RemoveAsync(tostring(player.UserId))
		end)
	end
end

-- Every few minutes one server sends whatever is due. UpdateAsync "claims" an entry so two servers
-- never send the same reminder.
local function sendDue()
	if not queue or not info or not api() then
		return
	end
	local ok, pages = pcall(function()
		return (queue :: OrderedDataStore):GetSortedAsync(true, 20, 1, os.time())
	end)
	if not ok or not pages then
		return
	end
	for _, entry in (pages :: any):GetCurrentPage() do
		local key = entry.key
		local claimed = false
		pcall(function()
			(queue :: OrderedDataStore):UpdateAsync(key, function(old)
				if old and old > 0 and old <= os.time() then
					claimed = true
					return -1 -- marked as sent (GetSortedAsync only reads values >= 1)
				end
				claimed = false
				return nil -- leave it alone
			end)
		end)
		if claimed then
			pcall(function()
				(queue :: OrderedDataStore):RemoveAsync(key)
			end)
		end
		if claimed then
			local okInfo, data = pcall(function()
				return (info :: DataStore):GetAsync(key)
			end)
			local userId = tonumber(key)
			if okInfo and data and userId and not Players:GetPlayerByUserId(userId) then
				local params = if data.rarity then { rarity = Config.T("r_" .. data.rarity) } else nil
				send(userId, data.kind, params)
			end
		end
	end
end

function NotifyService.start()
	Players.PlayerAdded:Connect(NotifyService.cancel)
	task.spawn(function()
		task.wait(math.random(30, 120))
		while true do
			sendDue()
			task.wait(300 + math.random(0, 60))
		end
	end)
end

return NotifyService
