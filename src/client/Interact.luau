-- Finds the closest thing you can interact with (wild pigeon, coop pigeon, raid padlock),
-- shows a floating prompt above it and sends the interaction when you press E / tap Grab.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local Interact = {}
local target: Instance? = nil
Interact.onNest = nil :: (() -> ())?

local function myNest(): Model?
	local plot = player:GetAttribute("Plot")
	local city = workspace:FindFirstChild("City")
	local coops = city and city:FindFirstChild("Coops")
	local pm = coops and coops:FindFirstChild("Plot" .. tostring(plot))
	local nest = pm and pm:FindFirstChild("Nest")
	return if nest and nest:IsA("Model") then nest else nil
end

local INK = Color3.fromRGB(20, 33, 43)

local gui = Instance.new("BillboardGui")
gui.Name = "InteractPrompt"
gui.Size = UDim2.fromOffset(240, 44)
gui.StudsOffset = Vector3.new(0, 6.2, 0)
gui.AlwaysOnTop = true
gui.MaxDistance = 80
gui.Enabled = false
local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(0, 36)
frame.AutomaticSize = Enum.AutomaticSize.X
frame.BackgroundColor3 = Color3.new(1, 1, 1)
frame.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame
local stroke = Instance.new("UIStroke")
stroke.Thickness = 2
stroke.Color = INK
stroke.Parent = frame
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 6)
pad.PaddingRight = UDim.new(0, 12)
pad.Parent = frame
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.Padding = UDim.new(0, 8)
list.Parent = frame
local key = Instance.new("TextLabel")
key.Size = UDim2.fromOffset(26, 26)
key.BackgroundColor3 = INK
key.TextColor3 = Color3.new(1, 1, 1)
key.Font = Enum.Font.GothamBlack
key.TextSize = 15
key.Text = "E"
key.Parent = frame
local kc = Instance.new("UICorner")
kc.CornerRadius = UDim.new(0, 6)
kc.Parent = key
local label = Instance.new("TextLabel")
label.Size = UDim2.fromOffset(0, 26)
label.AutomaticSize = Enum.AutomaticSize.X
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextSize = 17
label.TextColor3 = INK
label.Parent = frame

local function coins(): number
	local c = player:GetAttribute("Coins")
	return if typeof(c) == "number" then c else 0
end

local function describe(t: Instance): (string, Color3)
	if t.Name == "Padlock" then
		return Config.T("pPeck"), Color3.fromRGB(255, 204, 26)
	end
	if t.Name == "BossEgg" then
		local label = if t:GetAttribute("Kind") == "bird" then Config.T("pGrabBird") else Config.T("pGrab")
		local g = player:GetAttribute("GrabUntil")
		if typeof(g) == "number" and g > workspace:GetServerTimeNow() then
			local dur = tonumber(player:GetAttribute("GrabDur")) or Config.GrabTime
			local pct = 1 - (g - workspace:GetServerTimeNow()) / dur
			local bars = math.clamp(math.floor(pct * 10 + 0.5), 0, 10)
			return label .. " " .. string.rep("■", bars) .. string.rep("□", 10 - bars), Color3.fromRGB(255, 200, 90)
		end
		return label, Color3.fromRGB(255, 230, 140)
	end
	local use = t:GetAttribute("Use")
	if use == "cage" then
		if t:GetAttribute("Ready") == true then
			return Config.T("pCage"), Color3.fromRGB(140, 230, 150)
		end
		return Config.T("pCageWait"), Color3.fromRGB(210, 215, 222)
	elseif use == "study" then
		return Config.T("pStudy"), Color3.fromRGB(140, 220, 255)
	elseif use == "mutator" then
		return Config.T("pMutator"), Color3.fromRGB(120, 255, 200)
	end
	if t.Name == "TrainingBag" then
		return Config.T("pBag"), Color3.fromRGB(255, 170, 120)
	end
	if t.Name == "Vault" then
		local function n(k: string): number
			local v = t:GetAttribute(k)
			return if typeof(v) == "number" then v else 0
		end
		local count = n("VaultCount")
		local owner = t.Parent and t.Parent:GetAttribute("PlotIndex") == player:GetAttribute("Plot")
		if owner then
			local nextAt = n("VaultNext")
			local txt = Config.T("pVault", count, n("VaultSlots"))
			if count > 0 and nextAt > 0 then
				txt ..= " · " .. Config.Clock(math.max(0, nextAt - workspace:GetServerTimeNow()))
			end
			return txt, Color3.fromRGB(220, 230, 245)
		end
		if n("VaultOpen") > workspace:GetServerTimeNow() then
			return Config.T("pVaultSteal") .. " (" .. count .. ")", Color3.fromRGB(255, 120, 90)
		end
		return Config.T("pVaultLock", n("VaultHP"), n("VaultMax")), if count > 0 then Color3.fromRGB(255, 204, 26) else Color3.fromRGB(210, 215, 222)
	end
	if t.Name == "TrashCan" then
		return Config.T("pTrash"), Color3.fromRGB(150, 220, 160)
	end
	if t.Name == "Nest" then
		if t:GetAttribute("Ready") == true then
			return Config.T("pHatch"), Color3.fromRGB(255, 230, 120)
		end
		return Config.T("pNest"), Color3.fromRGB(255, 220, 235)
	end
	if t.Name == "FoodSource" then
		local kind = t:GetAttribute("Source")
		local key = if kind == "tree" then "pShake" elseif kind == "bush" then "pPick" else "pFeeder"
		return Config.T(key), Color3.fromRGB(190, 240, 170)
	end
	local m = t :: Model
	if m.Parent and m.Parent.Name == "CoopBirds" then
		local b = m:GetAttribute("Breed")
		local mu = m:GetAttribute("Mutation")
		local rec = { b = if typeof(b) == "string" then b else "street", m = if typeof(mu) == "string" then mu else "" }
		if m:GetAttribute("Owner") == player.UserId then
			local v = math.max(math.floor(Config.Price(rec) * 0.5), Config.Income(rec) * 20)
			return Config.T("pSell", Config.Short(v)), Color3.fromRGB(235, 238, 242)
		end
		return Config.T("pSteal"), Color3.fromRGB(255, 120, 90)
	end
	local price = m:GetAttribute("Price")
	local p = if typeof(price) == "number" then price else 0
	if p == 0 then
		return Config.T("pRecruit"), Color3.fromRGB(140, 230, 150)
	end
	return Config.T("pRecruitPrice", "$" .. Config.Short(p)), if coins() >= p then Color3.fromRGB(255, 220, 110) else Color3.fromRGB(255, 160, 150)
