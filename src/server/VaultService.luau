-- Egg vaults: every coop has a vault where eggs incubate. Other players can peck the vault lock
-- (it has HP and regenerates); once it breaks the vault stays open for a few seconds and anyone
-- may press E to steal an egg. The owner is alerted the moment the lock is attacked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Net = require(script.Parent:WaitForChild("Net"))

local VaultService = {}

type VEgg = { k: string, best: boolean?, readyAt: number, part: BasePart?, rec: { b: string, m: string }? }
type Vault = {
	eggs: { VEgg },
	shieldUntil: number?,
	hp: number,
	lastHit: number,
	openUntil: number,
	alertAt: number,
	model: Model?,
	lock: BasePart?,
}

local PS: any
local Boss: any
local vaults: { [number]: Vault } = {}
local V = Config.Vault

local function now(): number
	return workspace:GetServerTimeNow()
end

local function tierOf(k: string): number
	local info = Config.EggInfo(k)
	return if info then info.tier else 1
end

local function hatchSecs(k: string): number
	return Config.EggHatch[tierOf(k)] or 120
end

local function ownerOf(plot: number): Player?
	local cp = PS.coop(plot)
	return cp and cp.owner
end

-- Vault size: +2 with the Bigger Egg Vault pass.
local function slotsOf(plot: number): number
	local owner = ownerOf(plot)
	return V.slots + (if owner and owner:GetAttribute("VaultPlus") then Config.Boost.vaultPlus else 0)
end

local function maxHP(plot: number): number
	local cp = PS.coop(plot)
	local owner = cp and cp.owner
	return V.lockHP + V.hpPerLevel * (if owner then PS.attrN(owner, "Up_lock", 0) else 0)
end

local function sync(plot: number)
	local v = vaults[plot]
	if not v or not v.model then
		return
	end
	local m = v.model
	m:SetAttribute("VaultHP", math.floor(v.hp))
	m:SetAttribute("VaultMax", maxHP(plot))
	m:SetAttribute("VaultOpen", v.openUntil)
	m:SetAttribute("VaultCount", #v.eggs)
	m:SetAttribute("VaultSlots", slotsOf(plot))
	local next = math.huge
	for _, e in v.eggs do
		next = math.min(next, e.readyAt)
	end
	m:SetAttribute("VaultNext", if next < math.huge then next else 0)
	if v.lock then
		local open = v.openUntil > now()
		v.lock.Transparency = if open then 0.8 else 0
		v.lock.Color = if open then Color3.fromRGB(120, 230, 140) elseif v.hp < maxHP(plot) then Color3.fromRGB(230, 120, 60) else Color3.fromRGB(201, 162, 39)
	end
	-- egg display
	for i, e in v.eggs do
		if not e.part then
			local tier = tierOf(e.k)
			local p = Instance.new("Part")
			p.Name = "VaultEgg"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.Size = Vector3.new(1.2, 1.55, 1.2)
			p.Color = Config.Rarities[tier].color:Lerp(Color3.new(1, 1, 1), 0.4)
			p.Material = Enum.Material.SmoothPlastic
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
			if e.k == "premium" then
				-- the Robux egg is solid gold and sparkles
				p.Color = Color3.fromRGB(255, 196, 40)
				p:SetAttribute("Gold", true)
				local sp = Instance.new("Sparkles")
				sp.SparkleColor = Color3.fromRGB(255, 230, 120)
				sp.Parent = p
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 210, 90)
				light.Range = 8
				light.Brightness = 1.5
				light.Parent = p
			end
			p.Parent = m
			e.part = p
		end
		local part = e.part :: BasePart
		part.CFrame = CFrame.new(Layout.vaultEggPos(plot, i))
		local ready = e.readyAt <= now()
		part:SetAttribute("Ready", ready)
		part.Material = if part:GetAttribute("Gold") then (if ready then Enum.Material.Neon else Enum.Material.Foil) elseif ready then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

local function removeEgg(plot: number, i: number): VEgg?
	local v = vaults[plot]
	local e = v and table.remove(v.eggs, i)
	if e and e.part then
		e.part:Destroy()
		e.part = nil
	end
	sync(plot)
	return e
end

function VaultService.count(plot: number): number
	local v = vaults[plot]
	return if v then #v.eggs else 0
end

-- Put an egg in the plot's vault. left = remaining incubation (for eggs coming back from a thief).
function VaultService.store(plot: number, k: string, best: boolean?, left: number?): boolean
	local v = vaults[plot]
	if not v or #v.eggs >= slotsOf(plot) then
		return false
	end
	local owner = ownerOf(plot)
	local speed = if owner and owner:GetAttribute("HatchSpeed") then Config.Boost.hatchSpeed else 1
	table.insert(v.eggs, { k = k, best = best, readyAt = now() + (left or hatchSecs(k) / speed) })
	sync(plot)
	return true
