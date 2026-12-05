-- Natural food: fruit trees, rooftop berry bushes, bird feeders (interact with E or peck),
-- and bugs to hunt: hopping grasshoppers, crawling beetles (rare golden ones), fluttering
-- butterflies and worms that come out in the rain. Bugs flee from nearby pigeons.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Net = require(script.Parent:WaitForChild("Net"))

local Nature = {}

local PS: any
local World: any
local M = Enum.Material
local rng = Random.new()
local sourceFolder: Folder
local foodFolder: Folder
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, ball: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if ball then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

local function groundBelow(pos: Vector3): Vector3
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -500, 0), castParams)
	return if hit then hit.Position else Vector3.new(pos.X, Layout.CURB, pos.Z)
end

------------------------------------------------------------------ food sources
type Source = { model: Model, kind: string, food: string, fruit: { BasePart }, ripe: boolean, regrowAt: number, drop: Vector3, spread: number, count: number }
local sources: { [Model]: Source } = {}

local function setRipe(src: Source, ripe: boolean)
	src.ripe = ripe
	for _, f in src.fruit do
		f.Transparency = ripe and 0 or 1
	end
	src.model:SetAttribute("Ripe", ripe)
end

local function newSource(kind: string, food: string, anchor: Vector3, drop: Vector3, spread: number, count: number): (Model, Source)
	local m = Instance.new("Model")
	m.Name = "FoodSource"
	m:SetAttribute("Source", kind)
	local hitbox = P(m, Vector3.new(2, 2, 2), CFrame.new(anchor), Color3.new(), nil)
	hitbox.Transparency = 1
	hitbox.Name = "Hitbox"
	m.PrimaryPart = hitbox
	local src: Source = { model = m, kind = kind, food = food, fruit = {}, ripe = true, regrowAt = 0, drop = drop, spread = spread, count = count }
	sources[m] = src
	return m, src
end

local function fruitTree(trunkBase: Vector3, canopy: Vector3)
	local m, src = newSource("tree", "apple", trunkBase + Vector3.new(0, 4, 0), canopy, 6, 4)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local f = P(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(canopy + Vector3.new(math.cos(a) * 5, rng:NextNumber(-2.5, 1), math.sin(a) * 5)), Color3.fromRGB(214, 40, 40), M.SmoothPlastic, true)
		table.insert(src.fruit, f)
	end
	m.Parent = sourceFolder
	setRipe(src, true)
end

