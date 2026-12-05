-- Client-side juice: wing animation for every pigeon, floating cartoon text, feather puffs, glowing food rings.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local Visuals = {}

local fxFolder: Folder? = nil
local function fx(): Folder
	if not fxFolder or not fxFolder.Parent then
		local f = Instance.new("Folder")
		f.Name = "LocalFX"
		f.Parent = workspace
		fxFolder = f
	end
	return fxFolder :: Folder
end

function Visuals.say(text: string, pos: Vector3, color: Color3?)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = pos
	anchor.Parent = fx()
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(260, 60)
	g.AlwaysOnTop = true
	g.MaxDistance = 260
	g.Adornee = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(20, 33, 43)
	t.Parent = g
	g.Parent = anchor
	local info = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { Position = pos + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.4)
end

function Visuals.puff(pos: Vector3, n: number)
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.7, 0.05, 0.35)
		p.Color = Color3.fromRGB(232, 236, 240)
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		p.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), math.random(4, 16), math.random(-12, 12))
		p.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
		p.Parent = fx()
		Debris:AddItem(p, 1.2)
	end
end

type Anim = { last: Vector3, phase: number, wl: Weld?, wr: Weld? }
local anims: { [Model]: Anim } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function wingPose(a: Anim, mode: string, flapping: boolean, diving: boolean, dt: number)
	local L, R = PigeonModel.SHOULDER.L, PigeonModel.SHOULDER.R
	local cl, cr
	if mode == "ground" then
		cl = L * CFrame.Angles(0, 1.4, 0.2)
		cr = R * CFrame.Angles(0, -1.4, -0.2)
	elseif diving then
		cl = L * CFrame.Angles(0, 0.95, -0.1)
		cr = R * CFrame.Angles(0, -0.95, 0.1)
	else
		a.phase += dt * (flapping and 22 or 3)
		local amp = flapping and math.sin(a.phase) * 1.05 or (0.1 + math.sin(a.phase) * 0.06)
		cl = L * CFrame.Angles(0, 0, -amp)
		cr = R * CFrame.Angles(0, 0, amp)
	end
	if a.wl then
		a.wl.C0 = (a.wl.C0 :: CFrame):Lerp(cl, math.min(1, dt * 18))
	end
	if a.wr then
		a.wr.C0 = (a.wr.C0 :: CFrame):Lerp(cr, math.min(1, dt * 18))
	end
end

function Visuals.start(Flight)
	local sayRemote = Remotes:WaitForChild("Say") :: RemoteEvent
	sayRemote.OnClientEvent:Connect(function(text: string, pos: Vector3, color: Color3?)
		Visuals.say(text, pos, color)
	end)
	RunService.RenderStepped:Connect(function(dt)
		if dt <= 0 then
			return
		end
		for _, m in CollectionService:GetTagged("Pigeon") do
			if not m:IsA("Model") or not m:IsDescendantOf(workspace) or not m.PrimaryPart then
				continue
			end
			local root = m.PrimaryPart :: BasePart
			local a = anims[m]
			if not a then
				local wl = root:FindFirstChild("WingL")
				local wr = root:FindFirstChild("WingR")
				a = {
					last = root.Position,
					phase = math.random() * 6,
					wl = wl and wl:IsA("Weld") and wl or nil,
					wr = wr and wr:IsA("Weld") and wr or nil,
				}
				anims[m] = a
			end
			local pos = root.Position
			local vel = (pos - a.last) / dt
			a.last = pos
			if m == player.Character then
				local s = Flight.state
				wingPose(a, s.mode, s.flapA > 0 or (s.mode == "air" and s.vy > 6), s.dive, dt)
			else
				local hit = workspace:Raycast(pos, Vector3.new(0, -2.6, 0), rayParams)
				local horiz = Vector3.new(vel.X, 0, vel.Z).Magnitude
				local mode = (hit and horiz < 30 and math.abs(vel.Y) < 4) and "ground" or "air"
				wingPose(a, mode, vel.Y > 3 or (mode == "air" and horiz < 26), vel.Y < -25, dt)
			end
		end
		for m in anims do
			if not m.Parent then
				anims[m] = nil
			end
		end
		local food = workspace:FindFirstChild("Food")
		if food then
			local t = 0.45 + 0.25 * math.sin(os.clock() * 4)
			for _, f in food:GetChildren() do
				local ring = f:FindFirstChild("Ring")
				if ring and ring:IsA("BasePart") then
					ring.Transparency = t
				end
			end
		end
	end)
end

return Visuals
