-- Signature skills: which one you get depends on the rarity of the pigeon you wear (Skin).
-- Movement skills (dash, blink) run on the client; the server only checks the cooldown for them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local SkillService = {}
local PS: any
local Creatures: any
local Combat: any
local World: any
local readyAt: { [Player]: number } = {}

function SkillService.skillOf(player: Player): string
	local skin = player:GetAttribute("Skin")
	local b = typeof(skin) == "string" and Config.Breeds[skin] or Config.Breeds.street
	return Config.SkillByTier[b.rarity] or "magnet"
end

local function ring(pos: Vector3, radius: number, color: Color3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.4, 2, 2)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	p.Transparency = 0.2
	p.Parent = workspace:FindFirstChild("Effects") or workspace
	task.spawn(function()
		for i = 1, 12 do
			local k = i / 12
			p.Size = Vector3.new(0.4, radius * 2 * k, radius * 2 * k)
			p.Transparency = 0.2 + 0.8 * k
			task.wait(0.03)
		end
		p:Destroy()
	end)
end

local function hitHostiles(player: Player, pos: Vector3, radius: number)
	for _, other in PS.hostileTo(player) do
		local r = PS.getRoot(other)
		if r and (r.Position - pos).Magnitude < radius then
			local away = r.Position - pos
			PS.hit(other, "gust", if away.Magnitude > 0.1 then away.Unit else nil, player)
		end
	end
end

local RUN: { [string]: (Player, BasePart, any, Color3?) -> () } = {
	magnet = function(player, root, def, fx)
		World.vacuum(player, root.Position, def.radius)
		ring(root.Position, def.radius, fx or Color3.fromRGB(255, 220, 120))
	end,
	fan = function(player, root, def, fx)
		local look = root.CFrame.LookVector
		for i = 1, def.darts do
			local a = (i - (def.darts + 1) / 2) * def.spread / def.darts * 2
			Combat.spawnDart(player, (CFrame.Angles(0, a, 0) * look).Unit, fx or Color3.fromRGB(180, 140, 255))
		end
	end,
	shield = function(player, root, def, fx)
		PS.setInvulnerable(player, def.time)
		player:SetAttribute("SkillShieldUntil", workspace:GetServerTimeNow() + def.time)
		Net.say("SHIELD!", root.Position + Vector3.new(0, 4, 0), Color3.fromRGB(255, 220, 90))
	end,
	quake = function(player, root, def, fx)
		Creatures.damageRadius(player, root.Position, def.radius, def.damage)
		hitHostiles(player, root.Position, def.radius)
		ring(root.Position, def.radius, fx or Color3.fromRGB(150, 230, 255))
	end,
	meteor = function(player, root, def, fx)
		Creatures.damageRadius(player, root.Position, def.radius, def.damage)
		hitHostiles(player, root.Position, def.radius)
		PS.damageVault(player, root.Position, def.radius * 0.5, def.damage)
		ring(root.Position, def.radius, fx or Color3.fromRGB(255, 120, 40))
		Net.say("BOOM!", root.Position + Vector3.new(0, 5, 0), Color3.fromRGB(255, 140, 40))
	end,
	vortex = function(player, root, def, fx)
		local center = root.Position
		task.spawn(function()
			for _ = 1, def.ticks do
				Creatures.damageRadius(player, center, def.radius, def.damage)
				hitHostiles(player, center, def.radius)
				ring(center, def.radius, fx or Color3.fromRGB(140, 60, 255))
				task.wait(0.8)
			end
		end)
	end,
	dash = function() end,
	blink = function(_, root, _def, fx)
		Net.say("*glitch*", root.Position + Vector3.new(0, 3, 0), fx or Color3.fromRGB(60, 255, 140))
	end,
}

local function onSkill(player: Player)
	local root = PS.getRoot(player)
	if not root then
		return
	end
	local key = SkillService.skillOf(player)
	-- Skill Training upgrade: shorter cooldown, more damage, bigger area, new effect colour
	local lv = PS.attrN(player, "Up_skill", 0)
	local base = Config.Skills[key]
	local def = table.clone(base)
	def.cd = base.cd * (1 - Config.SkillUp.cd * lv)
	if base.damage then
		def.damage = base.damage * (1 + Config.SkillUp.dmg * lv)
	end
	if base.radius then
		def.radius = base.radius * (1 + Config.SkillUp.radius * lv)
	end
	local fx = if lv > 0 then Config.SkillFx[math.min(lv, #Config.SkillFx)] else nil
	local t = os.clock()
	if t < (readyAt[player] or 0) - 0.3 then
		return
	end
	readyAt[player] = t + def.cd
	player:SetAttribute("SkillReadyAt", workspace:GetServerTimeNow() + def.cd)
	RUN[key](player, root, def, fx)
end

function SkillService.start(playerService: any, deps: any)
	PS = playerService
	Creatures = deps.Creatures
	Combat = deps.Combat
	World = deps.World
	local remote = Net.Remotes:WaitForChild("Skill") :: RemoteEvent
	remote.OnServerEvent:Connect(onSkill)
	Players.PlayerRemoving:Connect(function(p)
		readyAt[p] = nil
	end)
end

return SkillService
