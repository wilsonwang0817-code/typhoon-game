-- Local pigeon controller: walking, take-off, gliding, flapping, diving, collisions and the follow camera.
-- The client owns the pigeon's physics; it drives the Root through rigid AlignPosition / AlignOrientation.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local F = Config.Flight
local GROUND_H = 1.6 -- root height above the ground when standing
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Flight = {}

local st = {
	pos = Vector3.zero,
	yaw = 0,
	speed = 0,
	vy = 0,
	mode = "ground",
	stun = 0,
	bonkCD = 0,
	flapT = 0,
	flapA = 0,
	sta = 100,
	bank = 0,
	pitch = 0,
	dive = false,
	ready = false,
	jab = 0,
}
Flight.state = st
Flight.touchMove = Vector2.zero
Flight.say = nil :: ((string, Vector3, Color3?) -> ())?
Flight.puff = nil :: ((Vector3, number) -> ())?
Flight.toast = nil :: ((string) -> ())?
Flight.onInteract = nil :: (() -> ())?
Flight.onInteractUp = nil :: (() -> ())?
Flight.audio = nil :: any
local shakeAmt = 0
function Flight.shake(amount: number)
	shakeAmt = math.max(shakeAmt, amount)
end

local root: BasePart? = nil
local drivePos: AlignPosition? = nil
local driveRot: AlignOrientation? = nil
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

-- air-drop landing reticle (local only)
local reticle = Instance.new("Part")
reticle.Name = "DropReticle"
reticle.Anchored = true
reticle.CanCollide = false
reticle.CanQuery = false
reticle.CanTouch = false
reticle.CastShadow = false
reticle.Shape = Enum.PartType.Cylinder
reticle.Material = Enum.Material.Neon
reticle.Size = Vector3.new(0.15, 4.5, 4.5)
reticle.Transparency = 1
reticle.Parent = camera
local reticleParams = RaycastParams.new()
reticleParams.FilterType = Enum.RaycastFilterType.Exclude
local peckReady = 0
local wasDiving = false

local camPos = Vector3.new(0, 20, 40)
local camYaw, camY, camDist = 0, 0, 24
local look = Vector3.zero
local gamepad = Vector2.zero
local flapPressed, flapHeld, diveHeld = false, false, false
local dropHeld, nextDrop = false, 0
local edgeSayAt = 0
local dashUntil = 0

-- anything hostile within r studs (creatures, building staff, other players' pigeons)
function Flight.enemyNear(r: number): boolean
	local wild = workspace:FindFirstChild("Creatures")
	if wild then
		for _, m in wild:GetChildren() do
			if m:IsA("Model") and (m:GetPivot().Position - st.pos).Magnitude < r + 2 then
				return true
			end
		end
	end
	for _, p in Players:GetPlayers() do
		local ch = p ~= player and p.Character
		local pr = ch and ch.PrimaryPart
		if pr and (pr.Position - st.pos).Magnitude < r then
			return true
		end
	end
	return false
end

function Flight.skinRarity(): number
	local skin = player:GetAttribute("Skin")
	local b = typeof(skin) == "string" and Config.Breeds[skin] or nil
	return if b then b.rarity else 1
end

function Flight.skillKey(): string
	return Config.SkillByTier[Flight.skinRarity()] or "magnet"
end

-- Signature skill: movement skills happen right here, the rest on the server.
function Flight.useSkill()
	local ready = player:GetAttribute("SkillReadyAt")
	if typeof(ready) == "number" and ready > workspace:GetServerTimeNow() then
		return
	end
	local key = Flight.skillKey()
	if key == "dash" then
		dashUntil = os.clock() + Config.Skills.dash.time
		if st.mode ~= "air" then
			st.mode = "air"
			st.vy = 20
		end
	elseif key == "blink" then
		local fwd = Vector3.new(-math.sin(st.yaw), 0, -math.cos(st.yaw))
		local dist = Config.Skills.blink.dist
		local hit = workspace:Spherecast(st.pos, F.Radius, fwd * dist, castParams)
		if hit then
			dist = math.max(0, hit.Distance - 2)
		end
		st.pos += fwd * dist
	end
	if Flight.puff then
		Flight.puff(st.pos)
	end
	local remote = Remotes:WaitForChild("Skill") :: RemoteEvent
	remote:FireServer()
end
local orbitYaw, orbitPitch, orbitAt, camZoom = 0, 0, 0, 1
local orbitTouch: InputObject? = nil

-- camera input: right-drag / wheel on PC, one-finger drag on empty screen on phones
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch and not orbitTouch then
		orbitTouch = input
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == orbitTouch then
		orbitTouch = nil
	end
end)
UserInputService.InputChanged:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
		camZoom = math.clamp(camZoom - input.Position.Z * 0.1, 0.6, 1.8)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		orbitYaw = math.clamp(orbitYaw - input.Delta.X * 0.008, -math.pi, math.pi)
		orbitPitch = math.clamp(orbitPitch + input.Delta.Y * 0.006, -0.4, 1.0)
		orbitAt = os.clock()
	elseif input == orbitTouch then
		orbitYaw = math.clamp(orbitYaw - input.Delta.X * 0.01, -math.pi, math.pi)
		orbitPitch = math.clamp(orbitPitch + input.Delta.Y * 0.008, -0.4, 1.0)
		orbitAt = os.clock()
	end
