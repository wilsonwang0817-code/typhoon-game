-- Creatures: wild ones live in lairs around the city and fight back when challenged.
-- Anyone who dealt enough damage when one is defeated tames it and can station it as a coop guard.
-- Guards patrol their owner's rooftop and knock thieves away (making them drop stolen pigeons).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Net = require(script.Parent:WaitForChild("Net"))

local Creatures = {}

local PS: any
local M = Enum.Material
local rng = Random.new()
local wildFolder: Folder
local guardFolder: Folder
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

local SOUND = { rat = "SQUEAK!", raccoon = "HISS!", goose = "HONK!", crow = "CAW!", seagull = "MINE!", hawk = "SKREE!" }

------------------------------------------------------------------ models
local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: string?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "sphere" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

local function recolor(m: Model, map: { [string]: Color3 })
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local base = string.gsub(d.Name, "[LR]$", "")
			local c = map[d.Name] or map[base]
			if c then
				d.Color = c
			end
		end
	end
end

-- Returns model and the root's height above the ground when standing.
local function build(kind: string, override: any?): (Model, number)
	local def = override or Config.Creature(kind)
	-- bosses reuse a regular creature's look, scaled up
	if def and def.base then
		kind = def.base
	end
	if def and def.flies then
		local m = PigeonModel.build({ breed = "street" })
		if kind == "crow" then
			recolor(m, { Body = Color3.fromRGB(32, 32, 38), Belly = Color3.fromRGB(44, 44, 52), Neck = Color3.fromRGB(40, 40, 60), Head = Color3.fromRGB(30, 30, 36), Arm = Color3.fromRGB(28, 28, 34), HandPart = Color3.fromRGB(28, 28, 34), Prim = Color3.fromRGB(18, 18, 22), Tail = Color3.fromRGB(24, 24, 30), TailTip = Color3.fromRGB(18, 18, 22), Beak = Color3.fromRGB(50, 50, 55), Eye = Color3.fromRGB(30, 30, 30), Cere = Color3.fromRGB(40, 40, 45), Feather = Color3.fromRGB(16, 16, 20) })
		elseif kind == "seagull" then
			recolor(m, { Body = Color3.fromRGB(245, 246, 248), Belly = Color3.fromRGB(255, 255, 255), Neck = Color3.fromRGB(240, 242, 245), Head = Color3.fromRGB(250, 250, 252), Arm = Color3.fromRGB(170, 180, 192), HandPart = Color3.fromRGB(160, 170, 184), Prim = Color3.fromRGB(30, 30, 34), Tail = Color3.fromRGB(240, 240, 244), TailTip = Color3.fromRGB(200, 200, 205), Beak = Color3.fromRGB(250, 200, 60), Eye = Color3.fromRGB(240, 220, 120), Feather = Color3.fromRGB(20, 20, 24) })
		else
			recolor(m, { Body = Color3.fromRGB(122, 82, 50), Belly = Color3.fromRGB(236, 220, 190), Neck = Color3.fromRGB(150, 110, 70), Head = Color3.fromRGB(110, 76, 48), Arm = Color3.fromRGB(110, 72, 44), HandPart = Color3.fromRGB(96, 62, 38), Prim = Color3.fromRGB(60, 40, 26), Tail = Color3.fromRGB(160, 90, 50), TailTip = Color3.fromRGB(90, 50, 30), Beak = Color3.fromRGB(240, 200, 70), Eye = Color3.fromRGB(250, 210, 40), Feather = Color3.fromRGB(50, 34, 22) })
		end
		local sc = def.scale or 1
		m:ScaleTo(sc)
		m:SetAttribute("Scale", sc)
		if m.PrimaryPart then
			m.PrimaryPart.Anchored = true
		end
		return m, 1.6 * sc
	end

	local m = Instance.new("Model")
	local root = P(m, Vector3.new(1, 1, 1), CFrame.new(), Color3.new())
	root.Name = "Root"
	root.Transparency = 1
	root.CanQuery = false
	m.PrimaryPart = root
	if kind == "human" then
		-- building staff: a chunky cartoon person (shirt, pants, hat colours from def.outfit)
		local o = def.outfit or { Color3.fromRGB(200, 200, 200), Color3.fromRGB(60, 60, 70), Color3.fromRGB(80, 80, 90) }
		local skin = Color3.fromRGB(234, 192, 160)
		for _, sx in { -0.75, 0.75 } do
			P(m, Vector3.new(1.3, 3.2, 1.3), CFrame.new(sx, 1.6, 0), o[2], M.Fabric)
			P(m, Vector3.new(1.1, 3, 1.1), CFrame.new(sx * 2.4, 5.1, 0), o[1], M.Fabric)
			P(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(sx * 2.4, 3.3, 0), skin, M.SmoothPlastic, "sphere")
		end
		P(m, Vector3.new(3.4, 3.6, 2), CFrame.new(0, 5, 0), o[1], M.Fabric)
		P(m, Vector3.new(2.2, 2.2, 2.2), CFrame.new(0, 7.9, 0), skin, M.SmoothPlastic, "sphere")
		for _, ex in { -0.45, 0.45 } do
			P(m, Vector3.new(0.3, 0.4, 0.2), CFrame.new(ex, 8.1, -1.05), Color3.fromRGB(20, 20, 20), M.SmoothPlastic, "sphere")
		end
		P(m, Vector3.new(1.2, 0.25, 0.2), CFrame.new(0, 7.4, -1.05) * CFrame.Angles(0, 0, 0.15), Color3.fromRGB(120, 40, 40), M.SmoothPlastic)
		P(m, Vector3.new(2.4, 0.8, 2.4), CFrame.new(0, 9.1, 0), o[3], M.SmoothPlastic)
		P(m, Vector3.new(2.6, 0.25, 1.4), CFrame.new(0, 8.75, -1.4), o[3], M.SmoothPlastic)
		if def.scale and def.scale ~= 1 then
			m:ScaleTo(def.scale)
		end
		return m, 0
	elseif kind == "rat" then
		local g = Color3.fromRGB(128, 122, 126)
		P(m, Vector3.new(2.2, 1.6, 3.4), CFrame.new(0, 0.9, 0), g, M.Fabric, "sphere")
		P(m, Vector3.new(1.3, 1.2, 1.6), CFrame.new(0, 1.2, -1.9), g, M.Fabric, "sphere")
		for _, s in { -1, 1 } do
			P(m, Vector3.new(0.7, 0.8, 0.2), CFrame.new(s * 0.5, 1.95, -1.7), Color3.fromRGB(240, 170, 180), M.SmoothPlastic, "sphere")
			P(m, Vector3.new(0.2, 0.2, 0.2), CFrame.new(s * 0.35, 1.4, -2.6), Color3.fromRGB(20, 20, 20), M.SmoothPlastic, "sphere")
		end
		P(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 1.15, -2.75), Color3.fromRGB(240, 150, 160), M.SmoothPlastic, "sphere")
		P(m, Vector3.new(3.2, 0.2, 0.2), CFrame.new(0, 0.6, 2.9) * CFrame.Angles(0, math.pi / 2, 0.15), Color3.fromRGB(230, 160, 170), M.SmoothPlastic, "cyl")
		if def and def.scale and def.scale ~= 1 then
			m:ScaleTo(def.scale)
		end
		return m, 0
	elseif kind == "raccoon" then
		local g = Color3.fromRGB(120, 116, 112)
		P(m, Vector3.new(3, 2.4, 4.2), CFrame.new(0, 1.5, 0), g, M.Fabric, "sphere")
		P(m, Vector3.new(1.9, 1.7, 1.9), CFrame.new(0, 2.3, -2.3), g, M.Fabric, "sphere")
		P(m, Vector3.new(1.95, 0.5, 1.2), CFrame.new(0, 2.45, -2.75), Color3.fromRGB(30, 30, 32), M.Fabric, "sphere")
		P(m, Vector3.new(1.0, 0.7, 0.8), CFrame.new(0, 2.0, -3.1), Color3.fromRGB(230, 226, 220), M.Fabric, "sphere")
		for _, s in { -1, 1 } do
			P(m, Vector3.new(0.6, 0.7, 0.3), CFrame.new(s * 0.7, 3.2, -2.1), g, M.Fabric, "sphere")
			P(m, Vector3.new(0.6, 1.2, 0.6), CFrame.new(s * 0.9, 0.6, -1.2), Color3.fromRGB(50, 48, 46), M.Fabric)
			P(m, Vector3.new(0.6, 1.2, 0.6), CFrame.new(s * 0.9, 0.6, 1.2), Color3.fromRGB(50, 48, 46), M.Fabric)
		end
		for i = 0, 4 do
			P(m, Vector3.new(0.9, 0.9, 0.7), CFrame.new(0, 1.9 + i * 0.25, 2.4 + i * 0.55), i % 2 == 0 and Color3.fromRGB(40, 38, 36) or Color3.fromRGB(170, 164, 158), M.Fabric, "sphere")
		end
		if def and def.scale and def.scale ~= 1 then
			m:ScaleTo(def.scale)
		end
		return m, 0
	else -- goose
		local w = Color3.fromRGB(246, 246, 242)
		P(m, Vector3.new(3, 2.6, 4.2), CFrame.new(0, 2.4, 0.3), w, M.Fabric, "sphere")
		P(m, Vector3.new(3.1, 1.2, 2.4), CFrame.new(0, 3.0, 1.0), Color3.fromRGB(220, 220, 216), M.Fabric, "sphere")
		P(m, Vector3.new(3.4, 0.8, 0.8), CFrame.new(0, 4.4, -1.7) * CFrame.Angles(0, 0, math.pi / 2), w, M.Fabric, "cyl")
		P(m, Vector3.new(1.3, 1.2, 1.6), CFrame.new(0, 6.1, -2.0), w, M.Fabric, "sphere")
		P(m, Vector3.new(0.6, 0.45, 1.3), CFrame.new(0, 5.95, -3.0), Color3.fromRGB(245, 140, 40), M.SmoothPlastic, "sphere")
		for _, s in { -1, 1 } do
			P(m, Vector3.new(0.25, 0.25, 0.25), CFrame.new(s * 0.55, 6.3, -2.4), Color3.fromRGB(20, 20, 20), M.SmoothPlastic, "sphere")
			P(m, Vector3.new(1.6, 0.25, 0.25), CFrame.new(s * 0.6, 0.8, 0.3) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(245, 140, 40), M.SmoothPlastic, "cyl")
			P(m, Vector3.new(0.9, 0.15, 1.1), CFrame.new(s * 0.6, 0.05, -0.1), Color3.fromRGB(245, 140, 40), M.SmoothPlastic)
		end
		if def and def.scale and def.scale ~= 1 then
			m:ScaleTo(def.scale)
		end
		return m, 0
	end
