-- Owns every player's pigeon character, rooftop coop, coins, upgrades, carrying / stealing and saving.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Net = require(script.Parent:WaitForChild("Net"))

local PlayerService = {}

export type Rec = { b: string, m: string }
type Origin = { userId: number, plot: number, slot: number, left: number? }
type Carried = { rec: Rec, model: Model, origin: Origin?, egg: string?, best: boolean? }
type Coop = {
	owner: Player?,
	slots: { [number]: Rec },
	models: { [number]: Model },
	bank: number,
	model: Model?,
}
type State = { carry: { Carried }, invUntil: number, sellConfirm: { [Model]: number }, fullToast: number }

local store: DataStore? = nil
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore("PigeonEmpire_v1")
	end)
	if ok then
		store = res
	else
		warn("[PigeonEmpire] DataStore unavailable (enable Studio API access to test saving):", res)
	end
end

local state: { [Player]: State } = {}
local coops: { [number]: Coop } = {}
local deps: any = {} -- WildService, RaidService, Shop (injected)
local birdFolder: Folder
local carriedFolder: Folder

local function now(): number
	return workspace:GetServerTimeNow()
end

local function attrN(player: Player, key: string, default: number): number
	local v = player:GetAttribute(key)
	return if typeof(v) == "number" then v else default
end
PlayerService.attrN = attrN

function PlayerService.getRoot(player: Player): BasePart?
	local ch = player.Character
	if ch and ch.Parent then
		return ch.PrimaryPart
	end
	return nil
end

function PlayerService.plotOf(player: Player): number?
	local p = player:GetAttribute("Plot")
	return if typeof(p) == "number" then p else nil
end

function PlayerService.coop(plot: number): Coop?
	return coops[plot]
end

local function slotCount(player: Player): number
	return math.min(Config.MaxSlots, Config.BaseSlots + attrN(player, "Up_slots", 0))
end
PlayerService.slotCount = slotCount

local function carryCap(player: Player): number
	return Config.BaseCarry + attrN(player, "Up_carry", 0) + (player:GetAttribute("Bag") and 1 or 0)
end
PlayerService.carryCap = carryCap

-- Tamed guards are stored as "key:expiresUnix,..." and leave when their duty runs out.
local function guardMap(player: Player): { [string]: number }
	local out = {}
	local raw = player:GetAttribute("Guards")
	if typeof(raw) == "string" and raw ~= "" then
		for _, part in string.split(raw, ",") do
			local kv = string.split(part, ":")
			local exp = tonumber(kv[2])
			if Config.Creature(kv[1]) and exp then
				out[kv[1]] = exp
			end
		end
	end
	return out
end

local function setGuardMap(player: Player, map: { [string]: number })
	local parts = {}
	for k, exp in map do
		table.insert(parts, k .. ":" .. math.floor(exp))
	end
	table.sort(parts)
	player:SetAttribute("Guards", table.concat(parts, ","))
end

local function ownedGuards(player: Player): { string }
	local out = {}
	local t = os.time()
	for k, exp in guardMap(player) do
		if exp > t then
			table.insert(out, k)
		end
	end
	return out
end

-- Returns "new" (first tame / re-hire after expiry) or "renew" (duty extended), or nil.
function PlayerService.unlockGuard(player: Player, key: string): string?
	local def = Config.Creature(key)
	if not def then
		return nil
	end
	local map = guardMap(player)
	local was = map[key]
	local active = was ~= nil and was > os.time()
	map[key] = os.time() + (def.duty or 900)
	setGuardMap(player, map)
	if (player:GetAttribute("Guard") or "") == "" then
		player:SetAttribute("Guard", key)
	end
	return if active then "renew" else "new"
end

-- Robux: Overtime Pay.
function PlayerService.extendGuards(player: Player, secs: number)
	local map = guardMap(player)
	local t = os.time()
	for k, exp in map do
		if exp > t then
			map[k] = exp + secs
		end
	end
	setGuardMap(player, map)
end

local function expireGuards(player: Player)
	local map = guardMap(player)
	local t = os.time()
	local changed = false
	for k, exp in map do
		if exp <= t then
			map[k] = nil
			changed = true
			Net.toast(player, "tGuardOff", "c_" .. k)
		end
	end
	if changed then
		setGuardMap(player, map)
		local active = player:GetAttribute("Guard")
		if typeof(active) == "string" and active ~= "" and not map[active] then
			local nextKey = ""
			for k in map do
				nextKey = k
				break
			end
			player:SetAttribute("Guard", nextKey)
		end
	end
end

function PlayerService.addCoins(player: Player, n: number)
	local c = attrN(player, "Coins", 0) + n
	player:SetAttribute("Coins", c)
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Coins")
	if v and v:IsA("NumberValue") then
		v.Value = math.floor(c)
	end
end

local function setStat(player: Player, name: string, value: number)
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild(name)
	if v and (v:IsA("NumberValue") or v:IsA("IntValue")) then
		v.Value = math.floor(value)
	end
end

function PlayerService.addStat(player: Player, attr: string, n: number)
	local v = attrN(player, attr, 0) + n
	player:SetAttribute(attr, v)
	setStat(player, if attr == "BossKills" then "Bosses" else attr, v)
end

------------------------------------------------------------------ levels & talents
function PlayerService.talentLevel(player: Player, key: string): number
	return attrN(player, "Tal_" .. key, 0)
end

-- Multiplier for power / greed / quick (1 + per * level); tough is a reduction, see hit().
function PlayerService.talentMult(player: Player, key: string): number
	local t = Config.Talent(key)
	if not t then
		return 1
	end
	return 1 + t.per * attrN(player, "Tal_" .. key, 0)
end

function PlayerService.addXP(player: Player, n: number)
	if n <= 0 or not player.Parent then
		return
	end
	local xp = attrN(player, "XP", 0) + n
	local level = attrN(player, "Level", 1)
	local ups = 0
	while xp >= Config.XPNeed(level) do
		xp -= Config.XPNeed(level)
		level += 1
		ups += 1
	end
	player:SetAttribute("XP", xp)
	if ups > 0 then
		player:SetAttribute("Level", level)
		player:SetAttribute("TalentPts", attrN(player, "TalentPts", 0) + ups)
		setStat(player, "Lv", level)
		Net.toast(player, "tLevelUp", level)
		PlayerService.say(player, "LEVEL UP!", Color3.fromRGB(140, 220, 255))
	end
end

local function onTalent(player: Player, key: any)
	if typeof(key) ~= "string" then
		return
	end
	local t = Config.Talent(key)
	local pts = attrN(player, "TalentPts", 0)
	if not t or pts < 1 or attrN(player, "Tal_" .. key, 0) >= Config.TalentCap(t, attrN(player, "Rebirths", 0)) then
		return
	end
	player:SetAttribute("TalentPts", pts - 1)
	player:SetAttribute("Tal_" .. key, attrN(player, "Tal_" .. key, 0) + 1)
end

function PlayerService.say(player: Player, text: string, color: Color3?)
	local root = PlayerService.getRoot(player)
	if root then
		Net.say(text, root.Position + Vector3.new(0, 3.5, 0), color)
	end
end

