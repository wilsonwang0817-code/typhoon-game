-- Weekly content: a limited breed that rotates every Monday (UTC), and the Pigeon Party every
-- Saturday (Config.Weekly): luck x3, Shadow mutation, frequent world bosses, Party Eggs for everyone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local WeeklyService = {}

local PS: any
local Boss: any
local W = Config.Weekly
local MONDAY0 = 4 * 86400 -- 1970-01-05 00:00 UTC was a Monday

local function weekIndex(t: number): number
	return math.floor((t - MONDAY0) / 604800)
end

-- Unix time of this week's party start (may be in the past).
local function partyStart(t: number): number
	local weekStart = MONDAY0 + weekIndex(t) * 604800
	-- Monday = day 0 of our week, Saturday = 5
	local dayOffset = (W.day + 6) % 7
	return weekStart + dayOffset * 86400 + W.hour * 3600
end

local function toastAll(key: string, ...: any)
	for _, p in Players:GetPlayers() do
		Net.toast(p, key, ...)
	end
end

local forcedUntil = 0
local partyOn = false
local gifted: { [number]: boolean } = {}

local function refresh()
	local t = os.time()
	local list = Config.WeeklyBreeds
	workspace:SetAttribute("WeeklyBreed", list[weekIndex(t) % #list + 1])
	local s = partyStart(t)
	local e = s + W.minutes * 60
	local on = (t >= s and t < e) or os.clock() < forcedUntil
	local nextStart = if t < s then s else s + 604800
	workspace:SetAttribute("PartyNext", nextStart)
	workspace:SetAttribute("PartyEnds", if os.clock() < forcedUntil then t + (forcedUntil - os.clock()) else e)
	if on ~= partyOn then
		partyOn = on
		workspace:SetAttribute("Party", on)
		workspace:SetAttribute("MutBoost", if on then 3 else nil)
		if on then
			toastAll("tPartyOn")
			table.clear(gifted)
		else
			toastAll("tPartyOff")
		end
	end
	if partyOn then
		for _, p in Players:GetPlayers() do
			if not gifted[p.UserId] and p:GetAttribute("Plot") then
				gifted[p.UserId] = true
				PS.giveEgg(p, "party")
				Net.toast(p, "tPartyEgg")
			end
		end
	end
end

function WeeklyService.start(playerService: any, bossService: any)
	PS = playerService
	Boss = bossService
	workspace:GetAttributeChangedSignal("ForceWeekly"):Connect(function()
		if workspace:GetAttribute("ForceWeekly") == true then
			workspace:SetAttribute("ForceWeekly", false)
			forcedUntil = os.clock() + W.minutes * 60
			refresh()
		end
	end)
	task.spawn(function()
		local bossAcc = 0
		while true do
			refresh()
			task.wait(5)
			if partyOn then
				bossAcc += 5
				if bossAcc >= W.bossEvery then
					bossAcc = 0
					Boss.forceRandom()
				end
			else
				bossAcc = W.bossEvery - 60 -- first party boss a minute after it starts
			end
		end
	end)
end

return WeeklyService