end

local function hpBar(m: Model, kind: string, height: number): Frame?
	local root = m.PrimaryPart
	if not root then
		return nil
	end
	local g = Instance.new("BillboardGui")
	g.Name = "HP"
	g.Size = UDim2.fromOffset(170, 40)
	g.StudsOffset = Vector3.new(0, height, 0)
	g.MaxDistance = 140
	g.LightInfluence = 0
	g:SetAttribute("Kind", kind)
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 20)
	name.Font = Enum.Font.FredokaOne
	name.TextSize = 17
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.2
	name.Text = kind
	name.Parent = g
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(15, 24)
	back.Size = UDim2.new(1, -30, 0, 10)
	back.BackgroundColor3 = Color3.fromRGB(40, 40, 44)
	back.BorderSizePixel = 0
	back.Parent = g
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 90, 70)
	fill.BorderSizePixel = 0
	fill.Parent = back
	for _, f in { back, fill } do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
	end
	g.Parent = root
	return fill
end

------------------------------------------------------------------ wild creatures
type Wild = {
	def: any,
	model: Model,
	home: Vector3,
	pos: Vector3,
	yaw: number,
	hp: number,
	alive: boolean,
	respawnAt: number,
	target: Player?,
	atkAt: number,
	wt: Vector3,
	wanderAt: number,
	dmg: { [Player]: number },
	fill: Frame?,
	lift: number,
	boss: boolean,
	onDefeat: ((helpers: { Player }) -> ())?,
	restUntil: number,
}
local wilds: { Wild } = {}

