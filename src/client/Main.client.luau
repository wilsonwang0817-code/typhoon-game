-- Client entry point.
local LocalizationService = game:GetService("LocalizationService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
Config.SetLang(LocalizationService.RobloxLocaleId)
-- a language picked in the game (saved with your data) wins over the Roblox account language
do
	local player = game:GetService("Players").LocalPlayer
	local t0 = os.clock()
	while player:GetAttribute("Lang") == nil and os.clock() - t0 < 4 do
		task.wait(0.1)
	end
	local saved = player:GetAttribute("Lang")
	if typeof(saved) == "string" and saved ~= "" then
		Config.SetLang(saved)
	end
end

local Flight = require(script.Parent:WaitForChild("Flight"))
local Visuals = require(script.Parent:WaitForChild("Visuals"))
local Interact = require(script.Parent:WaitForChild("Interact"))
local HUD = require(script.Parent:WaitForChild("HUD"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Events = require(script.Parent:WaitForChild("Events"))

Flight.say = Visuals.say
Flight.puff = Visuals.puff
Flight.onInteract = Interact.fire
Flight.onInteractUp = Interact.release
Flight.audio = Audio
Visuals.audio = Audio
Audio.start()
Events.start(Audio)
Interact.start()
Visuals.start(Flight)
HUD.start(Flight, Interact, Audio)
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