end

local function candidates(out: { Instance })
	local nest = myNest()
	if nest then
		table.insert(out, nest)
	end
	for _, n in { "Wild", "CoopBirds" } do
		local f = workspace:FindFirstChild(n)
		if f then
			for _, m in f:GetChildren() do
				table.insert(out, m)
			end
		end
	end
	local city0 = workspace:FindFirstChild("City")
	local coops0 = city0 and city0:FindFirstChild("Coops")
	if coops0 then
		for _, pm in coops0:GetChildren() do
			local v = pm:FindFirstChild("Vault")
			if v then
				table.insert(out, v)
			end
		end
	end
	local shops = city0 and city0:FindFirstChild("Buildings")
	if shops then
		for _, shop in shops:GetChildren() do
			for _, d in shop:GetChildren() do
				if (d:IsA("Model") and d:GetAttribute("Use")) or d.Name == "TrainingBag" then
					table.insert(out, d)
				end
			end
		end
	end
	local eggs = workspace:FindFirstChild("BossEggs")
	if eggs then
		for _, m in eggs:GetChildren() do
			table.insert(out, m)
		end
	end
	local srcs = workspace:FindFirstChild("FoodSources")
	if srcs then
		for _, m in srcs:GetChildren() do
			if m.Name == "FoodSource" and m:GetAttribute("Ripe") == true then
				table.insert(out, m)
			end
		end
	end
	local cans = workspace:FindFirstChild("TrashCans")
	if cans then
		local t = workspace:GetServerTimeNow()
		for _, m in cans:GetChildren() do
			local r = m:GetAttribute("ReadyAt")
			if typeof(r) ~= "number" or r <= t then
				table.insert(out, m)
			end
		end
	end
	if workspace:GetAttribute("RaidState") == "active" then
		local city = workspace:FindFirstChild("City")
		local pc = city and city:FindFirstChild("PestControl")
		local lock = pc and pc:FindFirstChild("Padlock")
		if lock then
			table.insert(out, lock)
		end
	end
end

local function posOf(t: Instance): Vector3?
	if t:IsA("Model") and t.PrimaryPart then
		return t.PrimaryPart.Position
	elseif t:IsA("BasePart") then
		return t.Position
	end
	return nil
end

function Interact.update(myPos: Vector3?)
	target = nil
	if myPos then
		local best = Config.InteractRange
		local list = {}
		candidates(list)
		for _, t in list do
			local p = posOf(t)
			if p then
				local d = (p - myPos).Magnitude
				local range = (t.Name == "Padlock" or t.Name == "BossEgg" or t.Name == "Vault") and best + 4 or best
				if d < range then
					best = d
					target = t
				end
			end
		end
	end
	if target then
		local text, color = describe(target)
		label.Text = text
		frame.BackgroundColor3 = color
		key.Visible = not UserInputService.TouchEnabled
		gui.Adornee = if target:IsA("Model") then target.PrimaryPart else target :: BasePart
		gui.StudsOffset = Vector3.new(0, if target.Name == "Padlock" then 4 elseif target.Name == "BossEgg" then 3.5 elseif target.Name == "Vault" then 7 else 6.2, 0)
		gui.Enabled = true
	else
		gui.Enabled = false
	end
end

-- Boss eggs: hold to grab (the server times it and cancels it if you get hit).
local grabbing = false
function Interact.hasTarget(): boolean
	return target ~= nil
end

function Interact.release()
	if grabbing then
		grabbing = false
		local remote = Remotes:WaitForChild("Grab") :: RemoteEvent
		remote:FireServer(nil, false)
	end
end

function Interact.fire()
	if target and target.Name == "TrainingBag" then
		local peck = Remotes:WaitForChild("Peck") :: RemoteEvent
		peck:FireServer()
		return
	end
	if target and target.Name == "BossEgg" then
		grabbing = true
		local remote = Remotes:WaitForChild("Grab") :: RemoteEvent
		remote:FireServer(target, true)
		return
	end
	if target and target.Name == "Nest" and target:GetAttribute("Ready") ~= true then
		if Interact.onNest then
			Interact.onNest()
		end
		return
	end
	if target then
		local remote = Remotes:WaitForChild("Interact") :: RemoteEvent
		remote:FireServer(target)
	end
end

function Interact.start()
	gui.Parent = player:WaitForChild("PlayerGui")
end

return Interact
