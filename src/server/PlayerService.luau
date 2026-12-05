-- Owns every player's pigeon: spawning, stats (as attributes the client reads),
-- missions, XP / evolution perks, followers and saving.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Net = require(script.Parent:WaitForChild("Net"))

local PlayerService = {}

local store: DataStore? = nil
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore("PigeonBreakout_v1")
	end)
	if ok then
		store = res
	else
		warn("[PigeonBreakout] DataStore unavailable (enable Studio API access to test saving):", res)
	end
end

type State = {
	invUntil: number,
	pooAt: number,
	cooAt: number,
	followers: { Model },
	suitHits: { [any]: boolean },
}
local state: { [Player]: State } = {}

local SAVED = { "Level", "XP", "Mission", "Crumbs", "Hotdogs", "Suits", "Roof", "Cage", "Chapter1" }

function PlayerService.getRoot(player: Player): BasePart?
	local ch = player.Character
	if ch and ch.Parent then
		return ch.PrimaryPart
	end
	return nil
end

local function attrN(player: Player, key: string, default: number): number
	local v = player:GetAttribute(key)
	return if typeof(v) == "number" then v else default
end
PlayerService.attrN = attrN

local function perk(player: Player, k: string): number
	return attrN(player, "Perk_" .. k, 0)
end
PlayerService.perk = perk

local function maxAmmo(player: Player): number
	return Config.BaseAmmo + perk(player, "big") * 2
end

local function spawnPigeon(player: Player)
	if player.Character then
		player.Character:Destroy()
	end
	local tint = Color3.fromHSV(0.6, 0.06 + (player.UserId % 7) * 0.012, 0.58 + (player.UserId % 5) * 0.03)
	local model = PigeonModel.build(tint)
	model.Name = player.Name
	local root = model.PrimaryPart :: BasePart
	local att = Instance.new("Attachment")
	att.Name = "Drive"
	att.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Name = "DrivePos"
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.RigidityEnabled = true
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "DriveRot"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.RigidityEnabled = true
	ao.Parent = root
	local off = Vector3.new(math.random(-8, 8), 0, math.random(-6, 6))
	local cf = CFrame.new(Layout.NEST + off)
	model:PivotTo(cf)
	ap.Position = cf.Position
	ao.CFrame = cf.Rotation
	model.Parent = workspace
	root:SetNetworkOwner(player)
	player.Character = model
end

function PlayerService.say(player: Player, text: string, color: Color3?)
	local root = PlayerService.getRoot(player)
	if root then
		Net.say(text, root.Position + Vector3.new(0, 3.5, 0), color)
	end
end

local function faint(player: Player)
	Net.toast(player, "tFaint")
	player:SetAttribute("Feathers", Config.MaxFeathers)
	player:SetAttribute("Hunger", math.max(attrN(player, "Hunger", 0), 60))
	local s = state[player]
	if s then
		s.invUntil = os.clock() + 3
	end
	Net.teleport(player, Layout.NEST + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)))
end

function PlayerService.damage(player: Player): boolean
	local s = state[player]
	if not s or os.clock() < s.invUntil then
		return false
	end
	s.invUntil = os.clock() + 2
	local f = attrN(player, "Feathers", 3) - 1
	player:SetAttribute("Feathers", f)
	if f <= 0 then
		faint(player)
	end
	return true
end

function PlayerService.isInvulnerable(player: Player): boolean
	local s = state[player]
	return s == nil or os.clock() < s.invUntil
end

