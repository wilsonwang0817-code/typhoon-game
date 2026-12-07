-- Far Catch client: draws the lane animals, aiming + shooting, dice roll and catch card, HUD, panels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local Animal = require(Shared:WaitForChild("Animal"))
local Text = require(Shared:WaitForChild("Text"))
local T = Text.T
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local INK = Color3.fromRGB(20, 30, 40)
local GOLD = Color3.fromRGB(255, 205, 40)
local GREEN = Color3.fromRGB(110, 230, 110)
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function num(name: string): number
	local v = player:GetAttribute(name)
	return if typeof(v) == "number" then v else 0
end

local function sound(id: string, vol: number, pitch: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 3)
end

------------------------------------------------------------------ UI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "FarCatchHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local scaler = Instance.new("UIScale")
scaler.Parent = gui
local function rescale()
	local v = camera.ViewportSize
	scaler.Scale = math.clamp(math.min(v.X / 1100, v.Y / 650), 0.6, 1.2)
end
rescale()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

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
local function label(parent: Instance, props: { [string]: any }): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.25, TextStrokeColor3 = INK }, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end
local function corner(o: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
local function button(parent: Instance, text: string, color: Color3, size: Vector2): TextButton
	local b = new("TextButton", { Text = text, Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = INK, BackgroundColor3 = color, Size = UDim2.fromOffset(size.X, size.Y), AutoButtonColor = true }, parent)
	corner(b, 12)
	new("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

------------------------------------------------------------------ zone signs in your language
task.spawn(function()
	local w = workspace:WaitForChild("World")
	task.wait(1)
	for _, s in w:GetChildren() do
		local zi = s:GetAttribute("Zone")
		local g = s:FindFirstChildOfClass("BillboardGui")
		local l = g and g:FindFirstChild("Label")
		if typeof(zi) == "number" and l and l:IsA("TextLabel") then
			local z = Data.Zones[zi]
			l.Text = T(z.key) .. (if z.need > 0 then "  🎯" .. Data.fmt(z.need) else "")
		end
	end
end)

------------------------------------------------------------------ lane animals (drawn and moved locally)
local laneFolder = workspace:WaitForChild("Lane")
local fx = new("Folder", { Name = "LocalFX" }, workspace)
local WALK = Data.LaneHalf - 8
type Walker = { rec: Instance, model: Model, id: number, zone: number }
local walkers: { [Instance]: Walker } = {}

local function laneX(rec: Instance, t: number): (number, number)
	local x0 = rec:GetAttribute("X0") :: number
	local sp = rec:GetAttribute("Speed") :: number
	local t0 = rec:GetAttribute("T0") :: number
	local u = (x0 + WALK + sp * (t - t0)) % (4 * WALK)
	if u < 2 * WALK then
		return -WALK + u, 1
	end
	return 3 * WALK - u, -1
end

local function addWalker(rec: Instance)
	local key = rec:GetAttribute("A")
	if typeof(key) ~= "string" or not Data.Animal[key] then
		return
	end
	local m = Animal.build(key)
	m.Parent = fx
	walkers[rec] = { rec = rec, model = m, id = rec:GetAttribute("Id") :: number, zone = rec:GetAttribute("Zone") :: number }
end
local function removeWalker(rec: Instance)
	local w = walkers[rec]
	if w then
		w.model:Destroy()
		walkers[rec] = nil
	end
end
for _, rec in laneFolder:GetChildren() do
	addWalker(rec)
end
laneFolder.ChildAdded:Connect(function(rec)
	task.wait()
	addWalker(rec)
end)
laneFolder.ChildRemoved:Connect(removeWalker)

------------------------------------------------------------------ HUD
local top = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(420, 120) }, gui)
local cashText = label(top, { Text = "$0", TextSize = 46, Size = UDim2.new(1, 0, 0, 48), TextColor3 = GREEN })
local incText = label(top, { Text = "+$0/s", TextSize = 20, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 22) })
local rangeText = label(top, { Text = "", TextSize = 18, Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 20), TextColor3 = Color3.fromRGB(150, 220, 255) })
local barBack = new("Frame", { Position = UDim2.fromOffset(60, 94), Size = UDim2.new(1, -120, 0, 12), BackgroundColor3 = INK, BackgroundTransparency = 0.3 }, top)
corner(barBack, 6)
local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(120, 210, 255) }, barBack)
corner(barFill, 6)

