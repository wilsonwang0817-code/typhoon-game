-- Thin wrapper around the RemoteEvents declared in default.project.json.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Net = {}
Net.Remotes = Remotes

-- Floating world text for everyone ("HEY!", "EWW!", "Coo!").
function Net.say(text: string, pos: Vector3, color: Color3?)
	(Remotes:WaitForChild("Say") :: RemoteEvent):FireAllClients(text, pos, color)
end

-- Toast line for one player; key is a Config string key, args are format args.
function Net.toast(player: Player, key: string, ...: any)
	(Remotes:WaitForChild("Toast") :: RemoteEvent):FireClient(player, key, ...)
end

-- Knock a pigeon around: kind = "car" | "cat" | "splat"; dir is a horizontal push direction.
function Net.hit(player: Player, kind: string, dir: Vector3?)
	(Remotes:WaitForChild("Hit") :: RemoteEvent):FireClient(player, kind, dir)
end

function Net.teleport(player: Player, pos: Vector3)
	(Remotes:WaitForChild("Teleport") :: RemoteEvent):FireClient(player, pos)
end

return Net
