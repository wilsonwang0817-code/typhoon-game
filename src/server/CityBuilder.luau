-- Generates the American downtown out of parts (same layout on every server via a fixed seed).
-- In Studio you can also bake it into Edit mode from the command bar:
--   require(game.ServerScriptService.Server.CityBuilder).build()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Config = require(Shared:WaitForChild("Config"))
local BuildingShells = require(script.Parent:WaitForChild("BuildingShells"))

local CityBuilder = {}

local CollectionService = game:GetService("CollectionService")
local rng = Random.new(Layout.SEED)
local M = Enum.Material

local function tagBuilding(p: Part)
	CollectionService:AddTag(p, "Building")
end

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

local function vcyl(parent: Instance, height: number, diameter: number, pos: Vector3, color: Color3, material: Enum.Material?): Part
	-- Roblox cylinders run along X; rotate so they stand up.
	return P(parent, Vector3.new(height, diameter, diameter), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
end

local function signGui(part: Part, face: Enum.NormalId, text: string, fg: Color3, bg: Color3)
	part.Color = bg
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 0.2
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = fg
	t.Parent = g
	g.Parent = part
end

local STYLES = {
	{ color = Color3.fromRGB(165, 84, 58), mat = M.Brick, brick = true },
	{ color = Color3.fromRGB(122, 78, 58), mat = M.Brick, brick = true },
	{ color = Color3.fromRGB(176, 170, 158), mat = M.Concrete },
	{ color = Color3.fromRGB(218, 208, 186), mat = M.Limestone },
	{ color = Color3.fromRGB(96, 136, 176), mat = M.Glass, glass = true },
}
local AWNINGS = {
	Color3.fromRGB(196, 48, 44),
	Color3.fromRGB(32, 112, 72),
	Color3.fromRGB(28, 52, 98),
	Color3.fromRGB(230, 160, 40),
}
local WINDOW = Color3.fromRGB(38, 52, 66)

local function waterTower(parent: Instance, pos: Vector3)
	for _, o in { Vector2.new(-3, -3), Vector2.new(3, -3), Vector2.new(-3, 3), Vector2.new(3, 3) } do
		P(parent, Vector3.new(0.6, 8, 0.6), CFrame.new(pos + Vector3.new(o.X, 4, o.Y)), Color3.fromRGB(58, 46, 38), M.Metal)
	end
	vcyl(parent, 1, 10.5, pos + Vector3.new(0, 8.3, 0), Color3.fromRGB(70, 56, 44), M.Metal)
	vcyl(parent, 9, 10, pos + Vector3.new(0, 13.3, 0), Color3.fromRGB(128, 94, 62), M.WoodPlanks)
	vcyl(parent, 1.2, 11, pos + Vector3.new(0, 18.4, 0), Color3.fromRGB(74, 58, 44), M.Metal)
	vcyl(parent, 1.4, 6, pos + Vector3.new(0, 19.6, 0), Color3.fromRGB(74, 58, 44), M.Metal)
	vcyl(parent, 1.2, 2, pos + Vector3.new(0, 20.8, 0), Color3.fromRGB(74, 58, 44), M.Metal)
end

local function building(parent: Instance, cx: number, cz: number, w: number, d: number, h: number, styleIndex: number, outX: number, outZ: number)
	local st = STYLES[styleIndex]
	local base = Layout.CURB
	local model = Instance.new("Model")
	model.Name = "Building"
	model.Parent = parent
	local body = P(model, Vector3.new(w, h, d), CFrame.new(cx, base + h / 2, cz), st.color, st.mat)
	body.Name = "Body"
	if st.glass then
		body.Reflectance = 0.15
	end
	local top = base + h

	-- parapet
	local pc = st.glass and Color3.fromRGB(72, 86, 98) or Color3.fromRGB(110, 98, 86)
	P(model, Vector3.new(w + 1, 2, 1), CFrame.new(cx, top + 1, cz - d / 2), pc, M.Concrete)
	P(model, Vector3.new(w + 1, 2, 1), CFrame.new(cx, top + 1, cz + d / 2), pc, M.Concrete)
	P(model, Vector3.new(1, 2, d + 1), CFrame.new(cx - w / 2, top + 1, cz), pc, M.Concrete)
	P(model, Vector3.new(1, 2, d + 1), CFrame.new(cx + w / 2, top + 1, cz), pc, M.Concrete)

	-- faces: normal, half width along face, tangent
	local faces = {
		{ n = Vector3.new(0, 0, -1), t = Vector3.new(1, 0, 0), half = w / 2, off = d / 2 },
		{ n = Vector3.new(0, 0, 1), t = Vector3.new(1, 0, 0), half = w / 2, off = d / 2 },
		{ n = Vector3.new(-1, 0, 0), t = Vector3.new(0, 0, 1), half = d / 2, off = w / 2 },
		{ n = Vector3.new(1, 0, 0), t = Vector3.new(0, 0, 1), half = d / 2, off = w / 2 },
	}
	local centre = Vector3.new(cx, 0, cz)
	for _, f in faces do
		local faceC = centre + f.n * (f.off + 0.15)
		local along = f.half * 2
		local horiz = f.n.Z ~= 0
		if st.glass then
			-- horizontal mullion bands
			for y = base + 10, top - 4, 10 do
				local size = horiz and Vector3.new(along, 0.6, 0.4) or Vector3.new(0.4, 0.6, along)
				P(model, size, CFrame.new(faceC.X, y, faceC.Z), Color3.fromRGB(200, 210, 220), M.Metal)
			end
		else
			-- vertical window columns
			local cols = math.max(2, math.floor(along / 9))
			local span = along - 8
			for i = 0, cols - 1 do
				local o = -span / 2 + span * (i + 0.5) / cols
				local pos = faceC + f.t * o
				local hh = h - 16
				local size = horiz and Vector3.new(3.6, hh, 0.3) or Vector3.new(0.3, hh, 3.6)
				local win = P(model, size, CFrame.new(pos.X, base + 13 + hh / 2, pos.Z), WINDOW, M.Glass)
				win.Reflectance = 0.2
			end
			-- floor ledges every 24 studs
			for y = base + 12, top - 6, 24 do
				local size = horiz and Vector3.new(along + 0.6, 0.8, 0.8) or Vector3.new(0.8, 0.8, along + 0.6)
				P(model, size, CFrame.new(faceC.X, y, faceC.Z), Color3.fromRGB(205, 196, 180), M.Concrete)
			end
		end
		-- storefront + awning on street-facing faces
		local outward = (f.n.X ~= 0 and f.n.X == outX) or (f.n.Z ~= 0 and f.n.Z == outZ)
		if outward then
			local sw = along * 0.8
			local shop = P(model, horiz and Vector3.new(sw, 7, 0.4) or Vector3.new(0.4, 7, sw), CFrame.new(faceC.X, base + 4.5, faceC.Z), Color3.fromRGB(150, 190, 210), M.Glass)
			shop.Transparency = 0.3
			local ac = AWNINGS[rng:NextInteger(1, #AWNINGS)]
			local ap = faceC + f.n * 2.6
			local aw = P(model, horiz and Vector3.new(sw, 0.5, 5.4) or Vector3.new(5.4, 0.5, sw), CFrame.new(ap.X, base + 10, ap.Z), ac, M.Fabric)
			aw.CFrame = aw.CFrame * CFrame.fromAxisAngle(f.t, f.n.X + f.n.Z > 0 and -0.25 or 0.25)
			-- fire escape on brick buildings
			if st.brick and rng:NextNumber() < 0.6 then
				for y = base + 18, top - 8, 12 do
					local fp = faceC + f.n * 1.6 + f.t * (along * 0.22)
					P(model, horiz and Vector3.new(11, 0.35, 3) or Vector3.new(3, 0.35, 11), CFrame.new(fp.X, y, fp.Z), Color3.fromRGB(28, 28, 30), M.DiamondPlate)
					local rp = fp + f.n * 1.4
					P(model, horiz and Vector3.new(11, 1.6, 0.2) or Vector3.new(0.2, 1.6, 11), CFrame.new(rp.X, y + 0.9, rp.Z), Color3.fromRGB(28, 28, 30), M.Metal)
				end
			end
		end
	end

	-- roof props
	if st.brick and rng:NextNumber() < 0.65 then
		waterTower(model, Vector3.new(cx + rng:NextNumber(-w / 5, w / 5), top, cz + rng:NextNumber(-d / 5, d / 5)))
	elseif rng:NextNumber() < 0.7 then
		P(model, Vector3.new(rng:NextNumber(5, 10), 3, rng:NextNumber(5, 10)), CFrame.new(cx + rng:NextNumber(-w / 4, w / 4), top + 1.5, cz + rng:NextNumber(-d / 4, d / 4)), Color3.fromRGB(184, 190, 196), M.Metal)
	end
	tagBuilding(body)
end

local function tree(parent: Instance, pos: Vector3)
	local trunk = vcyl(parent, 9, 1.8, pos + Vector3.new(0, 4.5, 0), Color3.fromRGB(107, 74, 46), M.Wood)
	CollectionService:AddTag(trunk, "FruitTree")
	local c1 = P(parent, Vector3.new(11, 11, 11), CFrame.new(pos + Vector3.new(0, 12, 0)), Color3.fromRGB(63, 138, 60), M.LeafyGrass, Enum.PartType.Ball)
	local c2 = P(parent, Vector3.new(8, 8, 8), CFrame.new(pos + Vector3.new(2.5, 15, -1.5)), Color3.fromRGB(79, 159, 69), M.LeafyGrass, Enum.PartType.Ball)
	c1.CanCollide = false
	c2.CanCollide = false
	c1.CanQuery = false
	c2.CanQuery = false
end

local function bench(parent: Instance, pos: Vector3, ry: number)
	local cf = CFrame.new(pos) * CFrame.Angles(0, ry, 0)
	P(parent, Vector3.new(8, 0.5, 2.4), cf * CFrame.new(0, 2, 0), Color3.fromRGB(138, 90, 50), M.WoodPlanks)
	P(parent, Vector3.new(8, 2.2, 0.4), cf * CFrame.new(0, 3.4, 1.1), Color3.fromRGB(138, 90, 50), M.WoodPlanks)
	P(parent, Vector3.new(0.4, 2, 2), cf * CFrame.new(-3.4, 1, 0), Color3.fromRGB(40, 40, 42), M.Metal)
	P(parent, Vector3.new(0.4, 2, 2), cf * CFrame.new(3.4, 1, 0), Color3.fromRGB(40, 40, 42), M.Metal)
end

local function lamp(parent: Instance, pos: Vector3)
	vcyl(parent, 14, 0.6, pos + Vector3.new(0, 7, 0), Color3.fromRGB(30, 36, 40), M.Metal)
	local head = P(parent, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pos + Vector3.new(0, 14.4, 0)), Color3.fromRGB(255, 238, 190), M.Neon, Enum.PartType.Ball)
	head.CastShadow = false
end

local function coopTower(parent: Instance, plot: number)
	local c = Layout.PLOTS[plot]
	local model = Instance.new("Model")
	model.Name = "Plot" .. plot
	model:SetAttribute("PlotIndex", plot)
	model.Parent = parent
	local base = Layout.CURB
	local top = Layout.PLOT_TOP
	local body = P(model, Vector3.new(44, Layout.PLOT_H, 44), CFrame.new(c.X, base + Layout.PLOT_H / 2, c.Z), Color3.fromRGB(150, 82, 60), M.Brick)
	body.Name = "Body"
	tagBuilding(body)
	for _, f in { { 0, -22.15, true }, { 0, 22.15, true }, { -22.15, 0, false }, { 22.15, 0, false } } do
		local horiz = f[3]
		for y = base + 12, top - 6, 12 do
			P(model, horiz and Vector3.new(44.6, 0.8, 0.6) or Vector3.new(0.6, 0.8, 44.6), CFrame.new(c.X + f[1], y, c.Z + f[2]), Color3.fromRGB(205, 196, 180), M.Concrete)
		end
		for i = -2, 2 do
			local pos = Vector3.new(c.X + f[1] + (horiz and i * 8 or 0), base + 20, c.Z + f[2] + (horiz and 0 or i * 8))
			local win = P(model, horiz and Vector3.new(3.6, Layout.PLOT_H - 16, 0.3) or Vector3.new(0.3, Layout.PLOT_H - 16, 3.6), CFrame.new(pos), WINDOW, M.Glass)
			win.Reflectance = 0.2
		end
	end
	-- wooden deck, low rail
	P(model, Vector3.new(42, 0.4, 42), CFrame.new(c.X, top + 0.2, c.Z), Color3.fromRGB(160, 116, 74), M.WoodPlanks)
	for _, f in { { 0, -21.5, true }, { 0, 21.5, true }, { -21.5, 0, false }, { 21.5, 0, false } } do
		local horiz = f[3]
		P(model, horiz and Vector3.new(43, 1.2, 0.5) or Vector3.new(0.5, 1.2, 43), CFrame.new(c.X + f[1], top + 1, c.Z + f[2]), Color3.fromRGB(110, 76, 48), M.Wood)
	end
	-- coop shed at the back
	local wood = Color3.fromRGB(186, 140, 92)
	P(model, Vector3.new(32, 10, 1), CFrame.new(c.X, top + 5.4, c.Z - 16), wood, M.WoodPlanks)
	P(model, Vector3.new(1, 10, 8), CFrame.new(c.X - 16, top + 5.4, c.Z - 12.5), wood, M.WoodPlanks)
	P(model, Vector3.new(1, 10, 8), CFrame.new(c.X + 16, top + 5.4, c.Z - 12.5), wood, M.WoodPlanks)
	local roof = P(model, Vector3.new(34, 0.6, 11), CFrame.new(c.X, top + 11, c.Z - 13) * CFrame.Angles(0.35, 0, 0), Color3.fromRGB(176, 64, 50), M.Slate)
	roof.Name = "ShedRoof"
	-- perches
	for slot = 1, 12 do
		local sp = Layout.slotPos(plot, slot)
		local pad = P(model, Vector3.new(5, 0.6, 5), CFrame.new(sp.X, top + 0.7, sp.Z), Color3.fromRGB(122, 86, 54), M.Wood)
		pad.Name = "Perch" .. slot
		local hay = P(model, Vector3.new(4, 0.3, 4), CFrame.new(sp.X, top + 1.1, sp.Z), Color3.fromRGB(226, 196, 110), M.Sand)
		hay.Name = "Hay" .. slot
	end
	-- owner sign with income bank
	vcyl(model, 6, 0.5, Vector3.new(c.X - 5, top + 3, c.Z + 20), Color3.fromRGB(80, 56, 36), M.Wood)
	vcyl(model, 6, 0.5, Vector3.new(c.X + 5, top + 3, c.Z + 20), Color3.fromRGB(80, 56, 36), M.Wood)
	local sign = P(model, Vector3.new(12, 3.6, 0.4), CFrame.new(c.X, top + 5.4, c.Z + 20), Color3.fromRGB(255, 204, 26), M.SmoothPlastic)
	sign.Name = "Sign"
	signGui(sign, Enum.NormalId.Back, "FREE COOP", Color3.fromRGB(20, 33, 43), Color3.fromRGB(255, 204, 26))
	signGui(sign, Enum.NormalId.Front, "FREE COOP", Color3.fromRGB(20, 33, 43), Color3.fromRGB(255, 204, 26))
	-- breeding nest
	local nest = Instance.new("Model")
	nest.Name = "Nest"
	local np = Vector3.new(c.X + 16, top + 0.4, c.Z + 9)
	local straw = P(nest, Vector3.new(1.2, 4.6, 4.6), CFrame.new(np + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(196, 156, 84), M.Sand, Enum.PartType.Cylinder)
	straw.Name = "Straw"
	nest.PrimaryPart = straw
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local stick = P(nest, Vector3.new(2.2, 0.35, 0.35), CFrame.new(np + Vector3.new(math.cos(a) * 2.1, 1.25, math.sin(a) * 2.1)) * CFrame.Angles(0, -a + math.pi / 2, 0.2), Color3.fromRGB(150, 110, 60), M.Wood)
		stick.CanQuery = false
	end
	nest.Parent = model
	-- egg vault: a glass-front cabinet with a padlock other players can peck open
	local vault = Instance.new("Model")
	vault.Name = "Vault"
	local vp = Layout.vaultPos(plot)
	local cab = P(vault, Vector3.new(7, 4, 3.6), CFrame.new(vp + Vector3.new(0, 2, 0)), Color3.fromRGB(92, 104, 120), M.DiamondPlate)
	cab.Name = "Cabinet"
	vault.PrimaryPart = cab
	local glass = P(vault, Vector3.new(6.6, 3.2, 0.2), CFrame.new(vp + Vector3.new(0, 4.6 + 1.6, 1.2)), Color3.fromRGB(190, 225, 255), M.Glass)
	glass.Transparency = 0.6
	glass.CanQuery = false
	P(vault, Vector3.new(7, 0.4, 3.6), CFrame.new(vp + Vector3.new(0, 4.2, 0)), Color3.fromRGB(70, 80, 92), M.Metal)
	P(vault, Vector3.new(7, 0.4, 3.6), CFrame.new(vp + Vector3.new(0, 8, 0)), Color3.fromRGB(70, 80, 92), M.Metal)
	local lockPart = P(vault, Vector3.new(1.6, 1.8, 0.6), CFrame.new(vp + Vector3.new(0, 2.2, 2.1)), Color3.fromRGB(201, 162, 39), M.Metal)
	lockPart.Name = "VaultLock"
	signGui(cab, Enum.NormalId.Back, "EGG VAULT", Color3.fromRGB(255, 255, 255), Color3.fromRGB(92, 104, 120))
	vault.Parent = model
	lamp(model, Vector3.new(c.X - 19, top + 0.4, c.Z + 19))
	lamp(model, Vector3.new(c.X + 19, top + 0.4, c.Z + 19))
end

function CityBuilder.build(): Folder
	local old = workspace:FindFirstChild("City")
	if old then
		old:Destroy()
	end
	rng = Random.new(Layout.SEED)
	local city = Instance.new("Folder")
	city.Name = "City"

	local ground = P(city, Vector3.new(1400, 2, 1400), CFrame.new(0, -1, 0), Color3.fromRGB(58, 61, 66), M.Asphalt)
	-- city limits: a see-through force field with glowing stripes (pigeons are turned back here)
	local L = Layout.LIMIT
	for _, side in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local cx, cz = side[1] * (L + 1), side[2] * (L + 1)
		local size = if side[1] ~= 0 then Vector3.new(1, 340, L * 2 + 2) else Vector3.new(L * 2 + 2, 340, 1)
		local wall = P(city, size, CFrame.new(cx, 170, cz), Color3.fromRGB(120, 200, 255), M.ForceField)
		wall.Name = "CityLimit"
		wall.Transparency = 0.6
		wall.CanCollide = false
		wall.CanQuery = false
		wall.CastShadow = false
		for _, y in { 4, 60, 160 } do
			local stripe = P(city, Vector3.new(size.X, 0.8, size.Z), CFrame.new(cx, y, cz), Color3.fromRGB(255, 200, 60), M.Neon)
			stripe.CanCollide = false
			stripe.CanQuery = false
			stripe.CastShadow = false
			stripe.Transparency = 0.3
		end
	end
	ground.Name = "Ground"

	-- lane markings
	local marks = Instance.new("Folder")
	marks.Name = "Markings"
	marks.Parent = city
	for _, r in Layout.ROADS do
		for s = -Layout.EDGE, Layout.EDGE, 20 do
			P(marks, Vector3.new(9, 0.08, 0.5), CFrame.new(s, 0.04, r - 0.5), Color3.fromRGB(255, 205, 50), M.SmoothPlastic)
			P(marks, Vector3.new(9, 0.08, 0.5), CFrame.new(s, 0.04, r + 0.5), Color3.fromRGB(255, 205, 50), M.SmoothPlastic)
			P(marks, Vector3.new(0.5, 0.08, 9), CFrame.new(r - 0.5, 0.04, s), Color3.fromRGB(255, 205, 50), M.SmoothPlastic)
			P(marks, Vector3.new(0.5, 0.08, 9), CFrame.new(r + 0.5, 0.04, s), Color3.fromRGB(255, 205, 50), M.SmoothPlastic)
		end
	end
	-- crosswalks around the park
	for _, rx in { -80, 80 } do
		for _, rz in { -80, 80 } do
			for i = -5, 5 do
				P(marks, Vector3.new(2, 0.08, 9), CFrame.new(rx + i * 3.2, 0.05, rz - 25), Color3.fromRGB(235, 235, 230), M.SmoothPlastic)
				P(marks, Vector3.new(9, 0.08, 2), CFrame.new(rx - 25, 0.05, rz + i * 3.2), Color3.fromRGB(235, 235, 230), M.SmoothPlastic)
			end
		end
	end

	local blocks = Instance.new("Folder")
	blocks.Name = "Blocks"
	blocks.Parent = city
	local coops = Instance.new("Folder")
	coops.Name = "Coops"
	coops.Parent = city
	local shops = Instance.new("Folder")
	shops.Name = "Buildings"
	shops.Parent = city
	for _, bx in Layout.BL do
		for _, bz in Layout.BL do
			local walk = P(blocks, Vector3.new(Layout.BLOCK, Layout.CURB, Layout.BLOCK), CFrame.new(bx, Layout.CURB / 2, bz), Color3.fromRGB(200, 196, 186), M.Concrete)
			walk.Name = "Sidewalk"
			-- hydrant + lamps
			vcyl(blocks, 2.4, 1, Vector3.new(bx + 57, Layout.CURB + 1.2, bz + 57), Color3.fromRGB(211, 58, 44), M.Metal)
			for _, c in { Vector2.new(-57, -57), Vector2.new(57, -57), Vector2.new(-57, 57) } do
				lamp(blocks, Vector3.new(bx + c.X, Layout.CURB, bz + c.Y))
			end
			if Layout.isPark(bx, bz) or Layout.isPest(bx, bz) then
				continue
			end
			local centre = 1 - math.sqrt(bx * bx + bz * bz) / 520
			local hasPlot = false
			for _, pl in Layout.PLOTS do
				if math.abs(pl.X - bx) < 30 and math.abs(pl.Z - bz) < 30 then
					hasPlot = true
				end
			end
			if not hasPlot and rng:NextNumber() < 0.25 then
				local h = rng:NextNumber(60, 160) * (0.6 + centre * 0.6)
				building(blocks, bx, bz, 100, 100, math.max(30, h), rng:NextInteger(3, 5), 0, 0)
			else
				for _, ox in { -26, 26 } do
					for _, oz in { -26, 26 } do
						local plot = Layout.plotAt(bx + ox, bz + oz)
						if plot then
							coopTower(coops, plot)
							continue
						end
						local h = rng:NextNumber(28, 120) * (0.55 + centre * 0.7)
						local shop = nil
						for _, b in Config.Buildings do
							if math.abs(b.pos.X - (bx + ox)) < 1 and math.abs(b.pos.Z - (bz + oz)) < 1 then
								shop = b
							end
						end
						if shop then
							BuildingShells.build(shops, shop, ox > 0 and 1 or -1, oz > 0 and 1 or -1, math.max(8, h - 20))
							continue
						end
						building(blocks, bx + ox, bz + oz, 44, 44, math.max(24, h), rng:NextInteger(1, 5), ox > 0 and 1 or -1, oz > 0 and 1 or -1)
					end
				end
			end
		end
	end

	-- park
	local park = Instance.new("Folder")
	park.Name = "Park"
	park.Parent = city
	P(park, Vector3.new(104, 0.4, 104), CFrame.new(0, Layout.CURB + 0.2, 0), Color3.fromRGB(88, 150, 70), M.Grass)
	local py = Layout.CURB + 0.4
	vcyl(park, 2, 22, Vector3.new(0, py + 1, 0), Color3.fromRGB(201, 195, 181), M.Marble)
	local water = vcyl(park, 0.4, 19, Vector3.new(0, py + 2.1, 0), Color3.fromRGB(95, 176, 224), M.Glass)
	water.Transparency = 0.25
	water.CanCollide = false
	vcyl(park, 6, 1.6, Vector3.new(0, py + 3, 0), Color3.fromRGB(201, 195, 181), M.Marble)
	vcyl(park, 1, 6, Vector3.new(0, py + 6, 0), Color3.fromRGB(201, 195, 181), M.Marble)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(24, 44)
		tree(park, Vector3.new(math.cos(a) * r, py, math.sin(a) * r))
	end
	bench(park, Vector3.new(16, py, -18), 0)
	bench(park, Vector3.new(-16, py, 18), math.pi)
	bench(park, Vector3.new(20, py, 12), math.pi / 2)
	bench(park, Vector3.new(-22, py, -10), -math.pi / 2)
	-- AFK lounge: the area around the fountain (Config.Lounge), marked by a ring and a sign
	for i = 0, 35 do
		local a = i / 36 * math.pi * 2
		local dot = P(park, Vector3.new(1.6, 0.1, 1.6), CFrame.new(math.cos(a) * 26, py + 0.06, math.sin(a) * 26), Color3.fromRGB(180, 200, 255), M.Neon, Enum.PartType.Cylinder)
		dot.CFrame = CFrame.new(math.cos(a) * 26, py + 0.06, math.sin(a) * 26) * CFrame.Angles(0, 0, math.pi / 2)
		dot.Size = Vector3.new(0.1, 1.2, 1.2)
		dot.CanCollide = false
		dot.CanQuery = false
		dot.CastShadow = false
	end
	vcyl(park, 8, 0.4, Vector3.new(0, py + 4, 26), Color3.fromRGB(80, 56, 36), M.Wood)
	local lsign = P(park, Vector3.new(10, 3, 0.4), CFrame.new(0, py + 8.5, 26), Color3.fromRGB(180, 200, 255), M.SmoothPlastic)
	lsign.Name = "LoungeSign"
	signGui(lsign, Enum.NormalId.Back, "AFK LOUNGE zzz", Color3.fromRGB(20, 33, 43), Color3.fromRGB(180, 200, 255))
	signGui(lsign, Enum.NormalId.Front, "AFK LOUNGE zzz", Color3.fromRGB(20, 33, 43), Color3.fromRGB(180, 200, 255))

	-- hot dog cart
	do
		local c = Layout.CART
		local cart = Instance.new("Model")
		cart.Name = "HotDogCart"
		cart.Parent = park
		P(cart, Vector3.new(8, 4, 4), CFrame.new(c + Vector3.new(0, 3.2, 0)), Color3.fromRGB(233, 228, 216), M.Metal)
		P(cart, Vector3.new(8.4, 0.6, 4.4), CFrame.new(c + Vector3.new(0, 5.5, 0)), Color3.fromRGB(211, 58, 44), M.Metal)
		vcyl(cart, 6, 0.3, c + Vector3.new(0, 8.6, 0), Color3.fromRGB(150, 150, 150), M.Metal)
		vcyl(cart, 0.5, 11, c + Vector3.new(0, 11.6, 0), Color3.fromRGB(211, 58, 44), M.Fabric)
		vcyl(cart, 0.55, 7, c + Vector3.new(0, 11.7, 0), Color3.fromRGB(245, 240, 230), M.Fabric)
		local s = P(cart, Vector3.new(7.6, 1.8, 0.2), CFrame.new(c + Vector3.new(0, 3.6, 2.1)), Color3.fromRGB(255, 204, 26), M.SmoothPlastic)
		signGui(s, Enum.NormalId.Back, "HOT DOGS", Color3.fromRGB(196, 80, 47), Color3.fromRGB(255, 204, 26))
		for _, x in { -2.8, 2.8 } do
			local wh = P(cart, Vector3.new(0.4, 2, 2), CFrame.new(c + Vector3.new(x, 1, 2.2)), Color3.fromRGB(26, 26, 26), M.Rubber, Enum.PartType.Cylinder)
			wh.CFrame = CFrame.new(c + Vector3.new(x, 1, 2.2)) * CFrame.Angles(0, math.pi / 2, 0)
		end
	end

	-- Pest Control HQ with the cage on its roof
	do
		local pc = Instance.new("Model")
		pc.Name = "PestControl"
		pc.Parent = city
		local p0, sz = Layout.PEST, Layout.PEST_SIZE
		local body = P(pc, sz, CFrame.new(p0 + Vector3.new(0, Layout.CURB + sz.Y / 2, 0)), Color3.fromRGB(232, 230, 223), M.Concrete)
		tagBuilding(body)
		local top = Layout.CURB + sz.Y
		P(pc, Vector3.new(sz.X + 1, 1.2, sz.Z + 1), CFrame.new(p0 + Vector3.new(0, top + 0.6, 0)), Color3.fromRGB(154, 160, 166), M.Metal)
		P(pc, Vector3.new(sz.X + 0.8, 6, 0.6), CFrame.new(p0 + Vector3.new(0, 8, sz.Z / 2 + 0.3)), Color3.fromRGB(196, 80, 47), M.SmoothPlastic)
		P(pc, Vector3.new(0.6, 6, sz.Z + 0.8), CFrame.new(p0 + Vector3.new(-sz.X / 2 - 0.3, 8, 0)), Color3.fromRGB(196, 80, 47), M.SmoothPlastic)
		local s1 = P(pc, Vector3.new(52, 13, 0.4), CFrame.new(p0 + Vector3.new(0, 26, sz.Z / 2 + 0.4)), Color3.fromRGB(20, 33, 43))
		signGui(s1, Enum.NormalId.Back, "PEST CONTROL", Color3.fromRGB(255, 204, 26), Color3.fromRGB(20, 33, 43))
		local s2 = P(pc, Vector3.new(0.4, 13, 52), CFrame.new(p0 + Vector3.new(-sz.X / 2 - 0.4, 26, 0)), Color3.fromRGB(20, 33, 43))
		signGui(s2, Enum.NormalId.Left, "PEST CONTROL", Color3.fromRGB(255, 204, 26), Color3.fromRGB(20, 33, 43))
		-- cage
		local cg = Layout.CAGE
		local barC = Color3.fromRGB(139, 145, 152)
		vcyl(pc, 0.8, Layout.CAGE_R * 2 + 2, cg + Vector3.new(0, 0.4, 0), barC, M.DiamondPlate)
		for i = 0, 27 do
			local a = i / 28 * math.pi * 2
			vcyl(pc, 20, 0.7, cg + Vector3.new(math.cos(a) * Layout.CAGE_R, 10.8, math.sin(a) * Layout.CAGE_R), barC, M.Metal)
		end
		for i = 0, 27 do
			local a = (i + 0.5) / 28 * math.pi * 2
			local seg = 2 * math.pi * Layout.CAGE_R / 28 + 0.4
			local pos = cg + Vector3.new(math.cos(a) * Layout.CAGE_R, 20.8, math.sin(a) * Layout.CAGE_R)
			P(pc, Vector3.new(seg, 0.7, 0.7), CFrame.new(pos) * CFrame.Angles(0, -a + math.pi / 2, 0), barC, M.Metal)
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi
			P(pc, Vector3.new(Layout.CAGE_R * 2, 0.6, 0.6), CFrame.new(cg + Vector3.new(0, 21, 0)) * CFrame.Angles(0, a, 0), barC, M.Metal)
		end
		-- invisible solid drum inside the bars: pigeons used to squeeze between the bars and through the roof
		local drum = vcyl(pc, 21, Layout.CAGE_R * 2 - 0.4, cg + Vector3.new(0, 11, 0), barC, M.Glass)
		drum.Name = "CageWall"
		drum.Transparency = 1
		drum.CastShadow = false
		local lock = P(pc, Vector3.new(1.6, 3.6, 3), CFrame.new(cg + Vector3.new(Layout.CAGE_R + 0.6, 8, 0)), Color3.fromRGB(201, 162, 39), M.Metal)
		lock.Name = "Padlock"
		-- trapped pigeons
		for i = 1, 9 do
			local m = PigeonModel.build({ tint = Color3.fromRGB(rng:NextInteger(120, 170), rng:NextInteger(125, 170), rng:NextInteger(130, 180)) })
			if m.PrimaryPart then
				m.PrimaryPart.Anchored = true
			end
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(2, 12)
			m:PivotTo(CFrame.new(cg + Vector3.new(math.cos(a) * r, 2.4, math.sin(a) * r)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
			m.Name = "Captive"
			m.Parent = pc
		end
	end

	city.Parent = workspace
	return city
end

return CityBuilder
