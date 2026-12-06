-- Wild pigeons scattered around the city: rolled by rarity (higher roofs = luckier), recruited for coins.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Net = require(script.Parent:WaitForChild("Net"))

local WildService = {}

type Rec = { b: string, m: string }
type Info = { rec: Rec, born: number, life: number }

local PS: any
local folder: Folder
local wild: { [Model]: Info } = {}
local rng = Random.new()
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

local function luck(): number
	local l = 1
	local t = workspace:GetAttribute("LuckUntil")
	if typeof(t) == "number" and t > workspace:GetServerTimeNow() then
		l *= 2
	end
	if workspace:GetAttribute("Party") == true then
		l *= Config.Weekly.luck
	end
	return l
end

local function breedsOf(rarity: number): { string }
	local out = {}
	for _, k in Config.BreedOrder do
		if Config.Breeds[k].rarity == rarity and not Config.Breeds[k].event then
			table.insert(out, k)
		end
	end
	return out
end

function WildService.roll(bonus: number, minRarity: number?): Rec
	local L = luck() * bonus
	local total = 0
	local weights = {}
	for i, r in Config.Rarities do
		local w = r.weight
		if i >= 3 then
			w *= L
		end
		if i >= 5 then
			w *= L
		end
		if i >= 7 then
			w *= L
		end
		if minRarity and i < minRarity then
			w = 0
		end
		weights[i] = w
		total += w
	end
	local pick = rng:NextNumber() * total
	local rarity = 1
	for i, w in weights do
		pick -= w
		if pick <= 0 then
			rarity = i
			break
		end
	end
	local list = breedsOf(rarity)
	local breed = if #list > 0 then list[rng:NextInteger(1, #list)] else "street"
	-- this week's limited breed
	local weekly = workspace:GetAttribute("WeeklyBreed")
	local wchance = Config.Weekly.featuredChance * (if workspace:GetAttribute("Party") == true then Config.Weekly.partyMult else 1) * bonus
	if typeof(weekly) == "string" and Config.Breeds[weekly] and rng:NextNumber() < wchance then
		breed = weekly
	end
	local mut = ""
	for i = #Config.Mutations, 1, -1 do
		local mu = Config.Mutations[i]
		local boost = workspace:GetAttribute("MutBoost")
		if rng:NextNumber() < mu.chance * luck() * (if typeof(boost) == "number" then boost else 1) then
			mut = mu.key
			break
		end
	end
	if workspace:GetAttribute("Party") == true and rng:NextNumber() < Config.Weekly.shadowChance then
		mut = "shadow"
	end
	return { b = breed, m = mut }
end

local function blocked(p: Vector3): boolean
	for _, pl in Layout.PLOTS do
		if math.abs(p.X - pl.X) < 30 and math.abs(p.Z - pl.Z) < 30 and p.Y > 10 then
			return true
		end
	end
	return math.abs(p.X - Layout.PEST.X) < 52 and math.abs(p.Z - Layout.PEST.Z) < 48
end

local function spawnPos(): (Vector3?, number)
	if rng:NextNumber() < 0.55 then
		for _ = 1, 8 do
			local x = rng:NextNumber(-370, 370)
			local z = rng:NextNumber(-370, 370)
			local hit = workspace:Raycast(Vector3.new(x, 420, z), Vector3.new(0, -460, 0), castParams)
			if hit and hit.Normal.Y > 0.9 and hit.Position.Y > 14 and not blocked(hit.Position) then
				return hit.Position + Vector3.new(0, 1.6, 0), 1 + hit.Position.Y / 110
			end
		end
	end
	if rng:NextNumber() < 0.35 then
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(14, 48)
		return Vector3.new(math.cos(a) * r, Layout.CURB + 0.4 + 1.6, math.sin(a) * r), 1
	end
	local p = Layout.sidewalk(Layout.BL[rng:NextInteger(1, 5)], Layout.BL[rng:NextInteger(1, 5)], rng:NextNumber(0, Layout.WALK_LEN))
	return p + Vector3.new(rng:NextNumber(-2, 2), 1.6, rng:NextNumber(-2, 2)), 1
end

