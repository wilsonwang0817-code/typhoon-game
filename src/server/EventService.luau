-- Rotating server events so every few minutes the city feels different.
-- State is shared through workspace attributes: Event, EventEndsAt, Wind, MutBoost.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Net = require(script.Parent:WaitForChild("Net"))

local EventService = {}

local PS: any
local Wild: any
local World: any
local Creatures: any
local rng = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

local function toastAll(key: string, ...: any)
	for _, p in Players:GetPlayers() do
		Net.toast(p, key, ...)
	end
end

local function rooftop(): Vector3
	return World.randomFoodSpot()
end

-- each event: run(endsAt) loops until the end; stop() cleans up
local RUN = {}

RUN.typhoon = function(endsAt: number)
	for _ = 1, 3 do
		Wild.spawnAt({ b = "storm", m = "" }, rooftop(), 150)
	end
	local soakAt = 0
	while now() < endsAt do
		local a = rng:NextNumber(0, math.pi * 2)
		workspace:SetAttribute("Wind", Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(14, 24))
		for _ = 1, 20 do
			if now() >= endsAt then
				break
			end
			task.wait(1)
			soakAt += 1
			if soakAt >= 15 then
				soakAt = 0
				PS.soakRandom(Config.SoakChance)
			end
		end
	end
end

RUN.golden = function(endsAt: number)
	workspace:SetAttribute("MutBoost", 5)
	for _ = 1, 4 do
		Wild.spawnAt(Wild.roll(1.5, nil), rooftop())
	end
	while now() < endsAt do
		task.wait(1)
	end
end

RUN.breadrain = function(endsAt: number)
	while now() < endsAt do
		for _ = 1, 3 do
			World.dropFood("crumb", World.randomFoodSpot())
		end
		task.wait(0.6)
	end
end

RUN.bosshawk = function(endsAt: number)
	local done = false
	local hp = Config.BossHPPerPlayer * math.max(1, #Players:GetPlayers())
	Creatures.spawnBoss(hp, function(helpers: { Player })
		done = true
		for _, p in helpers do
			PS.addCoins(p, Config.BossReward)
			Net.toast(p, "tBossDown", Config.Short(Config.BossReward))
		end
		Wild.spawnBonus(Vector3.new(0, 40, 0), 3)
	end)
	while now() < endsAt and not done do
		task.wait(0.5)
	end
	Creatures.despawnBoss()
end

RUN.wedding = function(endsAt: number)
	Net.say("Congratulations!", Vector3.new(0, 14, 0), Color3.fromRGB(255, 240, 250))
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2
		Wild.spawnAt({ b = "dove", m = "" }, Vector3.new(math.cos(a) * 14, Layout.CURB + 3, math.sin(a) * 14), 120)
	end
	while now() < endsAt do
		for _ = 1, 4 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(8, 30)
			World.dropFood("crumb", Vector3.new(math.cos(a) * r, Layout.CURB + 0.4, math.sin(a) * r))
		end
		task.wait(6)
	end
end

local function pick(last: string?): string
	local total = 0
	for _, e in Config.Events do
		if e.key ~= last then
			total += e.weight
		end
	end
	local r = rng:NextNumber() * total
	for _, e in Config.Events do
		if e.key ~= last then
			r -= e.weight
			if r <= 0 then
				return e.key
			end
		end
	end
	return Config.Events[1].key
end

function EventService.start(playerService: any, wildService: any, worldService: any, creatureService: any)
	PS = playerService
	Wild = wildService
	World = worldService
	Creatures = creatureService
	workspace:SetAttribute("Event", "")
	workspace:SetAttribute("EventEndsAt", 0)
	workspace:SetAttribute("Wind", Vector3.zero)
	workspace:SetAttribute("MutBoost", 1)
	workspace:GetAttributeChangedSignal("ForceEvent"):Connect(function()
		local k = workspace:GetAttribute("ForceEvent")
		if typeof(k) == "string" and k ~= "" then
			workspace:SetAttribute("ForceEvent", "")
			EventService.force(k)
		end
	end)
	task.spawn(function()
		task.wait(Config.EventFirstAt)
		local last: string? = nil
		while true do
			-- never overlap a Pest Control raid
			while workspace:GetAttribute("RaidState") ~= "idle" and workspace:GetAttribute("RaidState") ~= nil do
				task.wait(2)
			end
			if #Players:GetPlayers() > 0 then
				local key = pick(last)
				last = key
				local dur = 60
				for _, e in Config.Events do
					if e.key == key then
						dur = e.dur
					end
				end
				local endsAt = now() + dur
				workspace:SetAttribute("Event", key)
				workspace:SetAttribute("EventEndsAt", endsAt)
				toastAll("tEvent", "ev_" .. key)
				local ok, err = pcall(RUN[key], endsAt)
				if not ok then
					warn("[PigeonEmpire] event failed:", key, err)
				end
				workspace:SetAttribute("Event", "")
				workspace:SetAttribute("EventEndsAt", 0)
				workspace:SetAttribute("Wind", Vector3.zero)
				workspace:SetAttribute("MutBoost", 1)
			end
			task.wait(rng:NextNumber(Config.EventGap[1], Config.EventGap[2]))
		end
	end)
end

-- A paid event (Bread Rain from the store): runs as soon as no other event is on.
function EventService.queue(key: string)
	task.spawn(function()
		while workspace:GetAttribute("Event") ~= "" and workspace:GetAttribute("Event") ~= nil do
			task.wait(2)
		end
		EventService.force(key)
	end)
end

-- Studio testing: in the server command bar run  workspace:SetAttribute("ForceEvent", "typhoon")
function EventService.force(key: string)
	local run = RUN[key]
	if not run then
		return
	end
	task.spawn(function()
		local dur = 90
		local endsAt = now() + dur
		workspace:SetAttribute("Event", key)
		workspace:SetAttribute("EventEndsAt", endsAt)
		toastAll("tEvent", "ev_" .. key)
		pcall(run, endsAt)
		workspace:SetAttribute("Event", "")
		workspace:SetAttribute("EventEndsAt", 0)
		workspace:SetAttribute("Wind", Vector3.zero)
		workspace:SetAttribute("MutBoost", 1)
	end)
end

return EventService