end)

local function attr(k: string): number
	local v = player:GetAttribute(k)
	return if typeof(v) == "number" then v else 0
end

local function fwd(): Vector3
	return Vector3.new(-math.sin(st.yaw), 0, -math.cos(st.yaw))
end

local function say(text: string, color: Color3?)
	if Flight.say then
		Flight.say(text, st.pos + Vector3.new(0, 3.5, 0), color)
	end
end

local function puff(n: number)
	if Flight.puff then
		Flight.puff(st.pos, n)
	end
end

-- Wall bumps: a light bump the first time; bump again within a few seconds and you get
-- Config.BonkGuard seconds of "bumper mode" (no stun, no slowdown, no sound, you just slide
-- along walls) so corners can't trap you. Hazards (cars, lasers, staff) still hit and still drop coins.
local bonkTimes: { number } = {}
local bonkGuardUntil = 0

function Flight.bonkGuarded(): boolean
	return os.clock() < bonkGuardUntil
end

local function bonk()
	local t = os.clock()
	if t < bonkGuardUntil then
		return
	end
	table.insert(bonkTimes, t)
	while bonkTimes[1] and t - bonkTimes[1] > Config.BonkWindow do
		table.remove(bonkTimes, 1)
	end
	if #bonkTimes >= 2 then
		table.clear(bonkTimes)
		bonkGuardUntil = t + Config.BonkGuard
		puff(4)
		say(Config.T("bumper"), Color3.fromRGB(140, 220, 255))
		return
	end
	Flight.shake(0.2)
	st.stun = 0.2
	st.speed = math.max(math.min(st.speed, 22), st.speed * 0.6)
	st.vy = math.max(st.vy, 3)
	if Flight.audio then
		Flight.audio.play("bonk", nil, 1, 0.8)
	end
	puff(5)
end

local function land(vy: number)
	st.mode = "ground"
	if Flight.audio then
		Flight.audio.play("land", nil, 1, 0.2)
	end
	if vy < -40 then
		say("SPLAT!")
		st.stun = 1
		puff(10)
		Flight.shake(0.6)
	end
	st.vy = 0
	st.speed = 0
end