local function groundAt(x: number, z: number, fromY: number?): Vector3?
	local hit = workspace:Raycast(Vector3.new(x, fromY or 420, z), Vector3.new(0, -460, 0), castParams)
	return hit and hit.Position or nil
end

local function bestRoof(cx: number, cz: number, spread: number, highest: boolean): Vector3
	local best: Vector3? = nil
	for _ = 1, 40 do
		local p = groundAt(cx + rng:NextNumber(-spread, spread), cz + rng:NextNumber(-spread, spread))
		if p and p.Y > 20 then
			local blocked = math.abs(p.X - Layout.PEST.X) < 52 and math.abs(p.Z - Layout.PEST.Z) < 48
			for _, pl in Layout.PLOTS do
				if math.abs(p.X - pl.X) < 30 and math.abs(p.Z - pl.Z) < 30 then
					blocked = true
				end
			end
			if not blocked and (not best or (highest and p.Y > best.Y)) then
				best = p
				if not highest then
					break
				end
			end
		end
	end
	return best or Vector3.new(cx, 80, cz)
end

local function addWild(kind: string, home: Vector3, override: any?): Wild
	local def = override or Config.Creature(kind)
	local m, lift = build(kind, def)
	m.Name = "Creature"
	m:SetAttribute("Creature", kind)
	local w: Wild = {
		def = def,
		model = m,
		home = home,
		pos = home + Vector3.new(0, lift, 0),
		yaw = 0,
		hp = def.hp,
		alive = true,
		respawnAt = 0,
		target = nil,
		atkAt = 0,
		wt = home,
		wanderAt = 0,
		dmg = {},
		fill = nil,
		lift = lift,
		boss = override ~= nil and not override.npc,
		onDefeat = nil,
		restUntil = 0,
	}
	w.fill = hpBar(m, def.key or kind, if def.flies then 4 * (def.scale or 1) else 8 * (def.scale or 1))
	m:PivotTo(CFrame.new(w.pos))
	m.Parent = wildFolder
	table.insert(wilds, w)
	return w
