-- Builds a cartoon pigeon out of parts. Faces -Z (Roblox LookVector).
-- PrimaryPart is an invisible "Root". Each wing is a 3-joint chain so it can bend while flapping:
--   Root --WingX--> ArmX --HandX--> HandPartX --PrimX--> PrimX   (X = L or R)
-- Clients animate the welds' C0 (see client/Visuals). Breed and mutation change the look.
local CollectionService = game:GetService("CollectionService")
local Config = require(script.Parent:WaitForChild("Config"))

local PigeonModel = {}

PigeonModel.SHOULDER = {
	L = CFrame.new(-0.9, 0.45, 0.05),
	R = CFrame.new(0.9, 0.45, 0.05),
}
PigeonModel.HEAD = CFrame.new(0, 1.35, -1.3)
PigeonModel.HIP = {
	L = CFrame.new(-0.4, -0.68, -0.1),
	R = CFrame.new(0.4, -0.68, -0.1),
}
PigeonModel.HATS = { "", "cap", "tophat", "shades", "bowtie", "headphones", "party", "crown" }
PigeonModel.ARM = 1.2
PigeonModel.HAND = 1.1
PigeonModel.PRIM = 1.3

local function mk(parent: Instance, name: string, size: Vector3, color: Color3, shape: string?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "sphere" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

local function weldTo(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function darker(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

export type Opts = { breed: string?, mutation: string?, tint: Color3?, hat: string?, noFX: boolean?, noScale: boolean? }

-- Rarity effects get louder every tier (client/Visuals animates the FX_ parts):
--  4 epic       soft glow light
--  5 legendary  + aura puffs
--  6 mythic     + pulsing ground ring
--  7 divine     + sky beam, 2 orbiting orbs
--  8 celestial  + wing trails, 3 orbs
--  9 cosmic     + outer orb ring, x1.1 size
-- 10 galactic   + nebula smoke, tilted second ring, x1.2
-- 11 secret     + glitching, lightning sparks, x1.3
-- 12 OG         + rainbow FX, fire, crown of orbs, x1.45
PigeonModel.TIER_SCALE = { [9] = 1.1, [10] = 1.2, [11] = 1.3, [12] = 1.45 }

local function fxPart(parent: Instance, name: string, size: Vector3, color: Color3, shape: string?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

local function emitter(parent: Instance, name: string, tex: string, color: ColorSequence, rate: number, size: number, life: number, speed: number): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Texture = tex
	pe.Color = color
	pe.LightEmission = 1
	pe.Rate = rate
	pe.Lifetime = NumberRange.new(life * 0.6, life)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = parent
	return pe
end

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

function PigeonModel.addTierFX(model: Model, tier: number, rc: Color3)
	local root = model.PrimaryPart :: BasePart
	local body = model:FindFirstChild("Body") :: BasePart?
	if not root or not body or tier < 4 then
		return
	end
	model:SetAttribute("Tier", tier)
	local light = Instance.new("PointLight")
	light.Name = "FX_Light"
	light.Color = rc
	light.Range = 5 + (tier - 4) * 2
	light.Brightness = 0.5 + (tier - 4) * 0.35
	light.Shadows = false
	light.Parent = body
	if tier >= 5 then
		emitter(body, "FX_Aura", SMOKE, ColorSequence.new(rc), 2 + tier, 1.2 + tier * 0.12, 1.4, 1)
	end
	if tier >= 6 then
		local ring = fxPart(model, "FX_Ring", Vector3.new(0.12, 3.5 + tier * 0.35, 3.5 + tier * 0.35), rc, "cyl")
		ring.Transparency = 0.55
		ring.CFrame = root.CFrame * CFrame.new(0, -1.55, 0) * CFrame.Angles(0, 0, math.pi / 2)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = ring
		w.Parent = ring
		emitter(body, "FX_Sparkle", SPARK, ColorSequence.new(rc, Color3.new(1, 1, 1)), 4 + tier * 2, 0.4 + tier * 0.03, 1.2, 2)
	end
	if tier >= 7 then
		local h = 6 + (tier - 7) * 4
		local beam = fxPart(model, "FX_Beam", Vector3.new(h, 0.35 + (tier - 7) * 0.1, 0.35 + (tier - 7) * 0.1), rc, "cyl")
		beam.Transparency = 0.45
		beam.CFrame = root.CFrame * CFrame.new(0, 2.6 + h / 2, -1.3) * CFrame.Angles(0, 0, math.pi / 2)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = beam
		w.Parent = beam
		-- orbiting orbs: the client spins these welds (attributes describe the orbit)
		local function orb(r: number, y: number, speed: number, tilt: number, phase: number, size: number)
			local o = fxPart(model, "FX_Orb", Vector3.new(size, size, size), rc:Lerp(Color3.new(1, 1, 1), 0.3), "ball")
			local ow = Instance.new("Weld")
			ow.Name = "FX_OrbWeld"
			ow.Part0 = root
			ow.Part1 = o
			ow.C0 = CFrame.new(r, y, 0)
			ow:SetAttribute("R", r)
			ow:SetAttribute("Y", y)
			ow:SetAttribute("Speed", speed)
			ow:SetAttribute("Tilt", tilt)
			ow:SetAttribute("Phase", phase)
			ow.Parent = root
			o.CFrame = root.CFrame * ow.C0
		end
		local n = if tier >= 8 then 3 else 2
		for i = 1, n do
			orb(2.6, 0.6, 2.2, 0.25, i / n * math.pi * 2, 0.45)
		end
		if tier >= 9 then
			for i = 1, 8 do
				orb(3.8, 0.2, -1.2, 0, i / 8 * math.pi * 2, 0.3)
			end
		end
		if tier >= 10 then
			for i = 1, 6 do
				orb(3.3, 0.4, 1.6, 1.1, i / 6 * math.pi * 2, 0.35)
			end
		end
		if tier >= 12 then
			for i = 1, 5 do
				orb(0.7, 2.9, 3, 0, i / 5 * math.pi * 2, 0.3)
			end
		end
	end
	if tier >= 8 then
		for _, side in { "L", "R" } do
			local prim = model:FindFirstChild("Prim" .. side) :: BasePart?
			if prim then
				local a0 = Instance.new("Attachment")
				a0.Position = Vector3.new(0, 0, -0.45)
				a0.Parent = prim
				local a1 = Instance.new("Attachment")
				a1.Position = Vector3.new(0, 0, 0.45)
				a1.Parent = prim
				local tr = Instance.new("Trail")
				tr.Name = "FX_Trail"
				tr.Attachment0 = a0
				tr.Attachment1 = a1
				tr.Color = ColorSequence.new(rc, Color3.new(1, 1, 1))
				tr.LightEmission = 1
				tr.Lifetime = 0.25 + (tier - 8) * 0.1
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
				tr.FaceCamera = true
				tr.Parent = prim
			end
		end
	end
	if tier >= 10 then
		local smoke = emitter(body, "FX_Nebula", SMOKE, ColorSequence.new(rc, Color3.fromRGB(40, 20, 90)), 6, 3.5, 2.5, 0.8)
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	end
	if tier >= 11 then
		model:SetAttribute("Glitch", true)
		local zap = emitter(body, "FX_Zap", SPARK, ColorSequence.new(Color3.fromRGB(120, 255, 255), rc), 25, 0.7, 0.3, 8)
		zap.Drag = 6
	end
	if tier >= 12 then
		model:SetAttribute("RainbowFX", true)
		emitter(body, "FX_Fire", FIRE, ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 80, 20)), 18, 1.6, 0.8, 3)
	end
end

function PigeonModel.build(opts: Opts?): Model
	local o: Opts = opts or {}
	local breedKey = o.breed or "street"
	local breed = Config.Breeds[breedKey] or Config.Breeds.street
	local mutation = o.mutation or ""

	local model = Instance.new("Model")
	model.Name = "Pigeon"
	model:SetAttribute("Breed", breedKey)
	model:SetAttribute("Mutation", mutation)

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(2, 2, 2)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Parent = model
	model.PrimaryPart = root

	local body = o.tint or breed.body
	local neckC = breed.neck
	local wingC = darker(body, 0.88)
	local tipC = darker(body, 0.55)
	local skin = Color3.fromRGB(230, 107, 74)
	local mat = Enum.Material.SmoothPlastic
	if breed.metal then
		mat = Enum.Material.Metal
	end
	if breed.wing then
		wingC = breed.wing
	end
	if breed.tip then
		tipC = breed.tip
	end
	if typeof(breed.mat) == "string" then
		local ok, m = pcall(function()
			return (Enum.Material :: any)[breed.mat]
		end)
		if ok and m then
			mat = m
		end
	end
	local headC = breed.head or darker(body, 0.92)
	local glowTips: Color3? = nil
	local sparkle: Color3? = breed.sparkle
	local fade = if breed.ghost then 0.45 else 0
	if mutation == "gold" then
		body, neckC, wingC, tipC = Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 220, 110), Color3.fromRGB(240, 180, 40), Color3.fromRGB(200, 130, 20)
		headC = darker(body, 0.92)
		mat = Enum.Material.Foil
	elseif mutation == "diamond" then
		body, neckC, wingC, tipC = Color3.fromRGB(200, 240, 255), Color3.fromRGB(160, 225, 255), Color3.fromRGB(180, 230, 255), Color3.fromRGB(120, 200, 255)
		headC = body
		mat = Enum.Material.Glass
		sparkle = sparkle or Color3.fromRGB(220, 250, 255)
	elseif mutation == "galaxy" then
		body, neckC, wingC = Color3.fromRGB(40, 20, 80), Color3.fromRGB(255, 120, 240), Color3.fromRGB(60, 30, 110)
		headC = body
		glowTips = Color3.fromRGB(150, 110, 255)
		sparkle = Color3.fromRGB(255, 255, 255)
	elseif mutation == "candy" then
		body, neckC, wingC, tipC = Color3.fromRGB(255, 180, 210), Color3.fromRGB(140, 230, 220), Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 250, 180)
		headC = body
	elseif mutation == "frozen" then
		body, wingC, tipC = body:Lerp(Color3.fromRGB(200, 235, 255), 0.6), wingC:Lerp(Color3.fromRGB(190, 230, 255), 0.6), Color3.fromRGB(220, 245, 255)
		headC = body
		mat = Enum.Material.Ice
	elseif mutation == "lava" then
		body, wingC = Color3.fromRGB(50, 30, 25), Color3.fromRGB(70, 35, 25)
		headC = body
		mat = Enum.Material.CrackedLava
		glowTips = Color3.fromRGB(255, 110, 30)
	elseif mutation == "shadow" then
		body, neckC, wingC, tipC = Color3.fromRGB(15, 12, 22), Color3.fromRGB(120, 40, 200), Color3.fromRGB(25, 20, 35), Color3.fromRGB(10, 8, 15)
		headC = body
		glowTips = Color3.fromRGB(150, 60, 255)
		fade = math.max(fade, 0.2)
	elseif mutation == "soaked" then
		body, wingC, tipC = darker(body, 0.78):Lerp(Color3.fromRGB(60, 110, 170), 0.25), darker(wingC, 0.75):Lerp(Color3.fromRGB(60, 110, 170), 0.25), darker(tipC, 0.8)
	end

	local function add(name: string, size: Vector3, color: Color3, offset: CFrame, shape: string?, material: Enum.Material?): Part
		local p = mk(model, name, size, color, shape, material or mat)
		p.CFrame = root.CFrame * offset
		weldTo(root, p)
		return p
	end

	local bodyPart = add("Body", Vector3.new(2.2, 1.9, 3.0), body, CFrame.new(0, 0, 0), "sphere")
	if mutation == "soaked" then
		bodyPart.Reflectance = 0.35
	end
	add("Belly", Vector3.new(1.7, 1.4, 2.3), darker(body, 1.15):Lerp(Color3.new(1, 1, 1), 0.35), CFrame.new(0, -0.3, -0.25), "sphere")
	local neck = add("Neck", Vector3.new(1.35, 1.5, 1.35), neckC, CFrame.new(0, 0.7, -0.95), "sphere")
	neck.Reflectance = 0.25
	-- head: a hub part on a joint so it can bob and peck; everything on the head welds to it
	local head = mk(model, "Head", Vector3.new(1.15, 1.15, 1.2), headC, "sphere", mat)
	head.CFrame = root.CFrame * PigeonModel.HEAD
	local hj = Instance.new("Weld")
	hj.Name = "HeadJoint"
	hj.Part0 = root
	hj.Part1 = head
	hj.C0 = PigeonModel.HEAD
	hj.Parent = root
	local function addHead(name: string, size: Vector3, color: Color3, offset: CFrame, shape: string?, material: Enum.Material?): Part
		local p = mk(model, name, size, color, shape, material or mat)
		p.CFrame = root.CFrame * offset
		weldTo(head, p)
		return p
	end
	for _, s in { -1, 1 } do
		addHead("Eye", Vector3.new(0.32, 0.32, 0.32), breed.eye or Color3.fromRGB(240, 138, 42), CFrame.new(s * 0.45, 1.5, -1.6), "sphere", if breed.eye then Enum.Material.Neon else Enum.Material.SmoothPlastic)
		addHead("Pupil", Vector3.new(0.16, 0.16, 0.16), Color3.fromRGB(17, 17, 17), CFrame.new(s * 0.53, 1.52, -1.66), "sphere", Enum.Material.SmoothPlastic)
	end
	-- breed head extras
	if breed.mask then
		addHead("Mask", Vector3.new(1.2, 0.32, 0.9), breed.mask, CFrame.new(0, 1.5, -1.45), "sphere", Enum.Material.SmoothPlastic)
	end
	if breed.halo then
		local halo = addHead("Halo", Vector3.new(0.1, 1.1, 1.1), breed.halo, CFrame.new(0, 2.45, -1.3) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.Neon)
		halo.CastShadow = false
	end
	if breed.horns then
		for _, sx in { -1, 1 } do
			addHead("Horn", Vector3.new(0.18, 0.7, 0.18), breed.horns, CFrame.new(sx * 0.42, 2.05, -1.2) * CFrame.Angles(0, 0, -sx * 0.5), nil, Enum.Material.SmoothPlastic)
			addHead("HornTip", Vector3.new(0.12, 0.35, 0.12), breed.horns, CFrame.new(sx * 0.66, 2.45, -1.2) * CFrame.Angles(0, 0, -sx * 0.9), nil, Enum.Material.SmoothPlastic)
		end
	end
	if breed.mohawk then
		for i = 0, 4 do
			addHead("Mohawk", Vector3.new(0.14, 0.55 - math.abs(i - 2) * 0.08, 0.32), breed.mohawk, CFrame.new(0, 2.1, -1.65 + i * 0.22), nil, Enum.Material.Neon)
		end
	end
	addHead("Beak", Vector3.new(0.3, 0.26, 0.7), Color3.fromRGB(232, 192, 138), CFrame.new(0, 1.22, -2.0) * CFrame.Angles(-0.15, 0, 0), "sphere", Enum.Material.SmoothPlastic)
	addHead("Cere", Vector3.new(0.32, 0.18, 0.25), Color3.fromRGB(240, 240, 235), CFrame.new(0, 1.38, -1.82), "sphere", Enum.Material.SmoothPlastic)

	-- legs on hip joints so they can step; feet weld to the legs
	for _, side in { "L", "R" } do
		local leg = mk(model, "Leg" .. side, Vector3.new(0.17, 0.95, 0.17), skin, nil, Enum.Material.SmoothPlastic)
		leg.CFrame = root.CFrame * PigeonModel.HIP[side] * CFrame.new(0, -0.475, 0)
		local foot = mk(model, "Foot" .. side, Vector3.new(0.42, 0.12, 0.6), skin, nil, Enum.Material.SmoothPlastic)
		foot.CFrame = leg.CFrame * CFrame.new(0, -0.47, -0.18)
		weldTo(leg, foot)
		local toe = mk(model, "Toe" .. side, Vector3.new(0.12, 0.1, 0.35), darker(skin, 0.85), nil, Enum.Material.SmoothPlastic)
		toe.CFrame = foot.CFrame * CFrame.new(0, 0, -0.38)
		weldTo(leg, toe)
		local hip = Instance.new("Weld")
		hip.Name = "Leg" .. side
		hip.Part0 = root
		hip.Part1 = leg
		hip.C0 = PigeonModel.HIP[side]
		hip.C1 = CFrame.new(0, 0.475, 0)
		hip.Parent = root
	end
	-- tail (fantails get a big upright fan)
	if breed.fan then
		add("Tail", Vector3.new(3.0, 2.6, 0.3), body, CFrame.new(0, 1.1, 1.75) * CFrame.Angles(-0.25, 0, 0), "sphere")
	else
		add("Tail", Vector3.new(1.0, 0.22, 1.5), darker(body, 0.75), CFrame.new(0, 0.15, 1.85) * CFrame.Angles(0.25, 0, 0))
		add("TailTip", Vector3.new(1.02, 0.24, 0.35), tipC, CFrame.new(0, 0.32, 2.5) * CFrame.Angles(0.25, 0, 0))
	end
	if breed.frill then
		add("Frill", Vector3.new(2.1, 1.9, 1.5), neckC, CFrame.new(0, 1.15, -0.95), "sphere")
	end
	if breed.pouch then
		add("Pouch", Vector3.new(2.0, 2.0, 1.8), neckC, CFrame.new(0, 0.55, -1.15), "sphere")
	end
	if breed.crest then
		for i = -2, 2 do
			addHead("Crest", Vector3.new(0.12, 1.1, 0.5), neckC, CFrame.new(i * 0.14, 2.05, -1.25 + math.abs(i) * 0.05) * CFrame.Angles(0, 0, i * 0.28), "sphere")
		end
	end
	if breed.crown then
		local gold = Color3.fromRGB(255, 205, 60)
		addHead("Crown", Vector3.new(0.35, 0.8, 0.8), gold, CFrame.new(0, 1.95, -1.3) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.Foil)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			addHead("CrownSpike", Vector3.new(0.15, 0.35, 0.15), gold, CFrame.new(math.cos(a) * 0.32, 2.25, -1.3 + math.sin(a) * 0.32), nil, Enum.Material.Foil)
		end
	end
	if breed.spots then
		for _, v in { Vector3.new(0.6, 0.6, 0.4), Vector3.new(-0.5, 0.5, 0.8), Vector3.new(0.2, 0.8, 1.0) } do
			add("Spot", Vector3.new(0.5, 0.3, 0.6), Color3.fromRGB(120, 76, 52), CFrame.new(v), "sphere")
		end
	end

	-- cosmetic accessory
	local hat = o.hat or ""
	local H = PigeonModel.HEAD
	if hat == "cap" then
		local red = Color3.fromRGB(210, 40, 40)
		addHead("Hat", Vector3.new(1.25, 0.7, 1.3), red, H * CFrame.new(0, 0.42, 0.05), "sphere", Enum.Material.Fabric)
		addHead("HatBrim", Vector3.new(1.0, 0.1, 0.8), red, H * CFrame.new(0, 0.3, -0.62), nil, Enum.Material.Fabric)
	elseif hat == "tophat" then
		local black = Color3.fromRGB(25, 25, 30)
		addHead("Hat", Vector3.new(1.1, 0.8, 0.8), black, H * CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.Fabric)
		addHead("HatBand", Vector3.new(0.2, 0.83, 0.83), Color3.fromRGB(190, 30, 40), H * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.Fabric)
		addHead("HatBrim", Vector3.new(0.08, 1.4, 1.4), black, H * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.Fabric)
	elseif hat == "shades" then
		local black = Color3.fromRGB(15, 15, 18)
		addHead("Shades", Vector3.new(1.25, 0.12, 0.08), black, H * CFrame.new(0, 0.2, -0.6), nil, Enum.Material.SmoothPlastic)
		for _, sx in { -1, 1 } do
			local lens = addHead("Lens", Vector3.new(0.45, 0.32, 0.08), black, H * CFrame.new(sx * 0.3, 0.12, -0.62), nil, Enum.Material.Glass)
			lens.Reflectance = 0.4
		end
	elseif hat == "headphones" then
		addHead("Band", Vector3.new(1.45, 0.14, 0.2), Color3.fromRGB(30, 30, 34), H * CFrame.new(0, 0.62, 0), nil, Enum.Material.SmoothPlastic)
		for _, sx in { -1, 1 } do
			addHead("Cup", Vector3.new(0.38, 0.6, 0.6), Color3.fromRGB(220, 50, 70), H * CFrame.new(sx * 0.66, 0.1, 0), "sphere", Enum.Material.SmoothPlastic)
		end
	elseif hat == "party" then
		local cols = { Color3.fromRGB(255, 90, 160), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 220, 60) }
		for i = 1, 3 do
			local d = 0.85 - (i - 1) * 0.27
			addHead("Party", Vector3.new(0.32, d, d), cols[i], H * CFrame.new(0, 0.5 + (i - 1) * 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.SmoothPlastic)
		end
		addHead("Pom", Vector3.new(0.3, 0.3, 0.3), Color3.new(1, 1, 1), H * CFrame.new(0, 1.42, 0), "sphere", Enum.Material.SmoothPlastic)
	elseif hat == "crown" then
		local gold = Color3.fromRGB(255, 205, 60)
		addHead("Crown", Vector3.new(0.35, 0.8, 0.8), gold, H * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), "cyl", Enum.Material.Foil)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			addHead("CrownSpike", Vector3.new(0.15, 0.35, 0.15), gold, H * CFrame.new(math.cos(a) * 0.32, 0.9, math.sin(a) * 0.32), nil, Enum.Material.Foil)
		end
	end
	if hat == "bowtie" then
		for _, sx in { -1, 1 } do
			add("Bow", Vector3.new(0.45, 0.32, 0.15), Color3.fromRGB(200, 30, 50), CFrame.new(sx * 0.22, 0.55, -1.62) * CFrame.Angles(0, 0, sx * 0.35), nil, Enum.Material.Fabric)
		end
		add("BowKnot", Vector3.new(0.18, 0.18, 0.18), Color3.fromRGB(160, 20, 40), CFrame.new(0, 0.55, -1.66), "sphere", Enum.Material.Fabric)
	end

	-- wings: 3 jointed segments per side
	for _, side in { "L", "R" } do
		local s = side == "L" and -1 or 1
		local A, Hh, Pp = PigeonModel.ARM, PigeonModel.HAND, PigeonModel.PRIM
		local arm = mk(model, "Arm" .. side, Vector3.new(A, 0.22, 1.1), wingC, nil, mat)
		local hand = mk(model, "HandPart" .. side, Vector3.new(Hh, 0.18, 0.95), wingC, nil, mat)
		local prim = mk(model, "Prim" .. side, Vector3.new(Pp, 0.14, 1.0), tipC, nil, mat)
		if breed.bars then
			for k = 0, 1 do
				local bar = mk(model, "Bar", Vector3.new(A * 0.9, 0.24, 0.18), Color3.fromRGB(40, 44, 52))
				bar.CFrame = arm.CFrame * CFrame.new(0, 0, k * 0.32)
				weldTo(arm, bar)
			end
		end
		for k = 0, 2 do
			local f = mk(model, "Feather", Vector3.new(0.9, 0.12, 0.24), darker(tipC, 0.8), nil, mat)
			f.CFrame = prim.CFrame * CFrame.new(s * 0.25, 0, 0.5 - k * 0.12) * CFrame.Angles(0, s * (0.15 + k * 0.12), 0)
			weldTo(prim, f)
		end
		if breed.glow or mutation == "neon" then
			prim.Material = Enum.Material.Neon
			prim.Color = breed.glow and (breed.glowColor or Color3.fromRGB(150, 90, 255)) or neckC
		end
		if glowTips then
			prim.Material = Enum.Material.Neon
			prim.Color = glowTips
		end
		local w1 = Instance.new("Weld")
		w1.Name = "Wing" .. side
		w1.Part0 = root
		w1.Part1 = arm
		w1.C0 = PigeonModel.SHOULDER[side]
		w1.C1 = CFrame.new(-s * A / 2, 0, 0)
		w1.Parent = root
		local w2 = Instance.new("Weld")
		w2.Name = "Hand" .. side
		w2.Part0 = arm
		w2.Part1 = hand
		w2.C0 = CFrame.new(s * A / 2, 0, 0.05)
		w2.C1 = CFrame.new(-s * Hh / 2, 0, 0)
		w2.Parent = root
		local w3 = Instance.new("Weld")
		w3.Name = "Prim" .. side
		w3.Part0 = hand
		w3.Part1 = prim
		w3.C0 = CFrame.new(s * Hh / 2, 0, 0.08)
		w3.C1 = CFrame.new(-s * Pp / 2, 0, -0.05)
		w3.Parent = root
	end

	if breed.glow or mutation == "neon" then
		neck.Material = Enum.Material.Neon
	end
	if mutation == "rainbow" then
		model:SetAttribute("Rainbow", true)
	end
	if sparkle then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Sparkle"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(sparkle)
		pe.LightEmission = 1
		pe.Rate = 6
		pe.Lifetime = NumberRange.new(0.6, 1.2)
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = bodyPart
	end
	if fade > 0 then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d ~= root and d.Transparency < 1 then
				d.Transparency = math.max(d.Transparency, fade)
			end
		end
	end

	if not o.noFX then
		local rar = Config.Rarities[breed.rarity]
		PigeonModel.addTierFX(model, breed.rarity, rar and rar.color or Color3.new(1, 1, 1))
		local sc = if o.noScale then nil else PigeonModel.TIER_SCALE[breed.rarity]
		if sc then
			model:ScaleTo(sc)
			model:SetAttribute("Scale", sc)
		end
	end
	CollectionService:AddTag(model, "Pigeon")
	return model
