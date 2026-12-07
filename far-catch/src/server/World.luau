-- The map: six plots behind a raised shooting ledge, and one long lane split into zones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"))

local World = {}

local M = Enum.Material
World.LEDGE = { z0 = 0, z1 = 24, y = 5 }
World.PLOTS = {} :: { Vector3 }
for i = 1, 6 do
	World.PLOTS[i] = Vector3.new(-125 + (i - 1) * 50, 0, -72)
end

-- slot i of a plot (2 columns x 7 rows) and the training ring
function World.slotPos(plot: number, i: number): Vector3
	local c = World.PLOTS[plot]
	local col = (i - 1) % 2
	local row = (i - 1) // 2
	return c + Vector3.new(col == 0 and -10 or 10, 1.3, -2 + row * -6.5 + 12)
end
function World.ringPos(plot: number): Vector3
	return World.PLOTS[plot] + Vector3.new(0, 1.2, 26)
end

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sign(parent: Instance, pos: Vector3, text: string, color: Color3, size: number): Part
	local a = P(parent, Vector3.new(1, 1, 1), CFrame.new(pos), color)
	a.Transparency = 1
	a.CanCollide = false
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(size * 10, size * 2)
	g.MaxDistance = 900
	g.LightInfluence = 0
	g.Parent = a
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.1
	l.Parent = g
	return a
end

function World.build()
	local w = Instance.new("Folder")
	w.Name = "World"
	w.Parent = workspace
	-- big grass base
	P(w, Vector3.new(700, 2, 1000), CFrame.new(0, -1, 250), Color3.fromRGB(110, 175, 85), M.Grass)
	-- zones down the lane
	for _, z in Data.Zones do
		local len = z.z1 - z.z0
		P(w, Vector3.new(Data.LaneHalf * 2, 0.2, len), CFrame.new(0, 0.1, (z.z0 + z.z1) / 2), z.ground, if z.key == "ocean" then M.Glass elseif z.key == "snow" then M.Snow elseif z.key == "desert" then M.Sand else M.Grass)
		-- gate posts with the Range needed
		for _, x in { -Data.LaneHalf - 3, Data.LaneHalf + 3 } do
			P(w, Vector3.new(2, 14, 2), CFrame.new(x, 7, z.z0), Color3.fromRGB(80, 60, 50), M.Wood)
		end
		local bar = P(w, Vector3.new(Data.LaneHalf * 2 + 8, 1.2, 1.2), CFrame.new(0, 14, z.z0), Color3.fromRGB(255, 220, 80), M.Neon)
		bar.CanCollide = false
		local s = sign(w, Vector3.new(0, 20, z.z0), z.key, Color3.new(1, 1, 1), 28)
		s.Name = "ZoneSign"
		s:SetAttribute("Zone", z.index)
	end
	-- lane side fences
	for _, x in { -Data.LaneHalf - 2, Data.LaneHalf + 2 } do
		P(w, Vector3.new(1, 3, 600), CFrame.new(x, 1.5, 324), Color3.fromRGB(240, 240, 235), M.Wood)
	end
	-- shooting ledge with a glowing front edge and ramps at the back
	local L = World.LEDGE
	P(w, Vector3.new(170, L.y, L.z1 - L.z0), CFrame.new(0, L.y / 2, (L.z0 + L.z1) / 2), Color3.fromRGB(150, 150, 160), M.Concrete)
	P(w, Vector3.new(170, 0.6, 1.2), CFrame.new(0, L.y + 0.3, L.z1 - 0.6), Color3.fromRGB(80, 230, 255), M.Neon)
	for x = -70, 70, 35 do
		local ramp = Instance.new("WedgePart")
		ramp.Anchored = true
		ramp.Size = Vector3.new(16, L.y, 14)
		ramp.CFrame = CFrame.new(x, L.y / 2, L.z0 - 7) * CFrame.Angles(0, math.pi, 0)
		ramp.Color = Color3.fromRGB(150, 150, 160)
		ramp.Material = M.Concrete
		ramp.Parent = w
	end
	-- plots
	for i, c in World.PLOTS do
		local floor = P(w, Vector3.new(44, 1, 66), CFrame.new(c + Vector3.new(0, 0.5, 0)), Color3.fromRGB(205, 190, 160), M.WoodPlanks)
		floor.Name = "Plot" .. i
		for s = 1, 14 do
			local pad = P(w, Vector3.new(7, 0.3, 5), CFrame.new(World.slotPos(i, s) - Vector3.new(0, 0.15, 0)), Color3.fromRGB(150, 120, 90), M.Wood)
			pad.Name = "Slot" .. s
		end
		-- training ring + dummy
		local rp = World.ringPos(i)
		local ring = P(w, Vector3.new(0.4, 10, 10), CFrame.new(rp) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 255, 255), M.Neon)
		ring.Shape = Enum.PartType.Cylinder
		ring.CanCollide = false
		ring.Transparency = 0.3
		local dummy = Instance.new("Model")
		dummy.Name = "Dummy" .. i
		P(dummy, Vector3.new(1, 5, 1), CFrame.new(rp + Vector3.new(12, 2.5, 0)), Color3.fromRGB(120, 90, 60), M.Wood)
		local head = P(dummy, Vector3.new(2.6, 2.6, 2.6), CFrame.new(rp + Vector3.new(12, 6, 0)), Color3.fromRGB(230, 200, 140), M.Fabric)
		head.Name = "Target"
		head.Shape = Enum.PartType.Ball
		dummy.Parent = w
		local owner = sign(w, c + Vector3.new(0, 9, -34), "", Color3.fromRGB(255, 230, 120), 14)
		owner.Name = "PlotSign" .. i
		sign(w, rp + Vector3.new(0, 4, 0), "🎯", Color3.new(1, 1, 1), 6)
	end
end

function World.setPlotSign(i: number, text: string)
	local s = workspace.World:FindFirstChild("PlotSign" .. i)
	local g = s and s:FindFirstChildOfClass("BillboardGui")
	local l = g and g:FindFirstChild("Label")
	if l and l:IsA("TextLabel") then
		l.Text = text
	end
end

return World
