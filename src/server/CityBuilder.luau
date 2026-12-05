-- Generates the American downtown out of parts (same layout on every server via a fixed seed).
-- In Studio you can also bake it into Edit mode from the command bar:
--   require(game.ServerScriptService.Server.CityBuilder).build()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))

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
	vcyl(parent, 9, 1.8, pos + Vector3.new(0, 4.5, 0), Color3.fromRGB(107, 74, 46), M.Wood)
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

function CityBuilder.build(): Folder
	local old = workspace:FindFirstChild("City")
	if old then
		old:Destroy()
	end
	rng = Random.new(Layout.SEED)
	local city = Instance.new("Folder")
	city.Name = "City"

	local ground = P(city, Vector3.new(1400, 2, 1400), CFrame.new(0, -1, 0), Color3.fromRGB(58, 61, 66), M.Asphalt)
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
			if rng:NextNumber() < 0.25 then
				local h = rng:NextNumber(60, 160) * (0.6 + centre * 0.6)
				building(blocks, bx, bz, 100, 100, math.max(30, h), rng:NextInteger(3, 5), 0, 0)
			else
				for _, ox in { -26, 26 } do
					for _, oz in { -26, 26 } do
						local h = rng:NextNumber(28, 120) * (0.55 + centre * 0.7)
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
		local lock = P(pc, Vector3.new(1.6, 3.6, 3), CFrame.new(cg + Vector3.new(Layout.CAGE_R + 0.6, 8, 0)), Color3.fromRGB(201, 162, 39), M.Metal)
		lock.Name = "Padlock"
		-- trapped pigeons
		for i = 1, 9 do
			local m = PigeonModel.build(Color3.fromRGB(rng:NextInteger(120, 170), rng:NextInteger(125, 170), rng:NextInteger(130, 180)))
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