end

-- Floating name tag: rarity colour, name, income or price.
function PigeonModel.tag(model: Model, rec: { b: string, m: string? }, line2: string?)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local old = root:FindFirstChild("Tag")
	if old then
		old:Destroy()
	end
	local breed = Config.Breeds[rec.b] or Config.Breeds.street
	local rar = Config.Rarities[breed.rarity]
	local g = Instance.new("BillboardGui")
	g.Name = "Tag"
	g.Size = UDim2.fromOffset(180, 54)
	g.StudsOffset = Vector3.new(0, 3.6, 0)
	g.MaxDistance = 120
	g.LightInfluence = 0
	g:SetAttribute("Breed", rec.b)
	g:SetAttribute("Mutation", rec.m or "")
	g:SetAttribute("Line2", line2 or "")
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = g
	local function line(name: string, text: string, color: Color3, size: number)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, size + 4)
		t.Font = Enum.Font.FredokaOne
		t.TextSize = size
		t.Text = text
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.2
		t.Parent = g
	end
	line("Rarity", string.upper(rar.key), rar.color, 14)
	line("Name", rec.b, Color3.new(1, 1, 1), 16)
	line("Info", line2 or "", Color3.fromRGB(255, 230, 120), 14)
	g.Parent = root
end

return PigeonModel