end

local function damage(w: Wild, player: Player, amount: number)
	if not w.alive then
		return
	end
	amount = math.floor(amount * PS.talentMult(player, "power") + 0.5)
	if w.restUntil > os.clock() then
		amount = math.floor(amount * Config.Combat.RestDamageMult)
	end
	w.hp = math.max(0, w.hp - amount)
	w.dmg[player] = (w.dmg[player] or 0) + amount
	if w.boss then
		PS.track(player, "bossDmg", amount)
	end
	PS.addXP(player, amount * Config.XP.perDamage)
	w.target = w.target or player
	if w.fill then
		w.fill.Size = UDim2.fromScale(w.hp / w.def.hp, 1)
	end
	Net.say("-" .. amount, w.pos + Vector3.new(rng:NextNumber(-1, 1), 4, rng:NextNumber(-1, 1)), Color3.fromRGB(255, 230, 120))
	if w.hp > 0 then
		return
	end
	w.alive = false
	w.respawnAt = os.clock() + Config.CreatureRespawn
	w.model.Parent = nil
	Net.say("DEFEATED!", w.pos + Vector3.new(0, 6, 0), Color3.fromRGB(120, 230, 140))
	if w.boss then
		-- helpers ranked by damage dealt, highest first
		local helpers = {}
		for p in w.dmg do
			if p.Parent then
				table.insert(helpers, p)
			end
		end
		table.sort(helpers, function(a, b)
			return (w.dmg[a] or 0) > (w.dmg[b] or 0)
		end)
		w.model:Destroy()
		local i = table.find(wilds, w)
		if i then
			table.remove(wilds, i)
		end
		if w.onDefeat then
			w.onDefeat(helpers)
		end
		return
	end
	for p, d in w.dmg do
		if p.Parent and d >= w.def.hp * Config.GuardShare then
			PS.addXP(p, Config.XP.creatureKill)
			PS.track(p, "defeat", 1)
			PS.addCoins(p, w.def.reward)
			Net.toast(p, "tDefeated", "c_" .. w.def.key, Config.Short(w.def.reward))
			local res = PS.unlockGuard(p, w.def.key)
			if res then
				task.delay(3.5, function()
					if p.Parent then
						Net.toast(p, if res == "new" then "tTamed" else "tGuardRenew", "c_" .. w.def.key)
					end
				end)
			end
		end
	end
	table.clear(w.dmg)
	-- sometimes the creature drops an egg for anyone to grab
	local eggDef = Config.CreatureEggs[w.def.key]
	if eggDef and rng:NextNumber() < eggDef.chance then
		PS.dropEgg(w.def.key, w.pos)
		for _, p in Players:GetPlayers() do
			Net.toast(p, "tEggDrop", "c_" .. w.def.key)
		end
	end
