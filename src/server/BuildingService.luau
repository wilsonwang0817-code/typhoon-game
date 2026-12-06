-- Runtime for the enterable buildings built by BuildingShells: hostile staff, shop food that
-- respawns, security lasers, the bank's gold pile, the museum's golden egg, pet shop cages,
-- gym training bags, the mutation lab and the library desks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PigeonModel = require(Shared:WaitForChild("PigeonModel"))
local Net = require(script.Parent:WaitForChild("Net"))

local BuildingService = {}

local PS: any
local World: any
local Creatures: any
local Boss: any
local Wild: any
local rng = Random.new()

type Shop = {
	def: any,
	model: Model,
	center: Vector3,
	spots: { { part: BasePart, food: Model?, at: number } },
	lasers: { BasePart },
	pile: BasePart?,
	pedestal: BasePart?,
	eggAt: number,
	coinAt: number,
	coins: { Model },
}
local shops: { Shop } = {}
local studyAt: { [Player]: number } = {}
local bagAt: { [Player]: number } = {}

local function avgIncome(): number
	local total, n = 0, 0
	for _, p in Players:GetPlayers() do
		total += PS.attrN(p, "Income", 0)
		n += 1
	end
	return if n > 0 then total / n else 0
end

local function inside(shop: Shop, pos: Vector3): boolean
	local S = Config.BuildingSize
	return math.abs(pos.X - shop.center.X) < S.X / 2 and math.abs(pos.Z - shop.center.Z) < S.Z / 2 and pos.Y < shop.center.Y + S.Y
end

------------------------------------------------------------------ cages
local function setCage(cage: Model, ready: boolean)
	cage:SetAttribute("Ready", ready)
	local old = cage:FindFirstChild("Caged")
	if old then
		old:Destroy()
	end
	if ready then
		local base = cage:FindFirstChild("CageBase") :: BasePart?
		if base then
			local bird = PigeonModel.build({ breed = "street", noFX = true })
			bird.Name = "Caged"
			for _, d in bird:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanQuery = false
				end
			end
			bird:PivotTo(base.CFrame * CFrame.new(0, 1.9, 0))
			bird.Parent = cage
		end
	end
end

------------------------------------------------------------------ E on a building fixture
function BuildingService.use(player: Player, target: Instance)
	local kind = target:GetAttribute("Use")
	local pp = target:IsA("Model") and target.PrimaryPart
	local root = PS.getRoot(player)
	if not pp or not root or (root.Position - pp.Position).Magnitude > Config.InteractRange + 4 then
		return
	end
	if kind == "cage" then
		if target:GetAttribute("Ready") ~= true then
			Net.toast(player, "tCageCd")
			return
		end
		if not PS.canCarry(player) then
			Net.toast(player, "tCarryFull")
			return
		end
		-- pet shop pigeons lean rare: at least Uncommon, better odds than the street
		local rec = Wild.roll(3, 2)
		setCage(target :: Model, false)
		task.delay(Config.CageEvery, function()
			if target.Parent then
				setCage(target :: Model, true)
			end
		end)
		PS.pickUp(player, rec, nil)
		PS.track(player, "rescue", 1)
		Net.toast(player, "tCage", rec)
		PS.say(player, "FREEDOM!", Color3.fromRGB(140, 230, 150))
	elseif kind == "study" then
		local t = studyAt[player] or 0
		if os.clock() < t then
			Net.toast(player, "tStudyCd", Config.Clock(t - os.clock()))
			return
		end
		studyAt[player] = os.clock() + Config.StudyEvery
		PS.addXP(player, Config.StudyXP)
		Net.toast(player, "tStudy", Config.StudyXP)
		PS.say(player, "+" .. Config.StudyXP .. " XP", Color3.fromRGB(140, 220, 255))
	elseif kind == "mutator" then
		local rec = PS.firstCarried(player)
		if not rec then
			Net.toast(player, "tMutNoBird")
			return
		end
		local breed = Config.Breeds[rec.b]
		local cost = math.max(Config.Mutator.min, math.floor(Config.Rarities[breed and breed.rarity or 1].price * Config.Mutator.pct))
		if PS.attrN(player, "Coins", 0) < cost then
			Net.toast(player, "tMutCost", Config.Short(cost))
			return
		end
		PS.addCoins(player, -cost)
		local roll = rng:NextNumber() * 100
		local mut = ""
		local acc = 0
		for _, k in { "galaxy", "rainbow", "diamond", "neon", "gold" } do
			acc += Config.Mutator.odds[k] or 0
			if roll < acc then
				mut = k
				break
			end
		end
		PS.setCarriedMutation(player, mut)
		Net.toast(player, "tMutated", { b = rec.b, m = mut })
		Net.say(if mut ~= "" then "MUTATED!" else "FIZZLE...", pp.Position + Vector3.new(0, 6, 0), Color3.fromRGB(120, 255, 200))
	end
end

-- Pecking near a gym bag: XP.
function BuildingService.peck(player: Player, pos: Vector3): boolean
	for _, shop in shops do
		if shop.def.special == "bags" and inside(shop, pos) then
			for _, bag in shop.model:GetChildren() do
				if bag.Name == "TrainingBag" and bag:IsA("BasePart") and (bag.Position - pos).Magnitude < 6 then
					if os.clock() >= (bagAt[player] or 0) then
						bagAt[player] = os.clock() + 0.5
						PS.addXP(player, Config.BagXP)
						Net.say("+" .. Config.BagXP .. " XP", bag.Position + Vector3.new(0, 3, 0), Color3.fromRGB(140, 220, 255))
					end
					return true
				end
			end
		end
	end
	return false
