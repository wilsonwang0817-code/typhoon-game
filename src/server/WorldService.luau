-- Everything alive in the city that isn't a player: food, pedestrians, taxis, cats and air drops.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local WorldService = {}
local PS: any -- PlayerService, injected in start()
local Raid: any
local Creatures: any
local dropCd: { [Player]: number } = {}
-- air-drop charges: { n = charges left, at = when the next one refills }
local bombs: { [Player]: { n: number, at: number } } = {}
local function bombMax(player: Player): number
	return Config.Bomb.base + Config.Bomb.per * PS.attrN(player, "Up_bombs", 0)
end
local function bombState(player: Player): { n: number, at: number }
	local b = bombs[player]
	local max = bombMax(player)
	if not b then
		b = { n = max, at = 0 }
		bombs[player] = b
	end
	local t = os.clock()
	while b.n < max and t >= b.at do
		b.n += 1
		b.at += Config.Bomb.regen
	end
	if b.n >= max then
		b.n = max
		b.at = t + Config.Bomb.regen
	end
	player:SetAttribute("Bombs", b.n)
	player:SetAttribute("BombMax", max)
	player:SetAttribute("BombNextAt", workspace:GetServerTimeNow() + math.max(0, b.at - t))
	return b
end
task.spawn(function()
	while true do
		task.wait(0.5)
		if PS then
			for _, p in Players:GetPlayers() do
				bombState(p)
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(p)
	bombs[p] = nil
end)
function WorldService.dropDamage(player: Player): number
	return Config.DropDamage * (1 + Config.Bomb.dmgPer * PS.attrN(player, "Up_bombDmg", 0))
end
local suitPaid: { [string]: number } = {}
local combos: { [Player]: { n: number, at: number } } = {}

