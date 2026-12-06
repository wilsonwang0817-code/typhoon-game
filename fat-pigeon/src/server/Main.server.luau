-- Fat Pigeon server: spawn pigeons, eat whatever is small enough, grow, regrow the city.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Game = require(Shared:WaitForChild("Game"))
local Pigeon = require(Shared:WaitForChild("Pigeon"))
local Map = require(script.Parent:WaitForChild("Map"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AteRemote = Remotes:WaitForChild("Ate") :: RemoteEvent
local ToastRemote = Remotes:WaitForChild("Toast") :: RemoteEvent

Players.CharacterAutoLoads = false

type Item = { key: string, model: Model, pos: Vector3, def: any, alive: boolean, back: number }
local items: { Item } = {}
for _, s in Map.build() do
	table.insert(items, { key = s.key, model = s.model, pos = s.pos, def = Game.ByKey[s.key], alive = true, back = 0 })
end
local edibles = workspace:WaitForChild("Edibles")

type PState = { mass: number, scale: number, shownScale: number, tooBigAt: number }
local state: { [Player]: PState } = {}

local TINTS = {
	Color3.fromRGB(150, 155, 170), Color3.fromRGB(120, 125, 140), Color3.fromRGB(190, 185, 180),
	Color3.fromRGB(110, 100, 95), Color3.fromRGB(230, 230, 235), Color3.fromRGB(160, 140, 120),
}

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function parkSpot(): Vector3
	local a = math.random() * math.pi * 2
	local r = 14 + math.random() * 30
	return Vector3.new(math.cos(a) * r, 4, math.sin(a) * r)
end

-- apply a new mass: size, speed, camera distance, leaderboard, "you can now eat X" messages
local function setMass(p: Player, mass: number)
	local s = state[p]
	if not s then
		return
	end
	local oldScale = s.scale
	s.mass = mass
	s.scale = Game.scale(mass)
	p:SetAttribute("Mass", mass)
	p:SetAttribute("Scale", s.scale)
	local ls = p:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Size")
	if v and v:IsA("IntValue") then
		v.Value = math.floor(mass * 10)
	end
	for _, it in Game.Items do
		if it.need > oldScale and it.need <= s.scale then
			ToastRemote:FireClient(p, "unlocked", it.key)
		end
	end
	-- resize in small steps (every crumb would be wasteful)
	local ch = p.Character
	if ch and math.abs(s.scale - s.shownScale) / s.shownScale > 0.015 then
		s.shownScale = s.scale
		pcall(function()
			ch:ScaleTo(s.scale)
		end)
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.HipHeight = Game.HipHeight * s.scale
			hum.WalkSpeed = Game.walkSpeed(s.scale)
		end
		p.CameraMinZoomDistance = 7 * s.scale
		p.CameraMaxZoomDistance = 22 * s.scale + 25
	end
end

local function spawnPigeon(p: Player, pos: Vector3?)
	local old = p.Character
	if old then
		old:Destroy()
	end
	local m = Pigeon.build(p.Name, TINTS[math.random(1, #TINTS)])
	m:PivotTo(CFrame.new(pos or parkSpot()))
	p.Character = m
	m.Parent = workspace
	local s = state[p]
	p.CameraMinZoomDistance = 7
	p.CameraMaxZoomDistance = 47
	p:SetAttribute("ShieldUntil", workspace:GetServerTimeNow() + Game.Shield)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function()
			task.wait(2)
			if p.Parent and p.Character == m then
				spawnPigeon(p)
			end
		end)
	end
	-- a fresh character is built at size 1; grow it to the current mass
	if s then
		s.shownScale = 1
		if s.mass > 1 then
			setMass(p, s.mass)
		end
	end
end

local function onPlayerAdded(p: Player)
	state[p] = { mass = 1, scale = 1, shownScale = 1, tooBigAt = 0 }
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local v = Instance.new("IntValue")
	v.Name = "Size"
	v.Value = 10
	v.Parent = ls
	ls.Parent = p
	p:SetAttribute("Mass", 1)
	p:SetAttribute("Scale", 1)
	spawnPigeon(p)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end
Players.PlayerRemoving:Connect(function(p)
	state[p] = nil
end)

------------------------------------------------------------------ eating
local function eatItem(p: Player, it: Item)
	it.alive = false
	it.back = os.clock() + it.def.life * (0.8 + math.random() * 0.4)
	it.model.Parent = nil
	local s = state[p]
	setMass(p, s.mass + it.def.gain)
	AteRemote:FireAllClients(p.UserId, it.key, it.pos)
end

local function eatPlayer(big: Player, small: Player)
	local sb, ss = state[big], state[small]
	local gain = ss.mass * Game.EatPlayerGain
	local where = (rootOf(small) :: BasePart).Position
	setMass(big, sb.mass + gain)
	AteRemote:FireAllClients(big.UserId, "pigeon", where)
	ToastRemote:FireClient(big, "youAte", small.DisplayName)
	ToastRemote:FireClient(small, "ateYou", big.DisplayName)
	-- back to tiny in the park
	ss.mass = 1
	ss.scale = 1
	small:SetAttribute("Mass", 1)
	small:SetAttribute("Scale", 1)
	local ls = small:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Size")
	if v and v:IsA("IntValue") then
		v.Value = 10
	end
	spawnPigeon(small)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	local t = os.clock()
	local now = workspace:GetServerTimeNow()
	local roots: { [Player]: BasePart } = {}
	for p, s in state do
		local r = rootOf(p)
		if r then
			roots[p] = r
			local pos = r.Position
			local reach = Game.Reach * s.scale
			for _, it in items do
				if it.alive then
					local dx, dz = it.pos.X - pos.X, it.pos.Z - pos.Z
					local lim = reach + it.def.r
					if math.abs(dx) < lim and math.abs(dz) < lim and dx * dx + dz * dz < lim * lim then
						if it.def.need <= s.scale then
							eatItem(p, it)
						elseif t > s.tooBigAt and it.def.need > s.scale * 1.05 then
							s.tooBigAt = t + 4
							ToastRemote:FireClient(p, "tooBig", it.key)
						end
					end
				end
			end
		end
	end
	-- bigger pigeons eat smaller ones
	for a, ra in roots do
		for b, rb in roots do
			local sa, sb = state[a], state[b]
			if a ~= b and sa and sb and sa.scale >= sb.scale * Game.EatPlayerRatio then
				local shield = b:GetAttribute("ShieldUntil")
				if not (typeof(shield) == "number" and shield > now) then
					local lim = Game.Reach * sa.scale + sb.scale
					if (ra.Position - rb.Position).Magnitude < lim then
						eatPlayer(a, b)
						return
					end
				end
			end
		end
	end
	-- the city grows back (but never on top of a pigeon)
	for _, it in items do
		if not it.alive and t >= it.back then
			local blocked = false
			for p, r in roots do
				local s = state[p]
				local lim = it.def.r + 2 * (if s then s.scale else 1) + 2
				if math.abs(r.Position.X - it.pos.X) < lim and math.abs(r.Position.Z - it.pos.Z) < lim then
					blocked = true
					break
				end
			end
			if blocked then
				it.back = t + 3
			else
				it.alive = true
				it.model.Parent = edibles
			end
		end
	end
end)

print("[FatPigeon] server ready,", #items, "edible things")