local hint = label(gui, { Text = T("aimHint"), TextSize = 20, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(700, 26) })
task.delay(15, function()
	TweenService:Create(hint, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end)

local toastLabel = label(gui, { Text = "", TextSize = 26, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(700, 34), TextTransparency = 1, TextStrokeTransparency = 1 })
local toastToken = 0
local function toast(text: string, color: Color3?, secs: number?)
	toastToken += 1
	local my = toastToken
	toastLabel.Text = text
	toastLabel.TextColor3 = color or Color3.new(1, 1, 1)
	toastLabel.TextTransparency = 0
	toastLabel.TextStrokeTransparency = 0.25
	task.delay(secs or 2, function()
		if my == toastToken then
			TweenService:Create(toastLabel, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local trainText = label(gui, { Text = "", TextSize = 24, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(500, 30), TextColor3 = Color3.fromRGB(150, 220, 255), Visible = false })

local function refreshHUD()
	cashText.Text = "$" .. Data.fmt(num("Cash"))
	incText.Text = "+$" .. Data.fmt(num("Income")) .. T("perSec")
	local range = num("Range")
	local nextZone = nil
	for _, z in Data.Zones do
		if z.need > range then
			nextZone = z
			break
		end
	end
	if nextZone then
		local prev = 0
		for _, z in Data.Zones do
			if z.need <= range then
				prev = z.need
			end
		end
		rangeText.Text = "🎯 " .. T("range") .. " " .. Data.fmt(range) .. "   →   " .. T("nextZone", T(nextZone.key), Data.fmt(range), Data.fmt(nextZone.need))
		barFill.Size = UDim2.fromScale(math.clamp((range - prev) / (nextZone.need - prev), 0, 1), 1)
	else
		rangeText.Text = "🎯 " .. T("range") .. " " .. Data.fmt(range) .. "   " .. T("allZones")
		barFill.Size = UDim2.fromScale(1, 1)
	end
	trainText.Visible = player:GetAttribute("Training") == true
	local d = Data.Dummies[math.max(1, num("Dummy"))]
	trainText.Text = T("training", Data.fmt(d.per))
end
for _, a in { "Cash", "Income", "Range", "Training", "Dummy" } do
	player:GetAttributeChangedSignal(a):Connect(refreshHUD)
end
refreshHUD()

------------------------------------------------------------------ panels (backpack, upgrades)
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(560, 420), BackgroundColor3 = Color3.fromRGB(250, 246, 235), Visible = false }, gui)
corner(panel, 16)
new("UIStroke", { Color = INK, Thickness = 3 }, panel)
local panelTitle = label(panel, { Text = "", TextSize = 28, TextColor3 = INK, TextStrokeTransparency = 1, Size = UDim2.new(1, 0, 0, 44) })
local closeB = button(panel, "✕", Color3.fromRGB(255, 140, 130), Vector2.new(40, 40))
closeB.Position = UDim2.new(1, -48, 0, 6)
closeB.Activated:Connect(function()
	panel.Visible = false
end)
local body = new("ScrollingFrame", { Position = UDim2.fromOffset(14, 50), Size = UDim2.new(1, -28, 1, -64), BackgroundTransparency = 1, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, panel)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)
local openPanel: string? = nil

local function row(i: number, h: number): Frame
	local r = new("Frame", { Size = UDim2.new(1, -10, 0, h), BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i }, body)
	corner(r, 10)
	return r
end

local function catchName(c: any): string
	local a = Data.Animal[c.a]
	local parts = {}
	local v = Data.Variants[c.v].key
	if v ~= "" then
		table.insert(parts, T(v))
	end
	table.insert(parts, T(Data.Sizes[c.z].key))
	table.insert(parts, T(c.a))
	return table.concat(parts, " "), Data.Rarities[a.r].color
end

local function fillBackpack()
	panelTitle.Text = T("backpack")
	for _, c in body:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local ok, bag = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Bag") :: string)
	end)
	bag = if ok and typeof(bag) == "table" then bag else {}
	local value = 0
	for _, c in bag do
		value += c.inc * Data.SellMult
	end
	local top = row(0, 52)
	top.BackgroundTransparency = 1
	local eb = button(top, T("equipBest"), GOLD, Vector2.new(200, 44))
	eb.Activated:Connect(function()
		(Remotes:WaitForChild("Action") :: RemoteEvent):FireServer("equipBest")
	end)
	local sb = button(top, T("sellAll", "$" .. Data.fmt(value)), GREEN, Vector2.new(250, 44))
	sb.Position = UDim2.fromOffset(212, 0)
	sb.Activated:Connect(function()
		(Remotes:WaitForChild("Action") :: RemoteEvent):FireServer("sellAll")
	end)
	label(body, { Text = T("placed", num("PlotN"), Data.Slots[math.max(1, num("Slots"))].n) .. "     " .. T("inBag", #bag, Data.Backpack), TextSize = 18, TextColor3 = INK, TextStrokeTransparency = 1, Size = UDim2.new(1, -10, 0, 22), LayoutOrder = 1 })
	for i, c in bag do
		local r = row(i + 1, 40)
		local name, color = catchName(c)
		label(r, { Text = name, TextSize = 20, TextColor3 = color, TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.6, 0, 1, 0) })
		label(r, { Text = "+$" .. Data.fmt(c.inc) .. T("perSec"), TextSize = 20, TextColor3 = Color3.fromRGB(40, 150, 60), TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.6, 0, 0, 0), Size = UDim2.new(0.4, -12, 1, 0) })
	end
end

local function fillUpgrades()
	panelTitle.Text = T("upgrades")
	for _, c in body:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local entries = {
		{ kind = "dummy", list = Data.Dummies, cur = num("Dummy"), text = function(it)
			return T("dummy", T(it.key), Data.fmt(it.per))
		end },
		{ kind = "gun", list = Data.Guns, cur = num("Gun"), text = function(it)
			return T("gun", T(it.key), it.dice)
		end },
		{ kind = "slots", list = Data.Slots, cur = num("Slots"), text = function(it)
			return T("slots", it.n)
		end },
	}
	for i, e in entries do
		local r = row(i, 76)
		local cur = e.list[math.max(1, e.cur)]
		local nxt = e.list[e.cur + 1]
		label(r, { Text = e.text(cur), TextSize = 19, TextColor3 = INK, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -200, 1, -8) })
		local b = button(r, if nxt then "$" .. Data.fmt(nxt.cost) else T("maxed"), if nxt then GREEN else Color3.fromRGB(200, 200, 200), Vector2.new(170, 52))
		b.Position = UDim2.new(1, -182, 0, 12)
		if nxt then
			label(r, { Text = "→ " .. e.text(nxt), TextSize = 14, TextColor3 = Color3.fromRGB(90, 90, 90), TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -200, 0, 20) })
			b.Activated:Connect(function()
				(Remotes:WaitForChild("Action") :: RemoteEvent):FireServer(e.kind)
			end)
		end
	end
