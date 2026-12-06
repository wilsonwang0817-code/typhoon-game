-- Round radar in the top-left corner. It turns with the camera (up = where you are looking)
-- and shows landmarks (shops, park, coops, world boss, boss eggs) plus every other player's pigeon.
-- Tap / click it to switch between near and far range.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))

local Radar = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local RANGES = { 170, 340 }
local GOLD = Color3.fromRGB(255, 205, 40)
local RED = Color3.fromRGB(255, 70, 60)

local bossKeys: { [string]: boolean } = {}
for _, b in Config.WorldBosses do
	bossKeys[b.key] = true
end

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

function Radar.mount(parent: Instance, size: number, getPos: () -> Vector3?): Frame
	local rangeIdx = 1
	local frame = Instance.new("TextButton")
	frame.Name = "Radar"
	frame.Text = ""
	frame.AutoButtonColor = false
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = Color3.fromRGB(18, 28, 40)
	frame.BackgroundTransparency = 0.25
	frame.ClipsDescendants = true
	frame.LayoutOrder = 1
	frame.Parent = parent
	corner(frame, size // 2)
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(120, 220, 255)
	st.Thickness = 2
	st.Transparency = 0.2
	st.Parent = frame
	-- range rings + cross
	for _, k in { 0.5, 0.95 } do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromScale(k, k)
		r.BackgroundTransparency = 1
		r.Parent = frame
		corner(r, size)
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(120, 220, 255)
		s.Transparency = 0.75
		s.Parent = r
	end
	local rangeLabel = Instance.new("TextLabel")
	rangeLabel.BackgroundTransparency = 1
	rangeLabel.AnchorPoint = Vector2.new(0.5, 1)
	rangeLabel.Position = UDim2.new(0.5, 0, 1, -4)
	rangeLabel.Size = UDim2.fromOffset(60, 12)
	rangeLabel.Font = Enum.Font.GothamBold
	rangeLabel.TextSize = 10
	rangeLabel.TextColor3 = Color3.fromRGB(160, 220, 255)
	rangeLabel.ZIndex = 5
	rangeLabel.Parent = frame
	local me = Instance.new("TextLabel")
	me.BackgroundTransparency = 1
	me.AnchorPoint = Vector2.new(0.5, 0.5)
	me.Position = UDim2.fromScale(0.5, 0.5)
	me.Size = UDim2.fromOffset(18, 18)
	me.Text = "▲"
	me.Font = Enum.Font.GothamBlack
	me.TextSize = 16
	me.TextColor3 = GOLD
	me.TextStrokeTransparency = 0.3
	me.ZIndex = 6
	me.Parent = frame

	local pool: { [string]: TextLabel } = {}
	local used: { [string]: boolean } = {}
	local function blip(id: string, glyph: string, color: Color3, px: number, z: number): TextLabel
		local b = pool[id]
		if not b then
			b = Instance.new("TextLabel")
			b.BackgroundTransparency = 1
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Font = Enum.Font.GothamBlack
			b.TextStrokeTransparency = 0.4
			b.Parent = frame
			pool[id] = b
		end
		b.Text = glyph
		b.TextColor3 = color
		b.TextSize = px
		b.Size = UDim2.fromOffset(px + 4, px + 4)
		b.ZIndex = z
		used[id] = true
		return b
	end

	frame.Activated:Connect(function()
		rangeIdx = rangeIdx % #RANGES + 1
	end)

	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local pos = getPos()
		if not pos then
			return
		end
		table.clear(used)
		local range = RANGES[rangeIdx]
		rangeLabel.Text = tostring(range) .. "m"
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then
			flat = Vector3.new(0, 0, -1)
		end
		local yaw = CFrame.lookAt(Vector3.zero, flat.Unit)
		local half = size / 2
		local k = (half - 8) / range
		-- place a world point; pinned ones stick to the rim when out of range
		local function place(id: string, wp: Vector3, glyph: string, color: Color3, px: number, z: number, pinned: boolean)
			local rel = yaw:VectorToObjectSpace(Vector3.new(wp.X - pos.X, 0, wp.Z - pos.Z))
			local v = Vector2.new(rel.X, rel.Z) * k
			if v.Magnitude > half - 8 then
				if not pinned then
					return
				end
				v = v.Unit * (half - 8)
			end
			blip(id, glyph, color, px, z).Position = UDim2.fromOffset(half + v.X, half + v.Y)
		end
		-- landmarks
		place("park", Layout.PARK, "♣", Color3.fromRGB(110, 220, 110), 16, 2, false)
		for i, b in Config.Buildings do
			place("b" .. i, b.pos, "■", b.color, 11, 2, false)
		end
		local myPlot = player:GetAttribute("Plot")
		for i, c in Layout.PLOTS do
			if i == myPlot then
				place("home", c, "⌂", GOLD, 18, 4, true)
			else
				place("plot" .. i, c, "□", Color3.fromRGB(200, 200, 210), 10, 2, false)
			end
		end
		local eggs = workspace:FindFirstChild("BossEggs")
		if eggs then
			for i, m in eggs:GetChildren() do
				if i > 12 then
					break
				end
				if m:IsA("Model") then
					place("egg" .. i, m:GetPivot().Position, "●", Color3.fromRGB(255, 240, 120), 9, 3, false)
				end
			end
		end
		local wild = workspace:FindFirstChild("Creatures")
		if wild then
			for _, m in wild:GetChildren() do
				local kind = m:GetAttribute("Creature")
				if typeof(kind) == "string" and bossKeys[kind] and m:IsA("Model") then
					place("boss", m:GetPivot().Position, "☠", RED, 18, 5, true)
					break
				end
			end
		end
		-- other players
		for _, p in Players:GetPlayers() do
			if p ~= player then
				local ch = p.Character
				local root = ch and ch.PrimaryPart
				if root then
					local col = if p:GetAttribute("Bounty") == true then GOLD elseif (tonumber(p:GetAttribute("StolenCount")) or 0) > 0 then RED else Color3.fromRGB(240, 245, 255)
					place("p" .. p.UserId, root.Position, "●", col, 10, 4, false)
				end
			end
		end
		for id, b in pool do
			b.Visible = used[id] == true
		end
	end)
	return frame
end

return Radar