local function streetTree(pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "StreetTree"
	local trunk = P(m, Vector3.new(9, 1.6, 1.6), CFrame.new(pos + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(107, 74, 46), M.Wood)
	trunk.Shape = Enum.PartType.Cylinder
	trunk.CanQuery = true
	trunk.CanCollide = true
	P(m, Vector3.new(10, 9, 10), CFrame.new(pos + Vector3.new(0, 11.5, 0)), Color3.fromRGB(70, 146, 62), M.LeafyGrass, true)
	P(m, Vector3.new(4, 0.3, 4), CFrame.new(pos + Vector3.new(0, 0.15, 0)), Color3.fromRGB(96, 70, 48), M.Ground)
	m.Parent = sourceFolder.Parent
	fruitTree(pos, pos + Vector3.new(0, 11.5, 0))
end

local function berryBush(roof: Vector3)
	local m, src = newSource("bush", "berry", roof + Vector3.new(0, 1.5, 0), roof + Vector3.new(0, 1.5, 0), 4, 6)
	P(m, Vector3.new(2, 1.2, 4.4), CFrame.new(roof + Vector3.new(0, 0.6, 0)), Color3.fromRGB(120, 84, 56), M.WoodPlanks)
	P(m, Vector3.new(4, 2.6, 4), CFrame.new(roof + Vector3.new(0, 2, 0)), Color3.fromRGB(56, 128, 60), M.LeafyGrass, true)
	for _ = 1, 8 do
		local f = P(m, Vector3.new(0.45, 0.45, 0.45), CFrame.new(roof + Vector3.new(rng:NextNumber(-1.8, 1.8), rng:NextNumber(1.6, 3.2), rng:NextNumber(-1.8, 1.8))), Color3.fromRGB(110, 40, 150), M.SmoothPlastic, true)
		table.insert(src.fruit, f)
	end
	m.Parent = sourceFolder
	setRipe(src, true)
end

local function feeder(pos: Vector3)
	local m, src = newSource("feeder", "seed", pos + Vector3.new(0, 5, 0), pos + Vector3.new(0, 5, 0), 5, 8)
	local pole = P(m, Vector3.new(8, 0.4, 0.4), CFrame.new(pos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(60, 60, 64), M.Metal)
	pole.Shape = Enum.PartType.Cylinder
	P(m, Vector3.new(3, 0.3, 3), CFrame.new(pos + Vector3.new(0, 7.2, 0)), Color3.fromRGB(150, 104, 64), M.WoodPlanks)
	P(m, Vector3.new(3.4, 0.4, 3.4), CFrame.new(pos + Vector3.new(0, 9.4, 0)), Color3.fromRGB(196, 64, 50), M.WoodPlanks)
	P(m, Vector3.new(1.4, 1.8, 1.4), CFrame.new(pos + Vector3.new(0, 8.3, 0)), Color3.fromRGB(200, 230, 255), M.Glass)
	local seeds = P(m, Vector3.new(1.2, 1.0, 1.2), CFrame.new(pos + Vector3.new(0, 8.0, 0)), Color3.fromRGB(214, 180, 110), M.Sand)
	table.insert(src.fruit, seeds)
	m.Parent = sourceFolder
	setRipe(src, true)
end

function Nature.isSource(m: Instance): boolean
	return m:IsA("Model") and sources[m] ~= nil
end

function Nature.use(player: Player, m: Model)
	local src = sources[m]
	local root = PS.getRoot(player)
	if not src or not root or not src.ripe or not m.PrimaryPart then
		return
	end
	if (root.Position - m.PrimaryPart.Position).Magnitude > Config.InteractRange + 8 then
		return
	end
	setRipe(src, false)
	src.regrowAt = os.clock() + (Config.Regrow[src.kind] or 40)
	local words = { tree = "RUSTLE!", bush = "SNAP!", feeder = "CLONK!" }
	Net.say(words[src.kind] or "!", m.PrimaryPart.Position + Vector3.new(0, 4, 0))
	for _ = 1, src.count do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(1, src.spread)
		World.dropFood(src.food, groundBelow(src.drop + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)))
	end
end

------------------------------------------------------------------ bugs
type Bug = { model: Model, kind: string, pos: Vector3, yaw: number, home: Vector3, t: number, born: number, hopFrom: Vector3?, hopTo: Vector3?, hopT: number, vel: Vector3, wings: { BasePart }, flap: number }
local bugs: { Bug } = {}

local BUG_COLORS = { Color3.fromRGB(255, 150, 40), Color3.fromRGB(90, 160, 255), Color3.fromRGB(255, 230, 80), Color3.fromRGB(240, 120, 200) }

local function buildBug(kind: string): (Model, { BasePart })
	local m = Instance.new("Model")
	m.Name = "Bug"
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Bug", true)
	local wings = {}
	local core
	if kind == "grasshopper" then
		core = P(m, Vector3.new(0.6, 0.55, 1.7), CFrame.new(0, 0.4, 0), Color3.fromRGB(110, 190, 60), M.SmoothPlastic, true)
		P(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.55, -0.85), Color3.fromRGB(96, 170, 50), M.SmoothPlastic, true)
		for _, s in { -1, 1 } do
			P(m, Vector3.new(0.12, 0.12, 1.2), CFrame.new(s * 0.35, 0.55, 0.3) * CFrame.Angles(0.6, 0, 0), Color3.fromRGB(80, 150, 40))
		end
	elseif kind == "beetle" or kind == "goldbeetle" then
		local gold = kind == "goldbeetle"
		core = P(m, Vector3.new(1.2, 0.7, 1.6), CFrame.new(0, 0.35, 0), gold and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(30, 50, 70), gold and M.Neon or M.SmoothPlastic, true)
		core.Reflectance = 0.4
		P(m, Vector3.new(0.6, 0.45, 0.5), CFrame.new(0, 0.35, -0.85), Color3.fromRGB(20, 20, 24), M.SmoothPlastic, true)
		if gold then
			local glow = Instance.new("PointLight")
			glow.Color = Color3.fromRGB(255, 210, 80)
			glow.Range = 8
			glow.Brightness = 2
			glow.Parent = core
		end
	elseif kind == "butterfly" then
		core = P(m, Vector3.new(0.18, 0.18, 0.9), CFrame.new(), Color3.fromRGB(40, 30, 30))
		local c = BUG_COLORS[rng:NextInteger(1, #BUG_COLORS)]
		for _, s in { -1, 1 } do
			local w = P(m, Vector3.new(1.1, 0.05, 1.0), CFrame.new(s * 0.6, 0, 0), c, M.SmoothPlastic)
			w:SetAttribute("Side", s)
			table.insert(wings, w)
		end
	else -- worm
		core = P(m, Vector3.new(0.45, 0.45, 0.45), CFrame.new(0, 0.22, 0), Color3.fromRGB(230, 140, 150), M.SmoothPlastic, true)
		for i = 1, 4 do
			P(m, Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 0.22, i * 0.35), Color3.fromRGB(220, 130, 140), M.SmoothPlastic, true)
		end
	end
	m.PrimaryPart = core
	return m, wings
end

local function spawnBug(kind: string, pos: Vector3)
	if kind == "beetle" and rng:NextNumber() < Config.GoldBeetleChance then
		kind = "goldbeetle"
	end
	local m, wings = buildBug(kind)
	local b: Bug = { model = m, kind = kind, pos = pos, yaw = rng:NextNumber(0, 6.28), home = pos, t = rng:NextNumber(0.5, 2), born = os.clock(), hopFrom = nil, hopTo = nil, hopT = 0, vel = Vector3.zero, wings = wings, flap = 0 }
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, b.yaw, 0))
	m.Parent = foodFolder
	table.insert(bugs, b)
