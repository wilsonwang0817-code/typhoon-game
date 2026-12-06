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
local Layout = require(Shared:WaitForChild("Layout"))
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
type Anim = {
	last: Vector3,
	phase: number,
	joints: { [string]: Joint },
	rainbow: { BasePart }?,
	scale: number,
	walk: number,
	idleAt: number,
	idleKind: string,
	idleT: number,
	orbs: { Weld }?,
	ring: BasePart?,
	glitch: boolean?,
	glitching: boolean?,
	rainbowFX: { BasePart }?,
}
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
	HeadJoint = PigeonModel.HEAD,
	LegL = PigeonModel.HIP.L,
	LegR = PigeonModel.HIP.R,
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
	local a: Anim = {
		last = root.Position,
		phase = math.random() * 6,
		joints = joints,
		rainbow = nil,
		scale = scale,
		walk = 0,
		idleAt = os.clock() + math.random() * 4,
		idleKind = "",
		idleT = 0,
	}
	-- rarity FX (see PigeonModel.addTierFX)
	local orbs = {}
	for _, w in root:GetChildren() do
		if w:IsA("Weld") and w.Name == "FX_OrbWeld" then
			table.insert(orbs, w)
		end
	end
	a.orbs = orbs
	local ring = m:FindFirstChild("FX_Ring")
	a.ring = if ring and ring:IsA("BasePart") then ring else nil
	a.glitch = m:GetAttribute("Glitch") == true
	if m:GetAttribute("RainbowFX") then
		local fx = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 3) == "FX_" then
				table.insert(fx, d)
			end
		end
		a.rainbowFX = fx
	end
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