local function airMove(move: Vector3)
	if move.Magnitude < 1e-4 then
		return
	end
	local hit = workspace:Spherecast(st.pos, F.Radius, move, castParams)
	if not hit then
		st.pos += move
		return
	end
	local centre = st.pos + move.Unit * hit.Distance
	if hit.Normal.Y > 0.55 then
		st.pos = centre + hit.Normal * 0.05
		land(st.vy)
		return
	end
	local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
	if n.Magnitude < 1e-3 then
		n = -fwd()
	end
	n = n.Unit
	st.pos = centre + n * 0.6
	if hit.Normal.Y < -0.5 then
		st.vy = math.min(st.vy, -2)
	end
	local f = fwd()
	local d = f:Dot(n)
	if d < 0 then
		-- glancing hits (and bumper mode) slide along the wall; head-on hits bounce off
		local slide = f - d * n
		local r = if Flight.bonkGuarded() or d > -0.6 then slide else f - 2 * d * n
		if r.Magnitude < 0.05 then
			r = n
		end
		st.yaw = math.atan2(-r.X, -r.Z)
	end
	if st.bonkCD <= 0 then
		bonk()
		st.bonkCD = 0.5
	end
end

local function groundMove(move: Vector3)
	local up = Vector3.new(0, 0.6, 0)
	if move.Magnitude > 1e-4 then
		local hit = workspace:Spherecast(st.pos + up, F.Radius, move, castParams)
		if hit then
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
			if n.Magnitude > 1e-3 then
				n = n.Unit
				move -= n * move:Dot(n)
			end
			if move.Magnitude > 1e-4 then
				local hit2 = workspace:Spherecast(st.pos + up, F.Radius, move, castParams)
				if hit2 then
					move = move.Unit * math.max(0, hit2.Distance - 0.05)
				end
			end
		end
		st.pos += move
	end
	local ray = workspace:Raycast(st.pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -(GROUND_H + 3.5), 0), castParams)
	if ray then
		st.pos = Vector3.new(st.pos.X, ray.Position.Y + GROUND_H, st.pos.Z)
	else
		st.mode = "air"
		st.vy = 0
		st.speed = math.max(st.speed, 14)
	end
end

local function moveInput(): (number, number)
	if UserInputService:GetFocusedTextBox() then
		return 0, 0
	end
	local x, z = 0, 0
	local K = Enum.KeyCode
	if UserInputService:IsKeyDown(K.W) or UserInputService:IsKeyDown(K.Up) then
		z += 1
	end
	if UserInputService:IsKeyDown(K.S) or UserInputService:IsKeyDown(K.Down) then
		z -= 1
	end
	if UserInputService:IsKeyDown(K.A) or UserInputService:IsKeyDown(K.Left) then
		x -= 1
	end
	if UserInputService:IsKeyDown(K.D) or UserInputService:IsKeyDown(K.Right) then
		x += 1
	end
	x += gamepad.X + Flight.touchMove.X
	z += gamepad.Y + Flight.touchMove.Y
	return math.clamp(x, -1, 1), math.clamp(z, -1, 1)
end

local emptySayAt = 0
local function poop()
	if not root then
		return
	end
	if attr("Bombs") < 1 and player:GetAttribute("Bombs") ~= nil then
		if os.clock() > emptySayAt then
			emptySayAt = os.clock() + 2
			say(Config.T("bombsEmpty"), Color3.fromRGB(255, 200, 120))
		end
		return
	end
	local v = fwd() * (st.mode == "air" and st.speed * 0.8 or 0) + Vector3.new(0, math.min(st.vy, 0) - 4, 0)
	local poopRemote = Remotes:WaitForChild("Poop") :: RemoteEvent
	poopRemote:FireServer(v)
end

local function peck()
	if not root or os.clock() < peckReady then
		return
	end
	peckReady = os.clock() + Config.PeckCooldown
	st.jab = 1
	local remote = Remotes:WaitForChild("Peck") :: RemoteEvent
	remote:FireServer()
	-- little lunge forward
	if st.mode == "air" then
		st.speed += 14
	else
		groundMove(fwd() * 3)
	end
	if Flight.puff then
		Flight.puff(st.pos + fwd() * 2.2 + Vector3.new(0, 1.2, 0), 3)
	end
end