end

function Creatures.damageNear(player: Player, pos: Vector3, fwd: Vector3, range: number, amount: number): boolean
	for _, w in wilds do
		if w.alive then
			local d = w.pos - pos
			local reach = range + (w.def.scale or 1.5)
			if d.Magnitude < reach and (d.Magnitude < 4 or fwd:Dot(d.Unit) > 0.2) then
				damage(w, player, amount)
				return true
			end
		end
	end
	return false
end

function Creatures.damageAt(player: Player, pos: Vector3, radius: number, amount: number): boolean
	for _, w in wilds do
		if w.alive and (w.pos - pos).Magnitude < radius + (w.def.scale or 1.5) then
			damage(w, player, amount)
			return true
		end
	end
	return false
end

function Creatures.damageRadius(player: Player, pos: Vector3, radius: number, amount: number)
	for _, w in wilds do
		if w.alive then
			local d = w.pos - pos
			if d.Magnitude < radius + (w.def.scale or 1.5) then
				damage(w, player, amount)
				local push = Vector3.new(d.X, if w.def.flies then d.Y else 0, d.Z)
				if push.Magnitude > 0.1 then
					w.pos += push.Unit * 8
				end
			end
		end
	end
end

function Creatures.list(): { any }
	return wilds
end

function Creatures.dropHit(player: Player, pos: Vector3, dmg: number?): boolean
	for _, w in wilds do
		if w.alive and (w.pos - pos).Magnitude < Config.DropHitRadius + (w.def.scale or 1.5) then
			damage(w, player, dmg or Config.DropDamage)
			return true
		end
	end
	return false
end

function Creatures.targets(out: { Vector3 })
	for _, w in wilds do
		if w.alive then
			table.insert(out, w.pos)
		end
	end
end

local function face(dir: Vector3, yaw: number): number
	if Vector3.new(dir.X, 0, dir.Z).Magnitude > 0.05 then
		return math.atan2(-dir.X, -dir.Z)
	end
	return yaw
end

