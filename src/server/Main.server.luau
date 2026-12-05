-- Server entry point: build the city, then start the world and player services.
game:GetService("Players").CharacterAutoLoads = false
local CityBuilder = require(script.Parent:WaitForChild("CityBuilder"))
local PlayerService = require(script.Parent:WaitForChild("PlayerService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))

if not workspace:FindFirstChild("City") then
	CityBuilder.build()
end
WorldService.start(PlayerService)
PlayerService.start()
print("[PigeonBreakout] server ready")
