-- Far Catch server: lane animals, shooting + luck dice, plots and income, training, upgrades, saves.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local Animal = require(Shared:WaitForChild("Animal"))
local World = require(script.Parent:WaitForChild("World"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local R = {
	Snipe = Remotes:WaitForChild("Snipe") :: RemoteEvent,
	Result = Remotes:WaitForChild("Result") :: RemoteEvent,
	Shot = Remotes:WaitForChild("Shot") :: RemoteEvent,
	Action = Remotes:WaitForChild("Action") :: RemoteEvent,
	Toast = Remotes:WaitForChild("Toast") :: RemoteEvent,
}

World.build()

------------------------------------------------------------------ lane animals
-- Each animal is a Configuration in workspace.Lane; clients draw and move it themselves from its
-- attributes (smooth, no network traffic), and the server uses the same formula to know where it is.
local lane = Instance.new("Folder")
lane.Name = "Lane"
lane.Parent = workspace
local nextId = 0
local alive: { [number]: Configuration } = {}
local WALK = Data.LaneHalf - 8

local function laneX(rec: Instance, t: number): number
	local x0 = rec:GetAttribute("X0") :: number
	local sp = rec:GetAttribute("Speed") :: number
	local t0 = rec:GetAttribute("T0") :: number
	local u = (x0 + WALK + sp * (t - t0)) % (4 * WALK)
	return if u < 2 * WALK then -WALK + u else 3 * WALK - u
end

local function spawnAnimal(zoneIndex: number)
	local zone = Data.Zones[zoneIndex]
	nextId += 1
	local rec = Instance.new("Configuration")
	rec.Name = tostring(nextId)
	-- the walker shown is a random animal of the zone (what you actually catch is rolled with luck)
	local base = { 50, 30, 15, 5 }
	local r = math.random() * 100
	local ai = 1
	for i, w in base do
		r -= w
		if r <= 0 then
			ai = i
			break
		end
	end
	rec:SetAttribute("Id", nextId)
	rec:SetAttribute("A", zone.animals[ai].key)
	rec:SetAttribute("Zone", zoneIndex)
	rec:SetAttribute("Z", zone.z0 + 6 + math.random() * (zone.z1 - zone.z0 - 12))
	rec:SetAttribute("X0", math.random() * WALK * 2 - WALK)
	rec:SetAttribute("Speed", 4 + math.random() * 5)
	rec:SetAttribute("T0", workspace:GetServerTimeNow())
	rec.Parent = lane
	alive[nextId] = rec
end

for zi = 1, #Data.Zones do
	for _ = 1, Data.PerZone do
		spawnAnimal(zi)
	end
end

------------------------------------------------------------------ players
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("FarCatch_v1")
end)

type Catch = { a: string, z: number, v: number, inc: number }
type PS = {
	cash: number, range: number, gun: number, dummy: number, slots: number,
	plot: { Catch }, bag: { Catch }, plotIndex: number?, readyAt: number, loaded: boolean, noSave: boolean,
}
local state: { [Player]: PS } = {}
local plotOwner: { [number]: Player } = {}

local function income(s: PS): number
	local n = 0
	for _, c in s.plot do
		n += c.inc
	end
	return n
end

local function publish(p: Player)
	local s = state[p]
	if not s then
		return
	end
	p:SetAttribute("Cash", s.cash)
	p:SetAttribute("Range", s.range)
	p:SetAttribute("Gun", s.gun)
	p:SetAttribute("Dummy", s.dummy)
	p:SetAttribute("Slots", s.slots)
	p:SetAttribute("Income", income(s))
	p:SetAttribute("Bag", HttpService:JSONEncode(s.bag))
	p:SetAttribute("PlotN", #s.plot)
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		(ls:FindFirstChild("Cash") :: StringValue).Value = Data.fmt(s.cash)
		;(ls:FindFirstChild("Range") :: StringValue).Value = Data.fmt(s.range)
	end
end

-- the animals standing on a plot (rebuilt whenever the plot changes)
local function drawPlot(p: Player)
	local s = state[p]
	if not s or not s.plotIndex then
		return
	end
	local name = "PlotAnimals" .. s.plotIndex
	local old = workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	for i, c in s.plot do
		local m = Animal.build(c.a, c.z, c.v)
		m:PivotTo(CFrame.new(World.slotPos(s.plotIndex, i)) * CFrame.Angles(0, math.pi, 0))
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(120, 26)
		g.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
		g.MaxDistance = 90
		g.Parent = m.PrimaryPart
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(120, 255, 120)
		l.TextStrokeTransparency = 0.2
		l.Text = "$" .. Data.fmt(c.inc) .. "/s"
		l.Parent = g
		m.Parent = f
	end
	f.Parent = workspace
end

local function sortBest(list: { Catch })
	table.sort(list, function(a, b)
		return a.inc > b.inc
	end)
end

local function equipBest(p: Player)
	local s = state[p]
	local all: { Catch } = {}
	for _, c in s.plot do
		table.insert(all, c)
	end
	for _, c in s.bag do
		table.insert(all, c)
	end
	sortBest(all)
	local cap = Data.Slots[s.slots].n
	s.plot, s.bag = {}, {}
	for i, c in all do
		if i <= cap then
			table.insert(s.plot, c)
		elseif #s.bag < Data.Backpack then
			table.insert(s.bag, c)
		else
			s.cash += c.inc * Data.SellMult -- no room anywhere: sold automatically
		end
	end
	drawPlot(p)
	publish(p)
end

local function save(p: Player)
	local s = state[p]
	if not store or not s or not s.loaded or s.noSave then
		return
	end
	local blob = { cash = s.cash, range = s.range, gun = s.gun, dummy = s.dummy, slots = s.slots, plot = s.plot, bag = s.bag }
	pcall(function()
		(store :: DataStore):SetAsync("u" .. p.UserId, blob)
	end)
end

local function onPlayerAdded(p: Player)
	local s: PS = { cash = 0, range = 0, gun = 1, dummy = 1, slots = 1, plot = {}, bag = {}, plotIndex = nil, readyAt = 0, loaded = false, noSave = false }
	state[p] = s
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Cash", "Range" } do
		local v = Instance.new("StringValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = p
	-- load (never overwrite a save we couldn't read)
	if store then
		local ok, blob = false, nil
		for attempt = 1, 3 do
			ok, blob = pcall(function()
				return (store :: DataStore):GetAsync("u" .. p.UserId)
			end)
			if ok then
				break
			end
			task.wait(attempt)
		end
		if not ok then
			s.noSave = true
		elseif typeof(blob) == "table" then
			s.cash = tonumber(blob.cash) or 0
			s.range = tonumber(blob.range) or 0
			s.gun = math.clamp(tonumber(blob.gun) or 1, 1, #Data.Guns)
			s.dummy = math.clamp(tonumber(blob.dummy) or 1, 1, #Data.Dummies)
			s.slots = math.clamp(tonumber(blob.slots) or 1, 1, #Data.Slots)
			for _, key in { "plot", "bag" } do
				if typeof(blob[key]) == "table" then
					for _, c in blob[key] do
						if typeof(c) == "table" and Data.Animal[c.a] then
							local z, v = math.clamp(tonumber(c.z) or 1, 1, #Data.Sizes), math.clamp(tonumber(c.v) or 1, 1, #Data.Variants)
							table.insert((s :: any)[key], { a = c.a, z = z, v = v, inc = Data.income(c.a, z, v) })
						end
					end
				end
			end
		end
	end
	s.loaded = true
	if not p.Parent then
		return
	end
	for i = 1, #World.PLOTS do
		if not plotOwner[i] then
			plotOwner[i] = p
			s.plotIndex = i
			World.setPlotSign(i, p.DisplayName)
			p:SetAttribute("Plot", i)
			break
		end
	end
	p.CharacterAdded:Connect(function(ch)
		local root = ch:WaitForChild("HumanoidRootPart", 5)
		if root and s.plotIndex then
			task.wait()
			ch:PivotTo(CFrame.new(World.ringPos(s.plotIndex) + Vector3.new(0, 4, 8)))
		end
	end)
	if p.Character and s.plotIndex then
		p.Character:PivotTo(CFrame.new(World.ringPos(s.plotIndex) + Vector3.new(0, 4, 8)))
	end
	drawPlot(p)
	publish(p)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	local s = state[p]
	if s and s.plotIndex then
		plotOwner[s.plotIndex] = nil
		World.setPlotSign(s.plotIndex, "")
		local f = workspace:FindFirstChild("PlotAnimals" .. s.plotIndex)
		if f then
			f:Destroy()
		end
	end
	state[p] = nil
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		save(p)
	end
end)
task.spawn(function()
	while true do
		task.wait(90)
		for _, p in Players:GetPlayers() do
			save(p)
		end
	end
end)

------------------------------------------------------------------ shooting
local function onLedge(root: BasePart): boolean
	local L = World.LEDGE
	local pos = root.Position
	return pos.Z > L.z0 - 2 and pos.Z < L.z1 + 2 and pos.Y > L.y and math.abs(pos.X) < 90
end

R.Snipe.OnServerEvent:Connect(function(p: Player, id: any)
	local s = state[p]
	local ch = p.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not s or not s.loaded or not root or typeof(id) ~= "number" then
		return
	end
	if not onLedge(root) then
		R.Toast:FireClient(p, "notOnLedge")
		return
	end
	local t = os.clock()
	if t < s.readyAt then
		return
	end
	local rec = alive[id]
	if not rec then
		R.Toast:FireClient(p, "missed")
		return
	end
	local zoneIndex = rec:GetAttribute("Zone") :: number
	if Data.Zones[zoneIndex].need > s.range then
		R.Toast:FireClient(p, "tooFar")
		return
	end
	if #s.bag >= Data.Backpack then
		R.Toast:FireClient(p, "full")
		return
	end
	local gun = Data.Guns[s.gun]
	s.readyAt = t + gun.reload
	p:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + gun.reload)
	-- caught: it leaves the lane for everyone, a new one walks in shortly
	local now = workspace:GetServerTimeNow()
	local where = Vector3.new(laneX(rec, now), 2, rec:GetAttribute("Z") :: number)
	alive[id] = nil
	rec:Destroy()
	task.delay(2 + math.random() * 3, spawnAnimal, zoneIndex)
	-- luck dice
	local dice = {}
	local luck = 1
	for i = 1, gun.dice do
		dice[i] = math.random(1, 6)
		luck *= dice[i]
	end
	local c = Data.roll(zoneIndex, luck)
	table.insert(s.bag, { a = c.a, z = c.z, v = c.v, inc = c.inc })
	-- fill an empty plot slot right away
	if #s.plot < Data.Slots[s.slots].n then
		equipBest(p)
	else
		publish(p)
	end
	R.Shot:FireAllClients(p, where)
	R.Result:FireClient(p, dice, luck, c)
end)

------------------------------------------------------------------ actions (upgrades, equip, sell)
local TIERS = { dummy = Data.Dummies, gun = Data.Guns, slots = Data.Slots }
R.Action.OnServerEvent:Connect(function(p: Player, kind: any)
	local s = state[p]
	if not s or not s.loaded then
		return
	end
	if kind == "equipBest" then
		equipBest(p)
	elseif kind == "sellAll" then
		for _, c in s.bag do
			s.cash += c.inc * Data.SellMult
		end
		s.bag = {}
		publish(p)
	elseif typeof(kind) == "string" and TIERS[kind] then
		local list = TIERS[kind]
		local cur = (s :: any)[kind] :: number
		local nxt = list[cur + 1]
		if not nxt then
			return
		end
		if s.cash < nxt.cost then
			R.Toast:FireClient(p, "notEnough")
			return
		end
		s.cash -= nxt.cost
		;(s :: any)[kind] = cur + 1
		if kind == "slots" then
			equipBest(p)
		end
		publish(p)
	end
end)

------------------------------------------------------------------ income + training
task.spawn(function()
	while true do
		task.wait(1)
		for p, s in state do
			if s.loaded then
				s.cash += income(s)
				publish(p)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(Data.TrainEvery)
		for p, s in state do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local training = false
			if s.loaded and s.plotIndex and root then
				local d = root.Position - World.ringPos(s.plotIndex)
				if Vector3.new(d.X, 0, d.Z).Magnitude < 5.5 and math.abs(d.Y) < 8 then
					training = true
					local before = s.range
					s.range += Data.Dummies[s.dummy].per
					for _, z in Data.Zones do
						if z.need > before and z.need <= s.range then
							R.Toast:FireClient(p, "zoneOpen", z.key)
						end
					end
					p:SetAttribute("Range", s.range)
				end
			end
			if p:GetAttribute("Training") ~= training then
				p:SetAttribute("Training", training)
			end
		end
	end
end)

print("[FarCatch] server ready")
