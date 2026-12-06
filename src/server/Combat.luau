-- Extra attacks: Feather Dart (ranged, homing, 3 charges), Wing Gust (area knockback)
-- and Dive Bomb (crash into a creature or thief at high diving speed).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local Combat = {}

local PS: any
local Creatures: any
local World: any
local C = Config.Combat

type Dart = { part: BasePart, vel: Vector3, owner: Player, born: number, target: (() -> Vector3?)? }
local darts: { Dart } = {}
local charges: { [Player]: { n: number, t: number } } = {}
local gustAt: { [Player]: number } = {}
local diveAt: { [Player]: number } = {}
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

local function beak(p: Player): number
	return PS.attrN(p, "Up_beak", 0)
end

-- Players you're allowed to hit: thieves carrying pigeons, or anyone inside your coop area.
local function hostilePlayers(owner: Player): { Player }
	local out = {}
	local myPlot = PS.plotOf(owner)
	for _, p in Players:GetPlayers() do
		if p ~= owner then
			local r = PS.getRoot(p)
			if r and (PS.attrN(p, "CarryCount", 0) > 0 or (myPlot and PS.inZone(myPlot, r.Position))) then
				table.insert(out, p)
			end
		end
	end
	return out
end

local function updateCharges(p: Player): { n: number, t: number }
	local c = charges[p]
	local t = os.clock()
	if not c then
		c = { n = C.DartCharges, t = t }
		charges[p] = c
	end
	while c.n < C.DartCharges and t - c.t >= C.DartRegen do
		c.n += 1
		c.t += C.DartRegen
	end
	if c.n >= C.DartCharges then
		c.t = t
	end
	p:SetAttribute("Darts", c.n)
	return c
end

local function pickTarget(owner: Player, from: Vector3, dir: Vector3): (() -> Vector3?)?
	local best: (() -> Vector3?)? = nil
	local bestScore = math.cos(math.rad(C.DartCone))
	for _, w in Creatures.list() do
		local d = w.pos - from
		if d.Magnitude < C.DartRange then
			local score = dir:Dot(d.Unit)
			if score > bestScore then
				bestScore = score
				best = function()
					return if w.alive then w.pos else nil
				end
			end
		end
	end
	for _, p in hostilePlayers(owner) do
		local r = PS.getRoot(p)
		if r then
			local d = r.Position - from
			if d.Magnitude < C.DartRange then
				local score = dir:Dot(d.Unit)
				if score > bestScore then
					bestScore = score
					best = function()
						local rr = PS.getRoot(p)
						return if rr then rr.Position else nil
					end
				end
			end
		end
	end
	return best
end

local function onDart(player: Player, dir: any)
	local root = PS.getRoot(player)
	if not root then
		return
	end
	local c = updateCharges(player)
	if c.n <= 0 then
		return
	end
	c.n -= 1
	if c.n == C.DartCharges - 1 then
		c.t = os.clock()
	end
	player:SetAttribute("Darts", c.n)
	local d = if typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then dir.Unit else root.CFrame.LookVector
	local from = root.Position + d * 2.5
	local part = Instance.new("Part")
	part.Name = "FeatherDart"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(235, 245, 255)
	part.Size = Vector3.new(0.35, 0.12, 1.6)
	part.CFrame = CFrame.lookAt(from, from + d)
	part.Parent = workspace:FindFirstChild("Effects") or workspace
	table.insert(darts, { part = part, vel = d * C.DartSpeed, owner = player, born = os.clock(), target = pickTarget(player, from, d) })
end