function WildService.spawnAt(rec: Rec, pos: Vector3, life: number?)
	-- settle on whatever is below
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -400, 0), castParams)
	local ground = hit and (hit.Position + Vector3.new(0, 1.6, 0)) or pos
	local m = PigeonModel.build({ breed = rec.b, mutation = rec.m })
	m.Name = "WildPigeon"
	if m.PrimaryPart then
		m.PrimaryPart.Anchored = true
	end
	m:SetAttribute("Price", Config.Price(rec))
	local lift = 1.6 * ((tonumber(m:GetAttribute("Scale")) or 1) - 1)
	m:PivotTo(CFrame.new(ground + Vector3.new(0, lift, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	PigeonModel.tag(m, rec, "p:" .. Config.Price(rec))
	m.Parent = folder
	wild[m] = { rec = rec, born = os.clock(), life = life or Config.Wild.Lifetime }
	local rarity = Config.Breeds[rec.b].rarity
	if rarity >= 4 and m.PrimaryPart then
		-- light beam so rare pigeons can be spotted from far away
		local beam = Instance.new("Part")
		beam.Name = "Beam"
		beam.Anchored = true
		beam.CanCollide = false
		beam.CanQuery = false
		beam.CanTouch = false
		beam.CastShadow = false
		beam.Material = Enum.Material.Neon
		beam.Color = Config.Rarities[rarity].color
		beam.Transparency = 0.55
		beam.Size = Vector3.new(1.6, 140, 1.6)
		beam.CFrame = m.PrimaryPart.CFrame * CFrame.new(0, 71, 0)
		beam.Parent = m
	end
	if rarity >= 5 then
		for _, p in Players:GetPlayers() do
			Net.toast(p, "tRareSpawn", rec)
		end
	end
end

function WildService.spawnBonus(centre: Vector3, n: number)
	for i = 1, n do
		local a = i / n * math.pi * 2
		WildService.spawnAt(WildService.roll(3, 3), centre + Vector3.new(math.cos(a) * 26, 6, math.sin(a) * 26), 90)
	end
end

function WildService.isWild(m: Model): boolean
	return wild[m] ~= nil
end

function WildService.recruit(player: Player, m: Model)
	local info = wild[m]
	if not info then
		return
	end
	local price = Config.Price(info.rec)
	if not PS.canCarry(player) then
		Net.toast(player, "tCarryFull")
		return
	end
	if PS.attrN(player, "Coins", 0) < price then
		Net.toast(player, "tPoor")
		return
	end
	wild[m] = nil
	m:Destroy()
	if price > 0 then
		PS.addCoins(player, -price)
	end
	PS.pickUp(player, info.rec, nil)
	PS.track(player, "recruit", 1)
	PS.say(player, "Coo?", Color3.fromRGB(255, 255, 255))
end

function WildService.start(playerService: any)
	PS = playerService
	folder = Instance.new("Folder")
	folder.Name = "Wild"
	folder.Parent = workspace
	local ignore = {}
	for _, n in { "Wild", "CoopBirds", "Carried", "NPCs", "Traffic", "Cats", "Effects", "Food", "LocalFX" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(ignore, f)
		end
	end
	castParams.FilterDescendantsInstances = ignore

	task.spawn(function()
		while true do
			task.wait(Config.Wild.SpawnEvery)
			local count = 0
			local t = os.clock()
			for m, info in wild do
				if t - info.born > info.life or not m.Parent then
					wild[m] = nil
					if m.Parent then
						m:Destroy()
					end
				else
					count += 1
					-- idle: look around now and then
					if rng:NextNumber() < 0.15 then
						m:PivotTo(m:GetPivot() * CFrame.Angles(0, rng:NextNumber(-1.2, 1.2), 0))
					end
				end
			end
			if count < Config.Wild.Max and #Players:GetPlayers() > 0 then
				local pos, bonus = spawnPos()
				if pos then
					WildService.spawnAt(WildService.roll(bonus, nil), pos)
				end
			end
		end
	end)
	-- seed the city
	for _ = 1, 14 do
		local pos, bonus = spawnPos()
		if pos then
			WildService.spawnAt(WildService.roll(bonus, nil), pos)
		end
	end
end

return WildService