local function updateReticle()
	local show = false
	if st.mode == "air" and root then
		local p = st.pos - Vector3.new(0, 1.4, 0)
		local v = fwd() * st.speed * 0.8 + Vector3.new(0, math.min(st.vy, 0) - 4, 0)
		local land: Vector3? = nil
		for _ = 1, 70 do
			v += Vector3.new(0, -60 * 0.05, 0)
			local seg = v * 0.05
			local hit = workspace:Raycast(p, seg, reticleParams)
			if hit then
				land = hit.Position
				break
			end
			p += seg
		end
		if land and st.pos.Y - land.Y > 3 then
			show = true
			-- lock onto the nearest worthwhile target near the landing point (the server homes the drop there)
			local lockPos: Vector3? = nil
			local bestD = Config.DropHoming * 0.6
			local function consider(p: Vector3)
				local hd = Vector3.new(p.X - land.X, 0, p.Z - land.Z).Magnitude
				if hd < bestD and p.Y < st.pos.Y then
					bestD = hd
					lockPos = p
				end
			end
			for _, n in { "Creatures", "NPCs" } do
				local f = workspace:FindFirstChild(n)
				if f then
					for _, m in f:GetChildren() do
						if m:IsA("Model") and m.PrimaryPart then
							consider(m.PrimaryPart.Position)
						end
					end
				end
			end
			for _, other in Players:GetPlayers() do
				local ch = other.Character
				if other ~= player and ch and ch.PrimaryPart and (tonumber(other:GetAttribute("CarryCount")) or 0) > 0 then
					consider(ch.PrimaryPart.Position)
				end
			end
			local lp = lockPos
			if lp then
				reticle.CFrame = CFrame.new(Vector3.new(lp.X, land.Y + 0.12, lp.Z)) * CFrame.Angles(0, 0, math.pi / 2)
				reticle.Size = Vector3.new(0.15, 6, 6)
				reticle.Color = Color3.fromRGB(255, 70, 60)
				reticle.Transparency = 0.15
			else
				reticle.CFrame = CFrame.new(land + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				reticle.Size = Vector3.new(0.15, 4.5, 4.5)
				reticle.Color = Color3.fromRGB(255, 255, 255)
				reticle.Transparency = 0.55
			end
		end
	end
	if not show then
		reticle.Transparency = 1
	end
end

-- Drafting: flying in another pigeon's wake (behind it, inside a cone) is faster and restores stamina.
Flight.drafting = false
local draftSayAt = 0
local function inWake(myPos: Vector3): boolean
	local D = Config.Draft
	for _, p in Players:GetPlayers() do
		local ch = p ~= player and p.Character
		local r = ch and ch.PrimaryPart
		if r then
			local d = myPos - r.Position
			local look = r.CFrame.LookVector
			if d.Magnitude < D.range and d.Magnitude > 2 and look:Dot(d.Unit) < -D.cone then
				return true
			end
		end
	end
	return false
end

local function step(dt: number)
	if not root or not root.Parent or not drivePos or not driveRot then
		return
	end
	dt = math.min(dt, 0.05)
	st.stun = math.max(0, st.stun - dt)
	st.bonkCD = math.max(0, st.bonkCD - dt)
	st.flapT = math.max(0, st.flapT - dt)
	st.flapA = math.max(0, st.flapA - dt * 2.2)
	st.jab = math.max(0, st.jab - dt * 4)
	local tx, tz = moveInput()
	local turn = -tx
	local ctrl = st.stun > 0 and 0.35 or 1
	-- passive: rarer worn pigeons fly a bit faster; Turbo Dash multiplies speed for a moment
	local skinRarity = Flight.skinRarity()
	local wingsLv = attr("Tal_wings")
	local cost = F.FlapCost * (1 - 0.1 * attr("Up_wing")) * (1 - 0.04 * wingsLv)
	local slow = F.CarrySlow ^ attr("CarryCount") * Config.PvP.stolenSlow ^ attr("StolenCount")
	local tal = Config.Talent("wings")
	local bonus = 6 * attr("Up_speed") + (if tal then tal.per else 0) * wingsLv + Config.SkillSpeedPer * (skinRarity - 1)
	if os.clock() < dashUntil then
		bonus += F.MaxSpeed * (Config.Skills.dash.speed - 1)
		st.speed = math.max(st.speed, F.MaxSpeed * Config.Skills.dash.speed * 0.9)
		st.sta = math.min(100, st.sta + 20 * dt)
	end
	Flight.drafting = st.mode == "air" and inWake(st.pos)
	local draft = if Flight.drafting then Config.Draft.speed else 1
	local maxSpeed = (F.MaxSpeed + bonus) * slow * draft
	local diveMax = (F.DiveMax + bonus) * slow * draft
	if Flight.drafting then
		st.sta = math.min(100, st.sta + Config.Draft.stamina * dt)
		st.speed = math.min(st.speed + 10 * dt, maxSpeed)
		if os.clock() > draftSayAt and Flight.say then
			draftSayAt = os.clock() + 4
			Flight.say(Config.T("draft"), st.pos + Vector3.new(0, 3, 0), Color3.fromRGB(160, 230, 255))
		end
	end
	local wantFlap = (flapPressed or (flapHeld and st.flapT <= 0)) and st.stun <= 0
	flapPressed = false
	-- phones: pulling the stick all the way back while flying is a dive
	local touchDive = Flight.touchMove.Y < -0.75
	st.dive = (diveHeld or touchDive) and st.stun <= 0 and st.mode == "air"

	if st.mode == "ground" then
		st.yaw += turn * F.TurnGround * dt * ctrl
		st.speed = (tz > 0 and F.WalkSpeed * tz or tz * F.WalkSpeed * 0.5) * ctrl
		groundMove(fwd() * st.speed * dt)
		st.sta = math.min(100, st.sta + F.StaminaGround * dt)
		st.bank *= 0.8
		st.pitch *= 0.8
		if wantFlap and st.mode == "ground" then
			st.mode = "air"
			st.vy = F.TakeoffVY
			st.speed = math.max(st.speed, F.TakeoffSpeed)
			st.sta -= cost * 0.5
			st.flapT = 0.3
			st.flapA = 1
			puff(3)
			if Flight.audio then
				Flight.audio.play("flap", nil, 0.9)
			end
		end
	else
		st.yaw += turn * F.TurnAir * dt * ctrl
		st.bank += (turn * 0.65 - st.bank) * math.min(1, dt * 5)
		local pull = tz < 0 and st.speed > 32 and not st.dive
		if tz > 0 then
			st.speed += 24 * tz * dt
		elseif tz < 0 then
			st.speed += (pull and 16 or 28) * tz * dt
			if pull then
				st.vy += -tz * F.PullUp * dt
			end
		end
		st.speed += (F.BaseSpeed * slow - st.speed) * 0.15 * dt
		if wantFlap then
			if st.sta >= cost then
				st.sta -= cost
				st.vy = math.max(st.vy, 0) + F.FlapVY
				st.speed += F.FlapBoost
			else
				st.vy = math.max(st.vy, 0) + 4
				if Flight.toast then
					Flight.toast("tTired")
				end
			end
			st.flapT = 0.28
			st.flapA = 1
			if Flight.audio then
				Flight.audio.play("flap", nil, 1, 0.12)
			end
		end
		st.vy -= F.Gravity * dt
		if st.dive then
			st.vy += (F.DiveVY - st.vy) * math.min(1, dt * 3)
			st.speed = math.min(st.speed + 24 * dt, diveMax)
		else
			if st.vy < F.GlideSink and not pull then
				st.vy += (F.GlideSink - st.vy) * math.min(1, dt * 6)
			end
			st.speed = math.clamp(st.speed, F.MinSpeed * slow, pull and diveMax or maxSpeed)
		end
		st.sta = math.min(100, st.sta + F.StaminaAir * dt)
		local wind = workspace:GetAttribute("Wind")
		local drift = if typeof(wind) == "Vector3" then wind * dt else Vector3.zero
		airMove(fwd() * st.speed * dt + Vector3.new(0, st.vy * dt, 0) + drift)
		if st.dive and not wasDiving and Flight.audio then
			Flight.audio.play("dive", nil, 1)
		end
		if st.pos.Y > F.Ceiling then
			st.pos = Vector3.new(st.pos.X, F.Ceiling, st.pos.Z)
			st.vy = math.min(st.vy, 0)
		end
		st.pitch = math.atan2(st.vy, math.max(8, st.speed)) * 0.8
	end

	-- city limits: a soft push back near the wall, a hard stop at it
	local lim = Layout.LIMIT
	local soft = lim - 30
	local ax, az = math.abs(st.pos.X), math.abs(st.pos.Z)
	if ax > soft or az > soft then
		local toCenter = Vector3.new(-st.pos.X, 0, -st.pos.Z).Unit
		local want = math.atan2(-toCenter.X, -toCenter.Z)
		local diff = (want - st.yaw + math.pi) % (2 * math.pi) - math.pi
		local depth = math.clamp((math.max(ax, az) - soft) / 30, 0, 1)
		st.yaw += diff * math.min(1, dt * 3 * depth)
		if depth > 0.8 and os.clock() > edgeSayAt and Flight.say then
			edgeSayAt = os.clock() + 3
			Flight.say(Config.T("edgeWarn"), st.pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 120, 90))
		end
	end
	st.pos = Vector3.new(math.clamp(st.pos.X, -lim, lim), math.max(st.pos.Y, -10), math.clamp(st.pos.Z, -lim, lim))

	local wobble = st.stun > 0 and math.sin(os.clock() * 30) * 0.3 or 0
	local cf = CFrame.new(st.pos) * CFrame.Angles(0, st.yaw, 0) * CFrame.Angles(st.pitch, 0, 0) * CFrame.Angles(0, 0, st.bank + wobble)
	drivePos.Position = st.pos
	driveRot.CFrame = cf.Rotation

	-- follow camera, tuned against motion sickness:
	--  * the camera turns slowly after the pigeon (quick taps left/right no longer swing the world)
	--  * fixed distance and field of view (no zoom pumping with speed), no screen shake
	--  * height is smoothed so flapping / gliding doesn't bob the view; the horizon stays level
	camera.CameraType = Enum.CameraType.Scriptable
	local air = st.mode == "air"
	local yawDiff = (st.yaw - camYaw + math.pi) % (2 * math.pi) - math.pi
	camYaw += yawDiff * math.min(1, dt * Config.Cam.turn)
	local f = Vector3.new(-math.sin(camYaw), 0, -math.cos(camYaw))
	camDist += ((if air then Config.Cam.airDist else Config.Cam.groundDist) * camZoom - camDist) * math.min(1, dt * 1.5)
	camY += (st.pos.Y - camY) * math.min(1, dt * Config.Cam.lift)
	camY = math.clamp(camY, st.pos.Y - 6, st.pos.Y + 6)
	-- manual orbit (right mouse drag / touch drag) eases back behind the pigeon after a moment
	if os.clock() - orbitAt > 2 then
		orbitYaw *= math.max(0, 1 - dt * 1.2)
		orbitPitch *= math.max(0, 1 - dt * 1.2)
	end
	local back = CFrame.Angles(0, orbitYaw, 0):VectorToWorldSpace(-f)
	local anchor = Vector3.new(st.pos.X, camY + 1, st.pos.Z)
	local wantOff = back * camDist * math.cos(orbitPitch) + Vector3.new(0, Config.Cam.height + camDist * math.sin(orbitPitch), 0)
	if (camPos - st.pos).Magnitude > 120 then
		camYaw = st.yaw -- teleports / respawns: snap
		camY = st.pos.Y
	end
	-- keep a clear line to the camera (never let a wall hide the pigeon)
	local dir = wantOff
	local hit = workspace:Spherecast(anchor, 1, dir, castParams)
	if hit then
		dir = dir.Unit * math.max(4, hit.Distance - 0.5) + Vector3.new(0, 2, 0)
	end
	camPos = anchor + dir
	look = anchor + f * 8 + Vector3.new(0, 1, 0)
	local cf2 = CFrame.lookAt(camPos, look)
	if Config.Cam.shake and shakeAmt > 0.01 then
		shakeAmt = math.max(0, shakeAmt - dt * 1.8)
		local a = shakeAmt
		cf2 *= CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
	end
	camera.CFrame = cf2
	camera.FieldOfView = Config.Cam.fov
	updateReticle()
	if dropHeld and os.clock() >= nextDrop then
		nextDrop = os.clock() + Config.DropRepeat
		poop()
	end
	wasDiving = st.dive
	if Flight.audio then
		Flight.audio.loop("steps", st.mode == "ground" and math.abs(st.speed) > 1)
	end
