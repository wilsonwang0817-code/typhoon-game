-- Server entry point: build the city, then start every service.
game:GetService("Players").CharacterAutoLoads = false
local CityBuilder = require(script.Parent:WaitForChild("CityBuilder"))
local PlayerService = require(script.Parent:WaitForChild("PlayerService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))
local WildService = require(script.Parent:WaitForChild("WildService"))
local RaidService = require(script.Parent:WaitForChild("RaidService"))
local Shop = require(script.Parent:WaitForChild("Shop"))
local Creatures = require(script.Parent:WaitForChild("Creatures"))
local EventService = require(script.Parent:WaitForChild("EventService"))
local Nature = require(script.Parent:WaitForChild("Nature"))
local Breeding = require(script.Parent:WaitForChild("Breeding"))
local Combat = require(script.Parent:WaitForChild("Combat"))

if not workspace:FindFirstChild("City") then
	CityBuilder.build()
end
WorldService.start(PlayerService, RaidService, Creatures)
WildService.start(PlayerService)
RaidService.start(PlayerService, WildService)
Shop.start(PlayerService)
Creatures.start(PlayerService)
Nature.start(PlayerService, WorldService)
Breeding.start(PlayerService)
Combat.start(PlayerService, Creatures, WorldService)
PlayerService.start({ Wild = WildService, Raid = RaidService, Shop = Shop, World = WorldService, Creatures = Creatures, Nature = Nature, Breeding = Breeding })
EventService.start(PlayerService, WildService, WorldService, Creatures)
print("[PigeonEmpire] server ready")
