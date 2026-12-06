-- On-screen UI built in code. Everything uses automatic sizing + list layouts and one UIScale,
-- so text never overflows fixed boxes on any screen size or language.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Radar = require(script.Parent:WaitForChild("Radar"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local HUD = {} :: { [string]: any }

local INK = Color3.fromRGB(20, 33, 43)
local TAXI = Color3.fromRGB(255, 204, 26)
local PAPER = Color3.fromRGB(255, 255, 255)
local MUTE = Color3.fromRGB(75, 94, 107)
local GREEN = Color3.fromRGB(70, 190, 100)

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(p: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

local function stroke(p: Instance)
	new("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end

local function padding(p: Instance, x: number, y: number)
	new("UIPadding", { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y) }, p)
end

local function vlist(p: Instance, gap: number, align: Enum.HorizontalAlignment?)
	new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = align or Enum.HorizontalAlignment.Left }, p)
end

local function hlist(p: Instance, gap: number)
	new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center }, p)
end

-- Text that sizes itself. width = nil -> grows horizontally, otherwise wraps inside that width.
local function text(parent: Instance, props: { [string]: any }, width: UDim?): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = INK,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
	if width then
		t.Size = UDim2.new(width, UDim.new(0, 0))
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.TextWrapped = true
	else
		t.Size = UDim2.fromOffset(0, 0)
		t.AutomaticSize = Enum.AutomaticSize.XY
	end
	for k, v in props do
		(t :: any)[k] = v
	end
	return t
end

local function card(parent: Instance, props: { [string]: any }): Frame
	local f = new("Frame", { BackgroundColor3 = PAPER, BackgroundTransparency = 0.04, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0) }, parent)
	for k, v in props do
		(f :: any)[k] = v
	end
	corner(f, 14)
	stroke(f)
	return f
end

local function button(parent: Instance, label: string, color: Color3, minW: number): TextButton
	local b = new("TextButton", {
		Text = label,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextColor3 = INK,
		BackgroundColor3 = color,
		AutoButtonColor = true,
		Size = UDim2.fromOffset(minW, 44),
		AutomaticSize = Enum.AutomaticSize.X,
	}, parent)
	corner(b, 12)
	stroke(b)
	padding(b, 14, 0)
	return b
end

local function barFrame(parent: Instance, width: number, color: Color3): (Frame, Frame)
	local back = new("Frame", { Size = UDim2.fromOffset(width, 10), BackgroundColor3 = Color3.fromRGB(219, 228, 234), BorderSizePixel = 0 }, parent)
	corner(back, 5)
	local fill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
	corner(fill, 5)
	return back, fill
end

local function translateArg(a: any): any
	if typeof(a) == "table" and a.b then
		return Config.Name(a)
	elseif typeof(a) == "string" and Config.Strings.en[a] then
		return Config.T(a)
	end
	return a
end

local function num(key: string): number
	local v = player:GetAttribute(key)
	return if typeof(v) == "number" then v else 0
end

local Audio: any = nil

-- A little 3D picture of a pigeon. Undiscovered ones are drawn as a black silhouette.
local function pigeonView(parent: Instance, rec: { b: string, m: string }, known: boolean, props: { [string]: any }): ViewportFrame
	local vf = new("ViewportFrame", props, parent)
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(170, 170, 170)
	vf.LightColor = Color3.fromRGB(255, 250, 240)
	vf.LightDirection = Vector3.new(-1, -1.5, -0.6)
	local ok, m = pcall(PigeonModel.build, { breed = rec.b, mutation = rec.m })
	if not ok or not m then
		return vf
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail") or d.Name == "FX_Beam" then
			d:Destroy()
		end
	end
	m:PivotTo(CFrame.new())
	m.Parent = vf
	local cf, size = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local dist = math.max(size.X, size.Y, size.Z) * 2.3
	local dir = Vector3.new(1, 0.45, -1.1).Unit
	cam.CFrame = CFrame.lookAt(cf.Position + dir * dist, cf.Position)
	cam.Parent = vf
	vf.CurrentCamera = cam
	if not known then
		vf.ImageColor3 = Color3.new(0, 0, 0)
		vf.ImageTransparency = 0.1
	end
	return vf
end

-- shiny 3D egg for the Robux egg draws: gold (premium), chrome blue (rare). Returns the egg part to animate.
local EGG_LOOK = {
	premium = { c = Color3.fromRGB(255, 196, 40), band = Color3.fromRGB(255, 90, 160), glow = Color3.fromRGB(255, 220, 90) },
	premium10 = { c = Color3.fromRGB(255, 196, 40), band = Color3.fromRGB(140, 90, 255), glow = Color3.fromRGB(255, 160, 255) },
	rare = { c = Color3.fromRGB(110, 190, 255), band = Color3.fromRGB(255, 255, 255), glow = Color3.fromRGB(140, 220, 255) },
}
local function eggView(parent: Instance, kind: string, props: { [string]: any }): (ViewportFrame, Model)
	local look = EGG_LOOK[kind] or EGG_LOOK.premium
	local vf = new("ViewportFrame", props, parent)
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(200, 190, 160)
	vf.LightColor = Color3.fromRGB(255, 250, 230)
	vf.LightDirection = Vector3.new(-1, -1.2, -0.8)
	local m = Instance.new("Model")
	local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat
		p.Reflectance = if mat == Enum.Material.Foil then 0.25 else 0
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		p.Parent = m
		return p
	end
	local egg = part(Vector3.new(3, 3.9, 3), CFrame.new(), look.c, Enum.Material.Foil)
	m.PrimaryPart = egg
	-- a jewelled band and a few gems
	part(Vector3.new(3.06, 0.5, 3.06), CFrame.new(0, -0.1, 0), look.band, Enum.Material.Neon)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		part(Vector3.new(0.45, 0.45, 0.45), CFrame.new(math.cos(a) * 1.25, 0.9, math.sin(a) * 1.25), look.band, Enum.Material.Neon)
	end
	part(Vector3.new(0.9, 0.9, 0.9), CFrame.new(-0.6, 1.1, -1.1), Color3.new(1, 1, 1), Enum.Material.Neon).Transparency = 0.5
	m.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -10.5), Vector3.new(0, 0, 0))
	cam.Parent = vf
	vf.CurrentCamera = cam
	return vf, m
end
HUD.eggView = eggView
HUD.EGG_LOOK = EGG_LOOK