end

local function setup(ch: Model)
	root = nil
	local r = ch:WaitForChild("Root", 10)
	if not r or not r:IsA("BasePart") then
		return
	end
	local ap = r:WaitForChild("DrivePos", 10)
	local ao = r:WaitForChild("DriveRot", 10)
	if not ap or not ao then
		return
	end
	drivePos = ap :: AlignPosition
	driveRot = ao :: AlignOrientation
	root = r
	if not st.ready then
		-- first spawn; when only the look changes we keep flying where we were
		st.pos = r.Position
		st.yaw = 0
		st.mode = "ground"
		st.vy = 0
		st.speed = 0
		camPos = st.pos + Vector3.new(0, 8, 18)
		camYaw, camY = st.yaw, st.pos.Y
		look = st.pos
	end
	st.ready = true
end

local function dart()
	if not root then
		return
	end
	local remote = Remotes:WaitForChild("Dart") :: RemoteEvent
	-- aim where the camera looks, nudged toward the pigeon's facing
	local dir = (camera.CFrame.LookVector + fwd() * 0.6).Unit
	remote:FireServer(dir)
end

local function gust()
	if not root then
		return
	end
	local remote = Remotes:WaitForChild("Gust") :: RemoteEvent
	remote:FireServer()
	-- local shockwave ring
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.ForceField
	ring.Color = Color3.fromRGB(190, 235, 255)
	ring.Size = Vector3.new(0.4, 4, 4)
	ring.CFrame = CFrame.new(st.pos) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = camera
	local TweenService = game:GetService("TweenService")
	TweenService:Create(ring, TweenInfo.new(0.35), { Size = Vector3.new(0.4, Config.Combat.GustRadius * 2, Config.Combat.GustRadius * 2), Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(ring, 0.4)
	st.flapA = 1
end

-- One entry point for keyboard, gamepad and the on-screen touch buttons.
function Flight.action(name: string, down: boolean)
	if name == "flap" then
		if down then
			flapPressed = true
		end
		flapHeld = down
	elseif name == "dive" then
		diveHeld = down
	elseif name == "grab" then
		if down and Flight.onInteract then
			Flight.onInteract()
		elseif not down and Flight.onInteractUp then
			Flight.onInteractUp()
		end
	elseif name == "drop" then
		dropHeld = down
		if down then
			poop()
			nextDrop = os.clock() + Config.DropRepeat
		end
	elseif not down then
		return
	elseif name == "peck" then
		peck()
	elseif name == "dart" then
		dart()
	elseif name == "gust" then
		gust()
	elseif name == "coo" then
		local cooRemote = Remotes:WaitForChild("Coo") :: RemoteEvent
		cooRemote:FireServer()
	elseif name == "skill" then
		Flight.useSkill()
	elseif name == "attack" then
		-- phone "Attack": peck what's right next to you, otherwise throw a feather dart
		if Flight.enemyNear(Config.PeckRange + 1) then
			peck()
		else
			dart()
		end
	end
end

local BINDS = {
	{ "flap", Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
	{ "dive", Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL2 },
	{ "drop", Enum.KeyCode.F, Enum.KeyCode.ButtonR1 },
	{ "peck", Enum.KeyCode.R, Enum.KeyCode.ButtonB },
	{ "dart", Enum.KeyCode.T, Enum.KeyCode.ButtonR2 },
	{ "gust", Enum.KeyCode.G, Enum.KeyCode.ButtonL1 },
	{ "grab", Enum.KeyCode.E, Enum.KeyCode.ButtonX },
	{ "coo", Enum.KeyCode.Q, Enum.KeyCode.ButtonY },
	{ "skill", Enum.KeyCode.V, Enum.KeyCode.DPadUp },
}

local function bindActions()
	for _, b in BINDS do
		local name = b[1]
		-- touch buttons are drawn by the HUD (Roblox's own ones need a Humanoid)
		ContextActionService:BindActionAtPriority("PB_" .. name, function(_, s)
			if s == Enum.UserInputState.Begin then
				Flight.action(name, true)
			elseif s == Enum.UserInputState.End or s == Enum.UserInputState.Cancel then
				Flight.action(name, false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, b[2], b[3])
	end
end

function Flight.start()
	bindActions()
	UserInputService.InputChanged:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			local v = Vector2.new(input.Position.X, input.Position.Y)
			gamepad = v.Magnitude > 0.15 and v or Vector2.zero
		end
	end)
	player.CharacterAdded:Connect(function(ch)
		task.spawn(setup, ch)
	end)
	if player.Character then
		task.spawn(setup, player.Character)
	end
	-- eat whatever we walk over
	local eatRemote = Remotes:WaitForChild("Eat") :: RemoteEvent
	local hitRemote = Remotes:WaitForChild("Hit") :: RemoteEvent
	local tpRemote = Remotes:WaitForChild("Teleport") :: RemoteEvent
	task.spawn(function()
		-- remember when we asked; if the server didn't accept (lag), ask again a moment later
		local pending: { [Instance]: number } = {}
		while true do
			task.wait(0.12)
			local food = workspace:FindFirstChild("Food")
			if root and food then
				local t = os.clock()
				for _, m in food:GetChildren() do
					if m:IsA("Model") and m.PrimaryPart then
						local p = m.PrimaryPart.Position
						local flat = Vector3.new(p.X - st.pos.X, 0, p.Z - st.pos.Z).Magnitude
						local dy = st.pos.Y - p.Y
						local close
						if m:GetAttribute("Bug") then
							-- bugs: you have to actually touch them (works in the air for butterflies)
							close = flat < 4.5 and math.abs(dy) < 3.5
						else
							close = flat < 7 and dy < 5 and dy > -2
						end
						if close and (pending[m] == nil or t - pending[m] > 0.8) then
							pending[m] = t
							eatRemote:FireServer(m)
						end
					end
				end
			end
			for m in pending do
				if not m.Parent then
					pending[m] = nil
				end
			end
		end
	end)
	hitRemote.OnClientEvent:Connect(function(kind: string, dir: Vector3?)
		if kind == "splat" then
			st.stun = math.max(st.stun, 0.5)
			return
		elseif kind == "bounce" then
			-- dive bomb landed: pop back up, keep control
			st.mode = "air"
			st.vy = 20
			st.speed *= 0.6
			Flight.shake(0.7)
			return
		end
		st.mode = "air"
		st.vy = kind == "car" and 26 or 22
		st.speed = 16
		st.stun = kind == "car" and 0.8 or 0.6
		Flight.shake(kind == "car" and 1.2 or 0.8)
		if dir then
			st.pos += dir * 3
		end
		puff(12)
	end)
	tpRemote.OnClientEvent:Connect(function(pos: Vector3)
		st.pos = pos
		st.mode = "ground"
		st.vy = 0
		st.speed = 0
		camPos = pos + Vector3.new(0, 8, 18)
		camY = pos.Y
	end)
	RunService:BindToRenderStep("PB_Flight", Enum.RenderPriority.Camera.Value + 1, step)
end

return Flight
