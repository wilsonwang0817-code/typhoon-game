-- Round cartoon animals built from a few shapes (feet on the ground at y 0, facing -Z).
local Data = require(script.Parent:WaitForChild("Data"))

local Animal = {}

local function ball(m: Model, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = m
	return p
end

local function block(m: Model, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- key: animal key; size / variant: indexes into Data.Sizes / Data.Variants (optional)
function Animal.build(key: string, size: number?, variant: number?): Model
	local a = Data.Animal[key]
	local m = Instance.new("Model")
	m.Name = key
	local s = a.s * Data.Sizes[size or 1].scale
	local body, accent = a.body, a.accent
	local mat = Enum.Material.SmoothPlastic
	local v = Data.Variants[variant or 1].key
	if v == "gold" then
		body, accent, mat = Color3.fromRGB(255, 200, 50), Color3.fromRGB(230, 160, 30), Enum.Material.Foil
	elseif v == "ruby" then
		body, accent, mat = Color3.fromRGB(220, 30, 60), Color3.fromRGB(255, 120, 150), Enum.Material.Glass
	elseif v == "rainbow" then
		mat = Enum.Material.Neon
		m:SetAttribute("Rainbow", true)
	end
	local legH = if a.legs == 0 then 0 elseif a.legs == 2 then 1.1 else 1.2
	local bodyY = (if a.legs == 0 then 1.4 else legH + 0.9)
	local function S(x: number, y: number, z: number): Vector3
		return Vector3.new(x, y, z) * s
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x * s, y * s, z * s)
	end

	local upright = a.legs == 2 and not a.wings and not a.tail
	local bodySize = if a.legs == 0 then S(2, 1.6, 4) elseif upright then S(1.8, 2.4, 1.6) else S(2, 1.7, 3)
	local core = ball(m, bodySize, at(0, if upright then bodyY + 0.5 else bodyY, 0), body, mat)
	core.Name = "Body"
	ball(m, bodySize * Vector3.new(0.75, 0.6, 0.8), at(0, (if upright then bodyY + 0.3 else bodyY) - 0.35, -0.1), accent, mat)

	-- head (on a neck if it has one)
	local neck = a.neck or 0
	local headY = (if upright then bodyY + 2.1 else bodyY + 0.7) + neck
	local headZ = if a.legs == 0 then -2.2 elseif upright then -0.2 else -1.7
	if neck > 0 then
		block(m, S(0.6, neck + 0.6, 0.6), at(0, bodyY + 0.4 + neck / 2, headZ + 0.3), body, mat)
	end
	if a.legs ~= 0 then
		ball(m, S(1.3, 1.2, 1.3), at(0, headY, headZ), body, mat)
		for _, side in { -1, 1 } do
			ball(m, S(0.32, 0.32, 0.32), at(side * 0.33, headY + 0.15, headZ - 0.6), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
			ball(m, S(0.17, 0.17, 0.17), at(side * 0.36, headY + 0.17, headZ - 0.74), Color3.new(0.05, 0.05, 0.05), Enum.Material.SmoothPlastic)
		end
	else
		for _, side in { -1, 1 } do
			ball(m, S(0.3, 0.3, 0.3), at(side * 0.75, bodyY + 0.3, headZ + 0.5), Color3.new(0.05, 0.05, 0.05), Enum.Material.SmoothPlastic)
		end
	end
	if a.trunk then
		block(m, S(0.35, 0.35, 1.3), at(0, headY - 0.4, headZ - 0.9) * CFrame.Angles(0.5, 0, 0), accent, mat)
	end
	if a.horns then
		for _, side in { -1, 1 } do
			block(m, S(0.2, 0.7, 0.2), at(side * 0.4, headY + 0.75, headZ) * CFrame.Angles(0, 0, -side * 0.35), accent, mat)
		end
	end
	if a.mane then
		ball(m, S(2, 1.9, 1.1), at(0, headY - 0.05, headZ + 0.35), accent, mat)
	end
	-- legs
	if a.legs == 4 then
		for _, x in { -0.6, 0.6 } do
			for _, z in { -0.9, 0.9 } do
				block(m, S(0.4, legH + 0.4, 0.4), at(x, legH / 2, z), accent, mat)
			end
		end
	elseif a.legs == 2 then
		for _, x in { -0.45, 0.45 } do
			block(m, S(0.35, legH + 0.4, 0.35), at(x, legH / 2, 0), accent, mat)
		end
	end
	if a.wings then
		for _, side in { -1, 1 } do
			ball(m, S(0.35, 1.2, 1.8), at(side * 1.0, bodyY + 0.2, 0.1) * CFrame.Angles(0, 0, side * 0.3), accent, mat)
		end
	end
	if a.fins then
		block(m, S(0.25, 1.1, 1.1), at(0, bodyY + 1, 0.3) * CFrame.Angles(0.6, 0, 0), body, mat)
		block(m, S(2.2, 0.25, 0.9), at(0, bodyY, 2.2), body, mat)
	end
	if a.tail then
		block(m, S(0.25, 0.25, 1.4), at(0, bodyY + 0.2, 1.8) * CFrame.Angles(0.5, 0, 0), accent, mat)
	end
	if a.stripes then
		for i = -1, 1 do
			block(m, Vector3.new(bodySize.X * 1.02, bodySize.Y * 0.5, 0.25 * s), at(0, bodyY + 0.2, i * 0.8), accent, mat)
		end
	end
	if v == "gold" or v == "ruby" or v == "rainbow" then
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = if v == "ruby" then Color3.fromRGB(255, 120, 150) else Color3.fromRGB(255, 240, 160)
		sp.Parent = core
	end
	m.PrimaryPart = core
	-- a root at the feet so PivotTo puts the animal on the ground
	local root = block(m, Vector3.new(0.2, 0.2, 0.2), CFrame.new(), body, mat)
	root.Name = "Feet"
	root.Transparency = 1
	m.PrimaryPart = root
	return m
end

return Animal