end

local function refreshPanel()
	if not panel.Visible then
		return
	end
	if openPanel == "bag" then
		fillBackpack()
	elseif openPanel == "up" then
		fillUpgrades()
	end
end
for _, a in { "Bag", "Gun", "Dummy", "Slots", "PlotN" } do
	player:GetAttributeChangedSignal(a):Connect(refreshPanel)
end
-- refresh upgrade affordability now and then
task.spawn(function()
	while true do
		task.wait(2)
		if openPanel == "up" then
			refreshPanel()
		end
	end
end)

local left = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, if touch then -200 else -16), Size = UDim2.fromOffset(160, 110) }, gui)
new("UIListLayout", { Padding = UDim.new(0, 8) }, left)
local bagB = button(left, "🎒 " .. T("backpack"), Color3.fromRGB(255, 240, 200), Vector2.new(160, 48))
local upB = button(left, "⬆ " .. T("upgrades"), Color3.fromRGB(200, 235, 255), Vector2.new(160, 48))
bagB.Activated:Connect(function()
	openPanel = "bag"
	panel.Visible = not (panel.Visible and openPanel == "bag")
	panel.Visible = true
	fillBackpack()
end)
upB.Activated:Connect(function()
	openPanel = "up"
	panel.Visible = true
	fillUpgrades()
end)

------------------------------------------------------------------ aiming
local highlight = new("Highlight", { FillTransparency = 0.6, OutlineColor = Color3.new(1, 1, 1), DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, fx)
local tagPart = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.one * 0.2 }, fx)
local tag = new("BillboardGui", { Size = UDim2.fromOffset(220, 46), AlwaysOnTop = true, MaxDistance = 2000, Enabled = false }, tagPart)
local tagName = label(tag, { Text = "", TextSize = 20, Size = UDim2.new(1, 0, 0.55, 0) })
local tagInfo = label(tag, { Text = "", TextSize = 16, Position = UDim2.fromScale(0, 0.55), Size = UDim2.new(1, 0, 0.45, 0) })
local crosshair = label(gui, { Text = "+", TextSize = 40, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), Visible = false })
local target: Walker? = nil
local scoped = false

local function myRoot(): BasePart?
	local ch = player.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end
local function onLedge(): boolean
	local r = myRoot()
	if not r then
		return false
	end
	local p = r.Position
	return p.Z > -2 and p.Z < 26 and p.Y > 5 and math.abs(p.X) < 90
