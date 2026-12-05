-- Plays sounds defined in Config.Sounds (2D or at a world position) and manages looping beds.
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Audio = {}
local camera = workspace.CurrentCamera
local loops: { [string]: Sound } = {}
local lastAt: { [string]: number } = {}

local function make(name: string): Sound?
	local def = Config.Sounds[name]
	if not def or def.id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Volume = def.vol
	s.PlaybackSpeed = def.pitch
	s.Looped = def.loop == true
	return s
end

-- Play once. pos = world position for 3D sound; pitchMul tweaks the pitch; throttle = min seconds between plays.
function Audio.play(name: string, pos: Vector3?, pitchMul: number?, throttle: number?)
	local t = os.clock()
	if throttle and lastAt[name] and t - lastAt[name] < throttle then
		return
	end
	lastAt[name] = t
	if pos and (pos - camera.CFrame.Position).Magnitude > 180 then
		return
	end
	local s = make(name)
	if not s then
		return
	end
	s.PlaybackSpeed *= (pitchMul or 1) * (0.94 + math.random() * 0.12)
	if pos then
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.2
		anchor.Position = pos
		anchor.Parent = camera
		s.RollOffMinDistance = 12
		s.RollOffMaxDistance = 180
		s.Parent = anchor
		s:Play()
		Debris:AddItem(anchor, 4)
	else
		s.Parent = SoundService
		s:Play()
		Debris:AddItem(s, 4)
	end
end

-- Turn a looping sound on or off (2D).
function Audio.loop(name: string, on: boolean, speed: number?)
	local s = loops[name]
	if on then
		if not s then
			local made = make(name)
			if not made then
				return
			end
			made.Looped = true
			made.Parent = SoundService
			made:Play()
			loops[name] = made
			s = made
		end
		if speed and s then
			local def = Config.Sounds[name]
			s.PlaybackSpeed = def.pitch * speed
		end
	elseif s then
		s:Destroy()
		loops[name] = nil
	end
end

function Audio.start()
	Audio.loop("city", true)
	Audio.loop("music", true)
end

return Audio
