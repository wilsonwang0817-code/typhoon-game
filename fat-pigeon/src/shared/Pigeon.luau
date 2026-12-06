-- Builds the pigeon character: an invisible HumanoidRootPart + Humanoid (so Roblox's own movement,
-- joystick and camera work everywhere), and a round cartoon pigeon welded to a "Hub" part that
-- the client bobs for the waddle.
local Game = require(script.Parent:WaitForChild("Game"))

local Pigeon = {}

local function part(parent: Instance, name: string, size: Vector3, color: Color3, ball: boolean?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if ball then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart, c0: CFrame): Weld
	local w = Instance.new("Weld")
	w.Part0 = a
	w.Part1 = b
	w.C0 = c0
	w.Parent = a
	return w
end

-- tint: body colour (each player gets a random pigeon shade)
function Pigeon.build(name: string, tint: Color3): Model
	local model = Instance.new("Model")
	model.Name = name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 2)
	root.Transparency = 1
	root.CanCollide = true
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Parent = model
	model.PrimaryPart = root

	-- everything visible hangs off the hub; the client moves the hub weld for the waddle
	local hub = part(model, "Hub", Vector3.new(0.2, 0.2, 0.2), tint)
	hub.Transparency = 1
	local bob = weld(root, hub, CFrame.new())
	bob.Name = "Bob"

	local dark = tint:Lerp(Color3.new(0, 0, 0), 0.25)
	local light = tint:Lerp(Color3.new(1, 1, 1), 0.35)
	local function add(n: string, size: Vector3, color: Color3, cf: CFrame, ball: boolean?, mat: Enum.Material?)
		local p = part(model, n, size, color, ball, mat)
		weld(hub, p, cf)
		return p
	end
	add("Body", Vector3.new(2.1, 1.9, 2.8), tint, CFrame.new(0, 0, 0.1), true)
	add("Belly", Vector3.new(1.7, 1.4, 2.1), light, CFrame.new(0, -0.35, -0.2), true)
	local neck = add("Neck", Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(90, 150, 130), CFrame.new(0, 0.7, -0.9), true)
	neck.Reflectance = 0.25
	add("Head", Vector3.new(1.25, 1.2, 1.3), tint:Lerp(Color3.fromRGB(110, 115, 130), 0.4), CFrame.new(0, 1.35, -1.25), true)
	for _, s in { -1, 1 } do
		add("Eye", Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(255, 255, 255), CFrame.new(s * 0.42, 1.55, -1.75), true)
		add("Pupil", Vector3.new(0.22, 0.22, 0.22), Color3.fromRGB(20, 20, 20), CFrame.new(s * 0.47, 1.57, -1.92), true)
		add("Wing", Vector3.new(0.4, 1.3, 2.3), dark, CFrame.new(s * 1.0, 0.1, 0.3) * CFrame.Angles(0.15, 0, s * 0.12), true)
		add("Leg", Vector3.new(0.18, 1.3, 0.18), Color3.fromRGB(235, 110, 80), CFrame.new(s * 0.45, -1.55, 0))
		add("Foot", Vector3.new(0.5, 0.14, 0.7), Color3.fromRGB(235, 110, 80), CFrame.new(s * 0.45, -2.15, -0.2))
	end
	add("Beak", Vector3.new(0.34, 0.3, 0.75), Color3.fromRGB(240, 200, 140), CFrame.new(0, 1.25, -2.0) * CFrame.Angles(-0.2, 0, 0), true)
	add("Tail", Vector3.new(1.3, 0.3, 1.3), dark, CFrame.new(0, 0.1, 1.6) * CFrame.Angles(0.35, 0, 0), true)

	local hum = Instance.new("Humanoid")
	hum.HipHeight = Game.HipHeight
	hum.RigType = Enum.HumanoidRigType.R15
	hum.UseJumpPower = true
	hum.JumpPower = 0 -- no jump button: the stick is the whole game
	hum.WalkSpeed = Game.walkSpeed(1)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.Parent = model
	return model
end

return Pigeon