end

RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	local rainbow = Color3.fromHSV((os.clock() * 0.3) % 1, 0.8, 1)
	for rec, w in walkers do
		local x, dir = laneX(rec, now)
		local z = rec:GetAttribute("Z") :: number
		local hop = math.abs(math.sin(now * 8 + w.id)) * 0.4
		w.model:PivotTo(CFrame.new(x, 0.2 + hop, z) * CFrame.Angles(0, if dir > 0 then -math.pi / 2 else math.pi / 2, 0))
	end
	for _, f in { fx, workspace } do
		for _, m in f:GetChildren() do
			if m:IsA("Folder") and string.sub(m.Name, 1, 11) == "PlotAnimals" then
				for _, a in m:GetChildren() do
					if a:GetAttribute("Rainbow") then
						for _, d in a:GetDescendants() do
							if d:IsA("BasePart") and d.Name ~= "Feet" then
								d.Color = rainbow
							end
						end
					end
				end
			end
		end
	end
	-- pick the animal nearest the aim point (screen centre when scoped / on phones, else the mouse)
	local ledge = onLedge()
	crosshair.Visible = ledge and (scoped or touch)
	local aim = if scoped or touch then camera.ViewportSize / 2 else UserInputService:GetMouseLocation()
	local best, bestD = nil, if scoped then 140 else 90
	if ledge then
		for _, w in walkers do
			local sp, onScreen = camera:WorldToViewportPoint(w.model:GetPivot().Position + Vector3.new(0, 2, 0))
			if onScreen then
				local d = (Vector2.new(sp.X, sp.Y) - aim).Magnitude
				if d < bestD then
					best, bestD = w, d
				end
			end
		end
	end
	target = best
	if best then
		local z = Data.Zones[best.zone]
		local ok = num("Range") >= z.need
		highlight.Adornee = best.model
		highlight.FillColor = if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 90, 90)
		tagPart.Position = best.model:GetPivot().Position + Vector3.new(0, 6, 0)
		tag.Enabled = true
		local a = Data.Animal[best.rec:GetAttribute("A") :: string]
		tagName.Text = T(a.key) .. " · " .. T(Data.Rarities[a.r].key)
		tagName.TextColor3 = Data.Rarities[a.r].color
		local nextNeed = Data.Zones[best.zone + 1] and Data.Zones[best.zone + 1].need or math.huge
		tagInfo.Text = if not ok then T("locked", Data.fmt(z.need)) elseif num("Range") < nextNeed then T("maxRange") else ""
		tagInfo.TextColor3 = if ok then GOLD else Color3.fromRGB(255, 120, 120)
	else
		highlight.Adornee = nil
		tag.Enabled = false
	end
end)

local function shoot()
	if not onLedge() then
		toast(T("notOnLedge"), Color3.fromRGB(255, 200, 150))
		return
	end
	if num("ReadyAt") > workspace:GetServerTimeNow() then
		toast(T("reloading"), Color3.fromRGB(220, 220, 220), 0.8)
		return
	end
	if target then
		(Remotes:WaitForChild("Snipe") :: RemoteEvent):FireServer(target.id)
		sound("rbxasset://sounds/swoosh.wav", 0.6, 1.3)
	end
end

local function setScope(on: boolean)
	scoped = on
	TweenService:Create(camera, TweenInfo.new(0.15), { FieldOfView = if on then 22 else 70 }):Play()
end

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		shoot()
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		setScope(true)
	elseif input.KeyCode == Enum.KeyCode.Q then
		setScope(not scoped)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		setScope(false)
	end
end)

if touch then
	local sb = button(gui, T("shoot"), Color3.fromRGB(255, 120, 100), Vector2.new(120, 120))
	sb.AnchorPoint = Vector2.new(1, 1)
	sb.Position = UDim2.new(1, -30, 1, -170)
	sb.TextSize = 26
	corner(sb, 60)
	sb.Activated:Connect(shoot)
	local sc = button(gui, T("scope"), Color3.fromRGB(200, 230, 255), Vector2.new(90, 60))
	sc.AnchorPoint = Vector2.new(1, 1)
	sc.Position = UDim2.new(1, -170, 1, -200)
	sc.Activated:Connect(function()
		setScope(not scoped)
	end)
end