end

local function parkSpot(): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(14, 48)
	return Vector3.new(math.cos(a) * r, Layout.CURB + 0.4, math.sin(a) * r)
end

local function sidewalkSpot(): Vector3
	local blocks = { -160, 0, 160 }
	return Layout.sidewalk(blocks[rng:NextInteger(1, 3)], blocks[rng:NextInteger(1, 3)], rng:NextNumber(0, Layout.WALK_LEN))
end

function Nature.spawnWorms(n: number)
	for _ = 1, n do
		spawnBug("worm", parkSpot())
	end
end

local function nearestPigeon(pos: Vector3, roots: { BasePart }, range: number): Vector3?
	local best, bd = nil, range
	for _, r in roots do
		local d = (r.Position - pos).Magnitude
		if d < bd then
			bd = d
			best = r.Position
		end
	end
	return best
end

local function stepBug(b: Bug, dt: number, roots: { BasePart })
	local threat = nearestPigeon(b.pos, roots, b.kind == "butterfly" and 9 or 8)
	if b.kind == "grasshopper" then
		if b.hopTo and b.hopFrom then
			b.hopT += dt
			local k = math.min(1, b.hopT / 0.45)
			b.pos = b.hopFrom:Lerp(b.hopTo, k) + Vector3.new(0, math.sin(k * math.pi) * 2.5, 0)
			if k >= 1 then
				b.pos = b.hopTo
				b.hopTo = nil
			end
		else
			b.t -= dt
			if b.t <= 0 or threat then
				b.t = rng:NextNumber(1, 2.5)
				local dir
				if threat then
					local away = Vector3.new(b.pos.X - threat.X, 0, b.pos.Z - threat.Z)
					dir = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
				else
					local a = rng:NextNumber(0, math.pi * 2)
					dir = Vector3.new(math.cos(a), 0, math.sin(a))
				end
				local target = b.pos + dir * rng:NextNumber(5, 9)
				local fromHome = target - b.home
				if fromHome.Magnitude > 30 then
					target = b.home + fromHome.Unit * 30
				end
				b.hopFrom = b.pos
				b.hopTo = groundBelow(target)
				b.hopT = 0
				b.yaw = math.atan2(-dir.X, -dir.Z)
			end
		end
	elseif b.kind == "beetle" or b.kind == "goldbeetle" then
		local speed = b.kind == "goldbeetle" and 9 or 3
		b.t -= dt
		if b.t <= 0 then
			b.t = rng:NextNumber(1.5, 3.5)
			b.yaw += rng:NextNumber(-1.5, 1.5)
		end
		if threat then
			local away = Vector3.new(b.pos.X - threat.X, 0, b.pos.Z - threat.Z)
			if away.Magnitude > 0.1 then
				b.yaw = math.atan2(-away.X, -away.Z)
			end
			speed *= 2.2
		end
		local dir = Vector3.new(-math.sin(b.yaw), 0, -math.cos(b.yaw))
		local nextPos = b.pos + dir * speed * dt
		local g = groundBelow(nextPos)
		if math.abs(g.Y - b.pos.Y) > 1.5 or (nextPos - b.home).Magnitude > 40 then
			b.yaw += math.pi * 0.8
		else
			b.pos = g
		end
	elseif b.kind == "butterfly" then
		b.flap += dt * 18
		local want = b.vel
		b.t -= dt
		if b.t <= 0 then
			b.t = rng:NextNumber(0.8, 2)
			want = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.6), rng:NextNumber(-1, 1)) * 5
		end
		if threat then
			local away = b.pos - threat
			want = (if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 1, 0)) * 14
		end
		local toHome = b.home - b.pos
		if toHome.Magnitude > 25 then
			want += toHome.Unit * 6
		end
		b.vel = b.vel:Lerp(want, math.min(1, dt * 2))
		b.pos += b.vel * dt + Vector3.new(0, math.sin(b.flap * 0.3) * 0.05, 0)
		local g = groundBelow(b.pos)
		if b.pos.Y < g.Y + 3 then
			b.pos = Vector3.new(b.pos.X, g.Y + 3, b.pos.Z)
		end
		if Vector3.new(b.vel.X, 0, b.vel.Z).Magnitude > 0.3 then
			b.yaw = math.atan2(-b.vel.X, -b.vel.Z)
		end
		local a = math.sin(b.flap) * 0.9
		local base = CFrame.new(b.pos) * CFrame.Angles(0, b.yaw, 0)
		for _, w in b.wings do
			local s = w:GetAttribute("Side") :: number
			w.CFrame = base * CFrame.new(s * 0.1, 0, 0) * CFrame.Angles(0, 0, -s * a) * CFrame.new(s * 0.55, 0, 0)
		end
		if b.model.PrimaryPart then
			b.model.PrimaryPart.CFrame = base
		end
		return
	else -- worm wiggles in place
		b.yaw += math.sin(os.clock() * 4 + b.born) * dt
	end
	b.model:PivotTo(CFrame.new(b.pos) * CFrame.Angles(0, b.yaw, 0))
