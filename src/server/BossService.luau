-- World bosses: a rare, long-interval fight for the whole server. Four tiers. Defeating one drops
-- eggs (more helpers = more eggs). Players hold E on an egg to grab it; getting hit interrupts.
-- A grabbed egg is carried like a pigeon and hatches when you bring it home.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Net = require(script.Parent:WaitForChild("Net"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))

local BossService = {}

local PS: any
local Creatures: any
local World: any
local rng = Random.new()
local eggFolder: Folder
local queued = 0 -- paid boss summons waiting for the current fight to end
local grabs: { [Player]: { egg: Model, startedAt: number, dur: number } } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function toastAll(key: string, ...: any)
	for _, p in Players:GetPlayers() do
		Net.toast(p, key, ...)
	end
end

local function bossDef(key: string): any
	for _, b in Config.WorldBosses do
		if b.key == key then
			return b
		end
	end
	return nil
end

local function eggDef(key: string): any
	return Config.EggInfo(key)
end

-- Roll the chick inside a boss egg.
-- best = the MVP's egg: always the top rarity, double special chance.
function BossService.rollEgg(bossKey: string, best: boolean?): { b: string, m: string }
	local def = eggDef(bossKey) or Config.WorldBosses[1]
	if def.special and rng:NextNumber() < (def.specialChance or 0) * (if best then 2 else 1) then
		return { b = def.special, m = "" }
	end
	local tier = if best then def.eggMax else rng:NextInteger(def.eggMin, def.eggMax)
	local pool = {}
	for _, k in Config.BreedOrder do
		local b = Config.Breeds[k]
		if b.rarity == tier and not b.event then
			table.insert(pool, k)
		end
	end
	local breed = if #pool > 0 then pool[rng:NextInteger(1, #pool)] else "street"
	local mut = ""
	for i = #Config.Mutations, 1, -1 do
		local mu = Config.Mutations[i]
		if rng:NextNumber() < mu.chance * 3 then
			mut = mu.key
			break
		end
	end
	return { b = breed, m = mut }
end

local function spawnEgg(bossKey: string, pos: Vector3)
	local def = eggDef(bossKey)
	local tier = def and def.tier or 3
	local color = Config.Rarities[tier].color
	local m = Instance.new("Model")
	m.Name = "BossEgg"
	m:SetAttribute("Boss", bossKey)
	m:SetAttribute("Tier", tier)
	local e = Instance.new("Part")
	e.Name = "Egg"
	e.Anchored = true
	e.CanCollide = false
	e.CanQuery = false
	e.Size = Vector3.new(2.6, 3.3, 2.6)
	e.Color = color:Lerp(Color3.new(1, 1, 1), 0.4)
	e.Material = Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = e
	e.CFrame = CFrame.new(pos + Vector3.new(0, 1.7, 0))
	e:SetAttribute("Ready", true)
	CollectionService:AddTag(e, "Egg")
	e.Parent = m
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.5
	beam.Size = Vector3.new(1.4, 90, 1.4)
	beam.CFrame = CFrame.new(pos + Vector3.new(0, 46, 0))
	beam.Parent = m
	m.PrimaryPart = e
	m.Parent = eggFolder
	task.delay(Config.BossEggLife, function()
		if m.Parent then
			m:Destroy()
		end
	end)
end

function BossService.dropEgg(bossKey: string, pos: Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { eggFolder, World.foodFolder() }
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -500, 0), params)
	spawnEgg(bossKey, if hit then hit.Position else Vector3.new(pos.X, Layout.CURB, pos.Z))
end