-- Legs and head: stepping + pigeon head-bob when walking, pecking / looking around when idle,
-- legs tucked back in flight. jab > 0 = the local player just pecked.
local function body(a: Anim, mode: string, speed: number, dt: number, jab: number)
	local legL, legR = 0, 0
	local headZ, headY, headPitch, headYaw = 0, 0, 0, 0
	local now = os.clock()
	if mode ~= "ground" then
		-- feet swing back under the tail (positive X rotation would bring them forward)
		legL, legR = -1.15, -1.15
		headPitch = 0.1
	elseif speed > 1 then
		a.walk += dt * (4 + speed * 0.55)
		local sw = math.sin(a.walk)
		legL, legR = sw * 0.6, -sw * 0.6
		-- pigeons thrust the head forward then hold it while the body catches up
		headZ = -0.28 * math.max(0, math.sin(a.walk * 2))
		headY = 0.04 * math.cos(a.walk * 2)
	else
		if now >= a.idleAt then
			a.idleAt = now + 1.5 + math.random() * 3.5
			local r = math.random()
			a.idleKind = if r < 0.45 then "peck" elseif r < 0.8 then "look" else "tilt"
			a.idleT = 0
		end
		a.idleT += dt
		if a.idleKind == "peck" and a.idleT < 0.9 then
			local k = math.sin(math.min(1, a.idleT / 0.3) * math.pi) * (if a.idleT < 0.3 then 1 elseif a.idleT < 0.6 then math.sin((a.idleT - 0.3) / 0.3 * math.pi) else 0)
			headPitch = -0.9 * k
			headZ = -0.25 * k
			headY = -0.35 * k
		elseif a.idleKind == "look" and a.idleT < 1.6 then
			headYaw = math.sin(a.idleT / 1.6 * math.pi) * 0.7 * (if a.idleAt % 2 > 1 then 1 else -1)
		elseif a.idleKind == "tilt" and a.idleT < 1.2 then
			headYaw = 0
			headPitch = 0.15 * math.sin(a.idleT / 1.2 * math.pi)
		end
	end
	if jab > 0 then
		local k = math.sin((1 - jab) * math.pi)
		headZ = -0.55 * k
		headPitch = -0.5 * k
	end
	local k = math.min(1, dt * 18)
	local j = a.joints.LegL
	if j then
		j.w.C0 = j.w.C0:Lerp(j.base * CFrame.Angles(legL, 0, 0), k)
	end
	j = a.joints.LegR
	if j then
		j.w.C0 = j.w.C0:Lerp(j.base * CFrame.Angles(legR, 0, 0), k)
	end
	j = a.joints.HeadJoint
	if j then
		j.w.C0 = j.w.C0:Lerp(j.base * CFrame.new(0, headY * a.scale, headZ * a.scale) * CFrame.Angles(headPitch, headYaw, 0), math.min(1, dt * 22))
	end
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
				body(a, s.mode, math.abs(s.speed), dt, s.jab or 0)
			elseif m.Name == "Carried" then
				pose(a, "air", true, false, 0, dt * 0.8)
				body(a, "air", 0, dt, 0)
			else
				local hit = workspace:Raycast(pos, Vector3.new(0, -2.6 * a.scale, 0), rayParams)
				local horiz = Vector3.new(vel.X, 0, vel.Z).Magnitude
				local still = horiz < 2 and math.abs(vel.Y) < 2
				local mode = if root.Anchored then ((still and (hit ~= nil or m.Name ~= "Creature")) and "ground" or "air") else ((hit and horiz < 30 and math.abs(vel.Y) < 4) and "ground" or "air")
				pose(a, mode, vel.Y > 3 or (mode == "air" and horiz < 26), vel.Y < -25, 0, dt)
				body(a, mode, horiz, dt, 0)
			end
			if a.rainbow then
				for i, p in a.rainbow do
					p.Color = Color3.fromHSV((hue + i * 0.08) % 1, 0.65, 1)
				end
			end
			-- rarity FX
			local t = os.clock()
			if a.orbs then
				for _, w in a.orbs do
					local r = (w:GetAttribute("R") or 2.5) * a.scale
					local y = (w:GetAttribute("Y") or 0.5) * a.scale
					local ang = (w:GetAttribute("Phase") or 0) + t * (w:GetAttribute("Speed") or 2)
					w.C0 = CFrame.Angles(w:GetAttribute("Tilt") or 0, 0, 0) * CFrame.new(math.cos(ang) * r, y + math.sin(t * 3 + ang) * 0.15, math.sin(ang) * r)
				end
			end
			if a.ring then
				a.ring.Transparency = 0.45 + 0.3 * math.sin(t * 4)
			end
			if a.rainbowFX then
				for i, p in a.rainbowFX do
					p.Color = Color3.fromHSV((hue * 2 + i * 0.07) % 1, 0.8, 1)
				end
			end
			if a.glitch and not a.glitching and math.random() < dt * 3 then
				local bp = m:FindFirstChild("Body")
				if bp and bp:IsA("BasePart") then
					local anim = a
					anim.glitching = true
					local old = bp.Transparency
					local oldC = bp.Color
					bp.Transparency = 0.7
					bp.Color = Color3.fromHSV(math.random(), 1, 1)
					task.delay(0.06, function()
						anim.glitching = false
						if bp.Parent then
							bp.Transparency = old
							bp.Color = oldC
						end
					end)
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
	-- make your own coop easy to find: a gold outline, a sky beacon and a "YOUR COOP" label (local only)
	local homeFx: { Instance } = {}
	local function markHome()
		for _, x in homeFx do
			x:Destroy()
		end
		table.clear(homeFx)
		local plot = player:GetAttribute("Plot")
		local city = workspace:WaitForChild("City", 10)
		local coops = city and city:WaitForChild("Coops", 10)
		local pm = coops and coops:FindFirstChild("Plot" .. tostring(plot))
		if typeof(plot) ~= "number" or not pm then
			return
		end
		local c = Layout.PLOTS[plot]
		local gold = Color3.fromRGB(255, 205, 40)
		local hl = Instance.new("Highlight")
		hl.Name = "MyCoopHighlight"
		hl.Adornee = pm
		hl.FillTransparency = 0.85
		hl.FillColor = gold
		hl.OutlineColor = gold
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = pm
		table.insert(homeFx, hl)
		local beam = Instance.new("Part")
		beam.Name = "MyCoopBeacon"
		beam.Anchored = true
		beam.CanCollide = false
		beam.CanQuery = false
		beam.CanTouch = false
		beam.CastShadow = false
		beam.Material = Enum.Material.Neon
		beam.Color = gold
		beam.Transparency = 0.6
		beam.Shape = Enum.PartType.Cylinder
		beam.Size = Vector3.new(400, 3, 3)
		beam.CFrame = CFrame.new(c.X, Layout.PLOT_TOP + 12 + 200, c.Z) * CFrame.Angles(0, 0, math.pi / 2)
		beam.Parent = workspace:FindFirstChild("LocalFX") or workspace
		table.insert(homeFx, beam)
		local anchor = Instance.new("Part")
		anchor.Name = "MyCoopLabel"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.CFrame = CFrame.new(c.X, Layout.PLOT_TOP + 16, c.Z)
		anchor.Parent = beam.Parent
		table.insert(homeFx, anchor)
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(200, 44)
		g.AlwaysOnTop = true
		g.MaxDistance = 2000
		g.LightInfluence = 0
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = gold
		l.TextStrokeTransparency = 0
		l.Text = "🏠 " .. Config.T("myCoop")
		l.Parent = g
		g.Parent = anchor
		-- the label fades when you're home so it doesn't block the view
		task.spawn(function()
			while g.Parent do
				local ch = player.Character
				local r = ch and ch.PrimaryPart
				local near = r ~= nil and (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(c.X, 0, c.Z)).Magnitude < 30
				g.Enabled = not near
				beam.Transparency = if near then 0.9 else 0.6
				task.wait(0.3)
			end
		end)
	end
	-- floating names over the enterable buildings (in the player's language)
	task.spawn(function()
		local city = workspace:WaitForChild("City", 20)
		local shops = city and city:WaitForChild("Buildings", 20)
		if not shops then
			return
		end
		for _, m in shops:GetChildren() do
			local key = m:GetAttribute("Shop")
			local c = m:GetAttribute("Center")
			if typeof(key) == "string" and typeof(c) == "Vector3" then
				local anchor = Instance.new("Part")
				anchor.Anchored = true
				anchor.CanCollide = false
				anchor.CanQuery = false
				anchor.Transparency = 1
				anchor.Size = Vector3.one
				anchor.CFrame = CFrame.new(c + Vector3.new(0, Config.BuildingSize.Y + 6, 0))
				anchor.Parent = workspace:FindFirstChild("LocalFX") or workspace
				local g = Instance.new("BillboardGui")
				g.Size = UDim2.fromOffset(220, 40)
				g.MaxDistance = 260
				g.LightInfluence = 0
				local l = Instance.new("TextLabel")
				l.Size = UDim2.fromScale(1, 1)
				l.BackgroundTransparency = 1
				l.Font = Enum.Font.FredokaOne
				l.TextScaled = true
				l.TextColor3 = Color3.fromRGB(255, 255, 255)
				l.TextStrokeTransparency = 0.2
				l.Text = "🚪 " .. Config.T("bld_" .. key)
				l.Parent = g
				g.Parent = anchor
			end
		end
	end)
	player:GetAttributeChangedSignal("Plot"):Connect(markHome)
	task.spawn(markHome)

	-- the bounty crown floats over whoever is the richest pigeon on the server
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, p in Players:GetPlayers() do
				local ch = p.Character
				local r = ch and ch.PrimaryPart
				if r then
					local tag = r:FindFirstChild("BountyTag")
					local on = p:GetAttribute("Bounty") == true
					if on and not tag then
						local g = Instance.new("BillboardGui")
						g.Name = "BountyTag"
						g.Size = UDim2.fromOffset(140, 50)
						g.StudsOffset = Vector3.new(0, 6.5, 0)
						g.AlwaysOnTop = true
						g.MaxDistance = 400
						local l = Instance.new("TextLabel")
						l.Size = UDim2.fromScale(1, 1)
						l.BackgroundTransparency = 1
						l.Font = Enum.Font.FredokaOne
						l.TextScaled = true
						l.TextColor3 = Color3.fromRGB(255, 205, 40)
						l.TextStrokeTransparency = 0
						l.Text = "👑 " .. Config.T("bounty")
						l.Parent = g
						g.Parent = r
					elseif not on and tag then
						tag:Destroy()
					end
					-- Rainbow Trail pass
					if p:GetAttribute("Trail") and not ch:FindFirstChild("PassTrail", true) then
						for _, side in { "L", "R" } do
							local prim = ch:FindFirstChild("Prim" .. side, true)
							if prim and prim:IsA("BasePart") then
								local a0 = Instance.new("Attachment")
								a0.Position = Vector3.new(0, 0, -0.4)
								a0.Parent = prim
								local a1 = Instance.new("Attachment")
								a1.Position = Vector3.new(0, 0, 0.4)
								a1.Parent = prim
								local tr = Instance.new("Trail")
								tr.Name = "PassTrail"
								tr.Attachment0 = a0
								tr.Attachment1 = a1
								tr.Lifetime = 0.6
								tr.LightEmission = 0.8
								tr.FaceCamera = true
								tr.Color = ColorSequence.new({
									ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
									ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
									ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 230, 120)),
									ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
									ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
								})
								tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
								tr.Parent = prim
							end
						end
					end
					-- THIEF tag for anyone carrying stolen pigeons / eggs
					local ttag = r:FindFirstChild("ThiefTag")
					local thief = (tonumber(p:GetAttribute("StolenCount")) or 0) > 0
					if thief and not ttag then
						local g = Instance.new("BillboardGui")
						g.Name = "ThiefTag"
						g.Size = UDim2.fromOffset(120, 36)
						g.StudsOffset = Vector3.new(0, 4.8, 0)
						g.AlwaysOnTop = true
						g.MaxDistance = 300
						local l = Instance.new("TextLabel")
						l.Size = UDim2.fromScale(1, 1)
						l.BackgroundTransparency = 1
						l.Font = Enum.Font.FredokaOne
						l.TextScaled = true
						l.TextColor3 = Color3.fromRGB(255, 70, 60)
						l.TextStrokeTransparency = 0
						l.Text = Config.T("thief")
						l.Parent = g
						g.Parent = r
					elseif not thief and ttag then
						ttag:Destroy()
					end
					-- your revenge target glows red
					local revenge = player:GetAttribute("RevengeId") == p.UserId and (tonumber(player:GetAttribute("RevengeUntil")) or 0) > workspace:GetServerTimeNow()
					local hl = ch:FindFirstChild("RevengeHL")
					if revenge and not hl then
						local h = Instance.new("Highlight")
						h.Name = "RevengeHL"
						h.FillColor = Color3.fromRGB(255, 40, 40)
						h.OutlineColor = Color3.fromRGB(255, 80, 80)
						h.FillTransparency = 0.5
						h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						h.Parent = ch
					elseif not revenge and hl then
						hl:Destroy()
					end
				end
			end
		end
	end)
end

return Visuals