local function stepWild(w: Wild, dt: number, roots: { [Player]: BasePart })
	local def = w.def
	local now = os.clock()
	if not w.alive then
		if now >= w.respawnAt then
			w.alive = true
			w.hp = def.hp
			w.pos = w.home + Vector3.new(0, w.lift, 0)
			w.target = nil
			if w.fill then
				w.fill.Size = UDim2.fromScale(1, 1)
			end
			w.model.Parent = wildFolder
		end
		return
	end
	local aggro = def.aggro or (def.flies and 40 or 24)
	local leash = def.leash or (def.flies and 100 or 55)
	-- keep or pick a target
	local t = w.target
	if t then
		local r = roots[t]
		if not r or (r.Position - w.home).Magnitude > leash + 20 then
			w.target = nil
		end
	end
	local zone = def.zone
	local function inZone(pos: Vector3): boolean
		return zone == nil or (math.abs(pos.X - zone.c.X) < zone.h and math.abs(pos.Z - zone.c.Z) < zone.h and pos.Y < zone.c.Y + zone.top)
	end
	if w.target and roots[w.target] and not inZone(roots[w.target].Position) then
		w.target = nil
	end
	if not w.target then
		local best = aggro
		for p, r in roots do
			local d = (r.Position - w.pos).Magnitude
			local reachable = (def.flies or math.abs(r.Position.Y - w.home.Y) < 10) and inZone(r.Position)
			if d < best and reachable then
				best = d
				w.target = p
			end
		end
	end
	local goal: Vector3
	local speed = def.speed
	local tr = w.target and roots[w.target]
	if tr then
		goal = tr.Position
		if not def.flies then
			goal = Vector3.new(goal.X, w.home.Y + w.lift, goal.Z)
		end
		local d = (tr.Position - w.pos).Magnitude
		local resting = w.restUntil > now
		if not resting and d < def.range and now >= w.atkAt then
			w.atkAt = now + def.cd
			local dir = Vector3.new(tr.Position.X - w.pos.X, 0, tr.Position.Z - w.pos.Z)
			PS.hit(w.target, if w.boss then "boss" else "creature", if dir.Magnitude > 0.1 then dir.Unit else nil)
			Net.say(def.shout or SOUND[def.key] or "!", w.pos + Vector3.new(0, 5, 0), Color3.fromRGB(255, 120, 90))
			if def.flies then
				-- flyers wear themselves out: they drop low and pant for a few seconds
				w.restUntil = now + Config.Combat.RestTime + (if w.boss then 1 else 0)
				Net.say("PANT...", w.pos + Vector3.new(0, 6, 0), Color3.fromRGB(200, 220, 255))
			end
		end
		if resting then
			local below = groundAt(w.pos.X, w.pos.Z, w.pos.Y)
			goal = if below then below + Vector3.new(0, w.lift + 1, 0) else w.pos
			speed *= 0.5
		elseif d < def.range * 0.6 then
			goal = w.pos
		end
	else
		if now >= w.wanderAt then
			w.wanderAt = now + rng:NextNumber(2, 4)
			local r = def.flies and 14 or 8
			w.wt = w.home + Vector3.new(rng:NextNumber(-r, r), def.flies and rng:NextNumber(2, 10) or 0, rng:NextNumber(-r, r))
		end
		goal = w.wt + Vector3.new(0, w.lift, 0)
		speed *= 0.3
	end
	-- stay near home
	local fromHome = goal - w.home
	if fromHome.Magnitude > leash then
		goal = w.home + fromHome.Unit * leash
	end
	local to = goal - w.pos
	if to.Magnitude > 0.2 then
		local step = math.min(to.Magnitude, speed * dt)
		w.pos += to.Unit * step
		w.yaw = face(to, w.yaw)
	end
	w.model:PivotTo(CFrame.new(w.pos) * CFrame.Angles(0, w.yaw, 0))
end

