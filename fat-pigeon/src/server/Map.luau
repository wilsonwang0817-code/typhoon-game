-- Builds the little city and every edible thing in it. Each edible is a Model with a PrimaryPart
-- standing on the ground at its spot; Main keeps them in a list and removes / regrows them.
local Map = {}

local M = Enum.Material
local rng = Random.new(20261207)
local HALF = 250
local BLOCK = 110
local CENTERS = { -160, 0, 160 }

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- vertical cylinder (Roblox cylinders run along X)
local function cyl(parent: Instance, h: number, d: number, pos: Vector3, color: Color3, mat: Enum.Material?): Part
	return P(parent, Vector3.new(h, d, d), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
end

------------------------------------------------------------------ edible models (built at the origin, ground = y 0)
local BUILD: { [string]: (Model) -> () } = {
	crumb = function(m)
		P(m, Vector3.new(0.5, 0.3, 0.4), CFrame.new(0, 0.15, 0), Color3.fromRGB(225, 180, 110), M.SmoothPlastic)
	end,
	fries = function(m)
		P(m, Vector3.new(0.8, 0.7, 0.5), CFrame.new(0, 0.35, 0), Color3.fromRGB(220, 40, 40))
		for i = -1, 1 do
			P(m, Vector3.new(0.12, 0.6, 0.12), CFrame.new(i * 0.22, 0.85, 0), Color3.fromRGB(255, 210, 70))
		end
	end,
	pizza = function(m)
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = Vector3.new(0.15, 1.6, 1.4)
		w.CFrame = CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.pi / 2)
		w.Color = Color3.fromRGB(250, 200, 80)
		w.Parent = m
		for _, o in { Vector3.new(0.1, 0.18, -0.2), Vector3.new(-0.2, 0.18, 0.3), Vector3.new(0.25, 0.18, 0.35) } do
			P(m, Vector3.new(0.3, 0.05, 0.3), CFrame.new(o), Color3.fromRGB(200, 50, 40), M.SmoothPlastic, Enum.PartType.Cylinder)
		end
	end,
	can = function(m)
		cyl(m, 2.2, 1.6, Vector3.new(0, 1.1, 0), Color3.fromRGB(70, 110, 80), M.Metal)
		cyl(m, 0.3, 1.8, Vector3.new(0, 2.3, 0), Color3.fromRGB(50, 80, 60), M.Metal)
	end,
	hydrant = function(m)
		cyl(m, 1.8, 1.0, Vector3.new(0, 0.9, 0), Color3.fromRGB(220, 40, 30), M.Metal)
		P(m, Vector3.new(1.2, 0.6, 1.2), CFrame.new(0, 1.9, 0), Color3.fromRGB(220, 40, 30), M.Metal, Enum.PartType.Ball)
		P(m, Vector3.new(1.6, 0.35, 0.35), CFrame.new(0, 1.2, 0), Color3.fromRGB(240, 200, 60), M.Metal)
	end,
	bench = function(m)
		P(m, Vector3.new(4.5, 0.3, 1.4), CFrame.new(0, 1.3, 0), Color3.fromRGB(150, 100, 60), M.Wood)
		P(m, Vector3.new(4.5, 1.2, 0.3), CFrame.new(0, 2.0, 0.6), Color3.fromRGB(150, 100, 60), M.Wood)
		for _, x in { -1.9, 1.9 } do
			P(m, Vector3.new(0.3, 1.3, 1.2), CFrame.new(x, 0.65, 0), Color3.fromRGB(50, 50, 55), M.Metal)
		end
	end,
	tree = function(m)
		cyl(m, 4, 1.1, Vector3.new(0, 2, 0), Color3.fromRGB(110, 80, 55), M.Wood)
		P(m, Vector3.new(5.5, 5, 5.5), CFrame.new(0, 6, 0), Color3.fromRGB(70, 150 + rng:NextInteger(-20, 20), 70), M.LeafyGrass, Enum.PartType.Ball)
		P(m, Vector3.new(3.5, 3.5, 3.5), CFrame.new(1.2, 7.8, 0.5), Color3.fromRGB(80, 165, 80), M.LeafyGrass, Enum.PartType.Ball)
	end,
	car = function(m)
		local colors = { Color3.fromRGB(255, 204, 26), Color3.fromRGB(200, 50, 45), Color3.fromRGB(50, 100, 180), Color3.fromRGB(235, 235, 235), Color3.fromRGB(40, 40, 45) }
		local c = colors[rng:NextInteger(1, #colors)]
		P(m, Vector3.new(4.4, 1.8, 9), CFrame.new(0, 1.6, 0), c, M.SmoothPlastic)
		P(m, Vector3.new(4.0, 1.6, 5), CFrame.new(0, 3.3, 0.3), c, M.SmoothPlastic)
		local g = P(m, Vector3.new(4.05, 1.2, 4.8), CFrame.new(0, 3.3, 0.3), Color3.fromRGB(40, 60, 80), M.Glass)
		g.Transparency = 0.2
		for _, o in { Vector2.new(-2.1, -3), Vector2.new(2.1, -3), Vector2.new(-2.1, 3), Vector2.new(2.1, 3) } do
			P(m, Vector3.new(0.7, 1.8, 1.8), CFrame.new(o.X, 0.9, o.Y), Color3.fromRGB(25, 25, 25), M.Rubber, Enum.PartType.Cylinder)
		end
	end,
	bus = function(m)
		P(m, Vector3.new(5.5, 5.5, 22), CFrame.new(0, 3.6, 0), Color3.fromRGB(250, 190, 30), M.SmoothPlastic)
		for _, x in { -2.78, 2.78 } do
			local g = P(m, Vector3.new(0.1, 1.8, 18), CFrame.new(x, 4.6, -0.5), Color3.fromRGB(40, 60, 80), M.Glass)
			g.Transparency = 0.2
		end
		for _, z in { -7, 7 } do
			for _, x in { -2.6, 2.6 } do
				P(m, Vector3.new(0.8, 2, 2), CFrame.new(x, 1, z), Color3.fromRGB(25, 25, 25), M.Rubber, Enum.PartType.Cylinder)
			end
		end
	end,
	building = function(m)
		local h = rng:NextNumber(30, 70)
		local tints = { Color3.fromRGB(190, 120, 90), Color3.fromRGB(200, 190, 170), Color3.fromRGB(120, 140, 160), Color3.fromRGB(170, 90, 80), Color3.fromRGB(220, 210, 190) }
		local c = tints[rng:NextInteger(1, #tints)]
		P(m, Vector3.new(36, h, 36), CFrame.new(0, h / 2, 0), c, M.Brick)
		P(m, Vector3.new(37, 1.5, 37), CFrame.new(0, h + 0.75, 0), c:Lerp(Color3.new(0, 0, 0), 0.3), M.Concrete)
		-- window rows
		for y = 8, h - 6, 8 do
			for _, f in { { Vector3.new(0, 0, -18.1), Vector3.new(30, 3, 0.2) }, { Vector3.new(0, 0, 18.1), Vector3.new(30, 3, 0.2) }, { Vector3.new(-18.1, 0, 0), Vector3.new(0.2, 3, 30) }, { Vector3.new(18.1, 0, 0), Vector3.new(0.2, 3, 30) } } do
				local w = P(m, f[2], CFrame.new(f[1] + Vector3.new(0, y, 0)), Color3.fromRGB(150, 200, 230), M.Glass)
				w.Reflectance = 0.2
			end
		end
		-- a water tower on some roofs
		if rng:NextNumber() < 0.5 then
			cyl(m, 5, 5, Vector3.new(6, h + 5, 6), Color3.fromRGB(130, 90, 60), M.WoodPlanks)
		end
	end,
}

local function makeEdible(folder: Instance, key: string, pos: Vector3, yaw: number): Model
	local m = Instance.new("Model")
	m.Name = key
	BUILD[key](m)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.Transparency = 1
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = CFrame.new()
	root.Parent = m
	m.PrimaryPart = root
	-- small things don't block you; big things are obstacles until you can eat them
	local solid = key == "bench" or key == "tree" or key == "car" or key == "bus" or key == "building" or key == "can" or key == "hydrant"
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = solid and d ~= root
			d.CanTouch = false
		end
	end
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
	m.Parent = folder
	return m
end

------------------------------------------------------------------ the city
export type Spot = { key: string, model: Model, pos: Vector3 }

function Map.build(): { Spot }
	local world = Instance.new("Folder")
	world.Name = "City"
	world.Parent = workspace
	local edibles = Instance.new("Folder")
	edibles.Name = "Edibles"
	edibles.Parent = workspace
	local spots: { Spot } = {}
	local function add(key: string, pos: Vector3, yaw: number?)
		table.insert(spots, { key = key, model = makeEdible(edibles, key, pos, yaw or rng:NextNumber(0, math.pi * 2)), pos = pos })
	end

	-- asphalt everywhere + edge walls
	P(world, Vector3.new(HALF * 2 + 40, 1, HALF * 2 + 40), CFrame.new(0, -0.5, 0), Color3.fromRGB(70, 72, 78), M.Asphalt)
	for _, s in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local size = if s[1] ~= 0 then Vector3.new(4, 400, HALF * 2 + 8) else Vector3.new(HALF * 2 + 8, 400, 4)
		local wall = P(world, size, CFrame.new(s[1] * (HALF + 2), 200, s[2] * (HALF + 2)), Color3.fromRGB(150, 200, 255), M.ForceField)
		wall.Transparency = 0.7
		local fence = P(world, Vector3.new(size.X, 3, size.Z), CFrame.new(s[1] * (HALF + 2), 1.5, s[2] * (HALF + 2)), Color3.fromRGB(240, 200, 60), M.SmoothPlastic)
		fence.CanCollide = true
	end
	-- lane markings
	for _, r in { -80, 80 } do
		for t = -HALF + 6, HALF - 6, 14 do
			if math.abs(t - 80) > 28 and math.abs(t + 80) > 28 then
				P(world, Vector3.new(0.6, 0.05, 6), CFrame.new(r, 0.03, t), Color3.fromRGB(245, 210, 60)).CanCollide = false
				P(world, Vector3.new(6, 0.05, 0.6), CFrame.new(t, 0.03, r), Color3.fromRGB(245, 210, 60)).CanCollide = false
			end
		end
	end

	local buildings: { Vector3 } = {}
	for _, bx in CENTERS do
		for _, bz in CENTERS do
			local park = bx == 0 and bz == 0
			-- sidewalk / park slab
			P(world, Vector3.new(BLOCK, 0.4, BLOCK), CFrame.new(bx, 0.2, bz), if park then Color3.fromRGB(90, 160, 75) else Color3.fromRGB(200, 196, 188), if park then M.Grass else M.Concrete)
			if park then
				-- pond-ish fountain and lots of trees and crumbs: the starting area
				cyl(world, 1.2, 22, Vector3.new(0, 0.9, 0), Color3.fromRGB(200, 200, 205), M.Concrete)
				cyl(world, 0.2, 19, Vector3.new(0, 1.45, 0), Color3.fromRGB(80, 160, 220), M.Glass).Transparency = 0.2
				for _ = 1, 10 do
					local a = rng:NextNumber(0, math.pi * 2)
					local r = rng:NextNumber(22, 48)
					add("tree", Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r))
				end
				for i = 1, 6 do
					local a = i / 6 * math.pi * 2
					add("bench", Vector3.new(math.cos(a) * 17, 0.4, math.sin(a) * 17), -a + math.pi / 2)
				end
				for _ = 1, 70 do
					local a = rng:NextNumber(0, math.pi * 2)
					local r = rng:NextNumber(13, 52)
					add("crumb", Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r))
				end
				for _ = 1, 12 do
					add("fries", Vector3.new(rng:NextNumber(-50, 50), 0.4, rng:NextNumber(-50, 50)))
				end
			else
				for _, ox in { -27, 27 } do
					for _, oz in { -27, 27 } do
						local p = Vector3.new(bx + ox, 0.4, bz + oz)
						add("building", p, 0)
						table.insert(buildings, p)
					end
				end
			end
			-- sidewalk ring props
			local ring = BLOCK / 2 - 3
			local kinds = { "tree", "can", "bench", "hydrant", "tree", "can" }
			local k = 0
			for t = -ring + 6, ring - 6, 17 do
				for _, side in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
					k += 1
					local pos = if side[1] == 0 then Vector3.new(bx + t, 0.4, bz + side[2] * ring) else Vector3.new(bx + side[1] * ring, 0.4, bz + t)
					local yaw = if side[1] == 0 then 0 else math.pi / 2
					add(kinds[k % #kinds + 1], pos, yaw)
				end
			end
		end
	end

	-- parked cars and buses on the streets
	for _, r in { -80, 80, -230, 230 } do
		for t = -220, 220, 30 do
			local nearCross = math.abs(math.abs(t) - 80) < 26
			if not nearCross then
				local lane = if math.abs(r) == 230 then 0 else 18
				add("car", Vector3.new(r + lane, 0, t), 0)
				add("car", Vector3.new(t, 0, r - lane), math.pi / 2)
			end
		end
	end
	for _, r in { -80, 80 } do
		add("bus", Vector3.new(r - 8, 0, -160), 0)
		add("bus", Vector3.new(r - 8, 0, 160), 0)
		add("bus", Vector3.new(160, 0, r + 8), math.pi / 2)
		add("bus", Vector3.new(-160, 0, r + 8), math.pi / 2)
	end

	-- food all over the streets and sidewalks (never inside a building)
	local function free(p: Vector3): boolean
		for _, b in buildings do
			if math.abs(p.X - b.X) < 21 and math.abs(p.Z - b.Z) < 21 then
				return false
			end
		end
		return true
	end
	local function scatter(key: string, n: number)
		local placed = 0
		while placed < n do
			local p = Vector3.new(rng:NextNumber(-HALF + 5, HALF - 5), 0, rng:NextNumber(-HALF + 5, HALF - 5))
			-- sit on the sidewalk slab when on a block, on the asphalt otherwise
			local bx = CENTERS[math.clamp(math.floor((p.X + 240) / 160) + 1, 1, 3)]
			local bz = CENTERS[math.clamp(math.floor((p.Z + 240) / 160) + 1, 1, 3)]
			if math.abs(p.X - bx) < BLOCK / 2 and math.abs(p.Z - bz) < BLOCK / 2 then
				p = Vector3.new(p.X, 0.4, p.Z)
			end
			if free(p) then
				add(key, p)
				placed += 1
			end
		end
	end
	scatter("crumb", 230)
	scatter("fries", 80)
	scatter("pizza", 60)
	return spots
end

return Map
