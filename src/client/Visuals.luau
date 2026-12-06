-- Client-side juice: jointed wing animation for every pigeon, localized name tags, rainbow mutation,
-- floating cartoon text, feather puffs and glowing food rings.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local Visuals = {}
Visuals.audio = nil :: any

-- which sound a floating word makes
local SAY_SOUND = {
	{ "BONK", "bonk" },
	{ "OOF", "bonk" },
	{ "SPLAT", "splat" },
	{ "CRASH", "splat" },
	{ "HONK", "hit" },
	{ "SQUEAK", "hit" },
	{ "HISS", "hit" },
	{ "CAW", "hit" },
	{ "MINE", "hit" },
	{ "SKREE", "hit" },
	{ "MEOW", "hit" },
	{ "PECK", "hit" },
	{ "YOINK", "win" },
	{ "HOME", "win" },
	{ "DEFEATED", "win" },
	{ "FREEDOM", "win" },
	{ "RAID", "alarm" },
	{ "Coo", "coo" },
}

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
	local au = Visuals.audio
	if au then
		if string.sub(text, 1, 1) == "+" then
			au.play("coin", pos, 1, 0.06)
		elseif string.sub(text, 1, 1) == "-" then
			au.play("hit", pos, 1.8, 0.1)
		else
			for _, m in SAY_SOUND do
				if string.find(text, m[1], 1, true) then
					au.play(m[2], pos, 1, 0.08)
					break
				end
			end
		end
	end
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
	TweenService:Create(anchor, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(0, 4, 0) }):Play()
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

------------------------------------------------------------------ wings
type Joint = { w: Weld, base: CFrame }
type Anim = { last: Vector3, phase: number, joints: { [string]: Joint }, rainbow: { BasePart }?, scale: number }
local anims: { [Model]: Anim } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local BASE = {
	WingL = PigeonModel.SHOULDER.L,
	WingR = PigeonModel.SHOULDER.R,
	HandL = CFrame.new(-PigeonModel.ARM / 2, 0, 0.05),
	HandR = CFrame.new(PigeonModel.ARM / 2, 0, 0.05),
	PrimL = CFrame.new(-PigeonModel.HAND / 2, 0, 0.08),
	PrimR = CFrame.new(PigeonModel.HAND / 2, 0, 0.08),
}

local function setup(m: Model): Anim?
	local root = m.PrimaryPart
	if not root then
		return nil
	end
	local sc = m:GetAttribute("Scale")
	local scale = if typeof(sc) == "number" then sc else 1
	local joints = {}
	for name, base in BASE do
		local w = root:FindFirstChild(name)
		if w and w:IsA("Weld") then
			joints[name] = { w = w, base = CFrame.new(base.Position * scale) * base.Rotation }
		end
	end
	local a: Anim = { last = root.Position, phase = math.random() * 6, joints = joints, rainbow = nil, scale = scale }
	if m:GetAttribute("Rainbow") then
		local parts = {}
		for _, n in { "Body", "Head", "ArmL", "ArmR", "HandPartL", "HandPartR", "Tail" } do
			local p = m:FindFirstChild(n)
			if p and p:IsA("BasePart") then
				table.insert(parts, p)
			end
		end
		a.rainbow = parts
	end
	return a
end

-- Per-segment pose for the LEFT wing; the right wing mirrors it.
-- yaw > 0 sweeps the segment backwards, roll < 0 lifts the tip, twist turns the feather plane,
-- off moves the shoulder (used to tuck folded wings against the body).
-- The folded pose was checked with a top / side / back render so the wings hug the flanks.
local ZERO = Vector3.zero
local FOLD_OFF = Vector3.new(-0.05, 0.15, -0.1)
local function pose(a: Anim, mode: string, flapping: boolean, diving: boolean, bank: number, dt: number)
	local armY, armR, armT, handY, handR, primY, primR = 0, 0, 0, 0, 0, 0, 0
	local off = ZERO
	if mode == "ground" then
		armY, armR, armT, handY, handR, primY, primR = 1.5, 0, -1.15, -2.95, 0, 2.85, 0
		off = FOLD_OFF
	elseif diving then
		armY, armR, handY, handR, primY, primR = 0.85, 0.05, 0.55, 0, 0.35, 0.05
	elseif flapping then
		-- fast downstroke, slower upstroke; outer segments lag behind for a whip
		local downstroke = math.cos(a.phase) < 0
		a.phase += dt * 20 * (downstroke and 1.35 or 0.8)
		local e = math.sin(a.phase)
		local fold = math.max(0, math.cos(a.phase))
		armY = 0.3 * fold
		armR = -(0.25 + 0.95 * e)
		handY = 0.55 * fold
		handR = -0.45 * math.sin(a.phase - 0.7)
		primY = 0.25 * fold
		primR = -0.55 * math.sin(a.phase - 1.3)
	else
		-- glide: slight dihedral, tips curl, gentle breathing; the inner wing lifts when banking
		a.phase += dt * 3
		local b = math.sin(a.phase) * 0.04
		armY, armR, handY, handR, primY, primR = 0.05, -0.1 + b, 0.02, -0.04, 0.0, 0.12 + b
	end
	local k = math.min(1, dt * 14)
	local function apply(name: string, yaw: number, roll: number, twist: number, o: Vector3)
		local j = a.joints[name]
		if j then
			local target = j.base * CFrame.new(o * a.scale) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, roll) * CFrame.Angles(twist, 0, 0)
			j.w.C0 = j.w.C0:Lerp(target, k)
		end
	end
	local glide = mode == "air" and not flapping and not diving
	local bankL = glide and -bank * 0.15 or 0
	local bankR = glide and bank * 0.15 or 0
	apply("WingL", armY, armR + bankL, armT, off)
	apply("HandL", handY, handR, 0, ZERO)
	apply("PrimL", primY, primR, 0, ZERO)
	apply("WingR", -armY, -armR + bankR, armT, Vector3.new(-off.X, off.Y, off.Z))
	apply("HandR", -handY, -handR, 0, ZERO)
	apply("PrimR", -primY, -primR, 0, ZERO)
