-- Server entry point: build the city, then start every service.
game:GetService("Players").CharacterAutoLoads = false
local CityBuilder = require(script.Parent:WaitForChild("CityBuilder"))
local PlayerService = require(script.Parent:WaitForChild("PlayerService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))
local WildService = require(script.Parent:WaitForChild("WildService"))
local RaidService = require(script.Parent:WaitForChild("RaidService"))
local Shop = require(script.Parent:WaitForChild("Shop"))

if not workspace:FindFirstChild("City") then
	CityBuilder.build()
end
WorldService.start(PlayerService, RaidService)
WildService.start(PlayerService)
RaidService.start(PlayerService, WildService)
Shop.start(PlayerService)
PlayerService.start({ Wild = WildService, Raid = RaidService, Shop = Shop, World = WorldService })
print("[PigeonEmpire] server ready")
