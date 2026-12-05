-- On-screen UI built in code: mission card, stats, objective arrow, toasts,
-- welcome / evolution / chapter dialogs and a virtual joystick for touch screens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local HUD = {}

local INK = Color3.fromRGB(20, 33, 43)
local TAXI = Color3.fromRGB(255, 204, 26)
local PAPER = Color3.fromRGB(255, 255, 255)
local MUTE = Color3.fromRGB(75, 94, 107)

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

local function panel(parent: Instance, props: { [string]: any }): Frame
	local f = new("Frame", props, parent)
	f.BackgroundColor3 = PAPER
	f.BackgroundTransparency = 0.06
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, f)
	new("UIStroke", { Color = INK, Thickness = 2 }, f)
	return f
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = INK,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, parent)
	for k, v in props do
		(t :: any)[k] = v
	end
	return t
end

local function bar(parent: Instance, y: number, name: string, color: Color3): Frame
	label(parent, { Text = name, Size = UDim2.new(0, 70, 0, 16), Position = UDim2.fromOffset(10, y), TextSize = 13 })
	local back = new("Frame", { Size = UDim2.new(1, -92, 0, 10), Position = UDim2.fromOffset(82, y + 3), BackgroundColor3 = Color3.fromRGB(219, 228, 234), BorderSizePixel = 0 }, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
	local fill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	return fill
end

local function button(parent: Instance, text: string, primary: boolean): TextButton
	local b = new("TextButton", {
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = INK,
		BackgroundColor3 = primary and TAXI or PAPER,
		AutoButtonColor = true,
		Size = UDim2.new(0, 180, 0, 46),
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, b)
	new("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

local function translateArg(a: any): any
	if typeof(a) == "string" and Config.Strings.en[a] then
		return Config.T(a)
	end
	return a
end

function HUD.start(Flight)
	local gui = new("ScreenGui", { Name = "PigeonHUD", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local small = camera.ViewportSize.X < 700

	-- mission card
	local mis = panel(gui, { Size = UDim2.new(0, small and 220 or 330, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(12, 12) })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, mis)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, mis)
	local misTitle = label(mis, { Font = Enum.Font.FredokaOne, TextSize = 20, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1 })
	local misText = label(mis, { TextSize = 15, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 })
	local misTip = label(mis, { TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = MUTE, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Visible = not small })

	-- stats
	local stats = panel(gui, { Size = UDim2.new(0, small and 190 or 240, 0, 104), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12) })
	local fH = bar(stats, 8, Config.T("hunger"), TAXI)
	local fS = bar(stats, 28, Config.T("stamina"), Color3.fromRGB(79, 179, 232))
	local feathers = label(stats, { TextSize = 13, Size = UDim2.new(0.6, 0, 0, 16), Position = UDim2.fromOffset(10, 50) })
	local ammo = label(stats, { TextSize = 13, Size = UDim2.new(0.4, -10, 0, 16), Position = UDim2.new(0.6, 0, 0, 50), TextXAlignment = Enum.TextXAlignment.Right })
	local lvLabel = label(stats, { TextSize = 13, Size = UDim2.new(0, 70, 0, 16), Position = UDim2.fromOffset(10, 74) })
	local xpBack = new("Frame", { Size = UDim2.new(1, -92, 0, 10), Position = UDim2.fromOffset(82, 77), BackgroundColor3 = Color3.fromRGB(219, 228, 234), BorderSizePixel = 0 }, stats)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, xpBack)
	local fX = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(138, 107, 255), BorderSizePixel = 0 }, xpBack)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fX)

	-- objective arrow
	local arrow = new("Frame", { Size = UDim2.fromOffset(70, 70), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), BackgroundTransparency = 1, Visible = false }, gui)
	local arrowGlyph = label(arrow, { Text = "▲", Font = Enum.Font.GothamBlack, TextSize = 46, TextColor3 = TAXI, TextStrokeTransparency = 0, TextStrokeColor3 = INK, Size = UDim2.fromOffset(70, 50), TextXAlignment = Enum.TextXAlignment.Center })
	local arrowDist = label(arrow, { TextSize = 13, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 50), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = PAPER, TextStrokeTransparency = 0.2 })

	-- toast
	local toast = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = INK,
		TextColor3 = PAPER,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Visible = false,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, toast)
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, toast)
	local toastUntil = 0
	local function showToast(text: string, secs: number?)
		toast.Text = text
		toast.Visible = true
		toastUntil = os.clock() + (secs or 2.8)
	end
	Flight.toast = function(key: string)
		showToast(Config.T(key), 1.6)
	end
	local toastRemote = Remotes:WaitForChild("Toast") :: RemoteEvent
	toastRemote.OnClientEvent:Connect(function(key: string, ...)
		local args = table.pack(...)
		for i = 1, args.n do
			args[i] = translateArg(args[i])
		end
		showToast(Config.T(key, table.unpack(args, 1, args.n)), 3)
	end)

	-- modal dialog
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.5, Visible = false, ZIndex = 10 }, gui)
	local card = panel(shade, { Size = UDim2.new(0, math.min(620, camera.ViewportSize.X - 40), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 11 })
	new("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, card)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	local function openModal(title: string, body: string?, build: (Frame) -> ())
		for _, c in card:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		label(card, { Text = title, Font = Enum.Font.FredokaOne, TextSize = 30, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, ZIndex = 12 })
		if body then
			label(card, { Text = body, Font = Enum.Font.Gotham, TextSize = 16, TextColor3 = MUTE, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 12 })
		end
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, ZIndex = 12 }, card)
		build(row)
		shade.Visible = true
	end
	local function closeModal()
		shade.Visible = false
	end

	openModal(Config.T("welcomeTitle"), Config.T("welcomeBody") .. "\n\n" .. Config.T("welcomeKeys"), function(row)
		local b = button(row, Config.T("play"), true)
		b.ZIndex = 13
		b.Activated:Connect(function()
			closeModal()
			showToast(Config.T("tStart"), 3)
		end)
	end)

	local function showPerks()
		local choices = player:GetAttribute("PerkChoices") or ""
		if choices == "" then
			return
		end
		openModal(Config.T("levelUp", player:GetAttribute("Level") or 1), Config.T("levelUpSub"), function(row)
			new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 130), CellPadding = UDim2.fromOffset(8, 8) }, row)
			for _, k in string.split(choices, ",") do
				local info
				for _, p in Config.Perks do
					if p.k == k then
						info = p
					end
				end
				if not info then
					continue
				end
				local b = button(row, "", false)
				b.ZIndex = 13
				b.AutomaticSize = Enum.AutomaticSize.None
				new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8) }, b)
				local tag = label(b, { Text = " " .. Config.T("path_" .. info.path) .. " ", TextSize = 12, TextColor3 = PAPER, BackgroundTransparency = 0, BackgroundColor3 = Config.PathColor[info.path], Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 14 })
				new("UICorner", { CornerRadius = UDim.new(0, 6) }, tag)
				label(b, { Text = Config.T("perk_" .. k), TextSize = 17, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 22), ZIndex = 14 })
				label(b, { Text = Config.T("perk_" .. k .. "_d"), Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = MUTE, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 70), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 14 })
				b.Activated:Connect(function()
					local perkRemote = Remotes:WaitForChild("ChoosePerk") :: RemoteEvent
					perkRemote:FireServer(k)
					closeModal()
				end)
			end
		end)
	end
	player:GetAttributeChangedSignal("PerkChoices"):Connect(showPerks)
	player:GetAttributeChangedSignal("Chapter1"):Connect(function()
		if player:GetAttribute("Chapter1") == true then
			openModal(Config.T("chapterTitle"), Config.T("chapterBody"), function(row)
				local b = button(row, Config.T("keepFlying"), true)
				b.ZIndex = 13
				b.Activated:Connect(closeModal)
			end)
		end
	end)

	-- touch joystick
	if UserInputService.TouchEnabled then
		local pad = new("Frame", { Size = UDim2.fromOffset(150, 150), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24), BackgroundColor3 = PAPER, BackgroundTransparency = 0.5 }, gui)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, pad)
		new("UIStroke", { Color = INK, Thickness = 2 }, pad)
		local knob = new("Frame", { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = TAXI }, pad)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
		local active: InputObject? = nil
		local function update(input: InputObject)
			local c = pad.AbsolutePosition + pad.AbsoluteSize / 2
			local d = Vector2.new(input.Position.X, input.Position.Y) - c
			local m = 60
			if d.Magnitude > m then
				d = d.Unit * m
			end
			knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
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
	end

	-- objective target for the arrow
	local function nearest(list: { Instance }, filter: (Instance) -> boolean, from: Vector3): Vector3?
		local best, bd = nil, math.huge
		for _, m in list do
			if m:IsA("Model") and m.PrimaryPart and filter(m) then
				local p = m.PrimaryPart.Position
				local d = (p - from).Magnitude
				if d < bd then
					bd = d
					best = p
				end
			end
		end
		return best
	end
	local function target(idx: number, from: Vector3): Vector3?
		local food = workspace:FindFirstChild("Food")
		local npcs = workspace:FindFirstChild("NPCs")
		if idx == 2 and food then
			return nearest(food:GetChildren(), function(m)
				return m:GetAttribute("Kind") == "crumb"
			end, from)
		elseif idx == 3 then
			local t = food and nearest(food:GetChildren(), function(m)
				return m:GetAttribute("Kind") == "hotdog"
			end, from)
			if not t and npcs then
				t = nearest(npcs:GetChildren(), function(m)
					return m:GetAttribute("HasDog") == true
				end, from)
			end
			return t
		elseif idx == 4 and npcs then
			return nearest(npcs:GetChildren(), function(m)
				return m:GetAttribute("Kind") == "suit"
			end, from)
		elseif idx == 5 then
			return Layout.CAGE
		end
		return nil
	end

	local lastHtml = ""
	RunService.RenderStepped:Connect(function()
		local s = Flight.state
		fH.Size = UDim2.fromScale(math.clamp((player:GetAttribute("Hunger") or 0) / 100, 0, 1), 1)
		fH.BackgroundColor3 = (player:GetAttribute("Hunger") or 0) > 30 and TAXI or Color3.fromRGB(255, 107, 61)
		fS.Size = UDim2.fromScale(math.clamp(s.sta / 100, 0, 1), 1)
		local f = player:GetAttribute("Feathers") or 3
		feathers.Text = Config.T("feathers") .. " " .. string.rep("●", math.max(0, f)) .. string.rep("○", math.max(0, Config.MaxFeathers - f))
		ammo.Text = Config.T("ammo", player:GetAttribute("Ammo") or 0)
		local lv = player:GetAttribute("Level") or 1
		lvLabel.Text = Config.T("level", lv)
		fX.Size = UDim2.fromScale(math.clamp((player:GetAttribute("XP") or 0) / Config.XPNeed(lv), 0, 1), 1)

		local idx = player:GetAttribute("Mission") or 1
		local m = Config.Missions[idx]
		local html
		if m then
			local prog = m.n and string.format("  (%d/%d)", math.min(player:GetAttribute(m.key) or 0, m.n), m.n) or ""
			html = Config.T("mission", idx, #Config.Missions) .. "|" .. Config.T("m" .. idx) .. prog .. "|" .. Config.T("m" .. idx .. "tip")
		else
			html = Config.T("freeFly") .. "||" .. Config.T("freeFlyTip")
		end
		if html ~= lastHtml then
			lastHtml = html
			local parts = string.split(html, "|")
			misTitle.Text = parts[1]
			misText.Text = parts[2]
			misTip.Text = parts[3] or ""
		end

		local tg = s.ready and target(idx, s.pos) or nil
		if tg then
			local d = tg - camera.CFrame.Position
			local lookFlat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
			if lookFlat.Magnitude > 1e-3 then
				lookFlat = lookFlat.Unit
				local right = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z).Unit
				local ang = math.atan2(d:Dot(right), d:Dot(lookFlat))
				arrowGlyph.Rotation = math.deg(ang)
				arrowDist.Text = string.format("%d m", math.floor((tg - s.pos).Magnitude / 3))
				arrow.Visible = true
			end
		else
			arrow.Visible = false
		end
		if toast.Visible and os.clock() > toastUntil then
			toast.Visible = false
		end
	end)
end

return HUD