local function stepDarts(dt: number)
	for i = #darts, 1, -1 do
		local d = darts[i]
		local pos = d.part.Position
		local done = os.clock() - d.born > C.DartLife
		local tg = d.target and d.target()
		if tg then
			local want = (tg - pos).Unit * C.DartSpeed
			d.vel = d.vel:Lerp(want, math.min(1, dt * 9))
		end
		local move = d.vel * dt
		if not done then
			local dmg = C.DartDamage + C.DartPerBeak * beak(d.owner)
			if Creatures.damageAt(d.owner, pos, 3, dmg) then
				done = true
			end
		end
		if not done then
			for _, p in hostilePlayers(d.owner) do
				local r = PS.getRoot(p)
				if r and (r.Position - pos).Magnitude < 3.5 then
					PS.hit(p, "dart", Vector3.new(d.vel.X, 0, d.vel.Z).Unit)
					Net.say("THWIP!", r.Position + Vector3.new(0, 3.5, 0), Color3.fromRGB(200, 230, 255))
					done = true
					break
				end
			end
		end
		if not done then
			local hit = workspace:Raycast(pos, move, castParams)
			if hit then
				done = true
			else
				d.part.CFrame = CFrame.lookAt(pos + move, pos + move + d.vel)
			end
		end
		if done then
			d.part:Destroy()
			table.remove(darts, i)
		end
	end
end

local function onGust(player: Player)
	local root = PS.getRoot(player)
	if not root or (gustAt[player] or 0) > os.clock() then
		return
	end
	gustAt[player] = os.clock() + C.GustCooldown
	player:SetAttribute("GustReadyAt", workspace:GetServerTimeNow() + C.GustCooldown)
	local pos = root.Position
	Net.say("WHOOSH!", pos + Vector3.new(0, 4, 0), Color3.fromRGB(200, 240, 255))
	Creatures.damageRadius(player, pos, C.GustRadius, C.GustDamage + C.GustPerBeak * beak(player))
	for _, p in hostilePlayers(player) do
		local r = PS.getRoot(p)
		if r and (r.Position - pos).Magnitude < C.GustRadius then
			local away = Vector3.new(r.Position.X - pos.X, 0, r.Position.Z - pos.Z)
			PS.hit(p, "gust", if away.Magnitude > 0.1 then away.Unit else nil)
		end
	end
	World.knockNPCs(pos, C.GustRadius)
end

local function stepDives()
	local t = os.clock()
	for _, p in Players:GetPlayers() do
		local r = PS.getRoot(p)
		if r and (diveAt[p] or 0) < t then
			local v = r.AssemblyLinearVelocity
			if v.Magnitude > C.DiveSpeed and v.Y < -C.DiveDown then
				local dmg = C.DiveDamage + C.DivePerBeak * beak(p)
				local hit = Creatures.damageNear(p, r.Position, v.Unit, 6, dmg)
				if not hit then
					for _, other in hostilePlayers(p) do
						local orr = PS.getRoot(other)
						if orr and (orr.Position - r.Position).Magnitude < 5 then
							PS.hit(other, "dive", Vector3.new(v.X, 0, v.Z).Unit)
							hit = true
							break
						end
					end
				end
				if hit then
					diveAt[p] = t + 0.8
					Net.say("SLAM!", r.Position + Vector3.new(0, 4, 0), Color3.fromRGB(255, 180, 80))
					Net.hit(p, "bounce", nil)
				end
			end
		end
	end
end

function Combat.start(playerService: any, creatureService: any, worldService: any)
	PS = playerService
	Creatures = creatureService
	World = worldService
	local ignore = {}
	for _, n in { "Food", "Effects", "NPCs", "Traffic", "Cats", "Wild", "CoopBirds", "Carried", "Creatures", "Guards", "FoodSources", "LocalFX" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(ignore, f)
		end
	end
	castParams.FilterDescendantsInstances = ignore
	local dartRemote = Net.Remotes:WaitForChild("Dart") :: RemoteEvent
	local gustRemote = Net.Remotes:WaitForChild("Gust") :: RemoteEvent
	dartRemote.OnServerEvent:Connect(onDart)
	gustRemote.OnServerEvent:Connect(onGust)
	Players.PlayerAdded:Connect(updateCharges)
	Players.PlayerRemoving:Connect(function(p)
		charges[p] = nil
		gustAt[p] = nil
		diveAt[p] = nil
	end)
	local acc = 0
	local regenAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		stepDarts(dt)
		acc += dt
		regenAcc += dt
		if acc >= 0.05 then
			acc = 0
			stepDives()
		end
		if regenAcc >= 0.5 then
			regenAcc = 0
			for _, p in Players:GetPlayers() do
				updateCharges(p)
			end
		end
	end)
end

return Combat