------------------------------------------------------------------ guards
type Guard = { kind: string, model: Model, pos: Vector3, yaw: number, atkAt: number, wt: Vector3, wanderAt: number, lift: number }
local guards: { [Player]: Guard } = {}

local function stepGuard(owner: Player, g: Guard, dt: number, roots: { [Player]: BasePart })
	local plot = PS.plotOf(owner)
	if not plot then
		return
	end
	local def = Config.Creature(g.kind)
	if not def then
		return
	end
	local c = Layout.PLOTS[plot]
	local deckY = Layout.PLOT_TOP + 0.4 + g.lift
	local now = os.clock()
	local target: Player? = nil
	local best = math.huge
	for p, r in roots do
		if p ~= owner and PS.inZone(plot, r.Position) and (def.flies or r.Position.Y < Layout.PLOT_TOP + 8) then
			local d = (r.Position - g.pos).Magnitude
			if d < best then
				best = d
				target = p
			end
		end
	end
	local goal: Vector3
	local speed = def.speed
	if target then
		local tr = roots[target]
		goal = if def.flies then tr.Position else Vector3.new(tr.Position.X, deckY, tr.Position.Z)
		if best < def.guardRange and now >= g.atkAt then
			g.atkAt = now + def.guardCd
			local dir = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
			PS.hit(target, "guard", if dir.Magnitude > 0.1 then dir.Unit else nil)
			Net.say(SOUND[def.key] or "!", g.pos + Vector3.new(0, 5, 0), Color3.fromRGB(255, 120, 90))
		end
	else
		if now >= g.wanderAt then
			g.wanderAt = now + rng:NextNumber(2, 5)
			g.wt = Vector3.new(c.X + rng:NextNumber(-14, 14), deckY + (def.flies and rng:NextNumber(3, 9) or 0), c.Z + rng:NextNumber(-8, 14))
		end
		goal = g.wt
		speed *= 0.3
	end
	-- stay inside the coop area
	goal = Vector3.new(math.clamp(goal.X, c.X - 20, c.X + 20), math.clamp(goal.Y, deckY, deckY + 30), math.clamp(goal.Z, c.Z - 20, c.Z + 20))
	local to = goal - g.pos
	if to.Magnitude > 0.2 then
		g.pos += to.Unit * math.min(to.Magnitude, speed * dt)
		g.yaw = face(to, g.yaw)
	end
	g.model:PivotTo(CFrame.new(g.pos) * CFrame.Angles(0, g.yaw, 0))
end

local function syncGuards()
	for _, p in Players:GetPlayers() do
		local want = p:GetAttribute("Guard")
		local plot = PS.plotOf(p)
		local g = guards[p]
		local kind = if typeof(want) == "string" and want ~= "" and plot then want else nil
		if g and g.kind ~= kind then
			g.model:Destroy()
			guards[p] = nil
			g = nil
		end
		if kind and not g and plot then
			local m, lift = build(kind)
			m.Name = "Guard"
			m:SetAttribute("Owner", p.UserId)
			local c = Layout.PLOTS[plot]
			local pos = Vector3.new(c.X, Layout.PLOT_TOP + 0.4 + lift, c.Z + 8)
			m:PivotTo(CFrame.new(pos))
			m.Parent = guardFolder
			guards[p] = { kind = kind, model = m, pos = pos, yaw = 0, atkAt = 0, wt = pos, wanderAt = 0, lift = lift }
		end
	end
	for p, g in guards do
		if not p.Parent then
			g.model:Destroy()
			guards[p] = nil
		end
	end
end

-- Giant Hawk event boss
local boss: Wild? = nil
function Creatures.spawnBoss(hp: number, onDefeat: (helpers: { Player }) -> ())
	Creatures.despawnBoss()
	local def = { key = "bosshawk", base = "hawk", hp = hp, speed = 40, range = 11, cd = 1.1, flies = true, scale = 4, reward = 0, aggro = 140, leash = 320 }
	local w = addWild("bosshawk", Vector3.new(0, 150, 0), def)
	w.onDefeat = onDefeat
	boss = w