end

-- A pigeon that already hatched (store draw with a full coop): waits in the vault for a free slot.
function VaultService.storeFixed(plot: number, rec: { b: string, m: string }): boolean
	local v = vaults[plot]
	if not v or #v.eggs >= slotsOf(plot) then
		return false
	end
	table.insert(v.eggs, { k = "premium", readyAt = now(), rec = rec })
	sync(plot)
	return true
end

-- Robux: Instant Hatch.
function VaultService.finishAll(plot: number): boolean
	local v = vaults[plot]
	if v then
		for _, e in v.eggs do
			e.readyAt = math.min(e.readyAt, now())
		end
		sync(plot)
	end
	return true
end

-- Robux: Lock Repair (full HP, closed, unbreakable for a while).
function VaultService.repair(plot: number, shieldSecs: number): boolean
	local v = vaults[plot]
	if v then
		v.hp = maxHP(plot)
		v.openUntil = 0
		v.shieldUntil = now() + shieldSecs
		if v.model then
			v.model:SetAttribute("VaultShield", v.shieldUntil)
		end
		sync(plot)
	end
	return true
end

function VaultService.slots(plot: number): number
	return slotsOf(plot)
end

function VaultService.hatchTime(k: string): number
	return hatchSecs(k)
end

-- Damage the lock of any vault near pos that belongs to someone else. Returns true if it hit one.
function VaultService.damage(player: Player, pos: Vector3, radius: number, amount: number): boolean
	local myPlot = PS.plotOf(player)
	for plot, v in vaults do
		local cp = PS.coop(plot)
		local owner = cp and cp.owner
		if plot ~= myPlot and owner and v.lock and (v.lock.Position - pos).Magnitude < radius + 2 then
			if #v.eggs == 0 then
				Net.toast(player, "tVaultEmpty")
				return true
			end
			if PS.isProtected(owner, player) then
				Net.toast(player, "tProtected")
				return true
			end
			if v.openUntil > now() or (v.shieldUntil or 0) > now() then
				return true
			end
			amount = math.floor(amount * PS.talentMult(player, "power") + 0.5)
			PS.track(player, "lockDmg", math.min(v.hp, amount))
			v.hp = math.max(0, v.hp - amount)
			v.lastHit = os.clock()
			Net.say("-" .. amount, v.lock.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 200, 90))
			if os.clock() > v.alertAt then
				v.alertAt = os.clock() + V.alertCd
				Net.toast(owner, "tVaultHit", player.DisplayName)
				owner:SetAttribute("VaultAlertUntil", now() + 20)
			end
			if v.hp <= 0 then
				v.openUntil = now() + V.openTime
				Net.toast(owner, "tVaultOpen", player.DisplayName)
				PS.markRevenge(owner, player)
				owner:SetAttribute("VaultAlertUntil", now() + V.openTime + 5)
				Net.toast(player, "tVaultBroke")
				Net.say("CRACK!", v.lock.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 120, 60))
			end
			sync(plot)
			return true
		end
	end
	return false
end

-- E on a vault: thieves steal the egg closest to hatching if the lock is broken.
function VaultService.interact(player: Player, target: Instance)
	local plotModel = target.Parent
	local plot = plotModel and plotModel:GetAttribute("PlotIndex")
	if typeof(plot) ~= "number" then
		return
	end
	local v = vaults[plot]
	local cp = PS.coop(plot)
	local owner = cp and cp.owner
	if not v or not owner or owner == player then
		return
	end
	local root = PS.getRoot(player)
	if not root or not v.lock or (root.Position - v.lock.Position).Magnitude > Config.InteractRange + 4 then
		return
	end
	if v.openUntil <= now() then
		Net.toast(player, "pVaultLock", math.floor(v.hp), maxHP(plot))
		return
	end
	if #v.eggs == 0 then
		Net.toast(player, "tVaultEmpty")
		return
	end
	if not PS.canCarry(player) then
		Net.toast(player, "tCarryFull")
		return
	end
	local bestI, bestT = 1, math.huge
	for i, e in v.eggs do
		if e.readyAt < bestT then
			bestI, bestT = i, e.readyAt
		end
	end
	local e = removeEgg(plot, bestI)
	if not e then
		return
	end
	PS.pickUpEgg(player, e.k, e.best, { userId = owner.UserId, plot = plot, slot = 0, left = math.max(0, e.readyAt - now()) })
	Net.toast(player, "tEggStole", "c_" .. e.k)
	PS.track(player, "stealEgg", 1)
	Net.toast(owner, "tEggStolen", player.DisplayName, "c_" .. e.k)
	PS.markRevenge(owner, player)
	PS.say(player, "YOINK!", Color3.fromRGB(255, 107, 61))