end

------------------------------------------------------------------ name tags
local function localizeTag(g: BillboardGui)
	if g:GetAttribute("Done") then
		return
	end
	local b = g:GetAttribute("Breed")
	if typeof(b) ~= "string" or not Config.Breeds[b] then
		return
	end
	local m = g:GetAttribute("Mutation")
	local rec = { b = b, m = if typeof(m) == "string" then m else "" }
	local rar = Config.Rarities[Config.Breeds[b].rarity]
	local rl = g:FindFirstChild("Rarity")
	local nl = g:FindFirstChild("Name")
	local il = g:FindFirstChild("Info")
	if rl and rl:IsA("TextLabel") then
		rl.Text = Config.T("r_" .. rar.key)
	end
	if nl and nl:IsA("TextLabel") then
		nl.Text = Config.Name(rec)
	end
	if il and il:IsA("TextLabel") then
		local line = g:GetAttribute("Line2")
		local text = ""
		if typeof(line) == "string" then
			local kind, num = string.match(line, "^(%a):(%d+)")
			local n = tonumber(num) or 0
			if kind == "p" then
				text = n == 0 and Config.T("pRecruit") or ("$" .. Config.Short(n))
			elseif kind == "i" then
				text = Config.T("perSec", Config.Short(n))
			end
		end
		il.Text = text
	end
	g:SetAttribute("Done", true)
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
		local hue = (os.clock() * 0.25) % 1
		for _, m in CollectionService:GetTagged("Pigeon") do
			if not m:IsA("Model") or not m:IsDescendantOf(workspace) or not m.PrimaryPart then
				continue
			end
			local root = m.PrimaryPart :: BasePart
			local a = anims[m]
			if not a then
				a = setup(m)
				if not a then
					continue
				end
				anims[m] = a
				local tag = root:FindFirstChild("Tag")
				if tag and tag:IsA("BillboardGui") then
					localizeTag(tag)
				end
			end
			local pos = root.Position
			local vel = (pos - a.last) / dt
			a.last = pos
			if m == player.Character then
				local s = Flight.state
				pose(a, s.mode, s.flapA > 0 or (s.mode == "air" and s.vy > 6), s.dive, s.bank, dt)
			elseif m.Name == "Carried" then
				pose(a, "air", true, false, 0, dt * 0.8)
			else
				local hit = workspace:Raycast(pos, Vector3.new(0, -2.6 * a.scale, 0), rayParams)
				local horiz = Vector3.new(vel.X, 0, vel.Z).Magnitude
				local still = horiz < 2 and math.abs(vel.Y) < 2
				local mode = if root.Anchored then ((still and (hit ~= nil or m.Name ~= "Creature")) and "ground" or "air") else ((hit and horiz < 30 and math.abs(vel.Y) < 4) and "ground" or "air")
				pose(a, mode, vel.Y > 3 or (mode == "air" and horiz < 26), vel.Y < -25, 0, dt)
			end
			if a.rainbow then
				for i, p in a.rainbow do
					p.Color = Color3.fromHSV((hue + i * 0.08) % 1, 0.65, 1)
				end
			end
		end
		for m in anims do
			if not m.Parent then
				anims[m] = nil
			end
		end
		for _, folderName in { "Creatures", "Guards" } do
			local f = workspace:FindFirstChild(folderName)
			if f then
				for _, m in f:GetChildren() do
					local r = m:IsA("Model") and m.PrimaryPart
					local g = r and r:FindFirstChild("HP")
					local lbl = g and g:FindFirstChild("Name")
					if g and lbl and lbl:IsA("TextLabel") and not g:GetAttribute("Done") then
						local k = g:GetAttribute("Kind")
						if typeof(k) == "string" then
							lbl.Text = Config.T("c_" .. k)
						end
						g:SetAttribute("Done", true)
					end
				end
			end
		end
		-- ready eggs wobble
		for _, e in CollectionService:GetTagged("Egg") do
			if e:IsA("BasePart") and e:GetAttribute("Ready") then
				local base = e:GetAttribute("BaseCF")
				if typeof(base) ~= "CFrame" then
					e:SetAttribute("BaseCF", e.CFrame)
					base = e.CFrame
				end
				e.CFrame = (base :: CFrame) * CFrame.Angles(0, 0, math.sin(os.clock() * 14) * 0.18 * math.max(0, math.sin(os.clock() * 2)))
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
