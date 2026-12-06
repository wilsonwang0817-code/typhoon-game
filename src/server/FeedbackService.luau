-- Player feedback (in-game button) and analytics funnel events.
--
-- Feedback is stored in a DataStore with context (level, coins, device, event, server version).
-- Read the latest entries from Studio (Command Bar, server):
--   require(game.ServerScriptService.Server.FeedbackService).dump(50)
-- or in Creator Dashboard > your game > Data Stores > PigeonEmpire_Feedback_v1.
--
-- Funnels (Creator Dashboard > Analytics > Funnels): the onboarding funnel follows the tutorial;
-- custom events mark firsts (first hatch, first steal, first rebirth ...).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local FeedbackService = {}
local PS: any
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("PigeonEmpire_Feedback_v1")
end)
local lastSent: { [Player]: number } = {}
local TYPES = { bug = true, idea = true, hard = true, easy = true }

local function onFeedback(player: Player, kind: any, msg: any, device: any)
	if typeof(kind) ~= "string" or not TYPES[kind] or typeof(msg) ~= "string" then
		return
	end
	if os.clock() < (lastSent[player] or 0) then
		Net.toast(player, "tFbWait")
		return
	end
	msg = string.sub(msg, 1, Config.FeedbackMax)
	if #msg < 3 then
		return
	end
	lastSent[player] = os.clock() + Config.FeedbackCooldown
	local entry = {
		u = player.UserId,
		k = kind,
		m = msg,
		lv = PS.attrN(player, "Level", 1),
		c = math.floor(PS.attrN(player, "Coins", 0)),
		inc = math.floor(PS.attrN(player, "Income", 0)),
		reb = PS.attrN(player, "Rebirths", 0),
		dev = if typeof(device) == "string" then string.sub(device, 1, 12) else "?",
		ev = workspace:GetAttribute("Event") or "",
		ver = Config.Version,
		job = game.JobId,
		t = os.time(),
	}
	local key = string.format("%d_%d", os.time(), player.UserId)
	task.spawn(function()
		local ok = false
		if store then
			ok = pcall(function()
				(store :: DataStore):SetAsync(key, entry)
			end)
		end
		if not ok then
			warn("[PigeonEmpire] feedback (not saved):", kind, msg)
		end
		pcall(function()
			(AnalyticsService :: any):LogCustomEvent(player, "Feedback_" .. kind, 1)
		end)
	end)
	Net.toast(player, "tFbSent")
end

-- Studio helper: print the newest feedback entries.
function FeedbackService.dump(n: number?)
	if not store then
		warn("DataStores unavailable (turn on Studio API access)")
		return
	end
	local ok, pages = pcall(function()
		return ((store :: any) :: DataStore):ListKeysAsync()
	end)
	if not ok then
		warn(pages)
		return
	end
	local keys = {}
	while true do
		for _, k in (pages :: any):GetCurrentPage() do
			table.insert(keys, k.KeyName)
		end
		if (pages :: any).IsFinished then
			break
		end
		(pages :: any):AdvanceToNextPageAsync()
	end
	table.sort(keys, function(a, b)
		return a > b
	end)
	for i = 1, math.min(n or 50, #keys) do
		local okGet, e = pcall(function()
			return (store :: DataStore):GetAsync(keys[i])
		end)
		if okGet and e then
			print(string.format("[%s] %s lv%d %s coins=%d dev=%s ev=%s v=%s :: %s", os.date("!%Y-%m-%d %H:%M", e.t), e.k, e.lv, tostring(e.u), e.c, e.dev, e.ev, tostring(e.ver), e.m))
		end
	end
end

------------------------------------------------------------------ analytics
-- Onboarding funnel step (1 = joined, then one per tutorial step).
function FeedbackService.onboarding(player: Player, step: number, name: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

-- First-time milestones, once per player per save.
function FeedbackService.first(player: Player, what: string)
	local key = "First_" .. what
	if player:GetAttribute(key) then
		return
	end
	player:SetAttribute(key, true)
	pcall(function()
		(AnalyticsService :: any):LogCustomEvent(player, key, 1)
	end)
end

function FeedbackService.start(playerService: any)
	PS = playerService
	local remote = Net.Remotes:WaitForChild("Feedback") :: RemoteEvent
	remote.OnServerEvent:Connect(onFeedback)
	Players.PlayerAdded:Connect(function(p)
		FeedbackService.onboarding(p, 1, "Joined")
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastSent[p] = nil
	end)
	PS.setAnalytics(FeedbackService)
end

return FeedbackService
