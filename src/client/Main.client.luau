-- Client entry point.
local LocalizationService = game:GetService("LocalizationService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
Config.SetLang(LocalizationService.RobloxLocaleId)

local Flight = require(script.Parent:WaitForChild("Flight"))
local Visuals = require(script.Parent:WaitForChild("Visuals"))
local Interact = require(script.Parent:WaitForChild("Interact"))
local HUD = require(script.Parent:WaitForChild("HUD"))

Flight.say = Visuals.say
Flight.puff = Visuals.puff
Flight.onInteract = Interact.fire
Interact.start()
Visuals.start(Flight)
HUD.start(Flight, Interact)
Flight.start()

-- The pigeon is a custom character, so the default reset button would break it.
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)
