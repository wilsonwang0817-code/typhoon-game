-- Fat Pigeon client: size counter, "next thing you can eat" bar, eat pop-ups and sounds, waddle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Game = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

------------------------------------------------------------------ HUD
local INK = Color3.fromRGB(20, 33, 43)
local TAXI = Color3.fromRGB(255, 204, 26)
local gui = Instance.new("ScreenGui")
gui.Name = "FatPigeonHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.2
	l.TextStrokeColor3 = INK
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

local scaler = Instance.new("UIScale")
scaler.Parent = gui
local function rescale()
	local v = workspace.CurrentCamera.ViewportSize
	scaler.Scale = math.clamp(math.min(v.X / 1100, v.Y / 650), 0.6, 1.2)
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- top centre: SIZE 123 and a bar towards the next edible thing
local top = Instance.new("Frame")
top.BackgroundTransparency = 1
top.AnchorPoint = Vector2.new(0.5, 0)
top.Position = UDim2.new(0.5, 0, 0, 8)
top.Size = UDim2.fromOffset(360, 110)
top.Parent = gui
label(top, { Text = Game.T("size"), TextSize = 20, Size = UDim2.new(1, 0, 0, 22) })
local sizeText = label(top, { Text = "10", TextSize = 52, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 52) })
local barBack = Instance.new("Frame")
barBack.Position = UDim2.fromOffset(30, 76)
barBack.Size = UDim2.new(1, -60, 0, 14)
barBack.BackgroundColor3 = INK
barBack.BackgroundTransparency = 0.3
barBack.Parent = top
Instance.new("UICorner", barBack).CornerRadius = UDim.new(0, 7)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = TAXI
barFill.Parent = barBack
Instance.new("UICorner", barFill).CornerRadius = UDim.new(0, 7)
local nextText = label(top, { Text = "", TextSize = 18, Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 20) })