function HUD.start(Flight, Interact, audio)
	Audio = audio
	local gui = new("ScreenGui", { Name = "PigeonHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	-- one UIScale per top-level element so every element keeps its screen anchor
	local uiScale = 1
	local scalers: { UIScale } = {}
	local function computeScale(): number
		local v = camera.ViewportSize
		return math.clamp(math.min(v.X / 1150, v.Y / 680), 0.6, 1.15)
	end
	uiScale = computeScale()
	local function addScale(obj: Instance)
		table.insert(scalers, new("UIScale", { Scale = uiScale }, obj))
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		uiScale = computeScale()
		for _, u in scalers do
			u.Scale = uiScale
		end
	end)

	-- top centre: coins + income, raid / luck banners underneath
	local top = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY }, gui)
	vlist(top, 6, Enum.HorizontalAlignment.Center)
	addScale(top)
	local coinPill = card(top, { LayoutOrder = 1 })
	padding(coinPill, 14, 6)
	hlist(coinPill, 10)
	local coinIcon = new("TextLabel", { Size = UDim2.fromOffset(30, 30), BackgroundColor3 = TAXI, Text = "$", Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = INK, LayoutOrder = 1 }, coinPill)
	corner(coinIcon, 15)
	stroke(coinIcon)
	local coinText = text(coinPill, { Font = Enum.Font.FredokaOne, TextSize = 28, LayoutOrder = 2 })
	local incomeText = text(coinPill, { TextSize = 16, TextColor3 = GREEN, LayoutOrder = 3 })
	-- "+" next to the coins: buy coins with Robux
	local coinPlus = new("TextButton", { Size = UDim2.fromOffset(30, 30), BackgroundColor3 = GREEN, Text = "+", Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = PAPER, LayoutOrder = 4 }, coinPill)
	corner(coinPlus, 15)
	stroke(coinPlus)
	coinPlus.Visible = Config.StoreEnabled
	coinPlus.Activated:Connect(function()
		if HUD.openStore then
			HUD.openStore("coins")
		end
	end)
	local pillScale = new("UIScale", {}, coinPill)
	local lastCoins = -1
	local function coinPop(delta: number)
		pillScale.Scale = 1.15
		TweenService:Create(pillScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local pop = new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, math.random(-30, 30), 0, 50),
			Size = UDim2.fromOffset(120, 26),
			Font = Enum.Font.FredokaOne,
			TextSize = 22,
			Text = "+" .. Config.Short(delta),
			TextColor3 = TAXI,
			TextStrokeTransparency = 0,
			TextStrokeColor3 = INK,
			ZIndex = 5,
		}, top)
		TweenService:Create(pop, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Position = pop.Position + UDim2.fromOffset(0, 40), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(1, function()
			pop:Destroy()
		end)
	end

	local raidCard = card(top, { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(255, 236, 230), Visible = false })
	padding(raidCard, 14, 8)
	vlist(raidCard, 6, Enum.HorizontalAlignment.Center)
	local raidText = text(raidCard, { TextSize = 17, TextColor3 = Color3.fromRGB(170, 40, 20), LayoutOrder = 1 })
	local _, raidFill = barFrame(raidCard, 260, Color3.fromRGB(255, 107, 61))
	local raidBar = raidFill.Parent :: Frame
	raidBar.LayoutOrder = 2

	local eventCard = card(top, { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(232, 242, 255), Visible = false })
	padding(eventCard, 14, 8)
	vlist(eventCard, 2, Enum.HorizontalAlignment.Center)
	local eventTitle = text(eventCard, { Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = Color3.fromRGB(30, 70, 140), LayoutOrder = 1 })
	local eventDesc = text(eventCard, { Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = MUTE, LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Center }, UDim.new(0, 360))
	local weekText = text(top, { Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = PAPER, TextStrokeTransparency = 0.3, LayoutOrder = 5 })
	local bossCard = card(top, { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(255, 232, 214), Visible = false })
	padding(bossCard, 14, 8)
	vlist(bossCard, 2, Enum.HorizontalAlignment.Center)
	local bossTitle = text(bossCard, { Font = Enum.Font.FredokaOne, TextSize = 21, TextColor3 = Color3.fromRGB(170, 60, 20), LayoutOrder = 1 })
	local bossRankText = text(bossCard, { Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = MUTE, LayoutOrder = 2 })
	local comboText = text(top, { Font = Enum.Font.FredokaOne, TextSize = 24, TextColor3 = Color3.fromRGB(255, 120, 60), TextStrokeTransparency = 0, TextStrokeColor3 = PAPER, LayoutOrder = 4, Visible = false })
	local luckCard = card(top, { LayoutOrder = 3, BackgroundColor3 = Color3.fromRGB(236, 255, 236), Visible = false })
	padding(luckCard, 12, 6)
	local luckText = text(luckCard, { TextSize = 15, TextColor3 = Color3.fromRGB(30, 120, 50) })

	-- top right: status
	local rightCol = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY }, gui)
	vlist(rightCol, 8, Enum.HorizontalAlignment.Right)
	addScale(rightCol)
	local status = card(rightCol, { LayoutOrder = 1 })
	padding(status, 12, 10)
	vlist(status, 6)
	local staRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, status)
	hlist(staRow, 8)
	text(staRow, { Text = Config.T("stamina"), TextSize = 14, LayoutOrder = 1 })
	local staBack, staFill = barFrame(staRow, 120, Color3.fromRGB(79, 179, 232))
	staBack.LayoutOrder = 2
	local carryText = text(status, { TextSize = 15, LayoutOrder = 2 })
	local coopText = text(status, { TextSize = 15, LayoutOrder = 3, TextColor3 = MUTE })
	local atkText = text(status, { TextSize = 14, LayoutOrder = 4, TextColor3 = Color3.fromRGB(60, 110, 170) })
	local skillText = text(status, { TextSize = 14, LayoutOrder = 4, TextColor3 = Color3.fromRGB(150, 80, 220) })
	local lvRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 0 }, status)
	hlist(lvRow, 8)
	local lvText = text(lvRow, { TextSize = 15, LayoutOrder = 1, TextColor3 = Color3.fromRGB(40, 110, 190) })
	local xpBack, xpFill = barFrame(lvRow, 100, Color3.fromRGB(120, 200, 255))
	xpBack.LayoutOrder = 2
	local bountyText = text(status, { Text = "👑 " .. Config.T("bounty"), TextSize = 15, LayoutOrder = 5, TextColor3 = Color3.fromRGB(200, 120, 0), Visible = false })
	local draftText = text(status, { Text = Config.T("draft"), TextSize = 14, LayoutOrder = 6, TextColor3 = Color3.fromRGB(40, 150, 200), Visible = false })

	-- right, under the status card: quests, playtime gift, lounge, new-player shield
	local quest = card(rightCol, { LayoutOrder = 2 })
	padding(quest, 12, 8)
	vlist(quest, 4)
	local qTitle = text(quest, { Font = Enum.Font.FredokaOne, TextSize = 18, LayoutOrder = 1 })
	-- tap the quest card to fold it (folded by default on phones to keep the screen clear)
	-- the tutorial guide always starts open; after that phones fold it until tapped
	local questOpen = not UserInputService.TouchEnabled or (tonumber(player:GetAttribute("TutStep")) or 1) > 0
	quest.Active = true
	quest.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			questOpen = not questOpen
		end
	end)
	local qLines: { TextLabel } = {}
	for i = 1, 4 do
		qLines[i] = text(quest, { TextSize = 14, LayoutOrder = 1 + i, TextColor3 = MUTE }, UDim.new(0, 250))
	end
	local qPlay = text(quest, { TextSize = 13, LayoutOrder = 7, TextColor3 = Color3.fromRGB(60, 110, 170) })
	local qLounge = text(quest, { Text = Config.T("lounge"), TextSize = 13, LayoutOrder = 8, TextColor3 = Color3.fromRGB(90, 90, 200), Visible = false }, UDim.new(0, 250))
	local qSafe = text(quest, { TextSize = 13, LayoutOrder = 9, TextColor3 = GREEN, Visible = false })
	local qBoost = text(quest, { TextSize = 13, LayoutOrder = 10, TextColor3 = Color3.fromRGB(60, 140, 210), Visible = false })

	-- left: menu buttons
	-- left column: radar, then [☰ Menu][Store], then the folding menu
	local leftCol = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY }, gui)
	vlist(leftCol, 8)
	addScale(leftCol)
	Radar.mount(leftCol, if UserInputService.TouchEnabled then 130 else 170, function()
		return if Flight.state.ready then Flight.state.pos else nil
	end)
	local menuBar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, leftCol)
	hlist(menuBar, 6)
	local menu = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3, Visible = false }, leftCol)
	vlist(menu, 8)
	local menuToggle = button(menuBar, "☰ " .. Config.T("menu"), PAPER, 90)
	menuToggle.LayoutOrder = 1
	menuToggle.Activated:Connect(function()
		menu.Visible = not menu.Visible
	end)
	local bUp = button(menu, Config.T("btnUpgrades"), TAXI, 150)
	bUp.LayoutOrder = 1
	local bStore = button(menuBar, Config.T("btnStore"), Color3.fromRGB(140, 230, 150), 90)
	bStore.LayoutOrder = 2
	bStore.Visible = Config.StoreEnabled
	local bGift = button(menu, Config.T("btnGift"), Color3.fromRGB(255, 170, 200), 150)
	bGift.LayoutOrder = 5
	local bGuards = button(menu, Config.T("btnGuards"), Color3.fromRGB(255, 196, 140), 150)
	bGuards.LayoutOrder = 3
	local bDex = button(menu, Config.T("btnDex"), Color3.fromRGB(200, 180, 255), 150)
	bDex.LayoutOrder = 6
	local bStyle = button(menu, Config.T("btnStyle"), Color3.fromRGB(255, 225, 160), 150)
	bStyle.LayoutOrder = 7
	local bTal = button(menu, Config.T("btnTalents"), Color3.fromRGB(160, 220, 255), 150)
	bTal.LayoutOrder = 8
	local bReb = button(menu, Config.T("btnRebirth"), Color3.fromRGB(255, 160, 230), 150)
	bReb.LayoutOrder = 9
	-- controls help stays on screen next to the menu button
	local bHelp = button(menuBar, "❓ " .. Config.T("btnHelp"), Color3.fromRGB(200, 230, 255), 70)
	bHelp.LayoutOrder = 3
	local bFb = button(menu, Config.T("btnFeedback"), PAPER, 150)
	bFb.LayoutOrder = 11
	local bLang = button(menu, "🌐 " .. Config.T("btnLang"), PAPER, 150)
	bLang.LayoutOrder = 12

	-- objective arrow (home when carrying, cage during a raid)
	local arrow = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(80, 70), Visible = false }, gui)
	addScale(arrow)
	local arrowGlyph = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(80, 50), Text = "▲", Font = Enum.Font.GothamBlack, TextSize = 44, TextColor3 = TAXI, TextStrokeTransparency = 0, TextStrokeColor3 = INK }, arrow)
	local arrowText = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.fromOffset(80, 18), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = PAPER, TextStrokeTransparency = 0.2 }, arrow)

	-- toast
	local toast = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = INK,
		TextColor3 = PAPER,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		Visible = false,
	}, gui)
	corner(toast, 12)
	padding(toast, 18, 0)
	addScale(toast)
	local toastUntil = 0
	local function showToast(msg: string, secs: number?)
		toast.Text = msg
		toast.Visible = true
		toastUntil = os.clock() + (secs or 3)
	end
	Flight.toast = function(k: string)
		showToast(Config.T(k), 1.6)
	end
	local toastRemote = Remotes:WaitForChild("Toast") :: RemoteEvent
	toastRemote.OnClientEvent:Connect(function(k: string, ...)
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = translateArg(args[i])
		end
		showToast(Config.T(k, table.unpack(args, 1, args.n)), if k == "tMVP" or k == "bossWarn" or k == "tBountyOn" then 5 else 3.2)
		if k == "bossWarn" or k == "tBountyNew" then
			if Audio then
				Audio.play("alarm", nil, 0.9)
			end
		end
		-- in-game offers tied to what just happened (rate limited inside HUD.offer)
		local OFFERS = {
			tVaultFull = { "vaultPlus", "offerVault" },
			tKO = { "koShield", "offerKO" },
			tPartyOn = { "premiumEgg", "offerParty" },
			bossWarn = { "grabBoost", "offerBoss" },
			tVaultStored = { "instantHatch", "offerHatch" },
			tVaultHit = { "lockRepair", "offerLock" },
			tGuardOff = { "guardExtend", "offerGuard" },
			tCarryFull = { "bag", "offerBag" },
		}
		if k == "tVaultStored" and HUD.askNotify then
			task.delay(2, HUD.askNotify)
		end
		local o = OFFERS[k]
		if o and HUD.offer then
			task.delay(if k == "tKO" then 2 else 4, function()
				HUD.offer(o[1], o[2])
			end)
		end
		if k == "tStolenFrom" or k == "tVaultHit" or k == "tVaultOpen" or k == "tEggStolen" then
			if Audio then
				Audio.play("alarm", nil, 1.4)
				task.delay(0.15, Audio.play, "alarm", nil, 1.7)
			end
			Flight.shake(0.6)
		elseif k == "tDeposit" or k == "tTamed" or k == "tUpgraded" or k == "tBossDown" or k == "tLevelUp" or k == "tEggHatch" or k == "tMVP" or k == "tGrabbed" or k == "tBossReward" then
			if Audio then
				Audio.play("win", nil, 1)
			end
		end
	end)

	-- modal
	local shade = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.45, Visible = false, ZIndex = 20 }, gui)
	local modal = card(shade, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(560, 0), ZIndex = 21 })
	padding(modal, 20, 18)
	vlist(modal, 12)
	addScale(modal)
	local refreshModal: (() -> ())? = nil
	local function clearModal()
		for _, c in modal:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end
	local function closeModal()
		shade.Visible = false
		refreshModal = nil
	end
	local function openModal(title: string, body: string?, build: ((Frame) -> ())?, refresh: (() -> ())?)
		clearModal()
		text(modal, { Text = title, Font = Enum.Font.FredokaOne, TextSize = 30, LayoutOrder = 1, ZIndex = 22 }, UDim.new(1, 0))
		if body then
			text(modal, { Text = body, Font = Enum.Font.Gotham, TextSize = 16, TextColor3 = MUTE, LayoutOrder = 2, ZIndex = 22, TextYAlignment = Enum.TextYAlignment.Top }, UDim.new(1, 0))
		end
		local area = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, ZIndex = 22 }, modal)
		vlist(area, 10)
		if build then
			build(area)
		end
		local close = button(modal, Config.T("close"), PAPER, 120)
		close.LayoutOrder = 4
		close.ZIndex = 23
		close.Activated:Connect(closeModal)
		refreshModal = refresh
		shade.Visible = true
	end

	-- a row: title + description on the left, action button on the right
	local function row(area: Frame, order: number, title: string, desc: string): (Frame, TextButton)
		local r = new("Frame", { BackgroundColor3 = Color3.fromRGB(244, 247, 250), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 22 }, area)
		corner(r, 10)
		padding(r, 12, 10)
		local left = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -170, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 22 }, r)
		vlist(left, 2)
		text(left, { Text = title, TextSize = 17, LayoutOrder = 1, ZIndex = 23 }, UDim.new(1, 0))
		text(left, { Text = desc, Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = MUTE, LayoutOrder = 2, ZIndex = 23 }, UDim.new(1, 0))
		local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(160, 50), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = INK, BackgroundColor3 = TAXI, ZIndex = 23, TextWrapped = true }, r)
		corner(b, 10)
		stroke(b)
		return r, b
	end

	local function openUpgrades()
		local buttons: { [string]: TextButton } = {}
		local function refresh()
			for _, u in Config.Upgrades do
				local lv = num("Up_" .. u.key)
				local b = buttons[u.key]
				if b then
					if lv >= u.max then
						b.Text = Config.T("maxed") .. "\n" .. Config.T("lvl", lv)
						b.BackgroundColor3 = Color3.fromRGB(220, 225, 230)
					else
						local cost = Config.UpgradeCost(u.key, lv)
						b.Text = Config.T("buy", Config.Short(cost)) .. "\n" .. Config.T("lvl", lv) .. " / " .. u.max
						b.BackgroundColor3 = num("Coins") >= cost and TAXI or Color3.fromRGB(255, 190, 180)
					end
				end
			end
		end
		openModal(Config.T("upTitle"), nil, function(area)
			local bc = button(area, "💰 " .. Config.T("buyCoins"), Color3.fromRGB(140, 230, 150), 260)
			bc.LayoutOrder = 0
			bc.Visible = Config.StoreEnabled
			bc.ZIndex = 23
			bc.Activated:Connect(function()
				if HUD.openStore then
					HUD.openStore("coins")
				end
			end)
			for i, u in Config.Upgrades do
				local _, b = row(area, i, Config.T("up_" .. u.key), Config.T("up_" .. u.key .. "_d"))
				buttons[u.key] = b
				b.Activated:Connect(function()
					local remote = Remotes:WaitForChild("Upgrade") :: RemoteEvent
					remote:FireServer(u.key)
				end)
			end
		end, refresh)
		refresh()
	end

	local function scroller(area: Frame, height: number): ScrollingFrame
		local sf = new("ScrollingFrame", {
			Size = UDim2.new(1, 0, 0, height),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 6,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 22,
		}, area)
		return sf
	end

	-- Robux store: tabs, real prices from Roblox, owned passes, odds tags on random items.
	local MarketplaceService = game:GetService("MarketplaceService")
	local priceCache: { [string]: number } = {}
	local function priceOf(it): number
		if priceCache[it.key] then
			return priceCache[it.key]
		end
		priceCache[it.key] = it.robux
		if it.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(it.id, if it.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and info and typeof(info.PriceInRobux) == "number" then
					priceCache[it.key] = info.PriceInRobux
				end
			end)
		end
		return priceCache[it.key]
	end
	-- store thumbnails: if you uploaded an icon for the product/pass in Creator Dashboard it is used,
	-- otherwise a drawn tile (gradient + pigeon or emoji + ribbon) so the store never looks empty
	local ART: { [string]: { e: string, a: Color3, b: Color3, bird: string?, mut: string?, rib: string?, egg: string? } } = {
		vip = { e = "👑", a = Color3.fromRGB(255, 214, 70), b = Color3.fromRGB(255, 120, 40), bird = "royal", mut = "gold", rib = "ribBest" },
		bag = { e = "🎒", a = Color3.fromRGB(120, 200, 255), b = Color3.fromRGB(60, 110, 230) },
		vaultPlus = { e = "🥚", a = Color3.fromRGB(255, 240, 190), b = Color3.fromRGB(240, 170, 60) },
		offline = { e = "🌙", a = Color3.fromRGB(90, 90, 200), b = Color3.fromRGB(30, 30, 80) },
		hatchSpeed = { e = "🔥", a = Color3.fromRGB(255, 180, 90), b = Color3.fromRGB(230, 70, 50) },
		trail = { e = "🌈", a = Color3.fromRGB(255, 120, 200), b = Color3.fromRGB(110, 140, 255), bird = "disco", mut = "rainbow" },
		starter = { e = "🎁", a = Color3.fromRGB(255, 230, 120), b = Color3.fromRGB(255, 110, 140), bird = "golden", rib = "ribDeal" },
		eggRare = { e = "✨", a = Color3.fromRGB(140, 220, 255), b = Color3.fromRGB(40, 70, 200), egg = "rare" },
		premiumEgg = { e = "✨", a = Color3.fromRGB(200, 120, 255), b = Color3.fromRGB(70, 20, 150), egg = "premium", rib = "ribHot" },
		premiumEgg10 = { e = "x10", a = Color3.fromRGB(255, 110, 210), b = Color3.fromRGB(60, 10, 130), egg = "premium10", rib = "ribBest" },
		luck = { e = "🍀", a = Color3.fromRGB(150, 255, 150), b = Color3.fromRGB(30, 160, 80) },
		instantHatch = { e = "⚡", a = Color3.fromRGB(255, 250, 140), b = Color3.fromRGB(255, 170, 30) },
		lockRepair = { e = "🔧", a = Color3.fromRGB(210, 220, 230), b = Color3.fromRGB(110, 120, 140) },
		guardExtend = { e = "💪", a = Color3.fromRGB(255, 200, 150), b = Color3.fromRGB(200, 110, 60) },
		koShield = { e = "🛡", a = Color3.fromRGB(190, 240, 255), b = Color3.fromRGB(80, 170, 240) },
		grabBoost = { e = "🦅", a = Color3.fromRGB(255, 220, 160), b = Color3.fromRGB(170, 110, 50) },
		partyRain = { e = "🍞", a = Color3.fromRGB(255, 230, 170), b = Color3.fromRGB(230, 140, 60) },
		summonBoss = { e = "☠", a = Color3.fromRGB(255, 120, 100), b = Color3.fromRGB(120, 20, 40) },
		coinsS = { e = "💵", a = Color3.fromRGB(255, 240, 150), b = Color3.fromRGB(230, 170, 40) },
		coinsM = { e = "💰", a = Color3.fromRGB(255, 230, 110), b = Color3.fromRGB(220, 140, 20), rib = "ribHot" },
		coinsL = { e = "🏦", a = Color3.fromRGB(255, 220, 90), b = Color3.fromRGB(200, 110, 10), rib = "ribBest" },
	}
	local iconCache: { [string]: string } = {}
	local function storeArt(parent: Instance, it: any, size: number, z: number): Frame
		local art = ART[it.key] or { e = "⭐", a = TAXI, b = Color3.fromRGB(255, 140, 40) }
		local tile = new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = PAPER, ZIndex = z, ClipsDescendants = true }, parent)
		corner(tile, 12)
		new("UIGradient", { Color = ColorSequence.new(art.a, art.b), Rotation = 60 }, tile)
		local st = new("UIStroke", { Color = PAPER, Thickness = 2, Transparency = 0.2 }, tile)
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		-- soft shine
		local shine = new("Frame", { Size = UDim2.new(1.4, 0, 0.45, 0), Position = UDim2.new(-0.2, 0, -0.1, 0), Rotation = -12, BackgroundColor3 = PAPER, BackgroundTransparency = 0.82, ZIndex = z, BorderSizePixel = 0 }, tile)
		local _ = shine
		if art.egg then
			eggView(tile, art.egg, { Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
			text(tile, { Text = art.e, Font = Enum.Font.GothamBlack, TextSize = math.floor(size * 0.26), TextColor3 = PAPER, TextStrokeTransparency = 0.2, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -2), ZIndex = z + 2 })
		elseif art.bird then
			pigeonView(tile, { b = art.bird, m = art.mut or "" }, true, { Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
			text(tile, { Text = art.e, TextSize = math.floor(size * 0.32), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), ZIndex = z + 2 })
		else
			text(tile, { Text = art.e, TextSize = math.floor(size * 0.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = z + 1 })
		end
		if art.rib then
			local rib = new("TextLabel", { Text = Config.T(art.rib), Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = PAPER, BackgroundColor3 = Color3.fromRGB(230, 40, 60), Size = UDim2.fromOffset(size, 16), Position = UDim2.fromOffset(0, 0), ZIndex = z + 3, BorderSizePixel = 0 }, tile)
			local _ = rib
		end
		-- uploaded icon from Creator Dashboard wins when there is one
		local function useIcon(img: string)
			new("ImageLabel", { Image = img, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 2, ScaleType = Enum.ScaleType.Crop }, tile)
		end
		if iconCache[it.key] then
			if iconCache[it.key] ~= "" then
				useIcon(iconCache[it.key])
			end
		elseif it.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return game:GetService("MarketplaceService"):GetProductInfo(it.id, if it.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				local icon = if ok and info and typeof(info.IconImageAssetId) == "number" and info.IconImageAssetId > 0 then "rbxassetid://" .. info.IconImageAssetId else ""
				iconCache[it.key] = icon
				if icon ~= "" and tile.Parent then
					useIcon(icon)
				end
			end)
		end
		return tile
	end
	HUD.storeArt = storeArt
	local function buy(key: string)
		local remote = Remotes:WaitForChild("Buy") :: RemoteEvent
		remote:FireServer(key)
	end
	local storeTab = "featured"
	local function openStore(tab: string?)
		if not Config.StoreEnabled then
			return
		end
		storeTab = tab or storeTab
		local buttons: { [string]: TextButton } = {}
		local items = {}
		for _, it in Config.Store do
			local show = if storeTab == "featured" then it.featured == true else it.tab == storeTab
			if it.key == "starter" and player:GetAttribute("StarterBought") then
				show = false
			end
			if show then
				table.insert(items, it)
			end
		end
		local function refresh()
			local noRandom = player:GetAttribute("NoPaidRandom") ~= false
			for _, it in items do
				local b = buttons[it.key]
				if b then
					if it.attr and player:GetAttribute(it.attr) then
						b.Text = Config.T("owned")
						b.BackgroundColor3 = Color3.fromRGB(220, 225, 230)
					elseif it.random and noRandom then
						b.Text = Config.T("restricted")
						b.BackgroundColor3 = Color3.fromRGB(230, 232, 236)
					elseif it.id == 0 then
						b.Text = Config.T("soon")
						b.BackgroundColor3 = Color3.fromRGB(230, 232, 236)
					else
						b.Text = "R$ " .. priceOf(it)
						b.BackgroundColor3 = Color3.fromRGB(140, 230, 150)
					end
				end
			end
		end
		openModal(Config.T("storeTitle"), nil, function(area)
			local tabs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 0, ZIndex = 22 }, area)
			hlist(tabs, 6)
			for i, tk in { "featured", "eggs", "passes", "boosts", "coins" } do
				local tb = new("TextButton", {
					Text = Config.T("tab_" .. tk),
					Font = Enum.Font.GothamBold,
					TextSize = 15,
					TextColor3 = INK,
					Size = UDim2.fromOffset(96, 36),
					BackgroundColor3 = if tk == storeTab then TAXI else Color3.fromRGB(235, 238, 242),
					LayoutOrder = i,
					ZIndex = 23,
				}, tabs)
				corner(tb, 8)
				tb.Activated:Connect(function()
					openStore(tk)
				end)
			end
			local sf = scroller(area, 340)
			sf.LayoutOrder = 1
			vlist(sf, 8)
			for i, it in items do
				local title = Config.T("store_" .. it.key)
				if it.random then
					title ..= "  [" .. Config.T("oddsTag") .. "]"
				end
				if string.sub(it.key, 1, 5) == "coins" and not player:GetAttribute("FirstCoinsDone") then
					title ..= "  🎁 " .. Config.T("firstBuyTag")
				end
				local desc = Config.T("store_" .. it.key .. "_d")
				local gk = if it.key == "eggRare" then "rare" elseif it.key == "premiumEgg" then "premium" elseif it.key == "premiumEgg10" then "premium10" else nil
				if gk then
					desc ..= "\n" .. Config.T("oddsTag") .. ": " .. Config.GachaOddsText(gk)
				end
				local r, b = row(sf, i, title, desc)
				if it.key == "starter" then
					r.BackgroundColor3 = Color3.fromRGB(255, 240, 200)
				end
				-- thumbnail on the left, text moves right
				local tile = storeArt(r, it, 84, 23)
				tile.AnchorPoint = Vector2.new(0, 0.5)
				tile.Position = UDim2.fromScale(0, 0.5)
				local left = r:FindFirstChildWhichIsA("Frame")
				if left and left ~= tile then
					left.Position = UDim2.fromOffset(94, 0)
					left.Size = UDim2.new(1, -264, 0, 0)
				end
				new("UISizeConstraint", { MinSize = Vector2.new(0, 104) }, r)
				buttons[it.key] = b
				b.Activated:Connect(function()
					buy(it.key)
				end)
			end
		end, refresh)
		refresh()
	end

	HUD.openStore = openStore

	-- egg draw reveal: the egg wobbles, cracks, then the pigeon(s) appear with rarity colours + odds
	local gachaRemote = Remotes:WaitForChild("Gacha") :: RemoteEvent
	gachaRemote.OnClientEvent:Connect(function(which: string, results: { { b: string, m: string } })
		local best = 1
		for _, rec in results do
			local b = Config.Breeds[rec.b]
			best = math.max(best, b and b.rarity or 1)
		end
		local rc = Config.Rarities[best].color
		openModal(Config.T("gachaTitle"), Config.GachaOddsText(which), function(area)
			local stage = new("Frame", { Size = UDim2.new(1, 0, 0, 230), BackgroundColor3 = rc:Lerp(Color3.new(0, 0, 0), 0.65), LayoutOrder = 1, ZIndex = 22 }, area)
			corner(stage, 12)
			local look = EGG_LOOK[which] or EGG_LOOK.premium
			-- glow disc behind the egg
			local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(190, 190), BackgroundColor3 = look.glow, BackgroundTransparency = 0.55, ZIndex = 23 }, stage)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, glow)
			local egg, eggModel = eggView(stage, which, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, 220), ZIndex = 24 })
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				text(glow, { Text = "✨", TextSize = 22, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 100, 0.5, math.sin(a) * 100), ZIndex = 25 })
			end
			if Audio then
				Audio.play("coin", nil, 0.7)
			end
			task.spawn(function()
				-- wobble harder and harder, then crack
				for i = 1, 14 do
					local tilt = math.rad((if i % 2 == 0 then 1 else -1) * (6 + i * 2))
					eggModel:PivotTo(CFrame.Angles(0, i * 0.5, tilt))
					glow.Size = UDim2.fromOffset(190 + i * 8, 190 + i * 8)
					glow.Rotation = i * 8
					task.wait(0.09)
				end
				egg.Visible = false
				glow.Visible = false
				if Audio then
					Audio.play(if best >= 7 then "win" else "coin", nil, 1)
				end
				local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 23 }, stage)
				local n = #results
				local cell = if n > 1 then 104 else 200
				new("UIGridLayout", { CellSize = UDim2.fromOffset(cell, if n > 1 then 104 else 220), CellPadding = UDim2.fromOffset(4, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
				for i, rec in results do
					local b = Config.Breeds[rec.b]
					local rar = Config.Rarities[b and b.rarity or 1]
					local c = new("Frame", { BackgroundColor3 = rar.color:Lerp(PAPER, 0.5), LayoutOrder = i, ZIndex = 24 }, grid)
					corner(c, 10)
					vlist(c, 0, Enum.HorizontalAlignment.Center)
					pigeonView(c, rec, true, { Size = UDim2.new(1, 0, 0.7, 0), LayoutOrder = 0, ZIndex = 25 })
					text(c, { Text = Config.Name(rec), TextSize = if n > 1 then 11 else 16, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = 25 }, UDim.new(1, 0))
					text(c, { Text = Config.T("r_" .. rar.key), Font = Enum.Font.GothamBold, TextSize = if n > 1 then 11 else 15, TextColor3 = rar.color:Lerp(INK, 0.3), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2, ZIndex = 25 }, UDim.new(1, 0))
					if n > 1 then
						task.wait(0.12)
					end
				end
			end)
			local again = button(area, Config.T("gachaAgain"), Color3.fromRGB(140, 230, 150), 220)
			again.LayoutOrder = 2
			again.ZIndex = 23
			again.Activated:Connect(function()
				buy(if which == "rare" then "eggRare" elseif which == "premium10" then "premiumEgg10" else "premiumEgg")
			end)
		end, nil)
	end)

	-- feedback: type + one line, sent with context (level, coins, device) to the developer
	local function openFeedback()
		local kind = "bug"
		local kindButtons: { [string]: TextButton } = {}
		openModal(Config.T("fbTitle"), Config.T("fbBody"), function(area)
			local row1 = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 1, ZIndex = 22 }, area)
			hlist(row1, 6)
			for i, k in { "bug", "idea", "hard", "easy" } do
				local b = new("TextButton", { Text = Config.T("fb_" .. k), Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = INK, Size = UDim2.fromOffset(118, 40), BackgroundColor3 = if k == kind then TAXI else Color3.fromRGB(235, 238, 242), LayoutOrder = i, ZIndex = 23 }, row1)
				corner(b, 8)
				kindButtons[k] = b
				b.Activated:Connect(function()
					kind = k
					for kk, bb in kindButtons do
						bb.BackgroundColor3 = if kk == kind then TAXI else Color3.fromRGB(235, 238, 242)
					end
				end)
			end
			local box = new("TextBox", {
				Text = "",
				PlaceholderText = Config.T("fbPlaceholder"),
				Font = Enum.Font.Gotham,
				TextSize = 16,
				TextColor3 = INK,
				TextWrapped = true,
				ClearTextOnFocus = false,
				MultiLine = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Size = UDim2.new(1, 0, 0, 110),
				BackgroundColor3 = Color3.fromRGB(246, 248, 250),
				LayoutOrder = 2,
				ZIndex = 23,
			}, area)
			corner(box, 8)
			padding(box, 10, 8)
			local send = button(area, Config.T("fbSend"), Color3.fromRGB(140, 230, 150), 200)
			send.LayoutOrder = 3
			send.ZIndex = 23
			send.Activated:Connect(function()
				local msg = string.sub(box.Text, 1, Config.FeedbackMax)
				if #msg < 3 then
					return
				end
				local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "mobile" elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then "console" else "pc"
				local remote = Remotes:WaitForChild("Feedback") :: RemoteEvent
				remote:FireServer(kind, msg, device)
				closeModal()
			end)
		end, nil)
	end
	bFb.Activated:Connect(openFeedback)

	-- controls help (also opened from the welcome screen)
	local function openHelp()
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		openModal(Config.T("helpTitle"), nil, function(area)
			local sf = scroller(area, 360)
			sf.LayoutOrder = 1
			vlist(sf, 6)
			local lines = if touch then Config.HelpTouch else Config.HelpKeys
			for i, l in lines do
				local r = new("Frame", { BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(246, 248, 250) else PAPER, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = 23 }, sf)
				corner(r, 8)
				padding(r, 10, 6)
				hlist(r, 10)
				local key = text(r, { Text = Config.T(l[1]), Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(40, 110, 190), LayoutOrder = 1, ZIndex = 24 }, UDim.new(0, 130))
				key.TextXAlignment = Enum.TextXAlignment.Left
				text(r, { Text = Config.T(l[2]), Font = Enum.Font.Gotham, TextSize = 15, LayoutOrder = 2, ZIndex = 24 }, UDim.new(0, 380))
			end
			local tipsTitle = text(sf, { Text = Config.T("helpTips"), Font = Enum.Font.FredokaOne, TextSize = 20, LayoutOrder = 100, ZIndex = 23 })
			local _ = tipsTitle
			for i, k in { "tip1", "tip2", "tip3", "tip4", "tip5", "tip6" } do
				text(sf, { Text = "• " .. Config.T(k), Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = MUTE, LayoutOrder = 100 + i, ZIndex = 23 }, UDim.new(1, -8))
			end
		end, nil)
	end
	bHelp.Activated:Connect(openHelp)

	-- language picker (saved with your data; most text switches at once, the rest on rejoin)
	bLang.Activated:Connect(function()
		openModal(Config.T("langTitle"), nil, function(area)
			local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 22 }, area)
			new("UIGridLayout", { CellSize = UDim2.fromOffset(170, 46), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
			for i, l in Config.Languages do
				local b = new("TextButton", { Text = l.name, Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = INK, BackgroundColor3 = if Config.Lang() == l.code then TAXI else Color3.fromRGB(235, 238, 242), LayoutOrder = i, ZIndex = 23 }, grid)
				corner(b, 8)
				b.Activated:Connect(function()
					local remote = Remotes:WaitForChild("SetLang") :: RemoteEvent
					remote:FireServer(l.code)
					Config.SetLang(l.code)
					closeModal()
					showToast(Config.T("langNext"), 4)
				end)
			end
		end, nil)
	end)
	HUD.openHelp = openHelp

	-- contextual offers: a small card that can be dismissed (each kind at most every 10 minutes)
	local offerCard = card(gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), Visible = false, BackgroundColor3 = Color3.fromRGB(255, 246, 214) })
	padding(offerCard, 16, 10)
	vlist(offerCard, 6, Enum.HorizontalAlignment.Center)
	addScale(offerCard)
	local offerArtHolder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(96, 96), LayoutOrder = 0 }, offerCard)
	local offerTitle = text(offerCard, { Text = Config.T("offerTitle"), Font = Enum.Font.FredokaOne, TextSize = 20, LayoutOrder = 1 })
	local offerBody = text(offerCard, { TextSize = 15, LayoutOrder = 2 }, UDim.new(0, 320))
	local offerRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, offerCard)
	hlist(offerRow, 8)
	local offerBuy = button(offerRow, "", Color3.fromRGB(140, 230, 150), 150)
	offerBuy.LayoutOrder = 1
	local offerNo = button(offerRow, Config.T("offerLater"), PAPER, 130)
	offerNo.LayoutOrder = 2
	local offerKey = ""
	local offerAt: { [string]: number } = { _any = os.clock() + 120 }
	local function offer(key: string, bodyKey: string)
		if not Config.StoreEnabled then
			return
		end
		local it = nil
		for _, x in Config.Store do
			if x.key == key then
				it = x
			end
		end
		if not it or it.id == 0 or (it.attr and player:GetAttribute(it.attr)) then
			return
		end
		if os.clock() < (offerAt[key] or 0) or os.clock() < (offerAt._any or 0) or offerCard.Visible then
			return
		end
		offerAt[key] = os.clock() + Config.OfferEach
		offerAt._any = os.clock() + Config.OfferGap
		offerKey = key
		offerTitle.Text = Config.T("offerTitle") .. " · " .. Config.T("store_" .. key)
		offerBody.Text = Config.T(bodyKey)
		offerBuy.Text = "R$ " .. priceOf(it)
		offerArtHolder:ClearAllChildren()
		storeArt(offerArtHolder, it, 96, 2)
		offerCard.Visible = true
		task.delay(12, function()
			if offerKey == key then
				offerCard.Visible = false
			end
		end)
	end
	offerBuy.Activated:Connect(function()
		offerCard.Visible = false
		buy(offerKey)
	end)
	offerNo.Activated:Connect(function()
		offerCard.Visible = false
	end)
	HUD.offer = offer

	-- ask (once per session, the prompt itself is limited by Roblox) to allow notifications,
	-- e.g. "your egg hatched" while away. Never required to play.
	local askedNotify = false
	local function askNotify()
		if askedNotify then
			return
		end
		askedNotify = true
		local ENS = game:GetService("ExperienceNotificationService")
		local ok, can = pcall(function()
			return ENS:CanPromptOptInAsync()
		end)
		if ok and can then
			pcall(function()
				ENS:PromptOptIn()
			end)
		end
	end
	HUD.askNotify = askNotify
	task.delay(900, askNotify)
	-- starter pack: once, some minutes into play
	task.delay(Config.Boost.starterOfferAfter, function()
		if not player:GetAttribute("StarterBought") and not player:GetAttribute("StarterSeen") then
			offer("starter", "offerStarter")
			buy("_starterSeen")
		end
	end)

	local function openGuards()
		local buttons: { [string]: TextButton } = {}
		local function refresh()
			local raw = player:GetAttribute("Guards")
			local exp: { [string]: number } = {}
			if typeof(raw) == "string" and raw ~= "" then
				for _, part in string.split(raw, ",") do
					local kv = string.split(part, ":")
					exp[kv[1]] = tonumber(kv[2]) or 0
				end
			end
			local nowUnix = os.time()
			local active = player:GetAttribute("Guard")
			for _, c in Config.Creatures do
				local b = buttons[c.key]
				if b then
					local left = (exp[c.key] or 0) - nowUnix
					local duty = if left > 0 then "\n" .. Config.T("guardLeft", Config.Clock(left)) else ""
					if left > 0 and active == c.key then
						b.Text = Config.T("guardOn") .. duty
						b.BackgroundColor3 = Color3.fromRGB(140, 230, 150)
					elseif left > 0 then
						b.Text = Config.T("guardSet") .. duty
						b.BackgroundColor3 = TAXI
					else
						b.Text = Config.T("guardLocked")
						b.BackgroundColor3 = Color3.fromRGB(225, 228, 232)
					end
				end
			end
		end
		openModal(Config.T("guardsTitle"), Config.T("guardsBody"), function(area)
			for i, c in Config.Creatures do
				local _, b = row(area, i, Config.T("c_" .. c.key), Config.T("c_" .. c.key .. "_d"))
				buttons[c.key] = b
				b.Activated:Connect(function()
					local remote = Remotes:WaitForChild("SetGuard") :: RemoteEvent
					remote:FireServer(c.key)
				end)
			end
		end, refresh)
		refresh()
	end
	bGuards.Activated:Connect(openGuards)


	local function recOf(m: Instance): { b: string, m: string }
		local b = m:GetAttribute("Breed")
		local mu = m:GetAttribute("Mutation")
		return { b = if typeof(b) == "string" then b else "street", m = if typeof(mu) == "string" then mu else "" }
	end

	local dexMut = ""
	local function openDex()
		local raw = player:GetAttribute("Dex")
		local have = {}
		if typeof(raw) == "string" and raw ~= "" then
			for _, k in string.split(raw, ",") do
				have[k] = true
			end
		end
		local total = #Config.BreedOrder * #Config.DexMutations
		local count = num("DexCount")
		openModal(Config.T("dexTitle"), Config.T("dexBody", count, total, math.floor(count * Config.DexBonus * 100 + 0.5)), function(area)
			-- mutation tabs
			local tabs = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 40), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 4, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X, LayoutOrder = 1, ZIndex = 22 }, area)
			hlist(tabs, 6)
			for i, mu in Config.DexMutations do
				local n = 0
				for _, b in Config.BreedOrder do
					if have[b .. "|" .. mu] then
						n += 1
					end
				end
				local tb = new("TextButton", {
					Text = (if mu == "" then Config.T("normal") else Config.T("m_" .. mu)) .. " " .. n .. "/" .. #Config.BreedOrder,
					Font = Enum.Font.GothamBold,
					TextSize = 13,
					TextColor3 = INK,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 32),
					BackgroundColor3 = if mu == dexMut then TAXI else Color3.fromRGB(235, 238, 242),
					LayoutOrder = i,
					ZIndex = 23,
				}, tabs)
				padding(tb, 10, 0)
				corner(tb, 8)
				tb.Activated:Connect(function()
					dexMut = mu
					openDex()
				end)
			end
			local sf = scroller(area, 330)
			sf.LayoutOrder = 2
			new("UIGridLayout", { CellSize = UDim2.fromOffset(98, 112), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
			for order, b in Config.BreedOrder do
				local info = Config.Breeds[b]
				local rar = Config.Rarities[info.rarity]
				local got = have[b .. "|" .. dexMut] == true
				local cell = new("Frame", { BackgroundColor3 = if got then rar.color:Lerp(PAPER, 0.55) else Color3.fromRGB(230, 233, 237), LayoutOrder = order, ZIndex = 23 }, sf)
				corner(cell, 8)
				padding(cell, 4, 4)
				vlist(cell, 0, Enum.HorizontalAlignment.Center)
				pigeonView(cell, { b = b, m = dexMut }, got, { Size = UDim2.fromOffset(86, 62), LayoutOrder = 0, ZIndex = 24 })
				text(cell, {
					Text = if got then Config.Name({ b = b, m = dexMut }) else Config.T("unknown"),
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Center,
					LayoutOrder = 1,
					ZIndex = 24,
				}, UDim.new(1, 0))
				text(cell, {
					Text = Config.T("r_" .. rar.key),
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = rar.color:Lerp(INK, 0.35),
					TextXAlignment = Enum.TextXAlignment.Center,
					LayoutOrder = 2,
					ZIndex = 24,
				}, UDim.new(1, 0))
			end
		end, nil)
	end
	bDex.Activated:Connect(openDex)

	local function openTalents()
		local buttons: { [string]: TextButton } = {}
		local header: TextLabel? = nil
		local function refresh()
			local pts = num("TalentPts")
			if header then
				header.Text = Config.T("talPoints", pts)
			end
			for _, t in Config.Talents do
				local b = buttons[t.key]
				if b then
					local lv = num("Tal_" .. t.key)
					local cap = Config.TalentCap(t, num("Rebirths"))
					if lv >= cap then
						b.Text = Config.T("maxed") .. "\n" .. Config.T("lvl", lv)
						b.BackgroundColor3 = Color3.fromRGB(220, 225, 230)
					else
						b.Text = "+1\n" .. Config.T("lvl", lv) .. " / " .. cap
						b.BackgroundColor3 = if pts > 0 then TAXI else Color3.fromRGB(230, 232, 236)
					end
				end
			end
		end
		local level = math.max(1, num("Level"))
		openModal(Config.T("talTitle", level), Config.T("talBody"), function(area)
			header = text(area, { TextSize = 18, LayoutOrder = 0, ZIndex = 23, TextColor3 = Color3.fromRGB(40, 110, 190) })
			text(area, { Text = Config.T("talCapNote"), Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = MUTE, LayoutOrder = 0, ZIndex = 23 }, UDim.new(1, 0))
			for i, t in Config.Talents do
				local _, b = row(area, i, Config.T("tal_" .. t.key), Config.T("tal_" .. t.key .. "_d"))
				buttons[t.key] = b
				b.Activated:Connect(function()
					local remote = Remotes:WaitForChild("Talent") :: RemoteEvent
					remote:FireServer(t.key)
				end)
			end
		end, refresh)
		refresh()
	end
	bTal.Activated:Connect(openTalents)

	local function openRebirth()
		local n = num("Rebirths")
		local goBtn: TextButton? = nil
		local costLine: TextLabel? = nil
		local function refresh()
			if costLine then
				costLine.Text = Config.T("rebirthCost", Config.Short(num("Coins")), Config.Short(Config.RebirthCost(n)))
			end
			if goBtn then
				goBtn.BackgroundColor3 = if num("Coins") >= Config.RebirthCost(n) then Color3.fromRGB(255, 160, 230) else Color3.fromRGB(230, 232, 236)
			end
		end
		openModal(Config.T("rebirthTitle", n + 1), Config.T("rebirthBody"), function(area)
			text(area, { Text = Config.T("rebirthNow", math.floor(n * Config.Rebirth.incomePer * 100)), TextSize = 16, LayoutOrder = 1, ZIndex = 23, TextColor3 = Color3.fromRGB(190, 60, 150) })
			if n >= Config.Rebirth.max then
				text(area, { Text = Config.T("rebirthMax"), TextSize = 16, LayoutOrder = 2, ZIndex = 23 })
				return
			end
			costLine = text(area, { TextSize = 16, LayoutOrder = 2, ZIndex = 23 })
			local need = Config.Rarities[Config.RebirthNeed(n)]
			text(area, { Text = Config.T("rebirthNeed", Config.T("r_" .. need.key)), TextSize = 16, LayoutOrder = 3, ZIndex = 23, TextColor3 = need.color:Lerp(INK, 0.3) })
			local b = button(area, Config.T("rebirthGo"), Color3.fromRGB(255, 160, 230), 200)
			b.LayoutOrder = 4
			b.ZIndex = 23
			goBtn = b
			b.Activated:Connect(function()
				local remote = Remotes:WaitForChild("Rebirth") :: RemoteEvent
				remote:FireServer()
				closeModal()
			end)
		end, refresh)
		refresh()
	end
	bReb.Activated:Connect(openRebirth)

	local function openStyle()
		local skinButtons: { [string]: TextButton } = {}
		local hatButtons: { [string]: TextButton } = {}
		local function current(): (string, string)
			local sk = player:GetAttribute("Skin")
			local h = player:GetAttribute("Hat")
			return if typeof(sk) == "string" then sk else "", if typeof(h) == "string" then h else ""
		end
		local function hasLegend(): boolean
			local raw = player:GetAttribute("Dex")
			if typeof(raw) ~= "string" then
				return false
			end
			for _, k in string.split(raw, ",") do
				local br = Config.Breeds[string.split(k, "|")[1]]
				if br and br.rarity >= 5 then
					return true
				end
			end
			return false
		end
		local function refresh()
			local sk, h = current()
			for key, b in skinButtons do
				b.BackgroundColor3 = if key == sk or (sk == "" and key == "street|") then TAXI else Color3.fromRGB(244, 247, 250)
			end
			for key, b in hatButtons do
				local locked = key == "crown" and not hasLegend()
				b.BackgroundColor3 = if key == h then TAXI elseif locked then Color3.fromRGB(225, 228, 232) else Color3.fromRGB(244, 247, 250)
			end
		end
		local function send(skin: string, hat: string)
			local remote = Remotes:WaitForChild("SetLook") :: RemoteEvent
			remote:FireServer(skin, hat)
		end
		openModal(Config.T("styleTitle"), nil, function(area)
			text(area, { Text = Config.T("styleSkins"), TextSize = 16, LayoutOrder = 1, ZIndex = 23 }, UDim.new(1, 0))
			local sf = scroller(area, 170)
			sf.LayoutOrder = 2
			new("UIGridLayout", { CellSize = UDim2.fromOffset(120, 44), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
			local keys = { "street|" }
			local raw = player:GetAttribute("Dex")
			if typeof(raw) == "string" and raw ~= "" then
				for _, k in string.split(raw, ",") do
					if k ~= "street|" then
						table.insert(keys, k)
					end
				end
			end
			for i, k in keys do
				local parts = string.split(k, "|")
				local rec = { b = parts[1], m = parts[2] or "" }
				if Config.Breeds[rec.b] then
					local rar = Config.Rarities[Config.Breeds[rec.b].rarity]
					local b = new("TextButton", { Text = Config.Name(rec), TextWrapped = true, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = INK, LayoutOrder = i, ZIndex = 23 }, sf)
					corner(b, 10)
					new("UIStroke", { Color = rar.color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
					skinButtons[k] = b
					b.Activated:Connect(function()
						local _, h = current()
						send(if k == "street|" then "" else k, h)
					end)
				end
			end
			text(area, { Text = Config.T("styleHats"), TextSize = 16, LayoutOrder = 3, ZIndex = 23 }, UDim.new(1, 0))
			local hf = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, ZIndex = 22 }, area)
			new("UIGridLayout", { CellSize = UDim2.fromOffset(120, 40), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, hf)
			for i, h in PigeonModel.HATS do
				local b = new("TextButton", { Text = Config.T("hat_" .. h), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = INK, LayoutOrder = i, ZIndex = 23 }, hf)
				corner(b, 10)
				stroke(b)
				hatButtons[h] = b
				b.Activated:Connect(function()
					if h == "crown" and not hasLegend() then
						showToast(Config.T("crownLocked"), 2.5)
						return
					end
					local sk = current()
					send(sk, h)
				end)
			end
		end, refresh)
		refresh()
	end
	bStyle.Activated:Connect(openStyle)

	local function openBreeding()
		local chosen: { number } = {}
		local slotButtons: { [number]: TextButton } = {}
		local startBtn: TextButton? = nil
		local statusText: TextLabel? = nil
		local function myBirds(): { Instance }
			local out = {}
			local f = workspace:FindFirstChild("CoopBirds")
			if f then
				for _, m in f:GetChildren() do
					if m:GetAttribute("Owner") == player.UserId then
						table.insert(out, m)
					end
				end
			end
			table.sort(out, function(x, y)
				return (x:GetAttribute("Slot") or 0) < (y:GetAttribute("Slot") or 0)
			end)
			return out
		end
		local function refresh()
			local t = workspace:GetServerTimeNow()
			local ready = num("EggReadyAt")
			for slot, b in slotButtons do
				b.BackgroundColor3 = if table.find(chosen, slot) then TAXI else Color3.fromRGB(244, 247, 250)
			end
			local st = statusText
			local sb = startBtn
			if not st or not sb then
				return
			end
			if ready > 0 then
				sb.Visible = false
				st.Text = if t >= ready then Config.T("breedReady") else Config.T("breedBusy", Config.Clock(ready - t))
			elseif #chosen == 2 then
				local birds = {}
				for _, m in myBirds() do
					birds[m:GetAttribute("Slot")] = recOf(m)
				end
				local a, b = birds[chosen[1]], birds[chosen[2]]
				if a and b then
					local cost = Config.BreedCost(a, b)
					sb.Visible = true
					sb.Text = Config.T("breedStart", Config.Short(cost), Config.Clock(Config.BreedTime(a, b)))
					sb.BackgroundColor3 = if num("Coins") >= cost then TAXI else Color3.fromRGB(255, 190, 180)
					st.Text = ""
				end
			else
				sb.Visible = false
				st.Text = if #myBirds() < 2 then Config.T("breedNeed") else ""
			end
		end
		openModal(Config.T("breedTitle"), Config.T("breedBody"), function(area)
			statusText = text(area, { TextSize = 16, TextColor3 = Color3.fromRGB(150, 60, 110), LayoutOrder = 1, ZIndex = 23 }, UDim.new(1, 0))
			local sf = scroller(area, 230)
			sf.LayoutOrder = 2
			new("UIGridLayout", { CellSize = UDim2.fromOffset(160, 54), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
			for _, m in myBirds() do
				local slot = m:GetAttribute("Slot") :: number
				local rec = recOf(m)
				local rar = Config.Rarities[(Config.Breeds[rec.b] or Config.Breeds.street).rarity]
				local b = new("TextButton", {
					Text = Config.Name(rec) .. "\n" .. Config.T("r_" .. rar.key),
					TextWrapped = true,
					Font = Enum.Font.GothamBold,
					TextSize = 13,
					TextColor3 = INK,
					BackgroundColor3 = Color3.fromRGB(244, 247, 250),
					LayoutOrder = slot,
					ZIndex = 23,
				}, sf)
				corner(b, 10)
				new("UIStroke", { Color = rar.color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
				slotButtons[slot] = b
				b.Activated:Connect(function()
					local i = table.find(chosen, slot)
					if i then
						table.remove(chosen, i)
					elseif #chosen < 2 then
						table.insert(chosen, slot)
					else
						chosen[1] = chosen[2]
						chosen[2] = slot
					end
					refresh()
				end)
			end
			local sb = button(area, "", TAXI, 260)
			sb.LayoutOrder = 3
			sb.ZIndex = 23
			sb.Visible = false
			sb.Activated:Connect(function()
				if #chosen == 2 then
					local remote = Remotes:WaitForChild("Breed") :: RemoteEvent
					remote:FireServer(chosen[1], chosen[2])
					table.clear(chosen)
				end
			end)
			startBtn = sb
		end, refresh)
		refresh()
	end
	Interact.onNest = openBreeding
	bUp.Activated:Connect(openUpgrades)
	bStore.Activated:Connect(function()
		openStore()
	end)
	bGift.Activated:Connect(function()
		local remote = Remotes:WaitForChild("Gift") :: RemoteEvent
		remote:FireServer()
	end)


	openModal(Config.T("welcomeTitle"), Config.T("welcomeBody"), function(area)
		local hb = button(area, Config.T("helpOpen"), Color3.fromRGB(200, 230, 255), 260)
		hb.LayoutOrder = 1
		hb.ZIndex = 23
		hb.Activated:Connect(function()
			if HUD.openHelp then
				HUD.openHelp()
			end
		end)
	end, nil)

	-- touch controls: joystick on the left, action buttons on the right
	local touchUI = UserInputService.TouchEnabled
	local dartBtn: TextButton? = nil
	local grabBtn: TextButton? = nil
	local gustBtn: TextButton? = nil
	local skillBtn: TextButton? = nil
	local dropBtn: TextButton? = nil
	if touchUI then
		toast.AnchorPoint = Vector2.new(0.5, 0.5)
		toast.Position = UDim2.new(0.5, 0, 0.6, 0)
		local pad = new("Frame", { Size = UDim2.fromOffset(170, 170), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24), BackgroundColor3 = PAPER, BackgroundTransparency = 0.5 }, gui)
		corner(pad, 85)
		stroke(pad)
		addScale(pad)
		local knob = new("Frame", { Size = UDim2.fromOffset(66, 66), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = TAXI }, pad)
		corner(knob, 33)
		local active: InputObject? = nil
		local function update(input: InputObject)
			local c = pad.AbsolutePosition + pad.AbsoluteSize / 2
			local d = Vector2.new(input.Position.X, input.Position.Y) - c
			local m = 66 * uiScale
			if d.Magnitude > m then
				d = d.Unit * m
			end
			knob.Position = UDim2.new(0.5, d.X / uiScale, 0.5, d.Y / uiScale)
			Flight.touchMove = Vector2.new(d.X / m, -d.Y / m)
		end
		pad.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch and not active then
				active = input
				update(input)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if input == active then
				update(input)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input == active then
				active = nil
				knob.Position = UDim2.fromScale(0.5, 0.5)
				Flight.touchMove = Vector2.zero
			end
		end)

		local CW, CH = 340, 270
		local cluster = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(CW, CH) }, gui)
		addScale(cluster)
		-- bigger buttons, the ones used while flying (flap, drop, dive) closest to the right thumb
		-- name, label key, x, y, size, colour
		local layout = {
			{ "flap", "btnFlap", CW - 122, CH - 122, 118, TAXI },
			{ "drop", "btnDrop", CW - 212, CH - 84, 80, Color3.fromRGB(255, 250, 235) },
			{ "dive", "btnDive", CW - 108, CH - 200, 72, Color3.fromRGB(150, 205, 255) },
			{ "peck", "btnPeck", CW - 214, CH - 176, 80, Color3.fromRGB(255, 170, 120) },
			{ "dart", "btnDart", CW - 300, CH - 132, 72, Color3.fromRGB(200, 230, 255) },
			{ "gust", "btnGust", CW - 300, CH - 214, 66, Color3.fromRGB(190, 240, 210) },
			{ "grab", "btnInteract", CW - 200, CH - 270, 78, Color3.fromRGB(140, 230, 150) },
			{ "coo", "btnCoo", CW - 60, CH - 262, 48, PAPER },
			{ "skill", "btnSkill", CW - 296, CH - 58, 58, Color3.fromRGB(205, 160, 255) },
		}
		for _, l in layout do
			local b = new("TextButton", {
				Text = Config.T(l[2]),
				Font = Enum.Font.GothamBold,
				TextSize = if l[5] > 80 then 20 else 14,
				TextColor3 = INK,
				TextWrapped = true,
				BackgroundColor3 = l[6],
				BackgroundTransparency = 0.1,
				Position = UDim2.fromOffset(l[3], l[4]),
				Size = UDim2.fromOffset(l[5], l[5]),
				AutoButtonColor = true,
			}, cluster)
			corner(b, l[5] // 2)
			stroke(b)
			local name = l[1]
			b.MouseButton1Down:Connect(function()
				Flight.action(name, true)
			end)
			b.MouseButton1Up:Connect(function()
				Flight.action(name, false)
			end)
			b.MouseLeave:Connect(function()
				if name == "flap" or name == "dive" then
					Flight.action(name, false)
				end
			end)
			if name == "grab" then
				grabBtn = b
			end
			if name == "skill" then
				skillBtn = b
			elseif name == "drop" then
				dropBtn = b
			end
			if name == "dart" then
				dartBtn = b
			elseif name == "gust" then
				gustBtn = b
			end
		end
	end

	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		local s = Flight.state
		Interact.update(s.ready and s.pos or nil)
		-- the touch "Grab" button lights up and pulses only when there is something to use
		if grabBtn then
			local on = Interact.hasTarget()
			grabBtn.BackgroundTransparency = if on then 0 else 0.65
			grabBtn.TextTransparency = if on then 0 else 0.5
			local pulse = if on then 1 + 0.06 * math.sin(os.clock() * 8) else 1
			grabBtn.Size = UDim2.fromOffset(78 * pulse, 78 * pulse)
		end
		staFill.Size = UDim2.fromScale(math.clamp(s.sta / 100, 0, 1), 1)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local t = workspace:GetServerTimeNow()
		local darts = math.floor(num("Darts"))
		local gustLeft = math.max(0, math.ceil(num("GustReadyAt") - t))
		atkText.Text = Config.T("darts") .. " " .. string.rep("●", darts) .. string.rep("○", math.max(0, Config.Combat.DartCharges - darts)) .. "   " .. Config.T("gust") .. " " .. (if gustLeft > 0 then gustLeft .. "s" else Config.T("ready"))
		if dartBtn then
			dartBtn.Text = Config.T("btnDart") .. "\n" .. string.rep("●", darts)
		end
		if gustBtn then
			gustBtn.Text = if gustLeft > 0 then tostring(gustLeft) else Config.T("btnGust")
		end
		local bombsN = math.floor(num("Bombs"))
		local bombMax = math.max(1, math.floor(num("BombMax")))
		atkText.Text ..= "   " .. Config.T("bombs") .. " " .. bombsN .. "/" .. bombMax
		if dropBtn then
			dropBtn.Text = Config.T("btnDrop") .. "\n" .. bombsN .. "/" .. bombMax
			dropBtn.BackgroundTransparency = if bombsN > 0 then 0.1 else 0.55
		end
		local skKey = Flight.skillKey()
		local skLeft = math.max(0, math.ceil(num("SkillReadyAt") - t))
		local skName = Config.T("sk_" .. skKey)
		skillText.Text = "✦ " .. (if skLeft > 0 then Config.T("skillCd", skName, skLeft .. "s") else Config.T("skillReady", skName))
		if skillBtn then
			skillBtn.Text = if skLeft > 0 then tostring(skLeft) else Config.T("btnSkill")
			skillBtn.BackgroundTransparency = if skLeft > 0 then 0.5 else 0.1
		end
		-- the menu button blinks when there are unspent talent points
		menuToggle.BackgroundColor3 = if not menu.Visible and num("TalentPts") > 0 and math.floor(os.clock() * 2) % 2 == 0 then TAXI else PAPER
		local coinsNow = num("Coins")
		coinText.Text = Config.Short(coinsNow)
		if lastCoins >= 0 and coinsNow > lastCoins then
			coinPop(coinsNow - lastCoins)
		end
		lastCoins = coinsNow
		local combo = num("Combo")
		local comboAge = t - num("ComboAt")
		comboText.Visible = combo >= 2 and comboAge < Config.ComboWindow
		if comboText.Visible then
			comboText.Text = Config.T("combo", combo)
		end
		local ev = workspace:GetAttribute("Event")
		if typeof(ev) == "string" and ev ~= "" then
			local ends = workspace:GetAttribute("EventEndsAt")
			local secs = math.max(0, math.ceil((if typeof(ends) == "number" then ends else t) - t))
			eventCard.Visible = true
			eventTitle.Text = Config.T("ev_" .. ev) .. string.format("  %d:%02d", secs // 60, secs % 60)
			eventDesc.Text = Config.T("ev_" .. ev .. "_d")
		else
			eventCard.Visible = false
		end
		incomeText.Text = Config.T("perSec", Config.Short(num("Income")))
		local cap = Config.BaseCarry + num("Up_carry") + (player:GetAttribute("Bag") and 1 or 0)
		carryText.Text = Config.T("carry", num("CarryCount"), cap)
		local plot = player:GetAttribute("Plot")
		local filled = 0
		local birds = workspace:FindFirstChild("CoopBirds")
		if birds then
			for _, m in birds:GetChildren() do
				if m:GetAttribute("Owner") == player.UserId then
					filled += 1
				end
			end
		end
		coopText.Text = Config.T("coop", filled, math.min(Config.MaxSlots, Config.BaseSlots + num("Up_slots")))

		-- level, xp, bounty, drafting
		local level = math.max(1, num("Level"))
		lvText.Text = Config.T("lvShort", level)
		xpFill.Size = UDim2.fromScale(math.clamp(num("XP") / Config.XPNeed(level), 0, 1), 1)
		local pts = num("TalentPts")
		bTal.Text = if pts > 0 then Config.T("btnTalents") .. " (" .. pts .. ")" else Config.T("btnTalents")
		bTal.BackgroundColor3 = if pts > 0 and math.floor(os.clock() * 2) % 2 == 0 then TAXI else Color3.fromRGB(160, 220, 255)
		bountyText.Visible = player:GetAttribute("Bounty") == true
		draftText.Visible = Flight.drafting == true

		-- quests
		local tutStep = num("TutStep")
		if tutStep > 0 then
			local stat = player:GetAttribute("TutStat")
			qTitle.Text = Config.T("questTitle") .. " " .. tutStep .. "/" .. #Config.Tutorial
			qLines[1].Text = "▶ " .. Config.T("tut_" .. tostring(stat)) .. "  " .. math.floor(num("TutP")) .. "/" .. math.floor(num("TutN"))
			qLines[1].TextColor3 = INK
			qLines[1].Visible = true
			for i = 2, 4 do
				qLines[i].Visible = false
			end
		else
			qTitle.Text = Config.T("dailyTitle")
			local raw = player:GetAttribute("Daily")
			local parts = if typeof(raw) == "string" and raw ~= "" then string.split(raw, ",") else {}
			for i = 1, 3 do
				local q = parts[i] and string.split(parts[i], ":")
				local l = qLines[i]
				if q and #q == 4 then
					local done = q[4] == "1"
					l.Text = (if done then "✓ " else "• ") .. Config.T("q_" .. q[1]) .. "  " .. q[2] .. "/" .. q[3]
					l.TextColor3 = if done then GREEN else INK
					l.Visible = true
				else
					l.Visible = false
				end
			end
			qLines[4].Visible = true
			qLines[4].Text = if player:GetAttribute("DailyChest") == true then Config.T("chestDone") else Config.T("chestTodo")
			qLines[4].TextColor3 = MUTE
		end
		local playAt = num("PlayNextAt")
		qPlay.Visible = playAt > 0 and questOpen
		if playAt > 0 then
			qPlay.Text = Config.T("playNext", Config.Clock(playAt - os.time()))
		end
		qLounge.Visible = player:GetAttribute("Lounging") == true
		local safeLeft = num("SafeUntil") - t
		qSafe.Visible = safeLeft > 0
		if safeLeft > 0 then
			qSafe.Text = "🛡 " .. Config.T("safeOn", Config.Clock(safeLeft))
		end
		local boosts = {}
		if num("ShieldUntil") > t then
			table.insert(boosts, "🫧 " .. Config.T("shieldOn", Config.Clock(num("ShieldUntil") - t)))
		end
		if num("GrabBoostUntil") > t then
			table.insert(boosts, "🦅 " .. Config.T("grabBoostOn", Config.Clock(num("GrabBoostUntil") - t)))
		end
		qBoost.Visible = #boosts > 0
		qBoost.Text = table.concat(boosts, "   ")
		qTitle.Text ..= if questOpen then "  ▾" else "  ▸"
		if not questOpen then
			for i = 1, 4 do
				qLines[i].Visible = false
			end
			qLounge.Visible = false
		end
		local reb = num("Rebirths")
		local rcost = Config.RebirthCost(reb)
		if HUD.offer and num("Coins") >= rcost * 0.7 and num("Coins") < rcost then
			HUD.offer("coinsM", "offerRebirth")
		end
		bReb.Text = if reb > 0 then Config.T("btnRebirth") .. " " .. reb else Config.T("btnRebirth")

		-- weekly breed + party countdown
		local wb = workspace:GetAttribute("WeeklyBreed")
		local wline = if typeof(wb) == "string" then Config.T("weeklyBreed", Config.T("b_" .. wb)) else ""
		if workspace:GetAttribute("Party") == true then
			local pe = workspace:GetAttribute("PartyEnds")
			wline ..= "  ·  " .. Config.T("partyNow", Config.Clock((if typeof(pe) == "number" then pe else os.time()) - os.time()))
			weekText.TextColor3 = if math.floor(os.clock() * 2) % 2 == 0 then TAXI else Color3.fromRGB(255, 140, 230)
		else
			local pn = workspace:GetAttribute("PartyNext")
			if typeof(pn) == "number" then
				wline ..= "  ·  " .. Config.T("partyNext", Config.Clock(pn - os.time()))
			end
			weekText.TextColor3 = PAPER
		end
		local pn = workspace:GetAttribute("PartyNext")
		local partySoon = workspace:GetAttribute("Party") == true or (typeof(pn) == "number" and pn - os.time() < 1800)
		weekText.Visible = partySoon or questOpen
		weekText.Text = wline

		-- world boss banner
		local bs = workspace:GetAttribute("BossState")
		local bk = workspace:GetAttribute("BossKey")
		local bEnds = workspace:GetAttribute("BossEndsAt")
		local bLeft = math.max(0, math.ceil((if typeof(bEnds) == "number" then bEnds else t) - t))
		if (bs == "warning" or bs == "active") and typeof(bk) == "string" then
			bossCard.Visible = true
			local bname = Config.T("c_" .. bk)
			if bs == "warning" then
				bossTitle.Text = Config.T("bossWarn", bname, bLeft)
			else
				bossTitle.Text = Config.T("bossActive", bname, string.format("%d:%02d", bLeft // 60, bLeft % 60))
			end
			local rank = num("BossRank")
			bossRankText.Visible = rank > 0
			if rank > 0 then
				bossRankText.Text = Config.T("bossRank", rank, Config.Short(num("BossDmg")))
			end
		else
			bossCard.Visible = false
		end

		-- free gift timer
		local giftAt = num("GiftAt")
		if giftAt > 0 and giftAt > t then
			local g = math.ceil(giftAt - t)
			bGift.Text = Config.T("btnGiftWait", string.format("%d:%02d", g // 60, g % 60))
			bGift.BackgroundColor3 = Color3.fromRGB(235, 225, 232)
		else
			bGift.Text = Config.T("btnGift")
			bGift.BackgroundColor3 = if math.floor(os.clock() * 2) % 2 == 0 then Color3.fromRGB(255, 170, 200) else TAXI
		end

		-- raid banner
		local rs = workspace:GetAttribute("RaidState")
		local ends = workspace:GetAttribute("RaidEndsAt")
		local left = math.max(0, math.ceil((if typeof(ends) == "number" then ends else t) - t))
		if rs == "warning" then
			raidCard.Visible = true
			raidBar.Visible = false
			raidText.Text = Config.T("raidWarn", left)
		elseif rs == "active" then
			raidCard.Visible = true
			raidBar.Visible = true
			raidText.Text = Config.T("raidActive", left)
			local hp = workspace:GetAttribute("LockHP")
			local mx = workspace:GetAttribute("LockMax")
			if typeof(hp) == "number" and typeof(mx) == "number" and mx > 0 then
				raidFill.Size = UDim2.fromScale(hp / mx, 1)
			end
		else
			raidCard.Visible = false
		end
		local luck = workspace:GetAttribute("LuckUntil")
		if typeof(luck) == "number" and luck > t then
			local secs = math.ceil(luck - t)
			luckCard.Visible = true
			luckText.Text = Config.T("luckOn", string.format("%d:%02d", secs // 60, secs % 60))
		else
			luckCard.Visible = false
		end

		-- arrow
		local tgt: Vector3? = nil
		local revId = player:GetAttribute("RevengeId")
		local revPlayer = if num("RevengeUntil") > t and typeof(revId) == "number" then Players:GetPlayerByUserId(revId) else nil
		local revRoot = revPlayer and revPlayer.Character and revPlayer.Character.PrimaryPart
		arrowGlyph.TextColor3 = TAXI
		if (num("CarryCount") > 0 or num("VaultAlertUntil") > t) and typeof(plot) == "number" then
			tgt = Layout.plotSpawn(plot)
		elseif revRoot then
			tgt = revRoot.Position
			arrowGlyph.TextColor3 = Color3.fromRGB(255, 60, 60)
		elseif rs == "active" or rs == "warning" then
			tgt = Layout.CAGE
		elseif tutStep > 0 and s.ready and (player:GetAttribute("TutStat") == "eat" or player:GetAttribute("TutStat") == "recruit" or player:GetAttribute("TutStat") == "defeat") then
			local stat = player:GetAttribute("TutStat")
			local folderName = if stat == "eat" then "Food" elseif stat == "recruit" then "Wild" else "Creatures"
			local f = workspace:FindFirstChild(folderName)
			local bestD = math.huge
			if f then
				for _, m in f:GetChildren() do
					local pp = if m:IsA("Model") then m.PrimaryPart elseif m:IsA("BasePart") then m else nil
					if pp and (pp.Position - s.pos).Magnitude < bestD then
						bestD = (pp.Position - s.pos).Magnitude
						tgt = pp.Position
					end
				end
			end
		elseif tutStep > 0 and player:GetAttribute("TutStat") == "hatch" and typeof(plot) == "number" then
			tgt = Layout.plotSpawn(plot)
		elseif bs == "active" or bs == "warning" then
			local bp = workspace:GetAttribute("BossPos")
			tgt = if typeof(bp) == "Vector3" then bp else nil
		else
			local eggs = workspace:FindFirstChild("BossEggs")
			if eggs and s.ready then
				local bestD = math.huge
				for _, m in eggs:GetChildren() do
					local pp = m:IsA("Model") and m.PrimaryPart
					if pp and (pp.Position - s.pos).Magnitude < bestD then
						bestD = (pp.Position - s.pos).Magnitude
						tgt = pp.Position
					end
				end
			end
		end
		if tgt and s.ready then
			local d = tgt - camera.CFrame.Position
			local lf = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
			local rf = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
			if lf.Magnitude > 1e-3 and rf.Magnitude > 1e-3 then
				arrowGlyph.Rotation = math.deg(math.atan2(d:Dot(rf.Unit), d:Dot(lf.Unit)))
				arrowText.Text = string.format("%d m", math.floor((tgt - s.pos).Magnitude / 3))
				arrow.Visible = true
			end
		else
			arrow.Visible = false
		end

		if refreshModal and shade.Visible then
			refreshModal()
		end
		if toast.Visible and os.clock() > toastUntil then
			toast.Visible = false
		end
	end)
end

return HUD
