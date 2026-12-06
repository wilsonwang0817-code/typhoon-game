-- Geometry for the enterable buildings (Config.Buildings): a hollow ground floor with a door facing
-- the street, an interior themed per shop, and a solid tower on top for the skyline.
-- Points of interest are tagged with attributes so BuildingService can find them at runtime:
--   FoodSpot (Part)      where shop food respawns
--   Use = "cage" | "mutator" | "study"  (Model, E to use)
--   TrainingBag (Part)   peck for XP
--   GoldPile / EggPedestal (Part)
--   Laser (Part)         moving security laser
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))

local BuildingShells = {}
local M = Enum.Material

local NAMES = {
	pizza = "PIZZA PALACE",
	burger = "BIG BUN BURGERS",
	mart = "SUPERMART",
	donut = "DONUT PRECINCT",
	bank = "FIRST CRUMB BANK",
	museum = "MUSEUM OF PIGEON HISTORY",
	petshop = "PAWS & CLAWS PETS",
	gym = "IRON FEATHER GYM",
	lab = "MUTATION LAB",
	library = "QUIET LIBRARY",
	cinema = "POP CINEMA",
	subway = "SUBWAY",
}
BuildingShells.NAMES = NAMES

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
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

local function sign(part: Part, face: Enum.NormalId, text: string, fg: Color3, bg: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.CanvasSize = Vector2.new(800, 160)
	g.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = bg
	l.TextColor3 = fg
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.Parent = g
	g.Parent = part
end

function BuildingShells.build(parent: Instance, def: any, outX: number, outZ: number, towerH: number): Model
	local S = Config.BuildingSize
	local c = Vector3.new(def.pos.X, Layout.CURB, def.pos.Z)
	-- door faces the street along X; local -Z points out of the door
	local doorDir = Vector3.new(if outX ~= 0 then outX else 1, 0, 0)
	local bcf = CFrame.lookAt(c, c + doorDir)
	local function at(x: number, y: number, z: number): CFrame
		return bcf * CFrame.new(x, y, z)
	end
	local m = Instance.new("Model")
	m.Name = "Shop_" .. def.key
	m:SetAttribute("Shop", def.key)
	m:SetAttribute("Center", c)
	m:SetAttribute("Door", doorDir)
	local hx, hz, h = S.X / 2, S.Z / 2, S.Y
	local wallC = def.color:Lerp(Color3.fromRGB(230, 225, 215), 0.55)
	local floor = P(m, Vector3.new(S.X, 0.2, S.Z), at(0, 0.1, 0), Color3.fromRGB(215, 210, 200), M.Marble)
	floor.Name = "Floor"
	-- walls (back, sides, front with a door gap)
	P(m, Vector3.new(S.X + 2, h, 1), at(0, h / 2, hz + 0.5), wallC, M.Brick)
	P(m, Vector3.new(1, h, S.Z), at(-hx - 0.5, h / 2, 0), wallC, M.Brick)
	P(m, Vector3.new(1, h, S.Z), at(hx + 0.5, h / 2, 0), wallC, M.Brick)
	-- a wide, tall doorway so pigeons can fly in without scraping the frame
	local door = 26
	local doorH = 17
	local side = (S.X - door) / 2
	P(m, Vector3.new(side, h, 1), at(-(door / 2 + side / 2), h / 2, -hz - 0.5), def.color, M.SmoothPlastic)
	P(m, Vector3.new(side, h, 1), at(door / 2 + side / 2, h / 2, -hz - 0.5), def.color, M.SmoothPlastic)
	P(m, Vector3.new(door, h - doorH, 1), at(0, doorH + (h - doorH) / 2, -hz - 0.5), def.color, M.SmoothPlastic)
	-- ceiling + lights
	P(m, Vector3.new(S.X + 2, 1, S.Z + 2), at(0, h + 0.5, 0), wallC:Lerp(Color3.new(0, 0, 0), 0.2), M.Concrete)
	for _, lx in { -13, 13 } do
		for _, lz in { -11, 11 } do
			local lamp = P(m, Vector3.new(4, 0.3, 4), at(lx, h - 0.2, lz), Color3.fromRGB(255, 250, 230), M.Neon)
			local light = Instance.new("PointLight")
			light.Range = 30
			light.Brightness = 0.9
			light.Shadows = false
			light.Parent = lamp
		end
	end
	-- awning + sign over the door
	local aw = P(m, Vector3.new(door + 6, 0.4, 4), at(0, doorH + 0.6, -hz - 2.5), def.color, M.Fabric)
	aw.CanCollide = false
	local board = P(m, Vector3.new(S.X - 4, 4, 0.6), at(0, h - 2.2, -hz - 1.3), def.color, M.SmoothPlastic)
	sign(board, Enum.NormalId.Front, NAMES[def.key] or string.upper(def.key), Color3.fromRGB(255, 255, 255), def.color)
	-- tower above (solid, just for the skyline)
	if towerH > 2 then
		local tw = P(m, Vector3.new(S.X + 2, towerH, S.Z + 2), at(0, h + 1 + towerH / 2, 0), wallC:Lerp(Color3.fromRGB(120, 125, 135), 0.3), M.Concrete)
		tw.Name = "Tower"
		for i = 1, math.floor(towerH / 8) do
			local win = P(m, Vector3.new(S.X - 6, 3, 0.2), at(0, h + 1 + i * 8 - 4, -hz - 1.1), Color3.fromRGB(150, 190, 220), M.Glass)
			win.CanCollide = false
		end
	end

	-- the interior layout below was drawn for a 40x40 room; spread it to the real size
	local kx, kz = S.X / 40, S.Z / 40
	local function ai(x: number, y: number, z: number): CFrame
		return at(x * kx, y, z * kz)
	end
	local function foodSpot(x: number, y: number, z: number)
		local sp = P(m, Vector3.new(1, 0.2, 1), ai(x, y, z), Color3.new(), M.SmoothPlastic)
		sp.Name = "FoodSpot"
		sp.Transparency = 1
		sp.CanCollide = false
		sp.CanQuery = false
	end
	local function counter(x: number, z: number, w: number, d: number, col: Color3)
		P(m, Vector3.new(w, 3.5, d), ai(x, 1.75, z), col, M.Wood)
		P(m, Vector3.new(w + 0.4, 0.3, d + 0.4), ai(x, 3.65, z), Color3.fromRGB(235, 235, 230), M.Marble)
	end
	local function use(kind: string, x: number, z: number, build: (Model) -> ())
		local um = Instance.new("Model")
		um.Name = "Use_" .. kind
		um:SetAttribute("Use", kind)
		um:SetAttribute("Ready", true)
		-- parts are built around the origin (y = height above the floor), then moved into place
		build(um)
		um.PrimaryPart = um:FindFirstChildWhichIsA("BasePart")
		um.WorldPivot = CFrame.new()
		um:PivotTo(ai(x, 0, z))
		um.Parent = m
		return um
	end
	local function laser(i: number, n: number)
		local lz = -8 + (i - 1) * (16 / math.max(1, n - 1))
		local l = P(m, Vector3.new(S.X - 1, 0.25, 0.25), ai(0, 2.5, lz), Color3.fromRGB(255, 40, 40), M.Neon)
		l.Name = "Laser"
		l.CanCollide = false
		l.CanQuery = false
		l.CastShadow = false
		l:SetAttribute("Phase", i * 1.7)
		l:SetAttribute("BaseZ", lz * kz)
	end

	local k = def.key
	if k == "pizza" or k == "burger" or k == "donut" then
		counter(0, 12, 30, 4, Color3.fromRGB(140, 90, 60))
		for x = -12, 12, 6 do
			foodSpot(x, 3.9, 12)
		end
		for _, tx in { -10, 10 } do
			P(m, Vector3.new(6, 0.4, 6), ai(tx, 3, -4), Color3.fromRGB(200, 60, 50), M.SmoothPlastic)
			P(m, Vector3.new(0.6, 3, 0.6), ai(tx, 1.5, -4), Color3.fromRGB(60, 60, 60), M.Metal)
			foodSpot(tx, 3.3, -4)
		end
		if k == "pizza" then
			P(m, Vector3.new(8, 7, 4), ai(-14, 3.5, 17), Color3.fromRGB(150, 70, 50), M.Brick)
		end
	elseif k == "mart" then
		for _, sx in { -12, 0, 12 } do
			P(m, Vector3.new(3, 6, 22), ai(sx, 3, 4), Color3.fromRGB(230, 230, 230), M.Metal)
			for z = -4, 12, 8 do
				foodSpot(sx, 6.2, z)
			end
		end
		foodSpot(-6, 0.3, -10)
		foodSpot(6, 0.3, -10)
	elseif k == "cinema" then
		local screen = P(m, Vector3.new(34, 10, 0.4), ai(0, 8, 19.3), Color3.fromRGB(240, 240, 255), M.Neon)
		screen.Name = "Screen"
		for row = 0, 3 do
			P(m, Vector3.new(30, 2, 2), ai(0, 1 + row * 0.8, 6 - row * 5), Color3.fromRGB(150, 30, 40), M.Fabric)
			foodSpot(-8 + row * 5, 2.2 + row * 0.8, 6 - row * 5)
		end
	elseif k == "subway" then
		P(m, Vector3.new(S.X, 0.3, 10), ai(0, 0.15, 14), Color3.fromRGB(60, 60, 66), M.Slate)
		P(m, Vector3.new(S.X, 0.5, 0.6), ai(0, 0.35, 8.7), Color3.fromRGB(240, 200, 40), M.SmoothPlastic)
		for x = -16, 16, 8 do
			P(m, Vector3.new(1.4, h, 1.4), ai(x, h / 2, 2), Color3.fromRGB(200, 200, 190), M.Concrete)
		end
		for x = -15, 15, 6 do
			foodSpot(x, 0.3, -6)
			foodSpot(x + 3, 0.3, 14)
		end
	elseif k == "bank" then
		counter(0, 8, 32, 3, Color3.fromRGB(90, 70, 50))
		local vd = P(m, Vector3.new(10, 10, 1), ai(0, 5, 19.2), Color3.fromRGB(150, 150, 160), M.DiamondPlate)
		vd.Name = "VaultDoor"
		local pile = P(m, Vector3.new(6, 1, 6), ai(0, 0.5, 15), Color3.fromRGB(255, 200, 50), M.Foil)
		pile.Name = "GoldPile"
		for i = 1, def.lasers or 3 do
			laser(i, def.lasers or 3)
		end
	elseif k == "museum" then
		for _, px in { -14, 14 } do
			for _, pz in { -6, 10 } do
				P(m, Vector3.new(4, 4, 4), ai(px, 2, pz), Color3.fromRGB(240, 238, 230), M.Marble)
				local exhibit = PigeonModel.build({ breed = "rock", noFX = true })
				exhibit:PivotTo(ai(px, 5.6, pz))
				for _, d in exhibit:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.Material = M.Marble
						d.Color = Color3.fromRGB(230, 228, 220)
					end
				end
				exhibit.Parent = m
			end
		end
		local ped = P(m, Vector3.new(5, 5, 5), ai(0, 2.5, 14), Color3.fromRGB(240, 238, 230), M.Marble)
		ped.Name = "EggPedestal"
		local glass = P(m, Vector3.new(6, 6, 6), ai(0, 8, 14), Color3.fromRGB(200, 230, 255), M.Glass)
		glass.Transparency = 0.85
		glass.CanCollide = false
		glass.CanQuery = false
		for i = 1, def.lasers or 4 do
			laser(i, def.lasers or 4)
		end
	elseif k == "petshop" then
		for i, cx in { -12, 0, 12 } do
			use("cage", cx, 16, function(um)
				local base = P(um, Vector3.new(6, 0.6, 5), CFrame.new(0, 3, 0), Color3.fromRGB(120, 90, 60), M.Wood)
				base.Name = "CageBase"
				-- stand + see-through solid box so nobody can fly inside; rescue with E from outside
				P(um, Vector3.new(6, 2.7, 5), CFrame.new(0, 1.35, 0), Color3.fromRGB(90, 70, 50), M.Wood)
				local glass = P(um, Vector3.new(6.2, 5.4, 5.2), CFrame.new(0, 5.9, 0), Color3.fromRGB(200, 230, 255), M.Glass)
				glass.Name = "CageGlass"
				glass.Transparency = 0.9
				for bx = -2.5, 2.5, 1 do
					for _, bz in { -2.4, 2.4 } do
						P(um, Vector3.new(0.2, 5, 0.2), CFrame.new(bx, 5.8, bz), Color3.fromRGB(200, 200, 210), M.Metal)
					end
				end
				for bz = -1.5, 1.5, 1 do
					for _, bx in { -2.9, 2.9 } do
						P(um, Vector3.new(0.2, 5, 0.2), CFrame.new(bx, 5.8, bz), Color3.fromRGB(200, 200, 210), M.Metal)
					end
				end
				P(um, Vector3.new(6, 0.4, 5), CFrame.new(0, 8.4, 0), Color3.fromRGB(120, 90, 60), M.Wood)
				um:SetAttribute("Index", i)
			end)
		end
		counter(0, -6, 14, 3, Color3.fromRGB(120, 200, 220))
	elseif k == "gym" then
		for _, bx in { -12, 0, 12 } do
			local bag = P(m, Vector3.new(6, 2.6, 2.6), ai(bx, 6, 8) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(180, 40, 40), M.Fabric, Enum.PartType.Cylinder)
			bag.Name = "TrainingBag"
			P(m, Vector3.new(0.3, 7, 0.3), ai(bx, 12.5, 8), Color3.fromRGB(60, 60, 60), M.Metal)
		end
		for _, bx in { -10, 10 } do
			P(m, Vector3.new(6, 1.4, 2.4), ai(bx, 1.5, -8), Color3.fromRGB(40, 40, 40), M.Fabric)
		end
	elseif k == "lab" then
		use("mutator", 0, 14, function(um)
			local tube = P(um, Vector3.new(7, 6, 6), CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(120, 255, 200), M.Glass, Enum.PartType.Cylinder)
			tube.Transparency = 0.4
			tube.Name = "Tube"
		end)
		for _, tx in { -12, 12 } do
			P(m, Vector3.new(8, 3.4, 4), ai(tx, 1.7, 0), Color3.fromRGB(230, 235, 240), M.Metal)
			P(m, Vector3.new(1, 1.4, 1), ai(tx, 4.1, 0), Color3.fromRGB(120, 255, 120), M.Neon)
		end
		for i = 1, def.lasers or 2 do
			laser(i, def.lasers or 2)
		end
	elseif k == "library" then
		for _, sx in { -15, -9, 9, 15 } do
			P(m, Vector3.new(3, 12, 16), ai(sx, 6, 8), Color3.fromRGB(110, 70, 40), M.Wood)
		end
		for i, dx in { -4, 4 } do
			use("study", dx, 0, function(um)
				local desk = P(um, Vector3.new(6, 3, 4), CFrame.new(0, 1.5, 0), Color3.fromRGB(140, 100, 60), M.Wood)
				desk.Name = "Desk"
				um:SetAttribute("Index", i)
			end)
		end
	end
	m.Parent = parent
	return m
end

return BuildingShells