local function offerPerks(player: Player)
	local pool = {}
	for _, p in Config.Perks do
		if perk(player, p.k) < p.max then
			table.insert(pool, p.k)
		end
	end
	for i = #pool, 2, -1 do
		local j = math.random(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local pick = {}
	for i = 1, math.min(3, #pool) do
		pick[i] = pool[i]
	end
	player:SetAttribute("PerkChoices", table.concat(pick, ","))
end

function PlayerService.addXP(player: Player, n: number)
	local xp = attrN(player, "XP", 0) + n
	local lv = attrN(player, "Level", 1)
	while xp >= Config.XPNeed(lv) do
		xp -= Config.XPNeed(lv)
		lv += 1
		if (player:GetAttribute("PerkChoices") or "") == "" then
			offerPerks(player)
		end
	end
	player:SetAttribute("XP", xp)
	player:SetAttribute("Level", lv)
	local ls = player:FindFirstChild("leaderstats")
	local lvv = ls and ls:FindFirstChild("Level")
	if lvv and lvv:IsA("IntValue") then
		lvv.Value = lv
	end
end

local function checkMissions(player: Player)
	local idx = attrN(player, "Mission", 1)
	local m = Config.Missions[idx]
	if not m then
		return
	end
	local v = player:GetAttribute(m.key)
	local done = if m.n then (v or 0) >= m.n else v == true
	if done then
		idx += 1
		player:SetAttribute("Mission", idx)
		PlayerService.addXP(player, 25)
		local nxt = Config.Missions[idx]
		if nxt then
			Net.toast(player, "tMission", "m" .. idx)
		else
			player:SetAttribute("Chapter1", true)
		end
		checkMissions(player)
	end
end

function PlayerService.count(player: Player, key: string, n: number?)
	player:SetAttribute(key, attrN(player, key, 0) + (n or 1))
	checkMissions(player)
end

function PlayerService.flag(player: Player, key: string)
	if player:GetAttribute(key) ~= true then
		player:SetAttribute(key, true)
		checkMissions(player)
	end
end

function PlayerService.onEat(player: Player, kind: string)
	local mul = perk(player, "thief") > 0 and 1.5 or 1
	local isDog = kind == "hotdog"
	player:SetAttribute("Hunger", math.min(100, attrN(player, "Hunger", 0) + (isDog and 35 or 8) * mul))
	player:SetAttribute("Ammo", math.min(maxAmmo(player), attrN(player, "Ammo", 0) + (isDog and 3 or 1)))
	PlayerService.addXP(player, math.floor((isDog and 18 or 5) * mul))
	if isDog then
		PlayerService.say(player, "YUM!", Color3.fromRGB(255, 204, 26))
		PlayerService.count(player, "Hotdogs")
	else
		PlayerService.count(player, "Crumbs")
	end
end

function PlayerService.tryPoop(player: Player): boolean
	local s = state[player]
	local ammo = attrN(player, "Ammo", 0)
	if not s or ammo <= 0 or os.clock() < s.pooAt then
		return false
	end
	s.pooAt = os.clock() + 0.4
	player:SetAttribute("Ammo", ammo - 1)
	return true
end

function PlayerService.suitHit(player: Player, npcId: any)
	local s = state[player]
	if s and not s.suitHits[npcId] then
		s.suitHits[npcId] = true
		PlayerService.addXP(player, 12)
		PlayerService.count(player, "Suits")
	end
end

local function loadData(player: Player)
	local data = nil
	if store then
		local ok, res = pcall(function()
			return (store :: DataStore):GetAsync("u" .. player.UserId)
		end)
		if ok then
			data = res
		else
			warn("[PigeonBreakout] load failed:", res)
		end
	end
	data = data or {}
	for _, k in SAVED do
		if data[k] ~= nil then
			player:SetAttribute(k, data[k])
		end
	end
	for _, p in Config.Perks do
		local v = data.perks and data.perks[p.k]
		player:SetAttribute("Perk_" .. p.k, v or 0)
	end
end

local function saveData(player: Player)
	if not store then
		return
	end
	local data = { perks = {} }
	for _, k in SAVED do
		data[k] = player:GetAttribute(k)
	end
	for _, p in Config.Perks do
		data.perks[p.k] = perk(player, p.k)
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("u" .. player.UserId, data)
	end)
	if not ok then
		warn("[PigeonBreakout] save failed:", err)
	end
end

local function onPlayerAdded(player: Player)
	state[player] = { invUntil = os.clock() + 3, pooAt = 0, cooAt = 0, followers = {}, suitHits = {} }
	player:SetAttribute("Level", 1)
	player:SetAttribute("XP", 0)
	player:SetAttribute("Mission", 1)
	player:SetAttribute("Crumbs", 0)
	player:SetAttribute("Hotdogs", 0)
	player:SetAttribute("Suits", 0)
	loadData(player)
	player:SetAttribute("Hunger", 80)
	player:SetAttribute("Feathers", Config.MaxFeathers)
	player:SetAttribute("Ammo", 3)
	player:SetAttribute("PerkChoices", "")
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local lv = Instance.new("IntValue")
	lv.Name = "Level"
	lv.Value = attrN(player, "Level", 1)
	lv.Parent = ls
	ls.Parent = player
	spawnPigeon(player)
	if attrN(player, "Mission", 1) > #Config.Missions then
		player:SetAttribute("Chapter1", true)
	end
end

local function clearFollowers(s: State)
	for _, m in s.followers do
		m:Destroy()
	end
	table.clear(s.followers)
end

local function onCoo(player: Player)
	local s = state[player]
	if not s or os.clock() < s.cooAt then
		return
	end
	s.cooAt = os.clock() + 0.8
	PlayerService.say(player, "Coo!")
	local want = perk(player, "coo") * 3
	local root = PlayerService.getRoot(player)
	if want > #s.followers and root then
		for _ = #s.followers + 1, want do
			local f = PigeonModel.build(Color3.fromRGB(math.random(110, 175), math.random(115, 175), math.random(120, 185)))
			if f.PrimaryPart then
				f.PrimaryPart.Anchored = true
			end
			f.Name = "Follower"
			f:PivotTo(CFrame.new(root.Position + Vector3.new(math.random(-40, 40), math.random(20, 40), math.random(-40, 40))))
			f.Parent = workspace
			table.insert(s.followers, f)
		end
		Net.toast(player, "tCooFlock")
	end
end

function PlayerService.start()
	Players.CharacterAutoLoads = false
	local R = Net.Remotes
	local cooRemote = R:WaitForChild("Coo") :: RemoteEvent
	local perkRemote = R:WaitForChild("ChoosePerk") :: RemoteEvent
	cooRemote.OnServerEvent:Connect(onCoo)
	perkRemote.OnServerEvent:Connect(function(player: Player, k: any)
		if typeof(k) ~= "string" then
			return
		end
		local raw = player:GetAttribute("PerkChoices")
		local choices = string.split(if typeof(raw) == "string" then raw else "", ",")
		if not table.find(choices, k) then
			return
		end
		player:SetAttribute("Perk_" .. k, perk(player, k) + 1)
		player:SetAttribute("PerkChoices", "")
		Net.toast(player, "tPerk", "perk_" .. k)
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		saveData(player)
		local s = state[player]
		if s then
			clearFollowers(s)
		end
		state[player] = nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			saveData(p)
		end
	end)

	-- hunger, roof / cage checks, autosave
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.5)
			tick += 1
			for _, player in Players:GetPlayers() do
				local root = PlayerService.getRoot(player)
				if tick % 2 == 0 then
					local h = math.max(0, attrN(player, "Hunger", 0) - 0.55)
					player:SetAttribute("Hunger", h)
					if h <= 0 and math.random() < 0.12 then
						PlayerService.damage(player)
					end
				end
				if root then
					local pos = root.Position
					if pos.Y > 20 then
						local hit = workspace:Raycast(pos, Vector3.new(0, -4, 0), rayParams)
						if hit then
							PlayerService.flag(player, "Roof")
						end
					end
					if (pos - Layout.CAGE).Magnitude < 50 then
						PlayerService.flag(player, "Cage")
					end
				end
			end
			if tick % 240 == 0 then
				for _, p in Players:GetPlayers() do
					task.spawn(saveData, p)
				end
			end
		end
	end)

	-- followers trail behind their leader
	RunService.Heartbeat:Connect(function(dt)
		for player, s in state do
			local root = PlayerService.getRoot(player)
			if root and #s.followers > 0 then
				for i, f in s.followers do
					local side = (i % 2 == 0 and 1 or -1) * (4 + math.floor((i - 1) / 2) * 3)
					local back = 7 + math.floor((i - 1) / 2) * 4
					local target = root.CFrame * CFrame.new(side, 1.5 + (i % 3), back)
					local cur = f:GetPivot()
					f:PivotTo(cur:Lerp(target, math.min(1, dt * 3)))
				end
			end
		end
	end)
end

return PlayerService