local M = Enum.Material
local rng = Random.new()

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function vcyl(parent: Instance, height: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	return P(parent, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
end

local folders: { [string]: Folder } = {}
local function folder(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	folders[name] = f
	return f
end

------------------------------------------------------------------ food
local function spawnFood(kind: string, pos: Vector3): Model
	local m = Instance.new("Model")
	m.Name = kind
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Born", os.clock())
	local core
	if kind == "crumb" then
		for i = 1, 5 do
			local c = P(m, Vector3.new(rng:NextNumber(0.5, 0.8), 0.3, rng:NextNumber(0.5, 0.8)), CFrame.new(pos + Vector3.new(rng:NextNumber(-1.2, 1.2), 0.15, rng:NextNumber(-1.2, 1.2))) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color3.fromRGB(240, 207, 122), M.Sand)
			c.CanQuery = false
			if i == 1 then
				core = c
			end
		end
	elseif kind == "apple" then
		core = P(m, Vector3.new(1.1, 1.1, 1.1), CFrame.new(pos + Vector3.new(0, 0.55, 0)), Color3.fromRGB(214, 40, 40), M.SmoothPlastic, Enum.PartType.Ball)
		core.CanQuery = false
		local leaf = P(m, Vector3.new(0.5, 0.1, 0.3), CFrame.new(pos + Vector3.new(0.15, 1.15, 0)) * CFrame.Angles(0, 0, 0.4), Color3.fromRGB(70, 150, 60), M.SmoothPlastic)
		leaf.CanQuery = false
	elseif kind == "berry" then
		for i = 1, 3 do
			local b = P(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(pos + Vector3.new(rng:NextNumber(-0.5, 0.5), 0.25, rng:NextNumber(-0.5, 0.5))), Color3.fromRGB(110, 40, 150), M.SmoothPlastic, Enum.PartType.Ball)
			b.CanQuery = false
			if i == 1 then
				core = b
			end
		end
	elseif kind == "seed" then
		for i = 1, 7 do
			local sd = P(m, Vector3.new(0.3, 0.15, 0.2), CFrame.new(pos + Vector3.new(rng:NextNumber(-0.9, 0.9), 0.08, rng:NextNumber(-0.9, 0.9))) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color3.fromRGB(196, 160, 96), M.Sand)
			sd.CanQuery = false
			if i == 1 then
				core = sd
			end
		end
	elseif kind == "coin" then
		core = P(m, Vector3.new(0.3, 1.6, 1.6), CFrame.new(pos + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color3.fromRGB(255, 205, 50), M.Foil, Enum.PartType.Cylinder)
		core.CanQuery = false
	elseif kind == "fries" then
		core = P(m, Vector3.new(1.2, 1.1, 0.8), CFrame.new(pos + Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0.2), Color3.fromRGB(214, 40, 40), M.SmoothPlastic)
		core.CanQuery = false
		for _ = 1, 6 do
			local f = P(m, Vector3.new(0.18, 1.2, 0.18), core.CFrame * CFrame.new(rng:NextNumber(-0.4, 0.4), 0.6, rng:NextNumber(-0.25, 0.25)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)), Color3.fromRGB(250, 205, 70), M.SmoothPlastic)
			f.CanQuery = false
		end
	elseif kind == "pizza" then
		core = P(m, Vector3.new(0.25, 2.2, 2.2), CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), math.pi / 2), Color3.fromRGB(240, 196, 90), M.SmoothPlastic)
		core.Shape = Enum.PartType.Cylinder
		core.CanQuery = false
		for _ = 1, 4 do
			local pep = P(m, Vector3.new(0.12, 0.45, 0.45), CFrame.new(pos + Vector3.new(rng:NextNumber(-0.6, 0.6), 0.3, rng:NextNumber(-0.6, 0.6))) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(190, 50, 40), M.SmoothPlastic, Enum.PartType.Cylinder)
			pep.CanQuery = false
		end
	elseif kind == "donut" then
		core = P(m, Vector3.new(0.6, 1.8, 1.8), CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(220, 170, 110), M.SmoothPlastic, Enum.PartType.Cylinder)
		core.CanQuery = false
		local icing = P(m, Vector3.new(0.2, 1.7, 1.7), CFrame.new(pos + Vector3.new(0, 0.62, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 130, 190), M.SmoothPlastic, Enum.PartType.Cylinder)
		icing.CanQuery = false
		local hole = P(m, Vector3.new(0.7, 0.6, 0.6), CFrame.new(pos + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(90, 60, 40), M.SmoothPlastic, Enum.PartType.Cylinder)
		hole.CanQuery = false
	elseif kind == "popcorn" then
		core = P(m, Vector3.new(1.1, 1.4, 1.1), CFrame.new(pos + Vector3.new(0, 0.7, 0)), Color3.fromRGB(220, 40, 40), M.SmoothPlastic)
		core.CanQuery = false
		for _ = 1, 6 do
			local k2 = P(m, Vector3.new(0.45, 0.45, 0.45), CFrame.new(pos + Vector3.new(rng:NextNumber(-0.4, 0.4), 1.5, rng:NextNumber(-0.4, 0.4))), Color3.fromRGB(255, 240, 180), M.SmoothPlastic, Enum.PartType.Ball)
			k2.CanQuery = false
		end
	elseif kind == "burger" then
		core = P(m, Vector3.new(0.5, 1.8, 1.8), CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(220, 160, 80), M.SmoothPlastic, Enum.PartType.Cylinder)
		core.CanQuery = false
		local patty = P(m, Vector3.new(0.35, 1.9, 1.9), CFrame.new(pos + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(100, 60, 40), M.SmoothPlastic, Enum.PartType.Cylinder)
		patty.CanQuery = false
		local top = P(m, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pos + Vector3.new(0, 1.05, 0)), Color3.fromRGB(230, 170, 90), M.SmoothPlastic, Enum.PartType.Ball)
		top.Size = Vector3.new(1.8, 0.8, 1.8)
		top.CanQuery = false
	else
		core = P(m, Vector3.new(2, 0.6, 0.7), CFrame.new(pos + Vector3.new(0, 0.35, 0)), Color3.fromRGB(232, 179, 106), M.SmoothPlastic)
		core.CanQuery = false
		local s = vcyl(m, 2.4, 0.45, CFrame.new(pos + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, math.pi / 2, math.pi / 2), Color3.fromRGB(181, 69, 46), M.SmoothPlastic)
		s.CFrame = CFrame.new(pos + Vector3.new(0, 0.7, 0))
		s.Size = Vector3.new(2.4, 0.45, 0.45)
		s.CanQuery = false
	end
	local ring = vcyl(m, 0.1, 5, CFrame.new(pos + Vector3.new(0, 0.06, 0)), Color3.fromRGB(255, 244, 176), M.Neon)
	ring.Name = "Ring"
	ring.Transparency = 0.55
	ring.CanQuery = false
	ring.CastShadow = false
	m.PrimaryPart = core
	m.Parent = folders.Food
	return m
end

local function foodValue(player: Player, kind: string): number
	local f = Config.Food[kind] or Config.Food.crumb
	return f.base + math.floor(PS.attrN(player, "Income", 0) * f.secs)
end

-- Is there room for more street food? (shop food, coins and events don't count)
local function ambientRoom(): boolean
	local n = 0
	for _, m in folders.Food:GetChildren() do
		if Config.AMBIENT_FOOD[m:GetAttribute("Kind")] and not m:GetAttribute("Shop") then
			n += 1
		end
	end
	return n < Config.FoodCap.base + Config.FoodCap.perPlayer * #Players:GetPlayers()
end

local function playerNear(pos: Vector3, r: number): boolean
	for _, p in Players:GetPlayers() do
		local root = PS.getRoot(p)
		if root and (root.Position - pos).Magnitude < r then
			return true
		end
	end
	return false
end

-- Uneaten street food rots away (unless someone is right next to it).
local function rotFood()
	local t = os.clock()
	for _, m in folders.Food:GetChildren() do
		local born = m:GetAttribute("Born")
		if Config.AMBIENT_FOOD[m:GetAttribute("Kind")] and not m:GetAttribute("Shop") and typeof(born) == "number" and t - born > Config.FoodLife then
			local pp = m:IsA("Model") and m.PrimaryPart
			if not pp or not playerNear(pp.Position, 40) then
				m:Destroy()
			end
		end
	end
end

local function countFood(kind: string, near: Vector3?, radius: number?): number
	local n = 0
	for _, m in folders.Food:GetChildren() do
		if m:GetAttribute("Kind") == kind and m:IsA("Model") and m.PrimaryPart then
			if not near or (m.PrimaryPart.Position - near).Magnitude < (radius or 20) then
				n += 1
			end
		end
	end
	return n
end

local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Exclude
local function randomRoof(): Vector3?
	for _ = 1, 8 do
		local x = rng:NextNumber(-370, 370)
		local z = rng:NextNumber(-370, 370)
		local hit = workspace:Raycast(Vector3.new(x, 420, z), Vector3.new(0, -460, 0), roofParams)
		if hit and hit.Normal.Y > 0.9 and hit.Position.Y > 14 then
			local onPlot = false
			for _, pl in Layout.PLOTS do
				if math.abs(hit.Position.X - pl.X) < 30 and math.abs(hit.Position.Z - pl.Z) < 30 then
					onPlot = true
				end
			end
			if not onPlot then
				return hit.Position
			end
		end
	end
	return nil
end

local function randomCrumbPos(): Vector3
	if rng:NextNumber() < 0.45 then
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(14, 48)
		return Vector3.new(math.cos(a) * r, Layout.CURB + 0.4, math.sin(a) * r)
	end
	local bxs = { -160, 0, 160 }
	local p = Layout.sidewalk(bxs[rng:NextInteger(1, 3)], bxs[rng:NextInteger(1, 3)], rng:NextNumber(0, Layout.WALK_LEN))
	return p + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
end

------------------------------------------------------------------ pedestrians
local SKIN = { Color3.fromRGB(241, 199, 160), Color3.fromRGB(217, 162, 115), Color3.fromRGB(168, 112, 74), Color3.fromRGB(110, 68, 41), Color3.fromRGB(246, 214, 188) }
local SHIRT = { Color3.fromRGB(224, 90, 71), Color3.fromRGB(63, 127, 208), Color3.fromRGB(60, 163, 107), Color3.fromRGB(242, 178, 51), Color3.fromRGB(138, 92, 194), Color3.fromRGB(240, 240, 240), Color3.fromRGB(42, 155, 176) }
local HAIR = { Color3.fromRGB(43, 29, 20), Color3.fromRGB(90, 59, 34), Color3.fromRGB(216, 177, 90), Color3.fromRGB(27, 27, 27) }

type NPC = {
	id: number,
	model: Model,
	root: BasePart,
	kind: string,
	bx: number,
	bz: number,
	s: number,
	dir: number,
	sp: number,
	dog: BasePart?,
	hasDog: boolean,
	dogT: number,
	fall: number,
	run: number,
	splat: BasePart?,
	fixed: CFrame?,
	fallBase: CFrame?,
}
local npcs: { NPC } = {}

local function buildPerson(kind: string): (Model, BasePart, BasePart?)
	local m = Instance.new("Model")
	m.Name = kind == "suit" and "Businessman" or "Pedestrian"
	m:SetAttribute("NPC", true)
	m:SetAttribute("Kind", kind)
	local root = P(m, Vector3.new(1, 1, 1), CFrame.new(), Color3.new(), nil)
	root.Name = "Root"
	root.Transparency = 1
	root.CanQuery = false
	m.PrimaryPart = root
	local suit = kind == "suit"
	local granny = kind == "grandma"
	local pants = suit and Color3.fromRGB(42, 47, 56) or (granny and Color3.fromRGB(120, 112, 130) or Color3.fromRGB(59, 74, 107))
	local top = suit and Color3.fromRGB(54, 60, 72) or (granny and Color3.fromRGB(128, 70, 150) or SHIRT[rng:NextInteger(1, #SHIRT)])
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local parts = {}
	local function add(p: BasePart)
		p.CanCollide = true
		table.insert(parts, p)
	end
	add(vcyl(m, 3.4, 0.9, CFrame.new(-0.5, 1.7, 0), pants, M.Fabric))
	add(vcyl(m, 3.4, 0.9, CFrame.new(0.5, 1.7, 0), pants, M.Fabric))
	add(P(m, Vector3.new(2.3, 3, 1.3), CFrame.new(0, 4.9, 0), top, M.Fabric))
	add(P(m, Vector3.new(0.6, 2.6, 0.6), CFrame.new(-1.5, 5, 0), top, M.Fabric))
	add(P(m, Vector3.new(0.6, 2.6, 0.6), CFrame.new(1.5, 5, 0), top, M.Fabric))
	add(P(m, Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 7.3, 0), skin, M.SmoothPlastic, Enum.PartType.Ball))
	if suit then
		add(P(m, Vector3.new(0.35, 1.8, 0.1), CFrame.new(0, 5.1, -0.7), Color3.fromRGB(196, 48, 44)))
		add(P(m, Vector3.new(2.4, 0.9, 1.4), CFrame.new(0, 6.15, 0), Color3.fromRGB(235, 235, 235), M.Fabric))
		add(P(m, Vector3.new(0.4, 1.4, 1.8), CFrame.new(1.7, 3.2, 0), Color3.fromRGB(74, 51, 36), M.Leather))
		add(P(m, Vector3.new(1.7, 0.5, 1.7), CFrame.new(0, 8.1, 0.05), Color3.fromRGB(30, 30, 30), M.SmoothPlastic))
	else
		add(P(m, Vector3.new(1.7, 0.8, 1.7), CFrame.new(0, 7.9, 0.1), granny and Color3.fromRGB(235, 235, 240) or HAIR[rng:NextInteger(1, #HAIR)], M.SmoothPlastic))
	end
	local dog: BasePart? = nil
	if kind == "dog" then
		local d = P(m, Vector3.new(1.8, 0.55, 0.6), CFrame.new(-1.5, 6.4, -0.7), Color3.fromRGB(232, 179, 106), M.SmoothPlastic)
		local sausage = P(m, Vector3.new(2.2, 0.4, 0.4), CFrame.new(-1.5, 6.75, -0.7), Color3.fromRGB(181, 69, 46), M.SmoothPlastic, Enum.PartType.Cylinder)
		local w = Instance.new("WeldConstraint")
		w.Part0 = d
		w.Part1 = sausage
		w.Parent = d
		sausage.Anchored = false
		sausage.Massless = true
		d.Name = "HotDog"
		dog = d
		table.insert(parts, d)
	end
	return m, root, dog
end

local function addNPC(bx: number, bz: number, kind: string, fixed: CFrame?)
	local m, root, dog = buildPerson(kind)
	local n: NPC = {
		id = #npcs + 1,
		model = m,
		root = root,
		kind = kind,
		bx = bx,
		bz = bz,
		s = rng:NextNumber(0, Layout.WALK_LEN),
		dir = rng:NextNumber() < 0.5 and 1 or -1,
		sp = rng:NextNumber(4, 6.5),
		dog = dog,
		hasDog = dog ~= nil,
		dogT = 0,
		fall = 0,
		run = 0,
		splat = nil,
		fixed = fixed,
		fallBase = nil,
	}
	m:SetAttribute("HasDog", n.hasDog)
	m:SetAttribute("NpcId", n.id)
	m.Parent = folders.NPCs
	table.insert(npcs, n)
end

local function npcFromPart(inst: Instance): NPC?
	local m = inst:FindFirstAncestorOfClass("Model")
	while m and not m:GetAttribute("NPC") do
		m = m:FindFirstAncestorOfClass("Model")
	end
	if not m then
		return nil
	end
	return npcs[m:GetAttribute("NpcId") :: number]
end

local function dropDog(n: NPC)
	if not n.hasDog or not n.dog then
		return
	end
	n.hasDog = false
	n.model:SetAttribute("HasDog", false)
	n.dogT = 40
	for _, d in (n.dog :: BasePart):GetConnectedParts(true) do
		d.Transparency = 1
	end
	local p = n.root.Position
	spawnFood("hotdog", Vector3.new(p.X + rng:NextNumber(-2, 2), Layout.CURB, p.Z + rng:NextNumber(-2, 2)))
	Net.say("HEY! MY HOT DOG!", p + Vector3.new(0, 10, 0))
	n.run = 2
end

local function splatNPC(n: NPC, owner: Player)
	n.run = 4
	local lines = { "EWW!", "GROSS!", "MY SUIT!", "WHY ME?!", "NOT AGAIN!" }
	Net.say(lines[rng:NextInteger(1, #lines)], n.root.Position + Vector3.new(0, 10.5, 0))
	if not n.splat then
		local head = n.root.CFrame * CFrame.new(0, 8.2, 0)
		local s = P(n.model, Vector3.new(1.9, 0.5, 1.9), head, Color3.fromRGB(244, 244, 236), M.SmoothPlastic, Enum.PartType.Ball)
		s.Size = Vector3.new(1.4, 1.4, 1.4)
		n.splat = s
	end
	PS.track(owner, "drop", 1)
	local key = n.id .. ":" .. owner.UserId
	if n.kind == "suit" and (suitPaid[key] or 0) < os.clock() then
		suitPaid[key] = os.clock() + 20
		local v = foodValue(owner, "suit")
		PS.addCoins(owner, v)
		PS.say(owner, "+" .. v, Color3.fromRGB(255, 220, 90))
	end
end

------------------------------------------------------------------ cars
type Car = { model: Model, root: BasePart, road: number, alongX: boolean, lane: number, dir: number, pos: number, sp: number }
local cars: { Car } = {}

local function addCar(road: number, alongX: boolean, lane: number, dir: number)
	local taxi = rng:NextNumber() < 0.65
	local colors = { Color3.fromRGB(196, 48, 44), Color3.fromRGB(47, 95, 168), Color3.fromRGB(232, 232, 232), Color3.fromRGB(43, 43, 43) }
	local c = taxi and Color3.fromRGB(255, 204, 26) or colors[rng:NextInteger(1, #colors)]
	local m = Instance.new("Model")
	m.Name = taxi and "Taxi" or "Car"
	m:SetAttribute("Car", true)
	local root = P(m, Vector3.new(1, 1, 1), CFrame.new(), Color3.new())
	root.Transparency = 1
	root.CanQuery = false
	m.PrimaryPart = root
	local function add(p: BasePart)
		p.CanCollide = true
	end
	add(P(m, Vector3.new(4.6, 2.4, 10), CFrame.new(0, 2, 0), c, M.SmoothPlastic))
	add(P(m, Vector3.new(4.2, 2, 5.4), CFrame.new(0, 4.1, 0.4), c, M.SmoothPlastic))
	local glass = P(m, Vector3.new(4.25, 1.6, 5.2), CFrame.new(0, 4.1, 0.4), Color3.fromRGB(44, 62, 80), M.Glass)
	glass.Transparency = 0.2
	add(glass)
	for _, o in { Vector2.new(-2.2, -3.2), Vector2.new(2.2, -3.2), Vector2.new(-2.2, 3.2), Vector2.new(2.2, 3.2) } do
		local w = P(m, Vector3.new(0.8, 2, 2), CFrame.new(o.X, 1, o.Y), Color3.fromRGB(26, 26, 26), M.Rubber, Enum.PartType.Cylinder)
		add(w)
	end
	for _, x in { -1.5, 1.5 } do
		local hl = P(m, Vector3.new(0.9, 0.5, 0.1), CFrame.new(x, 2.4, -5.02), Color3.fromRGB(255, 250, 220), M.Neon)
		hl.CastShadow = false
	end
	if taxi then
		add(P(m, Vector3.new(1.8, 0.8, 0.9), CFrame.new(0, 5.5, 0.4), Color3.fromRGB(250, 250, 250), M.SmoothPlastic))
		local checker = P(m, Vector3.new(4.65, 0.4, 10.05), CFrame.new(0, 2.6, 0), Color3.fromRGB(26, 26, 26), M.SmoothPlastic)
		checker.CanQuery = false
	end
	m.Parent = folders.Traffic
	table.insert(cars, { model = m, root = root, road = road, alongX = alongX, lane = lane, dir = dir, pos = rng:NextNumber(-Layout.EDGE, Layout.EDGE), sp = rng:NextNumber(28, 44) })
end

------------------------------------------------------------------ cats
type Cat = { model: Model, home: Vector3, pos: Vector3, yaw: number, t: number, pounce: number, wt: Vector3 }
local cats: { Cat } = {}

local function addCat(pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "Cat"
	local root = P(m, Vector3.new(1, 1, 1), CFrame.new(), Color3.new())
	root.Transparency = 1
	root.CanQuery = false
	m.PrimaryPart = root
	local o = Color3.fromRGB(224, 138, 58)
	P(m, Vector3.new(1.8, 1.8, 3.6), CFrame.new(0, 1.6, 0), o, M.Fabric)
	P(m, Vector3.new(1.6, 1.5, 1.6), CFrame.new(0, 2.6, -2.2), o, M.Fabric)
	for _, s in { -1, 1 } do
		local ear = P(m, Vector3.new(0.5, 0.7, 0.4), CFrame.new(s * 0.5, 3.6, -2.2) * CFrame.Angles(0, 0, s * 0.3), o, M.Fabric)
		ear.CanQuery = false
		P(m, Vector3.new(0.25, 0.25, 0.1), CFrame.new(s * 0.4, 2.8, -3.02), Color3.fromRGB(45, 107, 45), M.Neon)
		for _, z in { -1.2, 1.2 } do
			P(m, Vector3.new(0.5, 1.2, 0.5), CFrame.new(s * 0.6, 0.6, z), o, M.Fabric)
		end
	end
	local tail = P(m, Vector3.new(0.4, 0.4, 2.8), CFrame.new(0, 2.8, 2.6) * CFrame.Angles(0.8, 0, 0), o, M.Fabric)
	tail.CanQuery = false
	m.Parent = folders.Cats
	table.insert(cats, { model = m, home = pos, pos = pos, yaw = 0, t = 0, pounce = 0, wt = pos })
end

------------------------------------------------------------------ air drops
type Drop = { part: BasePart, vel: Vector3, owner: Player }
local drops: { Drop } = {}
local splats: { BasePart } = {}
local dropParams = RaycastParams.new()
dropParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundSplat(pos: Vector3, big: boolean)
	local d = big and 3.2 or 2
	local s = vcyl(folders.Effects, 0.12, d, CFrame.new(pos + Vector3.new(0, 0.07, 0)), Color3.fromRGB(244, 244, 236), M.SmoothPlastic)
	s.CanQuery = false
	s.CastShadow = false
	table.insert(splats, s)
	if #splats > 150 then
		local oldest = table.remove(splats, 1)
		if oldest then
			oldest:Destroy()
		end
	end
end

local function onPoop(player: Player, vel: any)
	if typeof(vel) ~= "Vector3" then
		return
	end
	local root = PS.getRoot(player)
	if not root or (dropCd[player] or 0) > os.clock() then
		return
	end
	local b = bombState(player)
	if b.n <= 0 then
		return
	end
	if b.n >= bombMax(player) then
		b.at = os.clock() + Config.Bomb.regen
	end
	b.n -= 1
	player:SetAttribute("Bombs", b.n)
	dropCd[player] = os.clock() + Config.DropRepeat * 0.8
	if vel.Magnitude > 90 then
		vel = vel.Unit * 90
	end
	local big = false
	local part = P(folders.Effects, Vector3.one * (big and 1.1 or 0.75), CFrame.new(root.Position - Vector3.new(0, 1.4, 0)), Color3.fromRGB(244, 244, 236), M.SmoothPlastic, Enum.PartType.Ball)
	part.CanQuery = false
	table.insert(drops, { part = part, vel = vel, owner = player })
end

local function stepDrops(dt: number)
	for i = #drops, 1, -1 do
		local d = drops[i]
		d.vel += Vector3.new(0, -60 * dt, 0)
		local from = d.part.Position
		-- gentle homing: curve toward the nearest worthwhile target below the drop
		local targets: { Vector3 } = {}
		for _, pl in Players:GetPlayers() do
			if pl ~= d.owner then
				local r = PS.getRoot(pl)
				if r then
					local myPlot = PS.plotOf(d.owner)
					if PS.attrN(pl, "CarryCount", 0) > 0 or (myPlot and PS.inZone(myPlot, r.Position)) then
						table.insert(targets, r.Position)
					end
				end
			end
		end
		if Creatures then
			Creatures.targets(targets)
		end
		for _, n in npcs do
			if n.fall <= 0 then
				table.insert(targets, n.root.Position + Vector3.new(0, 7.5, 0))
			end
		end
		local best, bd = nil, Config.DropHoming
		for _, tp in targets do
			if tp.Y < from.Y + 1 then
				local hd = Vector3.new(tp.X - from.X, 0, tp.Z - from.Z).Magnitude
				if hd < bd then
					bd = hd
					best = tp
				end
			end
		end
		if best then
			local to = Vector3.new(best.X - from.X, 0, best.Z - from.Z)
			if to.Magnitude > 0.2 then
				local hs = math.max(16, Vector3.new(d.vel.X, 0, d.vel.Z).Magnitude)
				local want = to.Unit * hs
				local k = math.min(1, dt * 12)
				d.vel = Vector3.new(d.vel.X + (want.X - d.vel.X) * k, d.vel.Y, d.vel.Z + (want.Z - d.vel.Z) * k)
			end
		end
		local move = d.vel * dt
		local done = false
		-- splat a pedestrian if the drop passes close to their head (no pixel-perfect aiming needed)
		for _, n in npcs do
			if not done and n.fall <= 0 and (n.root.Position + Vector3.new(0, 7.5, 0) - from).Magnitude < Config.DropHitRadius then
				splatNPC(n, d.owner)
				done = true
			end
		end
		if Creatures and Creatures.dropHit(d.owner, from, WorldService.dropDamage(d.owner)) then
			done = true
		end
		local big = false
		-- other pigeons
		for _, pl in Players:GetPlayers() do
			if pl ~= d.owner then
				local r = PS.getRoot(pl)
				if not done and r and not PS.isSafe(pl) and (r.Position - from).Magnitude < Config.DropHitRadius then
					Net.say("SPLAT!", r.Position + Vector3.new(0, 3.5, 0), Color3.fromRGB(255, 255, 255))
					PS.hit(pl, "splat", nil, d.owner)
					done = true
					break
				end
			end
		end
		if not done then
			local hit = workspace:Raycast(from, move, dropParams)
			if hit then
				done = true
				local n = npcFromPart(hit.Instance)
				if hit.Instance.Name == "Padlock" and Raid then
					Raid.dropHit(d.owner)
				elseif n and n.fall <= 0 then
					splatNPC(n, d.owner)
				elseif hit.Instance:FindFirstAncestorOfClass("Model") and (hit.Instance:FindFirstAncestorOfClass("Model") :: Model):GetAttribute("Car") then
					Net.say("MY CAR!", hit.Position + Vector3.new(0, 3, 0))
				else
					if hit.Normal.Y > 0.5 then
						groundSplat(hit.Position, big)
					end
					if big then
						for _, n2 in npcs do
							local fp = n2.root.Position
							if Vector3.new(fp.X - hit.Position.X, 0, fp.Z - hit.Position.Z).Magnitude < 5 and n2.fall <= 0 then
								splatNPC(n2, d.owner)
							end
						end
					end
				end
			else
				d.part.Position = from + move
			end
		end
		if done or d.part.Position.Y < -20 then
			d.part:Destroy()
			table.remove(drops, i)
		end
	end
end

------------------------------------------------------------------ main loop
local acc = 0
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function grounded(root: BasePart): boolean
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -3.2, 0), groundParams)
	return hit ~= nil
end

local carCooldown: { [Player]: number } = {}

local function step(dt: number)
	local now = os.clock()
	local roots = {}
	for _, pl in Players:GetPlayers() do
		local r = PS.getRoot(pl)
		if r then
			roots[pl] = r
		end
	end
	-- pedestrians
	for _, n in npcs do
		if n.fall > 0 then
			n.fall -= dt
			local base = n.fallBase or n.root.CFrame
			local k = n.fall > 2.6 and (3 - n.fall) / 0.4 or (n.fall < 0.4 and n.fall / 0.4 or 1)
			local flat = CFrame.new(base.Position) * (base - base.Position) * CFrame.Angles(-math.rad(84) * k, 0, 0)
			n.model:PivotTo(flat)
			if n.fall <= 0 then
				n.model:PivotTo(CFrame.new(base.Position) * (base - base.Position))
			end
			continue
		end
		local cf: CFrame
		if n.fixed then
			cf = n.fixed
		else
			n.run = math.max(0, n.run - dt)
			n.s += n.dir * n.sp * (n.run > 0 and 2.6 or 1) * dt
			local a = Layout.sidewalk(n.bx, n.bz, n.s)
			local b = Layout.sidewalk(n.bx, n.bz, n.s + n.dir)
			local bob = math.abs(math.sin(now * n.sp * 1.6 + n.id)) * 0.25
			cf = CFrame.lookAt(a + Vector3.new(0, bob, 0), b + Vector3.new(0, bob, 0))
		end
		n.model:PivotTo(cf)
		if not n.hasDog and n.dog then
			n.dogT -= dt
			if n.dogT <= 0 then
				n.hasDog = true
				n.model:SetAttribute("HasDog", true)
				for _, d in (n.dog :: BasePart):GetConnectedParts(true) do
					d.Transparency = 0
				end
			end
		end
		-- pigeons interacting with this person
		for pl, r in roots do
			local rel = r.Position - n.root.Position
			local flat = Vector3.new(rel.X, 0, rel.Z).Magnitude
			if flat < 5 and rel.Y > 1 and rel.Y < 10 then
				local v = r.AssemblyLinearVelocity
				if v.Magnitude > 70 and v.Y < -12 then
					n.fall = 3
					n.fallBase = n.root.CFrame
					Net.say("OOF!", n.root.Position + Vector3.new(0, 9, 0))
					dropDog(n)
					PS.addCoins(pl, 10)
				elseif n.hasDog and rel.Y > 4 then
					dropDog(n)
				end
			end
		end
	end
	-- traffic
	for _, c in cars do
		c.pos += c.dir * c.sp * dt
		if c.pos > Layout.EDGE then
			c.pos -= Layout.EDGE * 2
		elseif c.pos < -Layout.EDGE then
			c.pos += Layout.EDGE * 2
		end
		local p, fwd
		if c.alongX then
			p = Vector3.new(c.pos, 0, c.road + c.lane)
			fwd = Vector3.new(c.dir, 0, 0)
		else
			p = Vector3.new(c.road + c.lane, 0, c.pos)
			fwd = Vector3.new(0, 0, c.dir)
		end
		local cf = CFrame.lookAt(p, p + fwd)
		c.model:PivotTo(cf)
		for pl, r in roots do
			local lp = cf:PointToObjectSpace(r.Position)
			if math.abs(lp.X) < 3.6 and math.abs(lp.Z) < 6.2 and lp.Y < 7 and (carCooldown[pl] or 0) < now then
				carCooldown[pl] = now + 1.2
				Net.say("HONK!", r.Position + Vector3.new(0, 4, 0))
				PS.hit(pl, "car", fwd)
			end
		end
	end
	-- cats
	for _, k in cats do
		local target: Player? = nil
		local best = math.huge
		for pl, r in roots do
			local notice = 36
			local d = Vector3.new(r.Position.X - k.pos.X, 0, r.Position.Z - k.pos.Z).Magnitude
			if d < notice and d < best and r.Position.Y < k.pos.Y + 4 and grounded(r) then
				best = d
				target = pl
			end
		end
		if k.pounce > 0 then
			k.pounce -= dt
			k.pos += Vector3.new(-math.sin(k.yaw), 0, -math.cos(k.yaw)) * 44 * dt
		elseif target and (k.pos - k.home).Magnitude < 110 then
			local r = roots[target]
			local to = Vector3.new(r.Position.X - k.pos.X, 0, r.Position.Z - k.pos.Z)
			k.yaw = math.atan2(-to.X, -to.Z)
			if best > 12 then
				k.pos += to.Unit * 12 * dt
			elseif rng:NextNumber() < dt * 2.2 then
				k.pounce = 0.4
				Net.say("!", k.pos + Vector3.new(0, 5, 0), Color3.fromRGB(255, 107, 61))
			end
		else
			k.t -= dt
			if k.t <= 0 then
				k.t = rng:NextNumber(2, 5)
				k.wt = k.home + Vector3.new(rng:NextNumber(-28, 28), 0, rng:NextNumber(-28, 28))
			end
			local to = Vector3.new(k.wt.X - k.pos.X, 0, k.wt.Z - k.pos.Z)
			if to.Magnitude > 1 then
				k.yaw = math.atan2(-to.X, -to.Z)
				k.pos += to.Unit * 5 * dt
			end
		end
		-- stay on the ground of its own block
		local probe = workspace:Raycast(k.pos + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), groundParams)
		if not probe or probe.Position.Y > Layout.CURB + 2 then
			k.pos = k.home
			k.pounce = 0
		else
			k.pos = Vector3.new(k.pos.X, probe.Position.Y, k.pos.Z)
		end
		k.model:PivotTo(CFrame.new(k.pos) * CFrame.Angles(0, k.yaw, 0))
		for pl, r in roots do
			if (r.Position - k.pos).Magnitude < 3.6 and not PS.isInvulnerable(pl) then
				Net.say("MEOW!", k.pos + Vector3.new(0, 5, 0))
				PS.hit(pl, "cat", Vector3.new(-math.sin(k.yaw), 0, -math.cos(k.yaw)))
			end
		end
	end
end

------------------------------------------------------------------ extra food sources
type Can = { model: Model, body: BasePart, lid: BasePart, home: CFrame, lidHome: CFrame, readyAt: number }
local cans: { [Model]: Can } = {}

local function addCan(pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "TrashCan"
	local body = vcyl(m, 3.6, 2.6, CFrame.new(pos + Vector3.new(0, 1.8, 0)), Color3.fromRGB(46, 110, 70), M.Metal)
	body.CanCollide = true
	local lid = vcyl(m, 0.4, 2.9, CFrame.new(pos + Vector3.new(0, 3.8, 0)), Color3.fromRGB(36, 90, 56), M.Metal)
	lid.CanQuery = false
	m.PrimaryPart = body
	m:SetAttribute("ReadyAt", 0)
	m.Parent = folders.TrashCans
	cans[m] = { model = m, body = body, lid = lid, home = body.CFrame, lidHome = lid.CFrame, readyAt = 0 }
end

function WorldService.trash(player: Player, m: Model)
	local c = cans[m]
	local root = PS.getRoot(player)
	if not c or not root then
		return
	end
	local t = workspace:GetServerTimeNow()
	if t < c.readyAt or (root.Position - c.body.Position).Magnitude > Config.InteractRange + 4 then
		return
	end
	c.readyAt = t + Config.TrashCooldown
	m:SetAttribute("ReadyAt", c.readyAt)
	local base = c.home.Position - Vector3.new(0, 1.8, 0)
	local away = Vector3.new(root.Position.X - base.X, 0, root.Position.Z - base.Z)
	local dir = if away.Magnitude > 0.1 then -away.Unit else Vector3.new(1, 0, 0)
	local centre = base + Vector3.new(0, 1.3, 0) + dir * 1.8
	c.body.CFrame = CFrame.lookAt(centre, centre + dir) * CFrame.Angles(0, math.pi / 2, 0)
	c.lid.CFrame = CFrame.new(base + dir * 4.6 + Vector3.new(0, 0.3, 0))
	Net.say("CRASH!", base + Vector3.new(0, 5, 0))
	for i = 1, 5 do
		local a = math.atan2(dir.Z, dir.X) + rng:NextNumber(-0.9, 0.9)
		local r = rng:NextNumber(3, 7)
		spawnFood(i <= 3 and "fries" or "crumb", base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
	end
	task.delay(Config.TrashCooldown, function()
		c.body.CFrame = c.home
		c.lid.CFrame = c.lidHome
	end)
end

-- Eat a food model (pickup, fruit, bug...): combo bonus, coins, respawn crumbs.
-- Crumb Magnet skill: eat every piece of street food (not shop food or coins) around you.
function WorldService.vacuum(player: Player, pos: Vector3, radius: number)
	for _, m in folders.Food:GetChildren() do
		local pp = m:IsA("Model") and m.PrimaryPart
		if pp and Config.AMBIENT_FOOD[m:GetAttribute("Kind")] and not m:GetAttribute("Shop") and (pp.Position - pos).Magnitude < radius then
			WorldService.consume(player, m :: Model)
		end
	end
end

function WorldService.consume(player: Player, m: Model)
	if m.Parent ~= folders.Food then
		return
	end
	local kind = m:GetAttribute("Kind")
	if typeof(kind) ~= "string" then
		kind = "crumb"
	end
	local coinValue = m:GetAttribute("Value")
	m:Destroy()
	local c = combos[player]
	local t = os.clock()
	if c and t - c.at < Config.ComboWindow then
		c.n += 1
		c.at = t
	else
		c = { n = 1, at = t }
		combos[player] = c
	end
	local mult = 1 + Config.ComboStep * math.min(c.n - 1, Config.ComboMax)
	local v = math.floor(foodValue(player, kind :: string) * mult * PS.talentMult(player, "greed"))
	if kind == "coin" then
		v = if typeof(coinValue) == "number" then coinValue else 1
	elseif Config.Bugs[kind] or kind == "goldbeetle" then
		PS.addXP(player, Config.XP.bug)
	end
	player:SetAttribute("Combo", c.n)
	player:SetAttribute("ComboAt", workspace:GetServerTimeNow())
	PS.addCoins(player, v)
	PS.track(player, if Config.Bugs[kind] or kind == "goldbeetle" then "bug" else "eat", 1)
	PS.say(player, "+" .. v, if kind == "goldbeetle" then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(255, 220, 90))
	if kind == "crumb" then
		task.delay(Config.CrumbRespawn, function()
			if ambientRoom() then
				spawnFood("crumb", randomCrumbPos())
			end
		end)
	end
end

function WorldService.randomRoof(): Vector3?
	return randomRoof()
end

function WorldService.foodFolder(): Folder
	return folders.Food
end

-- Coins knocked out of a pigeon: scatter them on whatever is below.
function WorldService.scatterCoins(pos: Vector3, total: number)
	if total <= 0 then
		return
	end
	local n = math.clamp(math.ceil(total / 25), 3, 8)
	local each = math.max(1, math.floor(total / n))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folders.Food, folders.Effects, folders.NPCs, folders.Traffic, folders.Cats }
	for _ = 1, n do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(2, 7)
		local from = pos + Vector3.new(math.cos(a) * r, 2, math.sin(a) * r)
		local hit = workspace:Raycast(from, Vector3.new(0, -500, 0), params)
		local spot = if hit then hit.Position else Vector3.new(from.X, Layout.CURB, from.Z)
		local c = spawnFood("coin", spot)
		c:SetAttribute("Value", each)
		task.delay(Config.CoinLifetime, function()
			if c.Parent then
				c:Destroy()
			end
		end)
	end
end

-- Wing gust knocks pedestrians over.
function WorldService.knockNPCs(pos: Vector3, radius: number)
	for _, n in npcs do
		if n.fall <= 0 and not n.fixed and (n.root.Position - pos).Magnitude < radius then
			n.fall = 3
			n.fallBase = n.root.CFrame
			Net.say("WHOA!", n.root.Position + Vector3.new(0, 9, 0))
			dropDog(n)
		end
	end
end

-- Used by events (bread rain, wedding rice).
function WorldService.dropFood(kind: string, pos: Vector3, shop: boolean?): Model
	local m = spawnFood(kind, pos)
	if shop then
		m:SetAttribute("Shop", true)
	end
	return m
end

function WorldService.randomFoodSpot(): Vector3
	if rng:NextNumber() < 0.25 then
		local roof = randomRoof()
		if roof then
			return roof
		end
	end
	return randomCrumbPos()
end

function WorldService.isTrash(m: Instance): boolean
	return m:IsA("Model") and cans[m] ~= nil
end

type Feeder = { model: Model, pos: Vector3, look: Vector3, t: number }
local feeders: { Feeder } = {}

local function addFeeder(pos: Vector3, look: Vector3)
	addNPC(0, 0, "grandma", CFrame.lookAt(pos, pos + look))
	table.insert(feeders, { model = npcs[#npcs].model, pos = pos, look = look, t = rng:NextNumber(2, 6) })
end

local function stepFeeders(dt: number)
	for _, f in feeders do
		f.t -= dt
		if f.t <= 0 then
			f.t = rng:NextNumber(12, 20)
			-- grandmas only feed when a pigeon is around to see it
			if countFood("crumb", f.pos, 16) < 5 and playerNear(f.pos, 80) and ambientRoom() then
				for _ = 1, 3 do
					local side = Vector3.new(f.look.Z, 0, -f.look.X)
					spawnFood("crumb", f.pos + f.look * rng:NextNumber(4, 10) + side * rng:NextNumber(-5, 5))
				end
				if rng:NextNumber() < 0.35 then
					Net.say("Here, birdies!", f.pos + Vector3.new(0, 10, 0), Color3.fromRGB(255, 240, 200))
				end
			end
		end
	end
end

local extraT = 0
local function stepExtraFood(dt: number)
	stepFeeders(dt)
	extraT += dt
	if extraT < 10 then
		return
	end
	extraT = 0
	rotFood()
	if not ambientRoom() then
		return
	end
	-- rooftop pizza: rewards exploring high places
	if countFood("pizza") < Config.MaxPizza then
		local roof = randomRoof()
		if roof then
			spawnFood("pizza", roof)
		end
	end
	-- the hot dog vendor drops a sausage now and then
	if rng:NextNumber() < 0.25 and countFood("hotdog", Layout.CART, 14) < 2 then
		spawnFood("hotdog", Layout.CART + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-7, -4)))
		Net.say("Oops!", Layout.CART + Vector3.new(0, 10, -4))
	end
end

function WorldService.start(playerService: any, raidService: any, creatureService: any)
	PS = playerService
	Raid = raidService
	Creatures = creatureService
	folder("Food")
	folder("NPCs")
	folder("Traffic")
	folder("Cats")
	folder("Effects")
	folder("TrashCans")
	dropParams.FilterDescendantsInstances = { folders.Effects, folders.Food }
	groundParams.FilterDescendantsInstances = { folders.Effects, folders.Food, folders.NPCs, folders.Cats, folders.Traffic }

	for _ = 1, 25 do
		spawnFood("crumb", randomCrumbPos())
	end
	roofParams.FilterDescendantsInstances = { folders.Effects, folders.Food, folders.NPCs, folders.Cats, folders.Traffic, folders.TrashCans }
	for _, bx in { -160, 0, 160 } do
		for _, bz in { -160, 0, 160 } do
			addCan(Vector3.new(bx + 40, Layout.CURB, bz - 59))
			addCan(Vector3.new(bx - 40, Layout.CURB, bz + 59))
		end
	end
	addFeeder(Vector3.new(19, Layout.CURB + 0.4, -15), Vector3.new(0, 0, -1))
	addFeeder(Vector3.new(-19, Layout.CURB + 0.4, 15), Vector3.new(0, 0, 1))
	for _, bx in Layout.BL do
		for _, bz in Layout.BL do
			local near = math.sqrt(bx * bx + bz * bz) < 260
			local count = near and (Layout.isPark(bx, bz) and 6 or 4) or 1
			for _ = 1, count do
				local r = rng:NextNumber()
				addNPC(bx, bz, r < 0.34 and "suit" or (r < 0.62 and "dog" or "walker"), nil)
			end
		end
	end
	local c = Layout.CART
	addNPC(0, 0, "walker", CFrame.lookAt(c + Vector3.new(0, 0, -4), c + Vector3.new(0, 0, -10)))
	for _, r in Layout.ROADS do
		addCar(r, true, 8, 1)
		addCar(r, true, -8, -1)
		if rng:NextNumber() < 0.6 then
			addCar(r, false, 8, 1)
		end
		if rng:NextNumber() < 0.6 then
			addCar(r, false, -8, -1)
		end
	end
	addCat(Vector3.new(-26, Layout.CURB + 0.4, -26))
	addCat(Vector3.new(160, Layout.CURB, 56))
	addCat(Vector3.new(-160, Layout.CURB, -56))

	local eatRemote = Net.Remotes:WaitForChild("Eat") :: RemoteEvent
	local poopRemote = Net.Remotes:WaitForChild("Poop") :: RemoteEvent
	eatRemote.OnServerEvent:Connect(function(player: Player, m: any)
		if typeof(m) ~= "Instance" or m.Parent ~= folders.Food or not m:IsA("Model") then
			return
		end
		local root = PS.getRoot(player)
		local core = m.PrimaryPart
		if not root or not core then
			return
		end
		-- generous range: the server sees the pigeon a little behind where the client is
		if (root.Position - core.Position).Magnitude > 16 then
			return
		end
		WorldService.consume(player, m)
	end)
	poopRemote.OnServerEvent:Connect(onPoop)

	RunService.Heartbeat:Connect(function(dt)
		stepDrops(dt)
		stepExtraFood(dt)
		acc += dt
		if acc >= 1 / 30 then
			step(acc)
			acc = 0
		end
	end)
end

return WorldService