end

-- Peck catches a bug in front of you.
function Nature.peck(player: Player, pos: Vector3, fwd: Vector3): boolean
	for _, b in bugs do
		if b.model.Parent == foodFolder then
			local d = b.pos - pos
			if d.Magnitude < Config.PeckRange + 2 and (d.Magnitude < 3 or fwd:Dot(d.Unit) > 0.1) then
				World.consume(player, b.model)
				return true
			end
		end
	end
	for m, src in sources do
		if src.ripe and m.PrimaryPart and (m.PrimaryPart.Position - pos).Magnitude < Config.PeckRange + 3 then
			Nature.use(player, m)
			return true
		end
	end
	return false
end

function Nature.start(playerService: any, worldService: any)
	PS = playerService
	World = worldService
	foodFolder = World.foodFolder()
	sourceFolder = Instance.new("Folder")
	sourceFolder.Name = "FoodSources"
	sourceFolder.Parent = workspace
	local ignore = { foodFolder, sourceFolder }
	for _, n in { "Effects", "NPCs", "Traffic", "Cats", "TrashCans", "Wild", "CoopBirds", "Carried", "Creatures", "Guards" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(ignore, f)
		end
	end
	castParams.FilterDescendantsInstances = ignore

	-- apples on the park trees, plus street trees around the park blocks
	for _, trunk in CollectionService:GetTagged("FruitTree") do
		if trunk:IsA("BasePart") then
			local base = trunk.Position - Vector3.new(0, 4.5, 0)
			fruitTree(base, base + Vector3.new(0, 12, 0))
		end
	end
	for _, b in { Vector2.new(-160, 0), Vector2.new(160, 0), Vector2.new(0, -160), Vector2.new(0, 160) } do
		for _, s in { 30, 140, 250, 360 } do
			local p = Layout.sidewalk(b.X, b.Y, s)
			local out = Vector3.new(p.X - b.X, 0, p.Z - b.Y)
			streetTree(p + (if out.Magnitude > 0 then out.Unit * 2.5 else Vector3.zero))
		end
	end
	for _ = 1, 10 do
		local roof = World.randomRoof()
		if roof then
			berryBush(roof)
		end
	end
	feeder(Vector3.new(12, Layout.CURB + 0.4, -34))
	feeder(Vector3.new(-12, Layout.CURB + 0.4, 34))

	local acc = 0
	local spawnAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		local step = acc
		acc = 0
		local roots = {}
		for _, p in Players:GetPlayers() do
			local r = PS.getRoot(p)
			if r then
				table.insert(roots, r)
			end
		end
		local counts = { grasshopper = 0, beetle = 0, butterfly = 0, worm = 0 }
		local now = os.clock()
		for i = #bugs, 1, -1 do
			local b = bugs[i]
			if b.model.Parent ~= foodFolder or now - b.born > Config.BugLifetime then
				if b.model.Parent then
					b.model:Destroy()
				end
				table.remove(bugs, i)
			else
				stepBug(b, step, roots)
				local k = if b.kind == "goldbeetle" then "beetle" else b.kind
				counts[k] = (counts[k] or 0) + 1
			end
		end
		-- regrow fruit
		for _, src in sources do
			if not src.ripe and now >= src.regrowAt then
				setRipe(src, true)
			end
		end
		spawnAcc += step
		if spawnAcc > 1.5 and #roots > 0 then
			spawnAcc = 0
			if counts.grasshopper < Config.Bugs.grasshopper then
				spawnBug("grasshopper", parkSpot())
			end
			if counts.beetle < Config.Bugs.beetle then
				spawnBug("beetle", sidewalkSpot())
			end
			if counts.butterfly < Config.Bugs.butterfly then
				local base = if rng:NextNumber() < 0.6 then parkSpot() else sidewalkSpot()
				spawnBug("butterfly", base + Vector3.new(0, rng:NextNumber(5, 14), 0))
			end
			local maxWorms = Config.Bugs.worm + (if workspace:GetAttribute("Event") == "typhoon" then 12 else 0)
			if counts.worm < maxWorms then
				spawnBug("worm", parkSpot())
			end
		end
	end)
end

return Nature
