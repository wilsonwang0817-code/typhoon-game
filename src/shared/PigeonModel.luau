-- Builds a cartoon pigeon out of parts. Faces -Z (Roblox LookVector).
-- The model's PrimaryPart is an invisible "Root"; wings hang on Welds named WingL / WingR
-- so clients can animate them by changing Weld.C0.
local CollectionService = game:GetService("CollectionService")

local PigeonModel = {}

PigeonModel.SHOULDER = {
	L = CFrame.new(-0.95, 0.45, 0.1),
	R = CFrame.new(0.95, 0.45, 0.1),
}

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

function PigeonModel.build(tint: Color3?): Model
	local model = Instance.new("Model")
	model.Name = "Pigeon"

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

	local grey = tint or Color3.fromRGB(143, 151, 165)
	local pieces = {}
	local function add(name: string, size: Vector3, color: Color3, offset: CFrame, shape: string?, material: Enum.Material?)
		local p = mk(model, name, size, color, shape, material)
		p.CFrame = root.CFrame * offset
		table.insert(pieces, p)
		return p
	end

	add("Body", Vector3.new(2.2, 1.9, 3.0), grey, CFrame.new(0, 0, 0), "sphere")
	add("Belly", Vector3.new(1.7, 1.4, 2.3), Color3.fromRGB(201, 206, 214), CFrame.new(0, -0.3, -0.25), "sphere")
	local neck = add("Neck", Vector3.new(1.35, 1.5, 1.35), Color3.fromRGB(78, 143, 128), CFrame.new(0, 0.7, -0.95), "sphere")
	neck.Reflectance = 0.25
	add("Head", Vector3.new(1.15, 1.15, 1.2), Color3.fromRGB(125, 134, 150), CFrame.new(0, 1.35, -1.3), "sphere")
	for _, s in { -1, 1 } do
		add("Eye", Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(240, 138, 42), CFrame.new(s * 0.45, 1.5, -1.6), "sphere")
		add("Pupil", Vector3.new(0.15, 0.15, 0.15), Color3.fromRGB(17, 17, 17), CFrame.new(s * 0.53, 1.52, -1.66), "sphere")
	end
	add("Beak", Vector3.new(0.3, 0.26, 0.7), Color3.fromRGB(232, 192, 138), CFrame.new(0, 1.22, -2.0) * CFrame.Angles(-0.15, 0, 0), "sphere")
	add("Cere", Vector3.new(0.32, 0.18, 0.25), Color3.fromRGB(240, 240, 235), CFrame.new(0, 1.38, -1.82), "sphere")
	add("Tail", Vector3.new(1.0, 0.22, 1.5), Color3.fromRGB(89, 96, 107), CFrame.new(0, 0.15, 1.85) * CFrame.Angles(0.25, 0, 0))
	add("TailTip", Vector3.new(1.02, 0.24, 0.35), Color3.fromRGB(40, 44, 52), CFrame.new(0, 0.32, 2.5) * CFrame.Angles(0.25, 0, 0))
	for _, s in { -1, 1 } do
		add("Leg", Vector3.new(0.9, 0.16, 0.16), Color3.fromRGB(230, 107, 74), CFrame.new(s * 0.4, -1.15, -0.1) * CFrame.Angles(0, 0, math.pi / 2), "cyl")
		add("Foot", Vector3.new(0.4, 0.12, 0.55), Color3.fromRGB(230, 107, 74), CFrame.new(s * 0.4, -1.55, -0.3))
	end

	for _, p in pieces do
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
	end

	for _, side in { "L", "R" } do
		local s = side == "L" and -1 or 1
		local wing = mk(model, "Wing" .. side, Vector3.new(2.6, 0.18, 1.5), Color3.fromRGB(124, 132, 146))
		local stripe = mk(model, "WingBar" .. side, Vector3.new(1.2, 0.2, 0.35), Color3.fromRGB(60, 66, 76))
		local tip = mk(model, "WingTip" .. side, Vector3.new(0.9, 0.19, 1.2), Color3.fromRGB(70, 76, 88))
		stripe.CFrame = wing.CFrame * CFrame.new(s * 0.3, 0, 0.35)
		tip.CFrame = wing.CFrame * CFrame.new(s * 1.0, 0, 0.1)
		for _, q in { stripe, tip } do
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = wing
			wc.Part1 = q
			wc.Parent = q
		end
		local weld = Instance.new("Weld")
		weld.Name = "Wing" .. side
		weld.Part0 = root
		weld.Part1 = wing
		weld.C0 = PigeonModel.SHOULDER[side]
		weld.C1 = CFrame.new(-s * 1.25, 0, 0)
		weld.Parent = root
	end

	CollectionService:AddTag(model, "Pigeon")
	return model
end

return PigeonModel
