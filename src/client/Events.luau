-- Client side of server events: typhoon rain, lightning and grey skies; golden-hour glow.
-- Lighting changes here are local to this player and are restored when the event ends.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Events = {}
local camera = workspace.CurrentCamera
local Audio: any

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "EventGrade"
cc.Parent = Lighting

local rainPart = Instance.new("Part")
rainPart.Name = "RainEmitter"
rainPart.Anchored = true
rainPart.CanCollide = false
rainPart.CanQuery = false
rainPart.CanTouch = false
rainPart.Transparency = 1
rainPart.Size = Vector3.new(160, 1, 160)
local rain = Instance.new("ParticleEmitter")
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Rate = 0
rain.Lifetime = NumberRange.new(1.1, 1.4)
rain.Speed = NumberRange.new(150, 170)
rain.Size = NumberSequence.new(0.35)
rain.Squash = NumberSequence.new(3.5)
rain.Transparency = NumberSequence.new(0.45)
rain.Color = ColorSequence.new(Color3.fromRGB(190, 215, 240))
rain.LightEmission = 0.1
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Parent = rainPart

local original: { [string]: any } = {}
local function remember()
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	original.Brightness = Lighting.Brightness
	original.OutdoorAmbient = Lighting.OutdoorAmbient
	if atm then
		original.Density = atm.Density
		original.Haze = atm.Haze
		original.AtmColor = atm.Color
	end
end

local function tweenLighting(props: { [string]: any }, atmProps: { [string]: any }?, ccProps: { [string]: any })
	local info = TweenInfo.new(3, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, info, props):Play()
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm and atmProps then
		TweenService:Create(atm, info, atmProps):Play()
	end
	TweenService:Create(cc, info, ccProps):Play()
end

local current = ""
local nextThunder = 0

local function apply(key: string)
	if key == current then
		return
	end
	current = key
	if key == "typhoon" then
		rainPart.Parent = camera
		rain.Rate = 900
		tweenLighting(
			{ Brightness = 1.1, OutdoorAmbient = Color3.fromRGB(110, 118, 130) },
			{ Density = 0.55, Haze = 3, Color = Color3.fromRGB(150, 160, 172) },
			{ Saturation = -0.25, Brightness = -0.05, TintColor = Color3.fromRGB(220, 230, 240) }
		)
		Audio.loop("rain", true)
		nextThunder = os.clock() + 3
	elseif key == "golden" then
		tweenLighting({ Brightness = original.Brightness }, nil, { Saturation = 0.2, Brightness = 0.04, TintColor = Color3.fromRGB(255, 226, 170) })
	else
		rain.Rate = 0
		rainPart.Parent = nil
		Audio.loop("rain", false)
		tweenLighting(
			{ Brightness = original.Brightness, OutdoorAmbient = original.OutdoorAmbient },
			if original.Density then { Density = original.Density, Haze = original.Haze, Color = original.AtmColor } else nil,
			{ Saturation = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }
		)
	end
	if key ~= "" then
		Audio.play("alarm", nil, 1)
		task.delay(0.18, Audio.play, "alarm", nil, 1.25)
	end
end

function Events.start(audio: any)
	Audio = audio
	remember()
	local function refresh()
		local e = workspace:GetAttribute("Event")
		apply(if typeof(e) == "string" then e else "")
	end
	workspace:GetAttributeChangedSignal("Event"):Connect(refresh)
	refresh()
	RunService.RenderStepped:Connect(function()
		if current == "typhoon" then
			rainPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
			if os.clock() > nextThunder then
				nextThunder = os.clock() + 7 + math.random() * 8
				cc.Brightness = 0.45
				task.delay(0.08, function()
					cc.Brightness = -0.05
				end)
				task.delay(0.16, function()
					cc.Brightness = 0.3
				end)
				task.delay(0.25, function()
					cc.Brightness = -0.05
				end)
				task.delay(0.6 + math.random(), Audio.play, "thunder", nil, 1)
			end
		end
	end)
end

return Events
