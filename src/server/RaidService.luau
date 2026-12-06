-- Pest Control raid: every few minutes one pigeon is taken from each coop into the rooftop cage.
-- Everyone has a limited time to peck / air-drop the padlock open. Win = birds go home + bonus rares.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Net = require(script.Parent:WaitForChild("Net"))

local RaidService = {}

type Rec = { b: string, m: string }
local PS: any
local Wild: any
local captured: { { userId: number, rec: Rec, model: Model } } = {}
local helpers: { [Player]: boolean } = {}
local peckAt: { [Player]: number } = {}
local state = "idle"
local lockHP, lockMax = 0, 1
local endsAt = 0
local padlock: BasePart? = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

local function setState(s: string, t: number)
	state = s
	endsAt = t
	workspace:SetAttribute("RaidState", s)
	workspace:SetAttribute("RaidEndsAt", t)
end

local function toastAll(key: string, ...: any)
	for _, p in Players:GetPlayers() do
		Net.toast(p, key, ...)
	end
end

local function clearCage()
	for _, c in captured do
		c.model:Destroy()
	end
	table.clear(captured)
end

local function win()
	setState("idle", 0)
	for _, c in captured do
		if not PS.giveToPlayer(c.userId, c.rec) then
			-- outside the cage walls so they can be picked up
			local a = math.random() * math.pi * 2
			local r = Layout.CAGE_R + 4 + math.random() * 8
			Wild.spawnAt(c.rec, Layout.CAGE + Vector3.new(math.cos(a) * r, 4, math.sin(a) * r))
		end
	end
	clearCage()
	Wild.spawnBonus(Layout.CAGE, 3)
	for p in helpers do
		if p.Parent then
			PS.addCoins(p, 300)
			PS.addXP(p, Config.XP.raid)
			PS.say(p, "+300", Color3.fromRGB(255, 220, 90))
		end
	end
	table.clear(helpers)
	if padlock then
		Net.say("FREEDOM!", padlock.Position + Vector3.new(0, 8, 0), Color3.fromRGB(120, 230, 140))
	end
	toastAll("raidWin")
	local t = now()
	local cur = workspace:GetAttribute("LuckUntil")
	local base = if typeof(cur) == "number" and cur > t then cur else t
	workspace:SetAttribute("LuckUntil", base + Config.RaidLuckSeconds)
	task.delay(3, toastAll, "tRaidLuck")
end

local function fail()
	setState("idle", 0)
	clearCage()
	table.clear(helpers)
	toastAll("raidFail")
end

local function damage(player: Player, n: number)
	if state ~= "active" then
		return
	end
	lockHP = math.max(0, lockHP - n)
	helpers[player] = true
	workspace:SetAttribute("LockHP", lockHP)
	if padlock then
		Net.say("-" .. n, padlock.Position + Vector3.new(math.random(-2, 2), 4, math.random(-2, 2)), Color3.fromRGB(255, 220, 90))
	end
	if lockHP <= 0 then
		win()
	end
end

function RaidService.peck(player: Player)
	if (peckAt[player] or 0) > os.clock() then
		return
	end
	peckAt[player] = os.clock() + 0.35
	damage(player, Config.Raid.Peck)
end

function RaidService.dropHit(player: Player)
	damage(player, Config.Raid.Drop)
end

local function begin()
	local players = Players:GetPlayers()
	if #players == 0 then
		return
	end
	lockMax = Config.Raid.LockHPPerPlayer * math.max(1, #players)
	lockHP = lockMax
	workspace:SetAttribute("LockMax", lockMax)
	workspace:SetAttribute("LockHP", lockHP)
	for plot = 1, #Layout.PLOTS do
		local rec, owner = PS.takeRandom(plot)
		if rec and owner then
			local m = PigeonModel.build({ breed = rec.b, mutation = rec.m })
			m.Name = "Captured"
			if m.PrimaryPart then
				m.PrimaryPart.Anchored = true
			end
			local a = math.random() * math.pi * 2
			local r = math.random() * 10 + 2
			m:PivotTo(CFrame.new(Layout.CAGE + Vector3.new(math.cos(a) * r, 2.4, math.sin(a) * r)) * CFrame.Angles(0, a, 0))
			PigeonModel.tag(m, rec, "")
			m.Parent = workspace
			table.insert(captured, { userId = owner.UserId, rec = rec, model = m })
			Net.toast(owner, "raidTaken", rec)
		end
	end
	setState("active", now() + Config.Raid.Duration)
	if padlock then
		Net.say("RAID!", padlock.Position + Vector3.new(0, 10, 0), Color3.fromRGB(255, 107, 61))
	end
end

function RaidService.start(playerService: any, wildService: any)
	PS = playerService
	Wild = wildService
	local pc = workspace:WaitForChild("City"):WaitForChild("PestControl")
	local p = pc:WaitForChild("Padlock")
	padlock = if p:IsA("BasePart") then p else nil
	setState("idle", 0)
	task.spawn(function()
		task.wait(Config.Raid.FirstAt)
		while true do
			if #Players:GetPlayers() > 0 then
				setState("warning", now() + Config.Raid.Warning)
				task.wait(Config.Raid.Warning)
				begin()
				while state == "active" do
					task.wait(0.25)
					if state == "active" and now() >= endsAt then
						fail()
					end
				end
			end
			task.wait(Config.Raid.Every)
		end
	end)
end

return RaidService
