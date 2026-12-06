-- Breeding nest on each coop: pair two of your coop pigeons, pay coins, wait, hatch a chick.
-- The chick is rolled when the egg is laid (so it can't be re-rolled) and saved with the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(script.Parent:WaitForChild("Net"))

local Breeding = {}

type Rec = { b: string, m: string }
type Egg = { a: Rec, b: Rec, result: Rec, readyAt: number }

local PS: any
local eggs: { [Player]: Egg } = {}
local eggParts: { [Player]: BasePart } = {}
local rng = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

local function rarityOf(rec: Rec): number
	return (Config.Breeds[rec.b] or Config.Breeds.street).rarity
end

local function mutMult(key: string): number
	for _, mu in Config.Mutations do
		if mu.key == key then
			return mu.mult
		end
	end
	return 1
end

function Breeding.roll(a: Rec, b: Rec): Rec
	local B = Config.Breeding
	-- breed: like a parent, sometimes one tier rarer
	local breed = if rng:NextNumber() < 0.5 then a.b else b.b
	if rng:NextNumber() < B.UpgradeChance then
		local tier = math.min(#Config.Rarities, math.max(rarityOf(a), rarityOf(b)) + 1)
		local pool = {}
		for _, k in Config.BreedOrder do
			local info = Config.Breeds[k]
			if info.rarity == tier and not info.event then
				table.insert(pool, k)
			end
		end
		if #pool > 0 then
			breed = pool[rng:NextInteger(1, #pool)]
		end
	end
	-- mutation: inherit from a parent, otherwise a boosted fresh roll
	local mut = ""
	local ma, mb = a.m or "", b.m or ""
	if ma ~= "" and ma == mb then
		if rng:NextNumber() < B.SameMutChance then
			mut = ma
		end
	else
		local best = if mutMult(ma) >= mutMult(mb) then ma else mb
		if best ~= "" and rng:NextNumber() < B.InheritChance then
			mut = best
		end
	end
	if mut == "" then
		for i = #Config.Mutations, 1, -1 do
			local mu = Config.Mutations[i]
			if rng:NextNumber() < mu.chance * B.MutationBoost then
				mut = mu.key
				break
			end
		end
	end
	return { b = breed, m = mut }
end

local function nestOf(player: Player): Model?
	local plot = PS.plotOf(player)
	local cp = plot and PS.coop(plot)
	local m = cp and cp.model
	local nest = m and m:FindFirstChild("Nest")
	return if nest and nest:IsA("Model") then nest else nil
end

local function refresh(player: Player)
	local egg = eggs[player]
	local nest = nestOf(player)
	local old = eggParts[player]
	if old then
		old:Destroy()
		eggParts[player] = nil
	end
	if egg then
		player:SetAttribute("EggReadyAt", egg.readyAt)
	else
		player:SetAttribute("EggReadyAt", 0)
	end
	if nest then
		nest:SetAttribute("Ready", egg ~= nil and now() >= egg.readyAt)
		nest:SetAttribute("HasEgg", egg ~= nil)
	end
	if egg and nest and nest.PrimaryPart then
		local e = Instance.new("Part")
		e.Name = "Egg"
		e.Anchored = true
		e.CanCollide = false
		e.CanQuery = false
		e.Size = Vector3.new(1.5, 1.9, 1.5)
		e.Color = Color3.fromRGB(246, 240, 226)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = e
		e.CFrame = CFrame.new(nest.PrimaryPart.Position + Vector3.new(0, 1.7, 0))
		e:SetAttribute("Ready", now() >= egg.readyAt)
		CollectionService:AddTag(e, "Egg")
		e.Parent = nest
		eggParts[player] = e
	end
end

function Breeding.load(player: Player, data: any)
	if typeof(data) ~= "table" or typeof(data.a) ~= "table" or typeof(data.b) ~= "table" or typeof(data.r) ~= "table" then
		return
	end
	local function rec(t: any): Rec?
		if typeof(t.b) == "string" and Config.Breeds[t.b] then
			return { b = t.b, m = if typeof(t.m) == "string" then t.m else "" }
		end
		return nil
	end
	local a, b, r = rec(data.a), rec(data.b), rec(data.r)
	if a and b and r then
		eggs[player] = { a = a, b = b, result = r, readyAt = tonumber(data.t) or now() }
		refresh(player)
	end
end

function Breeding.serialize(player: Player): any
	local egg = eggs[player]
	if not egg then
		return nil
	end
	return { a = egg.a, b = egg.b, r = egg.result, t = egg.readyAt }
end

function Breeding.isNest(player: Player, m: Instance): boolean
	return m == nestOf(player)
end

-- E at your own nest when the egg is ready.
function Breeding.hatch(player: Player)
	local egg = eggs[player]
	if not egg or now() < egg.readyAt then
		return
	end
	if not PS.addToCoop(player, egg.result) then
		Net.toast(player, "tFull")
		return
	end
	eggs[player] = nil
	refresh(player)
	Net.toast(player, "tHatched", egg.result)
	PS.addXP(player, Config.XP.hatch)
	PS.track(player, "hatch", 1)
	PS.say(player, "HATCHED!", Color3.fromRGB(255, 230, 120))
end

local function onBreed(player: Player, slotA: any, slotB: any)
	if typeof(slotA) ~= "number" or typeof(slotB) ~= "number" or slotA == slotB then
		return
	end
	if eggs[player] then
		Net.toast(player, "tNoEgg")
		return
	end
	local plot = PS.plotOf(player)
	local cp = plot and PS.coop(plot)
	if not cp or cp.owner ~= player then
		return
	end
	local a, b = cp.slots[slotA], cp.slots[slotB]
	if not a or not b then
		return
	end
	local cost = Config.BreedCost(a, b)
	if PS.attrN(player, "Coins", 0) < cost then
		Net.toast(player, "tPoor")
		return
	end
	PS.addCoins(player, -cost)
	local t = Config.BreedTime(a, b)
	eggs[player] = { a = { b = a.b, m = a.m }, b = { b = b.b, m = b.m }, result = Breeding.roll(a, b), readyAt = now() + t }
	refresh(player)
	Net.toast(player, "tEgg", Config.Clock(t))
	PS.track(player, "breed", 1)
	PS.say(player, "Coo coo!", Color3.fromRGB(255, 200, 220))
end

function Breeding.start(playerService: any)
	PS = playerService
	local remote = Net.Remotes:WaitForChild("Breed") :: RemoteEvent
	remote.OnServerEvent:Connect(onBreed)
	-- flip eggs to "ready" when their time comes
	task.spawn(function()
		while true do
			task.wait(1)
			local t = now()
			for player, egg in eggs do
				if not player.Parent then
					eggs[player] = nil
				elseif t >= egg.readyAt then
					local part = eggParts[player]
					if part and not part:GetAttribute("Ready") then
						refresh(player)
						Net.toast(player, "breedReady")
					elseif not part then
						refresh(player)
					end
				end
			end
		end
	end)
end

function Breeding.onPlotReady(player: Player)
	refresh(player)
end

function Breeding.clear(player: Player)
	local nest = nestOf(player)
	if nest then
		nest:SetAttribute("Ready", false)
		nest:SetAttribute("HasEgg", false)
	end
	local old = eggParts[player]
	if old then
		old:Destroy()
	end
	eggParts[player] = nil
	eggs[player] = nil
end

return Breeding