end

-- A stolen egg the thief dropped: back into the owner's vault if they're still here.
function VaultService.giveBack(origin: any, k: string, best: boolean?): boolean
	local cp = PS.coop(origin.plot)
	if cp and cp.owner and cp.owner.UserId == origin.userId and VaultService.store(origin.plot, k, best, origin.left) then
		Net.toast(cp.owner, "tEggBack")
		return true
	end
	return false
end

function VaultService.serialize(plot: number?): { any }
	local out = {}
	local v = plot and vaults[plot]
	if v then
		for _, e in v.eggs do
			table.insert(out, { k = e.k, best = e.best, at = os.time() + math.max(0, e.readyAt - now()), b = e.rec and e.rec.b, m = e.rec and e.rec.m })
		end
	end
	return out
end

function VaultService.load(plot: number, data: any)
	local v = vaults[plot]
	if not v then
		return
	end
	v.hp = maxHP(plot)
	if typeof(data) == "table" then
		for _, e in data do
			if typeof(e) == "table" and typeof(e.k) == "string" and Config.EggInfo(e.k) and #v.eggs < V.slots + Config.Boost.vaultPlus then
				local left = if tonumber(e.at) then (tonumber(e.at) :: number) - os.time() else (tonumber(e.left) or 0)
				local fixed = if typeof(e.b) == "string" and Config.Breeds[e.b] then { b = e.b, m = if typeof(e.m) == "string" then e.m else "" } else nil
				table.insert(v.eggs, { k = e.k, best = e.best == true, readyAt = now() + math.max(0, left), rec = fixed })
			end
		end
	end
	sync(plot)
end

function VaultService.clear(plot: number)
	local v = vaults[plot]
	if not v then
		return
	end
	for _, e in v.eggs do
		if e.part then
			e.part:Destroy()
		end
	end
	table.clear(v.eggs)
	v.openUntil = 0
	v.hp = V.lockHP
	sync(plot)
end

local function tick(dt: number)
	local t = now()
	for plot, v in vaults do
		local cp = PS.coop(plot)
		local owner = cp and cp.owner
		local mx = maxHP(plot)
		local changed = false
		if v.openUntil > 0 and t >= v.openUntil then
			v.openUntil = 0
			v.hp = mx
			changed = true
		elseif v.openUntil == 0 and v.hp < mx and os.clock() - v.lastHit > V.regenDelay then
			v.hp = math.min(mx, v.hp + V.regenRate * dt)
			changed = true
		end
		-- hatch ready eggs into free coop slots
		if owner then
			for i = #v.eggs, 1, -1 do
				local e = v.eggs[i]
				if e.readyAt <= t then
					if e.part and not e.part:GetAttribute("Ready") then
						changed = true
					end
					local rec = e.rec or Boss.rollEgg(e.k, e.best)
					e.rec = rec -- roll once, so a full coop doesn't reroll it every tick
					if PS.addToCoop(owner, rec) then
						removeEgg(plot, i)
						Net.toast(owner, "tEggHatch", rec)
						PS.addXP(owner, Config.XP.hatch)
						PS.track(owner, "hatch", 1)
					elseif not e.part or not e.part:GetAttribute("FullToast") then
						if e.part then
							e.part:SetAttribute("FullToast", true)
						end
						Net.toast(owner, "tEggReady")
					end
				end
			end
		end
		if changed then
			sync(plot)
		end
	end
end

function VaultService.start(playerService: any, bossService: any)
	PS = playerService
	Boss = bossService
	local coops = workspace:WaitForChild("City"):WaitForChild("Coops")
	for i = 1, #Layout.PLOTS do
		local pm = coops:FindFirstChild("Plot" .. i)
		local m = pm and pm:FindFirstChild("Vault")
		local lock = m and m:FindFirstChild("VaultLock")
		vaults[i] = {
			eggs = {},
			hp = V.lockHP,
			lastHit = 0,
			openUntil = 0,
			alertAt = 0,
			model = if m and m:IsA("Model") then m else nil,
			lock = if lock and lock:IsA("BasePart") then lock else nil,
		}
		sync(i)
	end
	task.spawn(function()
		while true do
			local dt = task.wait(0.5)
			tick(dt)
		end
	end)
end

return VaultService