------------------------------------------------------------------ shots, dice and the catch card
local function beam(from: Vector3, to: Vector3, color: Color3)
	local dist = (to - from).Magnitude
	local p = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Material = Enum.Material.Neon, Color = color, Size = Vector3.new(0.25, 0.25, dist), CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -dist / 2) }, fx)
	TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(0.05, 0.05, dist) }):Play()
	Debris:AddItem(p, 0.4)
	local net = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Shape = Enum.PartType.Ball, Material = Enum.Material.ForceField, Color = color, Size = Vector3.one * 2, Position = to }, fx)
	TweenService:Create(net, TweenInfo.new(0.4), { Size = Vector3.one * 7, Transparency = 1 }):Play()
	Debris:AddItem(net, 0.45)
end

Remotes:WaitForChild("Shot").OnClientEvent:Connect(function(shooter: Player, where: Vector3)
	local ch = shooter.Character
	local head = ch and ch:FindFirstChild("Head")
	local from = if head and head:IsA("BasePart") then head.Position else where + Vector3.new(0, 10, -100)
	beam(from, where, Color3.fromRGB(150, 230, 255))
end)

local card = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(380, 230), BackgroundColor3 = Color3.fromRGB(30, 40, 55), BackgroundTransparency = 0.1, Visible = false }, gui)
corner(card, 18)
local cardStroke = new("UIStroke", { Thickness = 4, Color = GOLD }, card)
local diceText = label(card, { Text = "", TextSize = 46, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 52) })
local luckText = label(card, { Text = "", TextSize = 24, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 28), TextColor3 = GOLD })
local cardName = label(card, { Text = "", TextSize = 30, Position = UDim2.fromOffset(0, 98), Size = UDim2.new(1, 0, 0, 36), TextWrapped = true })
local cardRarity = label(card, { Text = "", TextSize = 20, Position = UDim2.fromOffset(0, 136), Size = UDim2.new(1, 0, 0, 24) })
local cardIncome = label(card, { Text = "", TextSize = 30, Position = UDim2.fromOffset(0, 168), Size = UDim2.new(1, 0, 0, 40), TextColor3 = GREEN })
local cardToken = 0
local FACES = { "⚀", "⚁", "⚂", "⚃", "⚄", "⚅" }

Remotes:WaitForChild("Result").OnClientEvent:Connect(function(dice: { number }, luck: number, c: any)
	cardToken += 1
	local my = cardToken
	card.Visible = true
	cardName.Text, cardRarity.Text, cardIncome.Text = "", "", ""
	cardStroke.Color = GOLD
	-- rolling dice
	for i = 1, 10 do
		if my ~= cardToken then
			return
		end
		local faces = {}
		for d = 1, #dice do
			faces[d] = FACES[if i == 10 then dice[d] else math.random(1, 6)]
		end
		diceText.Text = table.concat(faces, " ")
		luckText.Text = if i == 10 then T("luck", tostring(luck)) else ""
		sound("rbxasset://sounds/clickfast.wav", 0.3, 1.4 + i * 0.05)
		task.wait(0.06 + i * 0.008)
	end
	task.wait(0.25)
	if my ~= cardToken then
		return
	end
	local name, color = catchName(c)
	local a = Data.Animal[c.a]
	cardName.Text = name
	cardName.TextColor3 = color
	cardRarity.Text = T(Data.Rarities[a.r].key) .. "   [" .. T("oddsFmt", Data.fmt(c.odds)) .. "]"
	cardRarity.TextColor3 = color
	cardIncome.Text = "+$" .. Data.fmt(c.inc) .. T("perSec")
	cardStroke.Color = color
	card.Size = UDim2.fromOffset(420, 254)
	TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 230) }):Play()
	sound("rbxasset://sounds/electronicpingshort.wav", 0.6, if a.r >= 3 or c.v > 1 then 1.3 else 1)
	task.delay(2.2, function()
		if my == cardToken then
			card.Visible = false
		end
	end)
end)

Remotes:WaitForChild("Toast").OnClientEvent:Connect(function(key: string, arg: string?)
	if key == "zoneOpen" and arg then
		toast(T("zoneOpen", T(arg)), GOLD, 3.5)
		sound("rbxasset://sounds/electronicpingshort.wav", 0.7, 0.9)
	else
		toast(T(key), Color3.fromRGB(255, 200, 150))
	end
end)

------------------------------------------------------------------ training: shoot the dummy automatically
task.spawn(function()
	while true do
		task.wait(Data.TrainEvery)
		if player:GetAttribute("Training") == true then
			local plot = num("Plot")
			local dummy = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Dummy" .. plot)
			local tgt = dummy and dummy:FindFirstChild("Target")
			local r = myRoot()
			if tgt and tgt:IsA("BasePart") and r then
				beam(r.Position + Vector3.new(0, 1.5, 0), tgt.Position, Color3.fromRGB(255, 240, 150))
			end
		end
	end
end)