-- A pigeon knocked loose by a player hit: anyone can hold E to grab it (free) for a while.
function BossService.dropBird(rec: { b: string, m: string }, pos: Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { eggFolder, World.foodFolder() }
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -500, 0), params)
	local ground = if hit then hit.Position else Vector3.new(pos.X, Layout.CURB, pos.Z)
	local m = PigeonModel.build({ breed = rec.b, mutation = rec.m })
	m.Name = "BossEgg"
	m:SetAttribute("Kind", "bird")
	m:SetAttribute("B", rec.b)
	m:SetAttribute("M", rec.m)
	local root = m.PrimaryPart :: BasePart
	root.Anchored = true
	local lift = 1.6 * (tonumber(m:GetAttribute("Scale")) or 1)
	m:PivotTo(CFrame.new(ground + Vector3.new(0, lift, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	local breed = Config.Breeds[rec.b]
	local color = Config.Rarities[breed and breed.rarity or 1].color
	local beam = Instance.new("Part")
	beam.Name = "LootBeam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.5
	beam.Size = Vector3.new(1, 60, 1)
	beam.CFrame = CFrame.new(ground + Vector3.new(0, 31, 0))
	beam.Parent = m
	m.Parent = eggFolder
	task.delay(Config.LootLife, function()
		if m.Parent then
			m:Destroy()
		end
	end)
end

------------------------------------------------------------------ grabbing
function BossService.interrupt(player: Player)
	if grabs[player] then
		grabs[player] = nil
		player:SetAttribute("GrabUntil", 0)
		Net.toast(player, "tGrabCut")
	end
end

local function onGrab(player: Player, egg: any, starting: any)
	if starting ~= true then
		if grabs[player] then
			grabs[player] = nil
			player:SetAttribute("GrabUntil", 0)
		end
		return
	end
	if typeof(egg) ~= "Instance" or egg.Parent ~= eggFolder or not egg:IsA("Model") or not egg.PrimaryPart then
		return
	end
	local root = PS.getRoot(player)
	if not root or (root.Position - egg.PrimaryPart.Position).Magnitude > Config.InteractRange + 4 then
		return
	end
	if not PS.canCarry(player) then
		Net.toast(player, "tCarryFull")
		return
	end
	local dur = Config.GrabTime * (if (tonumber(player:GetAttribute("GrabBoostUntil")) or 0) > now() then Config.Boost.grabMult else 1)
	grabs[player] = { egg = egg, startedAt = os.clock(), dur = dur }
	player:SetAttribute("GrabUntil", now() + dur)
	player:SetAttribute("GrabDur", dur)
end

local function stepGrabs()
	for player, g in grabs do
		local root = PS.getRoot(player)
		local egg = g.egg
		if not player.Parent or not root or egg.Parent ~= eggFolder or not egg.PrimaryPart or (root.Position - egg.PrimaryPart.Position).Magnitude > Config.InteractRange + 6 then
			grabs[player] = nil
			player:SetAttribute("GrabUntil", 0)
		elseif os.clock() - g.startedAt >= g.dur then
			grabs[player] = nil
			player:SetAttribute("GrabUntil", 0)
			local boss = egg:GetAttribute("Boss")
			local kind = egg:GetAttribute("Kind")
			local b, mu = egg:GetAttribute("B"), egg:GetAttribute("M")
			egg:Destroy()
			if kind == "bird" and typeof(b) == "string" then
				PS.pickUp(player, { b = b, m = if typeof(mu) == "string" then mu else "" }, nil)
				PS.say(player, "MINE!", Color3.fromRGB(255, 220, 90))
			elseif typeof(boss) == "string" then
				PS.pickUpEgg(player, boss)
				PS.track(player, "grab", 1)
				Net.toast(player, "tGrabbed", "c_" .. boss)
				PS.say(player, "MINE!", Color3.fromRGB(255, 220, 90))
			end
		end
	end
end

------------------------------------------------------------------ the fight
local function homeFor(def: any): Vector3
	if def.flies then
		return Vector3.new(rng:NextNumber(-120, 120), 120, rng:NextNumber(-120, 120))
	end
	-- ground bosses stomp around a street intersection near the park
	local roads = { -80, 80 }
	return Vector3.new(roads[rng:NextInteger(1, 2)], 0, roads[rng:NextInteger(1, 2)])
end

local function pickBoss()
	local total = 0
	for _, b in Config.WorldBosses do
		total += b.weight
	end
	local r = rng:NextNumber() * total
	for _, b in Config.WorldBosses do
		r -= b.weight
		if r <= 0 then
			return b
		end
	end
	return Config.WorldBosses[1]
end

local function fight(def: any)
	local home = homeFor(def)
	workspace:SetAttribute("BossKey", def.key)
	workspace:SetAttribute("BossPos", home)
	workspace:SetAttribute("BossState", "warning")
	workspace:SetAttribute("BossEndsAt", now() + Config.WorldBossWarning)
	toastAll("bossWarn", "c_" .. def.key, Config.WorldBossWarning)
	task.wait(Config.WorldBossWarning)
	local hp = def.hpPer * math.max(1, #Players:GetPlayers())
	local spec = {
		key = def.key,
		base = def.base,
		hp = hp,
		speed = def.speed,
		range = def.range,
		cd = def.cd,
		flies = def.flies,
		scale = def.scale,
		reward = 0,
		aggro = 160,
		leash = 260,
	}
	local defeated = false
	local w
	w = Creatures.spawnWorldBoss(spec, home, function(helpers: { Player })
		defeated = true
		local pos = w.pos
		for rank, p in helpers do
			PS.addCoins(p, def.reward)
			PS.addXP(p, Config.XP.boss)
			PS.addStat(p, "BossKills", 1)
			Net.toast(p, "tBossReward", "c_" .. def.key, Config.Short(def.reward))
			local bonus = Config.BossRankBonus[rank]
			if bonus and #helpers > 1 then
				local extra = math.floor(def.reward * bonus)
				PS.addCoins(p, extra)
				task.delay(2, function()
					if p.Parent then
						Net.toast(p, "tRank", rank, Config.Short(extra))
					end
				end)
			end
		end
		-- the MVP's egg goes straight into their feet (or onto the ground if their feet are full)
		local mvp = helpers[1]
		if mvp then
			if PS.canCarry(mvp) then
				PS.pickUpEgg(mvp, def.key, true)
			else
				BossService.dropEgg(def.key, pos)
			end
			task.delay(4, function()
				if mvp.Parent then
					Net.toast(mvp, "tMVP", "c_" .. def.key)
				end
			end)
		end
		local eggs = math.clamp(#helpers, 2, 7)
		for i = 1, eggs do
			local a = i / eggs * math.pi * 2
			BossService.dropEgg(def.key, pos + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10))
		end
		toastAll("bossEggs", "c_" .. def.key)
	end)
	workspace:SetAttribute("BossState", "active")
	workspace:SetAttribute("BossEndsAt", now() + Config.WorldBossLife)
	local ends = now() + Config.WorldBossLife
	while not defeated and now() < ends do
		task.wait(0.5)
		if w and w.alive then
			workspace:SetAttribute("BossPos", w.pos)
			for rank, r in Creatures.ranking(w) do
				r.p:SetAttribute("BossRank", rank)
				r.p:SetAttribute("BossDmg", r.d)
			end
		end
	end
	for _, p in Players:GetPlayers() do
		p:SetAttribute("BossRank", nil)
		p:SetAttribute("BossDmg", nil)
	end
	if not defeated then
		Creatures.remove(w)
		toastAll("bossGone", "c_" .. def.key)
	end
	workspace:SetAttribute("BossState", "")
	workspace:SetAttribute("BossKey", "")
	if queued > 0 then
		queued -= 1
		task.delay(5, BossService.forceRandom)
	end
end

function BossService.forceRandom(): boolean
	if workspace:GetAttribute("BossState") == "" then
		workspace:SetAttribute("BossState", "warning") -- claim the slot right away
		task.spawn(fight, pickBoss())
		return true
	end
	return false
end

-- A paid summon while a boss is up: it comes right after.
function BossService.queue()
	queued += 1
end

function BossService.start(playerService: any, creatureService: any, worldService: any)
	PS = playerService
	Creatures = creatureService
	World = worldService
	eggFolder = Instance.new("Folder")
	eggFolder.Name = "BossEggs"
	eggFolder.Parent = workspace
	workspace:SetAttribute("BossState", "")
	local grabRemote = Net.Remotes:WaitForChild("Grab") :: RemoteEvent
	grabRemote.OnServerEvent:Connect(onGrab)
	task.spawn(function()
		while true do
			task.wait(0.1)
			stepGrabs()
		end
	end)
	workspace:GetAttributeChangedSignal("ForceBoss"):Connect(function()
		local k = workspace:GetAttribute("ForceBoss")
		if typeof(k) == "string" and k ~= "" then
			workspace:SetAttribute("ForceBoss", "")
			local def = bossDef(k)
			if def and workspace:GetAttribute("BossState") == "" then
				task.spawn(fight, def)
			end
		end
	end)
	task.spawn(function()
		task.wait(Config.WorldBossFirst)
		while true do
			if #Players:GetPlayers() > 0 and workspace:GetAttribute("BossState") == "" then
				fight(pickBoss())
			end
			task.wait(rng:NextNumber(Config.WorldBossGap[1], Config.WorldBossGap[2]))
		end
	end)
end

return BossService