end

-- World bosses (see BossService): any def with base / scale / hp, removed with Creatures.remove.
function Creatures.spawnWorldBoss(def: any, home: Vector3, onDefeat: (helpers: { Player }) -> ()): any
	local w = addWild(def.key, home, def)
	w.onDefeat = onDefeat
	return w
end

-- Live damage ranking for a boss: sorted { {p, d} }.
function Creatures.ranking(w: any): { { p: Player, d: number } }
	local out = {}
	for p, d in w.dmg do
		if p.Parent then
			table.insert(out, { p = p, d = d })
		end
	end
	table.sort(out, function(a, b)
		return a.d > b.d
	end)
	return out
end

-- Hostile building staff: they only chase pigeons inside their building (zone).
local SHOUTS = { chef = "OUT OF MY KITCHEN!", janitor = "SHOO!", cop = "FREEZE!", guard = "INTRUDER!", keeper = "NO TOUCHING!", lifter = "HUP!", scientist = "SPECIMEN!", librarian = "SHHHH!", usher = "NO TICKET!", subrat = "SQUEAK!" }
function Creatures.spawnStaff(key: string, home: Vector3, zoneCenter: Vector3, half: number, top: number): any
	local st = Config.Staff[key]
	if not st then
		return nil
	end
	local def = {
		key = key,
		base = st.base or "human",
		hp = st.hp,
		speed = st.speed,
		range = st.range,
		cd = st.cd,
		reward = st.reward,
		outfit = st.outfit,
		scale = st.scale,
		flies = false,
		npc = true,
		aggro = 34,
		leash = 40,
		shout = SHOUTS[key],
		zone = { c = zoneCenter, h = half, top = top },
	}
	return addWild(def.base, home, def)
end

function Creatures.remove(w: any)
	local i = table.find(wilds, w)
	if i then
		table.remove(wilds, i)
	end
	if w.model then
		w.model:Destroy()
	end
end

function Creatures.despawnBoss()
	local b = boss
	if b then
		boss = nil
		local i = table.find(wilds, b)
		if i then
			table.remove(wilds, i)
		end
		b.model:Destroy()
	end
end

function Creatures.start(playerService: any)
	PS = playerService
	wildFolder = Instance.new("Folder")
	wildFolder.Name = "Creatures"
	wildFolder.Parent = workspace
	guardFolder = Instance.new("Folder")
	guardFolder.Name = "Guards"
	guardFolder.Parent = workspace
	local ignore = { wildFolder, guardFolder }
	for _, n in { "Food", "NPCs", "Traffic", "Cats", "Effects", "TrashCans", "Wild", "CoopBirds", "Carried" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(ignore, f)
		end
	end
	castParams.FilterDescendantsInstances = ignore

	addWild("rat", Vector3.new(-195, Layout.CURB, 216))
	addWild("raccoon", Vector3.new(216, Layout.CURB, -142))
	addWild("goose", Vector3.new(-32, Layout.CURB + 0.4, -30))
	addWild("crow", bestRoof(-240, -240, 70, false))
	addWild("seagull", bestRoof(240, 240, 70, false))
	addWild("hawk", bestRoof(0, 0, 230, true))

	local acc = 0
	local syncAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		syncAcc += dt
		if acc < 0.05 then
			return
		end
		local step = acc
		acc = 0
		local roots: { [Player]: BasePart } = {}
		for _, p in Players:GetPlayers() do
			local r = PS.getRoot(p)
			if r then
				roots[p] = r
			end
		end
		for _, w in wilds do
			stepWild(w, step, roots)
		end
		if syncAcc > 0.5 then
			syncAcc = 0
			syncGuards()
		end
		for p, g in guards do
			stepGuard(p, g, step, roots)
		end
	end)
end

return Creatures