local function inZone(plot: number, pos: Vector3): boolean
	local c = Layout.PLOTS[plot]
	return math.abs(pos.X - c.X) < Layout.PLOT_ZONE and math.abs(pos.Z - c.Z) < Layout.PLOT_ZONE and pos.Y > Layout.PLOT_TOP - 3 and pos.Y < Layout.PLOT_TOP + 40
end
PlayerService.inZone = inZone

------------------------------------------------------------------ coop visuals
local function refreshSign(plot: number)
	local cp = coops[plot]
	if not cp or not cp.model then
		return
	end
	local sign = cp.model:FindFirstChild("Sign")
	if not sign then
		return
	end
	local text = "FREE COOP"
	if cp.owner then
		text = cp.owner.DisplayName .. "\n$" .. Config.Short(cp.bank)
	end
	for _, g in sign:GetChildren() do
		local t = g:FindFirstChildOfClass("TextLabel")
		if t then
			t.Text = text
		end
	end
	local owner = cp.owner
	local n = owner and slotCount(owner) or Config.BaseSlots
	for i = 1, Config.MaxSlots do
		local hay = cp.model:FindFirstChild("Hay" .. i)
		if hay and hay:IsA("BasePart") then
			hay.Transparency = i <= n and 0 or 1
		end
	end
end

------------------------------------------------------------------ index (dex)
local function dexList(player: Player): { string }
	local raw = player:GetAttribute("Dex")
	if typeof(raw) ~= "string" or raw == "" then
		return {}
	end
	return string.split(raw, ",")
end

