-- Retention systems: tutorial quest line, daily quests, playtime gifts and the AFK Lounge.
-- Other services report progress through PlayerService.track(player, stat, n).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local QuestService = {}

local PS: any
type Daily = { day: number, list: { { stat: string, n: number, base: number, secs: number, p: number, done: boolean } }, chest: boolean }
type St = { tut: number, tutP: number, daily: Daily, joinedAt: number, playIdx: number, loungeAcc: number, napAcc: number }
local st: { [Player]: St } = {}

local function today(): number
	return math.floor(os.time() / 86400)
end

local function reward(player: Player, base: number, secs: number): number
	return math.max(base, math.floor(PS.attrN(player, "Income", 0) * secs))
end

local function pickDaily(player: Player, day: number): Daily
	local rng = Random.new(day * 7919 + player.UserId % 100000)
	local pool = table.clone(Config.DailyPool)
	local list = {}
	for _ = 1, 3 do
		local q = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(list, { stat = q.stat, n = q.n, base = q.base, secs = q.secs, p = 0, done = false })
	end
	return { day = day, list = list, chest = false }
end

-- Replicate quest state to the client as attributes (HUD reads them).
local function publish(player: Player)
	local s = st[player]
	if not s then
		return
	end
	local step = Config.Tutorial[s.tut]
	if step then
		player:SetAttribute("TutStep", s.tut)
		player:SetAttribute("TutStat", step.stat)
		player:SetAttribute("TutP", s.tutP)
		player:SetAttribute("TutN", step.n)
	else
		player:SetAttribute("TutStep", 0)
	end
	local parts = {}
	for _, q in s.daily.list do
		table.insert(parts, string.format("%s:%d:%d:%d", q.stat, math.min(q.p, q.n), q.n, if q.done then 1 else 0))
	end
	player:SetAttribute("Daily", table.concat(parts, ","))
	player:SetAttribute("DailyChest", s.daily.chest)
	local nextGift = Config.Playtime[s.playIdx + 1]
	player:SetAttribute("PlayNextAt", if nextGift then s.joinedAt + nextGift.min * 60 else 0)
end

function QuestService.track(player: Player, stat: string, n: number)
	local s = st[player]
	if not s or n <= 0 then
		return
	end
	local changed = false
	-- tutorial
	local step = Config.Tutorial[s.tut]
	if step and step.stat == stat then
		s.tutP += n
		changed = true
		if s.tutP >= step.n then
			PS.addCoins(player, step.coins)
			Net.toast(player, "tTutDone", Config.Short(step.coins))
			if step.egg then
				PS.giveEgg(player, step.egg)
			end
			PS.onboarding(player, s.tut + 1, "Tutorial_" .. step.stat)
			s.tut += 1
			s.tutP = 0
			if not Config.Tutorial[s.tut] then
				task.delay(3, function()
					if player.Parent then
						Net.toast(player, "tTutAll")
					end
				end)
			end
		end
	end
	-- daily
	if s.daily.day ~= today() then
		s.daily = pickDaily(player, today())
		changed = true
	end
	for _, q in s.daily.list do
		if not q.done and q.stat == stat then
			q.p += n
			changed = true
			if q.p >= q.n then
				q.done = true
				local v = reward(player, q.base, q.secs)
				PS.addCoins(player, v)
				Net.toast(player, "tDailyDone", "q_" .. q.stat, Config.Short(v))
			end
		end
	end
	if not s.daily.chest then
		local all = true
		for _, q in s.daily.list do
			if not q.done then
				all = false
			end
		end
		if all then
			s.daily.chest = true
			PS.giveEgg(player, "daily")
			task.delay(3, function()
				if player.Parent then
					Net.toast(player, "tDailyAll")
				end
			end)
		end
	end
	if changed then
		publish(player)
	end
end

function QuestService.isNew(player: Player): boolean
	local s = st[player]
	return s ~= nil and Config.Tutorial[s.tut] ~= nil
end

function QuestService.serialize(player: Player): any
	local s = st[player]
	if not s then
		return nil
	end
	local list = {}
	for _, q in s.daily.list do
		table.insert(list, { s = q.stat, n = q.n, b = q.base, x = q.secs, p = q.p, d = q.done })
	end
	return { tut = s.tut, tutP = s.tutP, day = s.daily.day, list = list, chest = s.daily.chest }
end

function QuestService.load(player: Player, data: any)
	local s: St = { tut = 1, tutP = 0, daily = pickDaily(player, today()), joinedAt = os.time(), playIdx = 0, loungeAcc = 0, napAcc = 0 }
	if typeof(data) == "table" then
		s.tut = math.max(1, tonumber(data.tut) or 1)
		s.tutP = tonumber(data.tutP) or 0
		if tonumber(data.day) == today() and typeof(data.list) == "table" and #data.list == 3 then
			local list = {}
			for _, q in data.list do
				table.insert(list, { stat = tostring(q.s), n = tonumber(q.n) or 1, base = tonumber(q.b) or 300, secs = tonumber(q.x) or 60, p = tonumber(q.p) or 0, done = q.d == true })
			end
			s.daily = { day = today(), list = list, chest = data.chest == true }
		end
	end
	st[player] = s
	publish(player)
end

-- Old players who already own a coop full of birds skip the tutorial.
function QuestService.skipTutorial(player: Player)
	local s = st[player]
	if s then
		s.tut = #Config.Tutorial + 1
		publish(player)
	end
end

local function inLounge(pos: Vector3): boolean
	local L = Config.Lounge
	return Vector3.new(pos.X, 0, pos.Z).Magnitude < L.radius and pos.Y < L.maxY
end

local function tick(dt: number)
	for player, s in st do
		if not player.Parent then
			continue
		end
		-- playtime gifts (count while AFK too)
		local nextGift = Config.Playtime[s.playIdx + 1]
		if nextGift and os.time() >= s.joinedAt + nextGift.min * 60 then
			s.playIdx += 1
			if nextGift.egg then
				PS.giveEgg(player, nextGift.egg)
				Net.toast(player, "tPlayEgg", nextGift.min)
			else
				local v = reward(player, Config.PlaytimeMinCoins, nextGift.secs or 30)
				PS.addCoins(player, v)
				Net.toast(player, "tPlayGift", nextGift.min, Config.Short(v))
			end
			publish(player)
		end
		-- AFK lounge
		local root = PS.getRoot(player)
		local lounging = root ~= nil and inLounge(root.Position)
		player:SetAttribute("Lounging", lounging)
		if lounging then
			local L = Config.Lounge
			s.loungeAcc += dt
			s.napAcc += dt
			if s.loungeAcc >= L.every then
				s.loungeAcc = 0
				local v = reward(player, L.minCoins, L.secs)
				PS.addCoins(player, v)
				PS.addXP(player, L.xp)
				PS.say(player, "zzz +" .. Config.Short(v), Color3.fromRGB(200, 220, 255))
			end
			if s.napAcc >= L.eggEvery then
				s.napAcc = 0
				if math.random() < L.eggChance then
					PS.giveEgg(player, "nap")
					Net.toast(player, "tNapEgg")
				end
			end
		end
	end
end

function QuestService.start(playerService: any)
	PS = playerService
	Players.PlayerRemoving:Connect(function(p)
		task.defer(function()
			st[p] = nil
		end)
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(1)
			tick(dt)
		end
	end)
end

return QuestService