end

------------------------------------------------------------------ tick
local function stepShop(shop: Shop, t: number)
	local def = shop.def
	-- shop food
	if def.food then
		for _, sp in shop.spots do
			if (not sp.food or not sp.food.Parent) then
				if sp.at == 0 then
					sp.at = t + Config.FoodRespawn
				elseif t >= sp.at then
					sp.at = 0
					sp.food = World.dropFood(def.food, sp.part.Position, true)
				end
			end
		end
	end
	-- bank gold
	if def.special == "vaultCoins" and shop.pile and t >= shop.coinAt then
		shop.coinAt = t + Config.VaultCoins.every
		local V = Config.VaultCoins
		local value = math.max(V.min, math.floor(avgIncome() * V.secs))
		for i = #shop.coins, 1, -1 do
			if not shop.coins[i].Parent then
				table.remove(shop.coins, i)
			end
		end
		for _ = #shop.coins + 1, V.n do
			local c = World.dropFood("coin", shop.pile.Position + Vector3.new(rng:NextNumber(-2.5, 2.5), 0.6, rng:NextNumber(-2.5, 2.5)))
			if c then
				c:SetAttribute("Value", value)
				table.insert(shop.coins, c)
			end
		end
	end
	-- museum golden egg
	if def.special == "goldenEgg" and shop.pedestal and t >= shop.eggAt then
		local eggs = workspace:FindFirstChild("BossEggs")
		local exists = false
		if eggs then
			for _, e in eggs:GetChildren() do
				if e:GetAttribute("Boss") == "museum" then
					exists = true
				end
			end
		end
		if not exists then
			shop.eggAt = t + Config.GoldenEggEvery
			Boss.dropEgg("museum", shop.pedestal.Position + Vector3.new(0, 3, 0))
			for _, p in Players:GetPlayers() do
				Net.toast(p, "tGoldenEgg")
			end
		end
	end
end

local function stepLasers(dt: number)
	local clock = os.clock()
	for _, shop in shops do
		if #shop.lasers == 0 then
			continue
		end
		local door = shop.model:GetAttribute("Door")
		local bcf = CFrame.lookAt(shop.center, shop.center + (if typeof(door) == "Vector3" then door else Vector3.xAxis))
		for _, l in shop.lasers do
			local ph = l:GetAttribute("Phase") or 0
			local baseZ = l:GetAttribute("BaseZ") or 0
			-- sweep most of the (taller) room so flying high over them doesn't work
			local y = 2 + (Config.BuildingSize.Y - 6) * (0.5 + 0.5 * math.sin(clock * Config.LaserSpeed * 0.9 + ph))
			local z = baseZ + 3 * math.sin(clock * Config.LaserSpeed + ph * 1.3)
			l.CFrame = bcf * CFrame.new(0, y, z)
		end
		for _, p in Players:GetPlayers() do
			local r = PS.getRoot(p)
			if r and inside(shop, r.Position) then
				local lp = bcf:PointToObjectSpace(r.Position)
				for _, l in shop.lasers do
					local ll = bcf:PointToObjectSpace(l.Position)
					if math.abs(lp.Z - ll.Z) < 1.3 and math.abs(lp.Y - ll.Y) < 1.6 then
						PS.hit(p, "laser", nil)
						Net.say("ZAP!", r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 60, 60))
						break
					end
				end
			end
		end
	end
	local _ = dt
end

function BuildingService.start(playerService: any, deps: any)
	PS = playerService
	World = deps.World
	Creatures = deps.Creatures
	Boss = deps.Boss
	Wild = deps.Wild
	local city = workspace:WaitForChild("City")
	local folder = city:WaitForChild("Buildings")
	local S = Config.BuildingSize
	for _, def in Config.Buildings do
		local m = folder:FindFirstChild("Shop_" .. def.key)
		if not m then
			continue
		end
		local center = m:GetAttribute("Center")
		if typeof(center) ~= "Vector3" then
			continue
		end
		local shop: Shop = { def = def, model = m :: Model, center = center, spots = {}, lasers = {}, pile = nil, pedestal = nil, eggAt = 0, coinAt = 0, coins = {} }
		for _, d in m:GetChildren() do
			if d.Name == "FoodSpot" and d:IsA("BasePart") then
				table.insert(shop.spots, { part = d, food = nil, at = 1 })
			elseif d.Name == "Laser" and d:IsA("BasePart") then
				table.insert(shop.lasers, d)
			elseif d.Name == "GoldPile" and d:IsA("BasePart") then
				shop.pile = d
			elseif d.Name == "EggPedestal" and d:IsA("BasePart") then
				shop.pedestal = d
			elseif d:IsA("Model") and d:GetAttribute("Use") == "cage" then
				setCage(d, true)
			end
		end
		-- staff
		for i, key in def.staff or {} do
			local a = i / #def.staff * math.pi * 2
			local home = center + Vector3.new(math.cos(a) * 8, 0.2, math.sin(a) * 8)
			Creatures.spawnStaff(key, home, center, S.X / 2 - 1, S.Y)
		end
		table.insert(shops, shop)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local t = os.clock()
			for _, shop in shops do
				stepShop(shop, t)
			end
		end
	end)
	game:GetService("RunService").Heartbeat:Connect(stepLasers)
	Players.PlayerRemoving:Connect(function(p)
		studyAt[p] = nil
		bagAt[p] = nil
	end)
end

return BuildingService