local function discover(player: Player, rec: Rec, quiet: boolean?)
	local key = rec.b .. "|" .. (rec.m or "")
	local list = dexList(player)
	if table.find(list, key) then
		return
	end
	table.insert(list, key)
	player:SetAttribute("Dex", table.concat(list, ","))
	player:SetAttribute("DexCount", #list)
	if quiet then
		return
	end
	Net.toast(player, "tDexNew", rec)
	for _, ms in Config.DexMilestones do
		if #list == ms.n then
			PlayerService.addCoins(player, ms.coins)
			task.delay(3.4, function()
				if player.Parent then
					Net.toast(player, "tDexMilestone", Config.Short(ms.coins))
				end
			end)
		end
	end
end

local function placeBird(plot: number, slot: number, rec: Rec, quiet: boolean?)
	local cp = coops[plot]
	if not cp then
		return
	end
	if cp.owner then
		discover(cp.owner, rec, quiet)
	end
	cp.slots[slot] = rec
	local m = PigeonModel.build({ breed = rec.b, mutation = rec.m })
	m.Name = "CoopBird"
	m:SetAttribute("Plot", plot)
	m:SetAttribute("Slot", slot)
	m:SetAttribute("Owner", cp.owner and cp.owner.UserId or 0)
	if m.PrimaryPart then
		m.PrimaryPart.Anchored = true
	end
	local lift = 1.6 * ((tonumber(m:GetAttribute("Scale")) or 1) - 1) -- big pigeons stand taller
	m:PivotTo(CFrame.new(Layout.slotPos(plot, slot) + Vector3.new(0, lift, 0)) * CFrame.Angles(0, math.pi, 0))
	PigeonModel.tag(m, rec, "i:" .. Config.Income(rec))
	m.Parent = birdFolder
	cp.models[slot] = m
end

local function removeBird(plot: number, slot: number): Rec?
	local cp = coops[plot]
	if not cp then
		return nil
	end
	local rec = cp.slots[slot]
	cp.slots[slot] = nil
	local m = cp.models[slot]
	if m then
		m:Destroy()
	end
	cp.models[slot] = nil
	return rec
end
PlayerService.removeBird = removeBird

local function freeSlot(plot: number): number?
	local cp = coops[plot]
	if not cp or not cp.owner then
		return nil
	end
	for i = 1, slotCount(cp.owner) do
		if not cp.slots[i] then
			return i
		end
	end
	return nil
end

-- Put a pigeon straight into a player's coop (hatching). False when the coop is full.
function PlayerService.addToCoop(player: Player, rec: Rec): boolean
	local plot = PlayerService.plotOf(player)
	local slot = plot and freeSlot(plot)
	if plot and slot then
		placeBird(plot, slot, rec)
		return true
	end
	return false
end

-- A pigeon from the store: coop first, then a ready slot in the egg vault, then your feet.
function PlayerService.giveBird(player: Player, rec: Rec)
	if PlayerService.addToCoop(player, rec) then
		return
	end
	local plot = PlayerService.plotOf(player)
	if plot and deps.Vault and deps.Vault.storeFixed(plot, rec) then
		Net.toast(player, "tBirdInVault")
		return
	end
	if PlayerService.canCarry(player) then
		PlayerService.pickUp(player, rec, nil)
		return
	end
	local b = Config.Breeds[rec.b]
	local v = Config.Rarities[b and b.rarity or 1].price
	PlayerService.addCoins(player, v)
	Net.toast(player, "tEggCoins", Config.Short(v))
end

function PlayerService.giveToPlayer(userId: number, rec: Rec): boolean
	for plot, cp in coops do
		if cp.owner and cp.owner.UserId == userId then
			local slot = freeSlot(plot)
			if slot then
				placeBird(plot, slot, rec)
				return true
			end
		end
	end
	return false
end

-- Typhoon: plain coop pigeons may turn Soaked.
function PlayerService.soakRandom(chance: number)
	for plot, cp in coops do
		if cp.owner then
			for slot, rec in cp.slots do
				if (rec.m == nil or rec.m == "") and math.random() < chance then
					local soaked = { b = rec.b, m = "soaked" }
					removeBird(plot, slot)
					placeBird(plot, slot, soaked)
					Net.toast(cp.owner, "tSoaked", soaked)
				end
			end
		end
	end
end

-- Random bird taken out of a coop (used by raids). Returns record + owner.
function PlayerService.takeRandom(plot: number): (Rec?, Player?)
	local cp = coops[plot]
	if not cp or not cp.owner then
		return nil, nil
	end
	local filled = {}
	for i in cp.slots do
		table.insert(filled, i)
	end
	if #filled == 0 then
		return nil, nil
	end
	local slot = filled[math.random(1, #filled)]
	return removeBird(plot, slot), cp.owner
end

------------------------------------------------------------------ carrying
local function updateCarryAttr(player: Player)
	local s = state[player]
	player:SetAttribute("CarryCount", s and #s.carry or 0)
	-- stolen cargo makes you slower and marks you as a THIEF for everyone
	local stolen = 0
	if s then
		for _, c in s.carry do
			if c.origin then
				stolen += 1
			end
		end
	end
	player:SetAttribute("StolenCount", stolen)
end

-- After you're robbed, the thief is your revenge target for a while: an arrow points at them,
-- you can hit them anywhere and your darts lock onto them.
function PlayerService.markRevenge(victim: Player, thief: Player)
	victim:SetAttribute("RevengeId", thief.UserId)
	victim:SetAttribute("RevengeUntil", now() + Config.PvP.revengeSecs)
	task.delay(2.5, function()
		if victim.Parent then
			Net.toast(victim, "tRevenge", thief.DisplayName)
		end
	end)
end

function PlayerService.canCarry(player: Player): boolean
	local s = state[player]
	return s ~= nil and #s.carry < carryCap(player)
end

function PlayerService.pickUp(player: Player, rec: Rec, origin: Origin?)
	local s = state[player]
	local root = PlayerService.getRoot(player)
	if not s or not root then
		return
	end
	local m = PigeonModel.build({ breed = rec.b, mutation = rec.m })
	m.Name = "Carried"
	local r = m.PrimaryPart :: BasePart
	r.Massless = true
	local i = #s.carry
	local off = CFrame.new(0, -2.3, 0.2 + i * 1.6)
	m:PivotTo(root.CFrame * off)
	local w = Instance.new("Weld")
	w.Part0 = root
	w.Part1 = r
	w.C0 = off
	w.Parent = r
	m.Parent = carriedFolder
	table.insert(s.carry, { rec = rec, model = m, origin = origin })
	updateCarryAttr(player)
end

-- A world-boss egg, carried like a pigeon; hatches at the coop (best = the MVP's egg).
function PlayerService.pickUpEgg(player: Player, bossKey: string, best: boolean?, origin: any?)
	local s = state[player]
	local root = PlayerService.getRoot(player)
	if not s or not root then
		return
	end
	local info = Config.EggInfo(bossKey)
	local tier = if info then info.tier else 1
	local m = Instance.new("Model")
	m.Name = "CarriedEgg"
	local e = Instance.new("Part")
	e.Name = "Root"
	e.Massless = true
	e.CanCollide = false
	e.CanQuery = false
	e.CanTouch = false
	e.Size = Vector3.new(1.6, 2, 1.6)
	e.Color = Config.Rarities[tier].color:Lerp(Color3.new(1, 1, 1), 0.4)
	e.Material = Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = e
	e.Parent = m
	m.PrimaryPart = e
	local i = #s.carry
	local off = CFrame.new(0, -2.1, 0.2 + i * 1.6)
	m:PivotTo(root.CFrame * off)
	local w = Instance.new("Weld")
	w.Part0 = root
	w.Part1 = e
	w.C0 = off
	w.Parent = e
	m.Parent = carriedFolder
	table.insert(s.carry, { rec = { b = "", m = "" }, model = m, egg = bossKey, best = best, origin = origin })
	updateCarryAttr(player)
	player:SetAttribute("EggCount", attrN(player, "EggCount", 0) + 1)
end

-- Drop everything the player carries: stolen birds go home if possible, others become wild again.
-- The first pigeon (not egg, not stolen) in your feet, for the Mutation Lab.
function PlayerService.firstCarried(player: Player): Rec?
	local s = state[player]
	if s then
		for _, c in s.carry do
			if not c.egg and not c.origin then
				return c.rec
			end
		end
	end
	return nil
end

function PlayerService.setCarriedMutation(player: Player, mut: string)
	local s = state[player]
	if not s then
		return
	end
	for i, c in s.carry do
		if not c.egg and not c.origin then
			local rec = { b = c.rec.b, m = mut }
			c.model:Destroy()
			table.remove(s.carry, i)
			updateCarryAttr(player)
			PlayerService.pickUp(player, rec, nil)
			return
		end
	end
end

-- byPlayer: knocked loose by another player, so recruited pigeons drop as grabbable loot.
function PlayerService.dropCarried(player: Player, byPlayer: boolean?)
	local s = state[player]
	if not s or #s.carry == 0 then
		return
	end
	local root = PlayerService.getRoot(player)
	local pos = root and root.Position or Layout.NEST
	local loot = false
	for i, c in s.carry do
		c.model:Destroy()
		local home = false
		local spot = pos + Vector3.new(math.cos(i * 2.1) * 4, 0, math.sin(i * 2.1) * 4)
		if c.egg then
			local back = c.origin ~= nil and deps.Vault ~= nil and deps.Vault.giveBack(c.origin, c.egg, c.best)
			if not back and deps.Boss then
				deps.Boss.dropEgg(c.egg, spot)
				loot = true
			end
			home = true
		elseif c.origin then
			local cp = coops[c.origin.plot]
			if cp and cp.owner and cp.owner.UserId == c.origin.userId and not cp.slots[c.origin.slot] then
				placeBird(c.origin.plot, c.origin.slot, c.rec)
				home = true
			end
		end
		if not home and byPlayer and deps.Boss then
			deps.Boss.dropBird(c.rec, spot)
			loot = true
			home = true
		end
		if not home and deps.Wild then
			deps.Wild.spawnAt(c.rec, pos)
		end
	end
	if loot and byPlayer then
		for _, p in Players:GetPlayers() do
			if p ~= player then
				Net.toast(p, "tLootDrop", player.DisplayName)
			end
		end
	end
	table.clear(s.carry)
	updateCarryAttr(player)
	player:SetAttribute("EggCount", 0)
	Net.toast(player, "tDropped")
end

local FIRSTS = { recruit = true, deposit = true, hatch = true, steal = true, stealEgg = true, grab = true, defeat = true, rebirth = true, rescue = true, breed = true, upgrade = true }

-- Progress for tutorial / daily quests (+ first-time analytics milestones).
function PlayerService.track(player: Player, stat: string, n: number)
	if deps.Quest then
		deps.Quest.track(player, stat, n)
	end
	if FIRSTS[stat] and deps.Analytics then
		deps.Analytics.first(player, stat)
	end
end

function PlayerService.setAnalytics(a: any)
	deps.Analytics = a
end

function PlayerService.onboarding(player: Player, step: number, name: string)
	if deps.Analytics then
		deps.Analytics.onboarding(player, step, name)
	end
end

-- Reward eggs go into the vault; if it's full they go to your feet; otherwise coins instead.
function PlayerService.giveEgg(player: Player, key: string)
	local plot = PlayerService.plotOf(player)
	if plot and deps.Vault and deps.Vault.store(plot, key) then
		Net.toast(player, "tVaultStored", "c_" .. key, Config.Clock(deps.Vault.hatchTime(key)))
		return
	end
	if PlayerService.canCarry(player) then
		PlayerService.pickUpEgg(player, key)
		Net.toast(player, "tEggGift", "c_" .. key)
		return
	end
	local info = Config.EggInfo(key)
	local v = Config.Rarities[info and info.eggMax or 3].price
	PlayerService.addCoins(player, v)
	Net.toast(player, "tEggCoins", Config.Short(v))
end

function PlayerService.isSafe(player: Player): boolean
	return attrN(player, "SafeUntil", 0) > now()
end

function PlayerService.damageVault(player: Player, pos: Vector3, radius: number, amount: number): boolean
	return deps.Vault ~= nil and deps.Vault.damage(player, pos, radius, amount)
end

function PlayerService.dropEgg(key: string, pos: Vector3)
	if deps.Boss then
		deps.Boss.dropEgg(key, pos)
	end
end

function PlayerService.setInvulnerable(player: Player, secs: number)
	local s = state[player]
	if s then
		s.invUntil = math.max(s.invUntil, os.clock() + secs)
	end
end

function PlayerService.isInvulnerable(player: Player): boolean
	local s = state[player]
	return s == nil or os.clock() < s.invUntil
end

-- Who `attacker` may hit: thieves carrying birds or eggs, anyone inside the attacker's coop,
-- anyone grabbing a boss egg, and whoever wears the bounty crown.
function PlayerService.canHit(attacker: Player, other: Player): boolean
	if attacker == other or PlayerService.isSafe(attacker) or PlayerService.isSafe(other) then
		return false
	end
	local r = PlayerService.getRoot(other)
	if not r then
		return false
	end
	if attrN(other, "CarryCount", 0) > 0 or attrN(other, "GrabUntil", 0) > now() or other:GetAttribute("Bounty") then
		return true
	end
	if attacker:GetAttribute("RevengeId") == other.UserId and attrN(attacker, "RevengeUntil", 0) > now() then
		return true
	end
	local myPlot = PlayerService.plotOf(attacker)
	return myPlot ~= nil and inZone(myPlot, r.Position)
end

function PlayerService.hostileTo(attacker: Player): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if PlayerService.canHit(attacker, p) then
			table.insert(out, p)
		end
	end
	return out
end

local bountyHolder: Player? = nil
local bountyAt = 0

local function claimBounty(victim: Player, attacker: Player)
	if bountyHolder ~= victim or not attacker.Parent then
		return
	end
	local value = math.max(Config.Bounty.min, math.floor(attrN(victim, "Coins", 0) * Config.Bounty.pct))
	victim:SetAttribute("Bounty", nil)
	bountyHolder = nil
	bountyAt = os.clock() + 60 -- a minute of peace before a new crown is handed out
	PlayerService.addCoins(attacker, value)
	for _, p in Players:GetPlayers() do
		Net.toast(p, "tBountyClaim", attacker.DisplayName, victim.DisplayName, Config.Short(value))
	end
	PlayerService.say(attacker, "BOUNTY!", Color3.fromRGB(255, 210, 60))
end

local function tickBounty()
	if os.clock() < bountyAt then
		return
	end
	local list = Players:GetPlayers()
	local best: Player? = nil
	if #list >= Config.Bounty.minPlayers then
		for _, p in list do
			if not best or attrN(p, "Coins", 0) > attrN(best, "Coins", 0) then
				best = p
			end
		end
	end
	if best and attrN(best, "Coins", 0) < Config.Bounty.min * 2 then
		best = nil
	end
	if best == bountyHolder then
		return
	end
	if bountyHolder and bountyHolder.Parent then
		bountyHolder:SetAttribute("Bounty", nil)
	end
	bountyHolder = best
	if best then
		best:SetAttribute("Bounty", true)
		Net.toast(best, "tBountyOn")
		for _, p in list do
			if p ~= best then
				Net.toast(p, "tBountyNew", best.DisplayName)
			end
		end
	end
end

-- Car / cat / air-drop / player hit: knock the pigeon around and make it drop what it carries.
function PlayerService.hit(player: Player, kind: string, dir: Vector3?, attacker: Player?)
	local s = state[player]
	if not s or os.clock() < s.invUntil then
		return
	end
	s.invUntil = os.clock() + 1.5
	if deps.Boss then
		deps.Boss.interrupt(player)
	end
	if attacker then
		PlayerService.track(attacker, "hitPlayer", 1)
	end
	Net.hit(player, kind, dir)
	PlayerService.dropCarried(player, attacker ~= nil)
	-- coins are your health: lose some (scattered on the ground), knocked out at zero
	local root = PlayerService.getRoot(player)
	local coins = attrN(player, "Coins", 0)
	local loss = 0
	local shielded = attrN(player, "ShieldUntil", 0) > now()
	if shielded and root then
		Net.say("SHIELD!", root.Position + Vector3.new(0, 4.5, 0), Color3.fromRGB(120, 220, 255))
	end
	if coins > 0 and not shielded then
		local tough = Config.Talent("tough")
		local soften = math.max(0.3, 1 - (if tough then tough.per else 0) * attrN(player, "Tal_tough", 0))
		if kind == "boss" then
			loss = math.floor(coins * Config.BossHitPct * soften)
		else
			loss = math.min(coins, math.max(Config.HitLossMin, math.floor(coins * Config.HitLossPct * (Config.HitMult[kind] or 1) * soften)))
		end
		PlayerService.addCoins(player, -loss)
		if root then
			Net.say("-$" .. Config.Short(loss), root.Position + Vector3.new(0, 4.5, 0), Color3.fromRGB(255, 90, 80))
			if deps.World then
				deps.World.scatterCoins(root.Position, loss)
			end
		end
	end
	-- the bounty holder is knocked out by any hit from another player
	local bountyKO = attacker ~= nil and bountyHolder == player
	if bountyKO and attacker then
		claimBounty(player, attacker)
	end
	if (coins - loss <= 0 and kind ~= "boss" and not shielded) or bountyKO then
		s.invUntil = os.clock() + 3
		Net.toast(player, "tKO")
		local plot = PlayerService.plotOf(player)
		local home = if plot then Layout.plotSpawn(plot) else Layout.NEST
		task.delay(0.6, function()
			if player.Parent then
				Net.teleport(player, home)
			end
		end)
	end
end

------------------------------------------------------------------ interactions
-- New players and much smaller coops can't be robbed (birds or eggs).
function PlayerService.isProtected(owner: Player, thief: Player): boolean
	if PlayerService.isSafe(owner) or PlayerService.isSafe(thief) then
		return true
	end
	local ownerInc = attrN(owner, "Income", 0)
	return ownerInc < Config.ProtectIncome or ownerInc * Config.ProtectRatio < attrN(thief, "Income", 0)
end

local function onSteal(player: Player, m: Model)
	local plot = m:GetAttribute("Plot")
	local slot = m:GetAttribute("Slot")
	if typeof(plot) ~= "number" or typeof(slot) ~= "number" then
		return
	end
	local cp = coops[plot]
	if not cp or not cp.owner or cp.owner == player then
		return
	end
	if PlayerService.isProtected(cp.owner, player) then
		Net.toast(player, "tProtected")
		return
	end
	if not PlayerService.canCarry(player) then
		Net.toast(player, "tCarryFull")
		return
	end
	local owner = cp.owner
	local rec = removeBird(plot, slot)
	if not rec then
		return
	end
	PlayerService.pickUp(player, rec, { userId = owner.UserId, plot = plot, slot = slot })
	Net.toast(player, "tStole", rec)
	PlayerService.track(player, "steal", 1)
	Net.toast(owner, "tStolenFrom", player.DisplayName, rec)
	PlayerService.markRevenge(owner, player)
	PlayerService.say(player, "YOINK!", Color3.fromRGB(255, 107, 61))
end

local function sellValue(rec: Rec): number
	return math.max(math.floor(Config.Price(rec) * 0.5), Config.Income(rec) * 20)
end
PlayerService.sellValue = sellValue

local function onSell(player: Player, m: Model)
	local s = state[player]
	if not s then
		return
	end
	local t = s.sellConfirm[m]
	if not t or os.clock() - t > 2.5 then
		s.sellConfirm[m] = os.clock()
		Net.toast(player, "pSellConfirm")
		return
	end
	s.sellConfirm[m] = nil
	local plot = m:GetAttribute("Plot")
	local slot = m:GetAttribute("Slot")
	if typeof(plot) ~= "number" or typeof(slot) ~= "number" then
		return
	end
	local rec = removeBird(plot, slot)
	if rec then
		local v = sellValue(rec)
		PlayerService.addCoins(player, v)
		Net.toast(player, "tSold", Config.Short(v))
	end
end

local function onInteract(player: Player, target: any)
	if typeof(target) ~= "Instance" then
		return
	end
	local root = PlayerService.getRoot(player)
	if not root then
		return
	end
	if target.Name == "Padlock" and target:IsA("BasePart") then
		if (target.Position - root.Position).Magnitude <= Config.InteractRange + 4 and deps.Raid then
			deps.Raid.peck(player)
		end
		return
	end
	if target.Name == "Vault" and deps.Vault then
		deps.Vault.interact(player, target)
		return
	end
	if target:GetAttribute("Use") and deps.Buildings then
		deps.Buildings.use(player, target)
		return
	end
	local m = if target:IsA("Model") then target else target:FindFirstAncestorOfClass("Model")
	if not m or not m.PrimaryPart then
		return
	end
	if (m.PrimaryPart.Position - root.Position).Magnitude > Config.InteractRange + 2 then
		return
	end
	if deps.Breeding and deps.Breeding.isNest(player, m) then
		deps.Breeding.hatch(player)
	elseif m.Parent == birdFolder then
		if m:GetAttribute("Owner") == player.UserId then
			onSell(player, m)
		else
			onSteal(player, m)
		end
	elseif deps.Wild and deps.Wild.isWild(m) then
		deps.Wild.recruit(player, m)
	elseif deps.World and deps.World.isTrash(m) then
		deps.World.trash(player, m)
	elseif deps.Nature and deps.Nature.isSource(m) then
		deps.Nature.use(player, m)
	end
end

local function onUpgrade(player: Player, key: any)
	if typeof(key) ~= "string" then
		return
	end
	local info = nil
	for _, u in Config.Upgrades do
		if u.key == key then
			info = u
		end
	end
	if not info then
		return
	end
	local lv = attrN(player, "Up_" .. key, 0)
	if lv >= info.max then
		return
	end
	local cost = Config.UpgradeCost(key, lv)
	if attrN(player, "Coins", 0) < cost then
		Net.toast(player, "tPoor")
		return
	end
	PlayerService.addCoins(player, -cost)
	player:SetAttribute("Up_" .. key, lv + 1)
	Net.toast(player, "tUpgraded")
	PlayerService.track(player, "upgrade", 1)
	local plot = PlayerService.plotOf(player)
	if plot then
		refreshSign(plot)
	end
end

------------------------------------------------------------------ spawning / data
local function lookOf(player: Player): (string, string, string)
	local skin = player:GetAttribute("Skin")
	local hat = player:GetAttribute("Hat")
	local b, m = "street", ""
	if typeof(skin) == "string" and skin ~= "" then
		local parts = string.split(skin, "|")
		if Config.Breeds[parts[1]] then
			b = parts[1]
			m = parts[2] or ""
		end
	end
	return b, m, if typeof(hat) == "string" then hat else ""
end

local function spawnPigeon(player: Player, at: CFrame?)
	local old = player.Character
	local b, m, hat = lookOf(player)
	local model = PigeonModel.build({ breed = b, mutation = m, hat = hat, noScale = true })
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
	local plot = PlayerService.plotOf(player)
	local pos = if plot then Layout.plotSpawn(plot) else (Layout.NEST + Vector3.new(math.random(-8, 8), 0, math.random(-6, 6)))
	local cf = at or CFrame.new(pos)
	model:PivotTo(cf)
	ap.Position = cf.Position
	ao.CFrame = cf.Rotation
	model.Parent = workspace
	root:SetNetworkOwner(player)
	-- carried pigeons move over to the new body
	local s = state[player]
	if s then
		for _, c in s.carry do
			local cr = c.model.PrimaryPart
			local w = cr and cr:FindFirstChildOfClass("Weld")
			if w then
				w.Part0 = root
			end
		end
	end
	player.Character = model
	if old then
		old:Destroy()
	end
end

local function canWear(player: Player, skin: string, hat: string): boolean
	if not table.find(PigeonModel.HATS, hat) then
		return false
	end
	local dex = dexList(player)
	if skin ~= "" and skin ~= "street|" and not table.find(dex, skin) then
		return false
	end
	if hat == "crown" then
		-- crown: own any legendary or mythic pigeon at least once
		for _, k in dex do
			local breed = Config.Breeds[string.split(k, "|")[1]]
			if breed and breed.rarity >= 5 then
				return true
			end
		end
		return false
	end
	return true
end

-- what was loaded for each player: used to keep their coop birds / vault / egg safe in the save
-- when they could not get a coop (server full), and to never overwrite a save we failed to read
local loaded: { [Player]: any } = {}
local noSave: { [Player]: boolean } = {}

local function loadData(player: Player): any
	if not store then
		return {}
	end
	for attempt = 1, 3 do
		local ok, res = pcall(function()
			return (store :: DataStore):GetAsync("u" .. player.UserId)
		end)
		if ok then
			loaded[player] = res or {}
			return res or {}
		end
		warn("[PigeonEmpire] load failed (try " .. attempt .. "):", res)
		task.wait(attempt * 2)
	end
	-- couldn't read the save: play this session without saving so the real save is never wiped
	noSave[player] = true
	task.delay(5, function()
		if player.Parent then
			Net.toast(player, "tLoadFail")
		end
	end)
	return {}
end

local function saveData(player: Player)
	if not store or noSave[player] then
		return
	end
	local data = {
		coins = attrN(player, "Coins", 0),
		up = {},
		birds = {},
		lastDay = player:GetAttribute("LastDay"),
		streak = attrN(player, "Streak", 0),
		guardExp = guardMap(player),
		vault = if deps.Vault then deps.Vault.serialize(PlayerService.plotOf(player)) else nil,
		guard = player:GetAttribute("Guard") or "",
		dex = dexList(player),
		skin = player:GetAttribute("Skin") or "",
		hat = player:GetAttribute("Hat") or "",
		egg = if deps.Breeding then deps.Breeding.serialize(player) else nil,
		level = attrN(player, "Level", 1),
		xp = attrN(player, "XP", 0),
		pts = attrN(player, "TalentPts", 0),
		tal = {},
		bosses = attrN(player, "BossKills", 0),
		rebirths = attrN(player, "Rebirths", 0),
		quest = if deps.Quest then deps.Quest.serialize(player) else nil,
		lastSeen = os.time(),
		income = attrN(player, "Income", 0),
		safeLeft = math.max(0, attrN(player, "SafeUntil", 0) - now()),
		-- remembered so offline earnings know the caps before passes are re-checked on join
		vip = player:GetAttribute("VIP") == true,
		offlinePass = player:GetAttribute("OfflinePass") == true,
		starter = player:GetAttribute("StarterBought") == true,
		firstCoins = player:GetAttribute("FirstCoinsDone") == true,
		lang = player:GetAttribute("Lang"),
		firsts = (function()
			local out = {}
			for k, v in player:GetAttributes() do
				if v == true and string.sub(k, 1, 6) == "First_" then
					table.insert(out, k)
				end
			end
			return out
		end)(),
		starterSeen = player:GetAttribute("StarterSeen") == true,
		shieldLeft = math.max(0, attrN(player, "ShieldUntil", 0) - now()),
	}
	for _, t in Config.Talents do
		data.tal[t.key] = attrN(player, "Tal_" .. t.key, 0)
	end
	for _, u in Config.Upgrades do
		data.up[u.key] = attrN(player, "Up_" .. u.key, 0)
	end
	local plot = PlayerService.plotOf(player)
	local cp = plot and coops[plot]
	if cp then
		for slot, rec in cp.slots do
			table.insert(data.birds, { s = slot, b = rec.b, m = rec.m })
		end
	else
		-- no coop this session (server was full): keep the coop, vault, egg and income from the save
		local old = loaded[player] or {}
		if typeof(old.birds) == "table" then
			for _, b in old.birds do
				table.insert(data.birds, b)
			end
		end
		data.vault = old.vault
		data.egg = old.egg
		data.income = old.income
	end
	-- recruited birds still in the player's feet count as owned (stolen ones don't)
	local s = state[player]
	if s then
		for _, c in s.carry do
			if not c.origin and not c.egg then
				table.insert(data.birds, { s = 0, b = c.rec.b, m = c.rec.m })
			end
		end
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("u" .. player.UserId, data)
	end)
	if not ok then
		warn("[PigeonEmpire] save failed:", err)
	end
end
PlayerService.save = saveData

------------------------------------------------------------------ rebirth
local function onRebirth(player: Player)
	local n = attrN(player, "Rebirths", 0)
	if n >= Config.Rebirth.max then
		return
	end
	local cost = Config.RebirthCost(n)
	local need = Config.RebirthNeed(n)
	local plot = PlayerService.plotOf(player)
	local cp = plot and coops[plot]
	if not plot or not cp then
		return
	end
	local has = false
	for _, rec in cp.slots do
		local b = Config.Breeds[rec.b]
		if b and b.rarity >= need then
			has = true
		end
	end
	if attrN(player, "Coins", 0) < cost or not has then
		Net.toast(player, "tRebirthNo")
		return
	end
	for slot in cp.slots do
		removeBird(plot, slot)
	end
	PlayerService.dropCarried(player)
	player:SetAttribute("Coins", 0)
	PlayerService.addCoins(player, Config.Rebirth.startCoins * (n + 1))
	for _, u in Config.Upgrades do
		player:SetAttribute("Up_" .. u.key, 0)
	end
	player:SetAttribute("Rebirths", n + 1)
	PlayerService.track(player, "rebirth", 1)
	cp.bank = 0
	refreshSign(plot)
	saveData(player)
	for _, p in Players:GetPlayers() do
		Net.toast(p, "tRebirthAll", player.DisplayName, n + 1)
	end
	PlayerService.say(player, "REBIRTH!", Color3.fromRGB(255, 120, 220))
end


local function onPlayerAdded(player: Player)
	state[player] = { carry = {}, invUntil = os.clock() + 3, sellConfirm = {}, fullToast = 0 }
	local data = loadData(player)
	player:SetAttribute("Coins", tonumber(data.coins) or 0)
	for _, u in Config.Upgrades do
		local v = data.up and tonumber(data.up[u.key]) or 0
		player:SetAttribute("Up_" .. u.key, math.clamp(v or 0, 0, u.max))
	end
	player:SetAttribute("CarryCount", 0)
	player:SetAttribute("EggCount", 0)
	player:SetAttribute("Income", 0)
	player:SetAttribute("Level", math.max(1, math.floor(tonumber(data.level) or 1)))
	player:SetAttribute("XP", math.max(0, tonumber(data.xp) or 0))
	player:SetAttribute("TalentPts", math.max(0, math.floor(tonumber(data.pts) or 0)))
	player:SetAttribute("BossKills", math.max(0, math.floor(tonumber(data.bosses) or 0)))
	player:SetAttribute("Rebirths", math.clamp(math.floor(tonumber(data.rebirths) or 0), 0, Config.Rebirth.max))
	-- brand new players get a grace period; returning ones keep what's left of theirs
	local isNew = data.coins == nil
	local safe = if isNew then Config.NewPlayerSafe else math.max(0, tonumber(data.safeLeft) or 0)
	player:SetAttribute("SafeUntil", now() + safe)
	player:SetAttribute("StarterBought", data.starter == true)
	player:SetAttribute("FirstCoinsDone", data.firstCoins == true)
	player:SetAttribute("Lang", if typeof(data.lang) == "string" then string.sub(data.lang, 1, 8) else "")
	if typeof(data.firsts) == "table" then
		for _, k in data.firsts do
			if typeof(k) == "string" and string.sub(k, 1, 6) == "First_" then
				player:SetAttribute(k, true)
			end
		end
	end
	player:SetAttribute("StarterSeen", data.starterSeen == true)
	if (tonumber(data.shieldLeft) or 0) > 0 then
		player:SetAttribute("ShieldUntil", now() + (tonumber(data.shieldLeft) or 0))
	end
	if deps.Quest then
		deps.Quest.load(player, data.quest)
		if data.quest == nil and not isNew then
			deps.Quest.skipTutorial(player)
		end
	end
	-- offline earnings
	local seen = tonumber(data.lastSeen)
	local inc = tonumber(data.income) or 0
	if seen and inc > 0 then
		local O = Config.Offline
		local hasPass = data.offlinePass == true
		local capH = if hasPass then Config.Boost.offlineCapHours elseif data.vip == true then O.vipCapHours else O.capHours
		local secs = math.clamp(os.time() - seen, 0, capH * 3600)
		local earned = math.floor(inc * secs * (if hasPass then Config.Boost.offlineRate else O.rate))
		if earned > 0 then
			player:SetAttribute("Coins", attrN(player, "Coins", 0) + earned)
			task.delay(6, function()
				if player.Parent then
					Net.toast(player, "tOffline", Config.Clock(secs), Config.Short(earned))
				end
			end)
		end
	end
	for _, t in Config.Talents do
		local v = if typeof(data.tal) == "table" then tonumber(data.tal[t.key]) else 0
		player:SetAttribute("Tal_" .. t.key, math.clamp(math.floor(v or 0), 0, Config.TalentCap(t, Config.Rebirth.max)))
	end
	player:SetAttribute("GiftAt", now() + Config.GiftEvery)
	local gmap: { [string]: number } = {}
	if typeof(data.guardExp) == "table" then
		for k, exp in data.guardExp do
			if typeof(k) == "string" and Config.Creature(k) and tonumber(exp) and tonumber(exp) > os.time() then
				gmap[k] = tonumber(exp) :: number
			end
		end
	elseif typeof(data.guards) == "table" then
		-- saves from before guards had a duty: give them one fresh shift
		for _, g in data.guards do
			local def = typeof(g) == "string" and Config.Creature(g)
			if def then
				gmap[g] = os.time() + (def.duty or 900)
			end
		end
	end
	setGuardMap(player, gmap)
	local guardList = ownedGuards(player)
	local dex = {}
	if typeof(data.dex) == "table" then
		for _, k in data.dex do
			if typeof(k) == "string" then
				table.insert(dex, k)
			end
		end
	end
	player:SetAttribute("Dex", table.concat(dex, ","))
	player:SetAttribute("DexCount", #dex)
	local skin = if typeof(data.skin) == "string" then data.skin else ""
	local hat = if typeof(data.hat) == "string" then data.hat else ""
	if not canWear(player, skin, hat) then
		skin, hat = "", ""
	end
	player:SetAttribute("Skin", skin)
	player:SetAttribute("Hat", hat)
	player:SetAttribute("Guard", if typeof(data.guard) == "string" and table.find(guardList, data.guard) then data.guard else "")
	-- daily login streak (UTC days)
	local today = math.floor(os.time() / 86400)
	local yesterday = today - 1
	local streak = tonumber(data.streak) or 0
	local daily = 0
	local last = tonumber(data.lastDay)
	if last ~= today then
		streak = if last == yesterday then streak + 1 else 1
		daily = Config.DailyBase * math.min(streak, 7)
		player:SetAttribute("Coins", attrN(player, "Coins", 0) + daily)
	end
	player:SetAttribute("LastDay", today)
	player:SetAttribute("Streak", streak)
	if daily > 0 then
		task.delay(4, function()
			if player.Parent then
				Net.toast(player, "tDaily", streak, Config.Short(daily))
			end
		end)
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cv = Instance.new("NumberValue")
	cv.Name = "Coins"
	cv.Value = math.floor(attrN(player, "Coins", 0))
	cv.Parent = ls
	local worth = Instance.new("NumberValue")
	worth.Name = "Worth"
	worth.Parent = ls
	local lv = Instance.new("IntValue")
	lv.Name = "Lv"
	lv.Value = attrN(player, "Level", 1)
	lv.Parent = ls
	local bk = Instance.new("IntValue")
	bk.Name = "Bosses"
	bk.Value = attrN(player, "BossKills", 0)
	bk.Parent = ls
	ls.Parent = player
	if deps.Shop then
		deps.Shop.onJoin(player)
	end

	-- claim a coop
	local plot: number? = nil
	for i = 1, #Layout.PLOTS do
		local cp = coops[i]
		if cp and not cp.owner then
			plot = i
			break
		end
	end
	if plot then
		local cp = coops[plot]
		cp.owner = player
		cp.bank = 0
		player:SetAttribute("Plot", plot)
		for _, b in (data.birds or {}) do
			if typeof(b) == "table" and Config.Breeds[b.b] then
				local rec = { b = b.b, m = if typeof(b.m) == "string" then b.m else "" }
				local slot = tonumber(b.s) or 0
				if slot < 1 or slot > slotCount(player) or cp.slots[slot] then
					slot = freeSlot(plot) or 0
				end
				if slot > 0 then
					placeBird(plot, slot, rec, true)
				end
			end
		end
		refreshSign(plot)
		if deps.Breeding then
			deps.Breeding.load(player, data.egg)
		end
		if deps.Vault then
			deps.Vault.load(plot, data.vault)
		end
	else
		-- every coop is taken (more players than coops): their saved coop is kept untouched, and we
		-- try to move them to another server where a coop is free
		Net.toast(player, "tNoPlot")
		task.delay(4, function()
			if player.Parent and not PlayerService.plotOf(player) then
				pcall(function()
					game:GetService("TeleportService"):TeleportAsync(game.PlaceId, { player })
				end)
			end
		end)
	end
	spawnPigeon(player)
end

local function onPlayerRemoving(player: Player)
	if deps.Notify then
		local plot = PlayerService.plotOf(player)
		deps.Notify.schedule(player, if deps.Vault then deps.Vault.serialize(plot) else nil, attrN(player, "Income", 0))
	end
	saveData(player)
	local s = state[player]
	if s then
		local root = PlayerService.getRoot(player)
		for _, c in s.carry do
			c.model:Destroy()
			if c.egg then
				local back = c.origin ~= nil and deps.Vault ~= nil and deps.Vault.giveBack(c.origin, c.egg, c.best)
				if not back and deps.Boss and root then
					deps.Boss.dropEgg(c.egg, root.Position)
				end
			elseif c.origin then
				-- give stolen birds back to their owner
				local cp = coops[c.origin.plot]
				if cp and cp.owner and cp.owner.UserId == c.origin.userId and not cp.slots[c.origin.slot] then
					placeBird(c.origin.plot, c.origin.slot, c.rec)
				end
			end
		end
	end
	state[player] = nil
	loaded[player] = nil
	noSave[player] = nil
	if bountyHolder == player then
		bountyHolder = nil
	end
	if deps.Breeding then
		deps.Breeding.clear(player)
	end
	local plot = PlayerService.plotOf(player)
	local cp = plot and coops[plot]
	if plot and cp and cp.owner == player then
		for slot in cp.slots do
			removeBird(plot, slot)
		end
		cp.owner = nil
		cp.bank = 0
		if deps.Vault then
			deps.Vault.clear(plot)
		end
		refreshSign(plot)
	end
end

------------------------------------------------------------------ loops
local function tickIncome()
	for plot, cp in coops do
		local owner = cp.owner
		if owner then
			local inc = 0
			for _, rec in cp.slots do
				inc += Config.Income(rec)
			end
			inc *= 1 + Config.DexBonus * attrN(owner, "DexCount", 0)
			inc *= 1 + Config.Rebirth.incomePer * attrN(owner, "Rebirths", 0)
			if owner:GetAttribute("VIP") then
				inc *= Config.VIPMult
			end
			inc = math.floor(inc)
			owner:SetAttribute("Income", inc)
			local worth = 0
			for _, rec in cp.slots do
				worth += sellValue(rec)
			end
			setStat(owner, "Worth", worth)
			local root = PlayerService.getRoot(owner)
			if root and inZone(plot, root.Position) then
				PlayerService.addCoins(owner, inc + cp.bank)
				cp.bank = 0
			else
				cp.bank += inc
			end
			refreshSign(plot)
		end
	end
end

local function tickDeposit()
	for player, s in state do
		if #s.carry > 0 then
			local plot = PlayerService.plotOf(player)
			local root = PlayerService.getRoot(player)
			if plot and root and inZone(plot, root.Position) then
				local keep = {}
				for _, c in s.carry do
					local slot = freeSlot(plot)
					if c.egg then
						local left = if c.origin then c.origin.left else nil
						if deps.Vault and deps.Vault.store(plot, c.egg, c.best, left) then
							c.model:Destroy()
							local secs = left or deps.Vault.hatchTime(c.egg)
							Net.toast(player, "tVaultStored", "c_" .. c.egg, Config.Clock(secs))
						PlayerService.track(player, "storeEgg", 1)
							PlayerService.say(player, "SAFE!", Color3.fromRGB(255, 220, 90))
							player:SetAttribute("EggCount", math.max(0, attrN(player, "EggCount", 0) - 1))
						else
							table.insert(keep, c)
							if os.clock() > s.fullToast then
								s.fullToast = os.clock() + 6
								Net.toast(player, "tVaultFull")
							end
						end
					elseif slot then
						c.model:Destroy()
						placeBird(plot, slot, c.rec)
						Net.toast(player, "tDeposit", c.rec)
						PlayerService.track(player, "deposit", 1)
						PlayerService.say(player, "HOME!", Color3.fromRGB(120, 230, 140))
					else
						table.insert(keep, c)
					end
				end
				s.carry = keep
				updateCarryAttr(player)
				local stuckBirds = false
				for _, c in keep do
					if not c.egg then
						stuckBirds = true
					end
				end
				if stuckBirds and os.clock() > s.fullToast then
					s.fullToast = os.clock() + 6
					Net.toast(player, "tFull")
				end
			end
		end
	end
end

function PlayerService.start(services: any)
	deps = services
	Players.CharacterAutoLoads = false
	birdFolder = Instance.new("Folder")
	birdFolder.Name = "CoopBirds"
	birdFolder.Parent = workspace
	carriedFolder = Instance.new("Folder")
	carriedFolder.Name = "Carried"
	carriedFolder.Parent = workspace

	local coopsFolder = workspace:WaitForChild("City"):WaitForChild("Coops")
	for i = 1, #Layout.PLOTS do
		local m = coopsFolder:FindFirstChild("Plot" .. i)
		coops[i] = { owner = nil, slots = {}, models = {}, bank = 0, model = if m and m:IsA("Model") then m else nil }
	end

	local R = Net.Remotes
	local interact = R:WaitForChild("Interact") :: RemoteEvent
	local upgrade = R:WaitForChild("Upgrade") :: RemoteEvent
	local coo = R:WaitForChild("Coo") :: RemoteEvent
	interact.OnServerEvent:Connect(onInteract)
	upgrade.OnServerEvent:Connect(onUpgrade)
	local setLang = R:WaitForChild("SetLang") :: RemoteEvent
	setLang.OnServerEvent:Connect(function(player: Player, code: any)
		if typeof(code) == "string" then
			for _, l in Config.Languages do
				if l.code == code then
					player:SetAttribute("Lang", code)
				end
			end
		end
	end)
	local rebirth = R:WaitForChild("Rebirth") :: RemoteEvent
	rebirth.OnServerEvent:Connect(onRebirth)
	local talent = R:WaitForChild("Talent") :: RemoteEvent
	talent.OnServerEvent:Connect(onTalent)
	local setLook = R:WaitForChild("SetLook") :: RemoteEvent
	local lookAt: { [Player]: number } = {}
	setLook.OnServerEvent:Connect(function(player: Player, skin: any, hat: any)
		if typeof(skin) ~= "string" or typeof(hat) ~= "string" or (lookAt[player] or 0) > os.clock() then
			return
		end
		if not canWear(player, skin, hat) then
			return
		end
		lookAt[player] = os.clock() + 1
		player:SetAttribute("Skin", skin)
		player:SetAttribute("Hat", hat)
		local root = PlayerService.getRoot(player)
		spawnPigeon(player, if root then root.CFrame else nil)
	end)
	local setGuard = R:WaitForChild("SetGuard") :: RemoteEvent
	setGuard.OnServerEvent:Connect(function(player: Player, key: any)
		if typeof(key) == "string" and table.find(ownedGuards(player), key) then
			player:SetAttribute("Guard", key)
			Net.toast(player, "tGuardSet", "c_" .. key)
		end
	end)
	local peck = R:WaitForChild("Peck") :: RemoteEvent
	local peckAt: { [Player]: number } = {}
	peck.OnServerEvent:Connect(function(player: Player)
		if (peckAt[player] or 0) > os.clock() then
			return
		end
		peckAt[player] = os.clock() + Config.PeckCooldown
		local root = PlayerService.getRoot(player)
		if not root then
			return
		end
		local pos = root.Position
		local look = root.CFrame.LookVector
		local fwd = Vector3.new(look.X, 0, look.Z)
		fwd = if fwd.Magnitude > 0.05 then fwd.Unit else Vector3.new(0, 0, -1)
		local dmg = Config.PeckDamage + Config.PeckPerLevel * attrN(player, "Up_beak", 0)
		if deps.Creatures and deps.Creatures.damageNear(player, pos, fwd, Config.PeckRange, dmg) then
			return
		end
		if deps.Nature and deps.Nature.peck(player, pos, fwd) then
			return
		end
		if deps.Vault and deps.Vault.damage(player, pos + fwd * 2, Config.PeckRange, dmg) then
			return
		end
		if deps.Buildings and deps.Buildings.peck(player, pos + fwd * 2) then
			return
		end
		-- other pigeons: only thieves carrying birds, or anyone intruding on your coop
		for _, other in Players:GetPlayers() do
			local r = if other ~= player then PlayerService.getRoot(other) else nil
			if r then
				local d = r.Position - pos
				if d.Magnitude < Config.PeckRange + Config.PvP.peckBonus and (d.Magnitude < 4 or fwd:Dot(d.Unit) > 0) then
					if PlayerService.canHit(player, other) then
						PlayerService.hit(other, "peck", fwd, player)
						Net.say("PECK!", r.Position + Vector3.new(0, 3.5, 0), Color3.fromRGB(255, 160, 90))
						return
					end
				end
			end
		end
		-- the raid padlock
		if deps.Raid and workspace:GetAttribute("RaidState") == "active" then
			local city = workspace:FindFirstChild("City")
			local pc = city and city:FindFirstChild("PestControl")
			local lock = pc and pc:FindFirstChild("Padlock")
			if lock and lock:IsA("BasePart") and (lock.Position - pos).Magnitude < Config.PeckRange + 6 then
				deps.Raid.peck(player)
			end
		end
	end)
	local gift = R:WaitForChild("Gift") :: RemoteEvent
	gift.OnServerEvent:Connect(function(player: Player)
		if now() < attrN(player, "GiftAt", math.huge) then
			return
		end
		player:SetAttribute("GiftAt", now() + Config.GiftEvery)
		local v = math.max(Config.GiftMin, math.floor(attrN(player, "Income", 0) * Config.GiftSecs))
		PlayerService.addCoins(player, v)
		Net.toast(player, "tGift", Config.Short(v))
		PlayerService.say(player, "+" .. Config.Short(v), Color3.fromRGB(255, 220, 90))
	end)
	local cooAt: { [Player]: number } = {}
	coo.OnServerEvent:Connect(function(player)
		if (cooAt[player] or 0) < os.clock() then
			cooAt[player] = os.clock() + 0.8
			PlayerService.say(player, "Coo!")
		end
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			saveData(p)
		end
	end)

	task.spawn(function()
		local n = 0
		while true do
			task.wait(0.25)
			n += 1
			tickDeposit()
			if n % 4 == 0 then
				tickIncome()
			end
			if n % (Config.Bounty.refresh * 4) == 0 then
				tickBounty()
			end
			if n % 20 == 0 then
				for _, p in Players:GetPlayers() do
					expireGuards(p)
					-- anyone far outside the city limits (exploit / glitch) goes back home
					local r = PlayerService.getRoot(p)
					local plot = PlayerService.plotOf(p)
					if r and plot and (math.abs(r.Position.X) > Layout.LIMIT + 40 or math.abs(r.Position.Z) > Layout.LIMIT + 40) then
						Net.teleport(p, Layout.plotSpawn(plot))
					end
				end
			end
			if n % 480 == 0 then
				for _, p in Players:GetPlayers() do
					task.spawn(saveData, p)
				end
			end
		end
	end)
end

return PlayerService