-- big centre message (unlocks, getting eaten)
local banner = label(gui, { Text = "", TextSize = 34, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromOffset(700, 50), TextTransparency = 1, TextStrokeTransparency = 1 })
local bannerToken = 0
local function showBanner(text: string, color: Color3?, secs: number?)
	bannerToken += 1
	local my = bannerToken
	banner.Text = text
	banner.TextColor3 = color or Color3.new(1, 1, 1)
	banner.TextTransparency = 0
	banner.TextStrokeTransparency = 0.2
	banner.Size = UDim2.fromOffset(760, 60)
	TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(700, 50) }):Play()
	task.delay(secs or 2.5, function()
		if my == bannerToken then
			TweenService:Create(banner, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

-- small hint at the start
local hint = label(gui, { Text = Game.T("hint"), TextSize = 22, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(700, 30) })
task.delay(10, function()
	TweenService:Create(hint, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end)

local function name(key: string): string
	local it = Game.ByKey[key]
	return (if it then it.icon .. " " else "") .. Game.T(key)
end

local function refresh()
	local mass = player:GetAttribute("Mass")
	mass = if typeof(mass) == "number" then mass else 1
	local scale = Game.scale(mass)
	sizeText.Text = Game.sizeText(mass)
	-- the next thing you can't eat yet, and how far along you are towards it
	local nextIt, prevNeed = nil, 1
	for _, it in Game.Items do
		if it.need > scale then
			nextIt = it
			break
		end
		prevNeed = math.max(1, it.need)
	end
	if nextIt then
		local a, b = prevNeed ^ 3, nextIt.need ^ 3
		barFill.Size = UDim2.fromScale(math.clamp((mass - a) / (b - a), 0, 1), 1)
		nextText.Text = Game.T("next", nextIt.icon, Game.T(nextIt.key))
	else
		barFill.Size = UDim2.fromScale(1, 1)
		nextText.Text = Game.T("maxed")
	end
end
player:GetAttributeChangedSignal("Mass"):Connect(refresh)
refresh()

------------------------------------------------------------------ sounds
local function sound(id: string, vol: number, pitch: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch * (0.94 + math.random() * 0.12)
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 3)
end

------------------------------------------------------------------ eat effects
local fx = Instance.new("Folder")
fx.Name = "LocalFX"
fx.Parent = workspace

local function popText(pos: Vector3, text: string, color: Color3, size: number)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.one * 0.2
	a.Position = pos
	a.Parent = fx
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(200, 50)
	g.AlwaysOnTop = true
	g.MaxDistance = 300
	g.Parent = a
	local l = label(g, { Text = text, TextSize = size, Size = UDim2.fromScale(1, 1), TextColor3 = color })
	TweenService:Create(a, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(0, 4 + size * 0.1, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(a, 1)
end

local function puff(pos: Vector3, n: number, color: Color3)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.one * 0.2
	a.Position = pos
	a.Parent = fx
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(6, 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.3, 0.6)
	e.Rate = 0
	e.Parent = a
	e:Emit(n)
	Debris:AddItem(a, 1)
end

local squish = 0
local TIER_COLOR = { Color3.fromRGB(255, 230, 150), Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 140, 60) }
Remotes:WaitForChild("Ate").OnClientEvent:Connect(function(userId: number, key: string, pos: Vector3)
	local it = Game.ByKey[key]
	local tier = if it then it.tier else 8
	local mine = userId == player.UserId
	local cam = workspace.CurrentCamera
	if (cam.CFrame.Position - pos).Magnitude > 250 then
		return
	end
	puff(pos + Vector3.new(0, 1, 0), math.min(30, 4 + tier * 3), Color3.fromRGB(255, 240, 200))
	if mine then
		squish = math.min(1, squish + 0.25 + tier * 0.06)
		local gain = if it then it.gain else 0
		local big = tier >= 6 or key == "pigeon"
		if tier >= 2 or key == "pigeon" then
			local txt = if key == "pigeon" then "CHOMP!" else "+" .. Game.sizeText(gain)
			popText(pos + Vector3.new(0, 2, 0), txt, TIER_COLOR[math.clamp(tier // 3 + 1, 1, 3)], if big then 38 else 24)
		end
		-- crunchy for small things, deep gulp for big ones
		if big then
			sound("rbxasset://sounds/action_jump_land.mp3", 0.8, 0.6)
		else
			sound("rbxasset://sounds/clickfast.wav", 0.35, 1.1 + math.random() * 0.4)
		end
	end
end)

Remotes:WaitForChild("Toast").OnClientEvent:Connect(function(kind: string, arg: string)
	if kind == "unlocked" then
		showBanner(Game.T("unlocked", Game.ByKey[arg].icon, Game.T(arg)), TAXI, 3)
		sound("rbxasset://sounds/electronicpingshort.wav", 0.6, 1)
	elseif kind == "tooBig" then
		showBanner(Game.T("tooBig") .. "  (" .. name(arg) .. ")", Color3.fromRGB(255, 170, 150), 1.6)
	elseif kind == "youAte" then
		showBanner(Game.T("youAte", arg), Color3.fromRGB(150, 255, 150), 3)
	elseif kind == "ateYou" then
		showBanner(Game.T("ateYou", arg), Color3.fromRGB(255, 120, 120), 3.5)
	end
end)

------------------------------------------------------------------ waddle (all pigeons, local only)
local phase: { [Model]: number } = {}
RunService.RenderStepped:Connect(function(dt)
	squish = math.max(0, squish - dt * 3)
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local bob = root and root:FindFirstChild("Bob")
		if ch and root and root:IsA("BasePart") and bob and bob:IsA("Weld") then
			local v = root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local s = ch:GetScale()
			local ph = (phase[ch] or 0) + dt * math.clamp(speed / s, 0, 30) * 0.9
			phase[ch] = ph
			local moving = math.min(1, speed / (4 * s))
			local up = math.abs(math.sin(ph)) * 0.22 * moving
			local tilt = math.sin(ph) * 0.12 * moving
			local gulp = if p == player then squish else 0
			bob.C0 = CFrame.new(0, (up - gulp * 0.15) * s, 0) * CFrame.Angles(-gulp * 0.25, 0, tilt)
		end
	end
	for m in phase do
		if not m.Parent then
			phase[m] = nil
		end
	end
end)
