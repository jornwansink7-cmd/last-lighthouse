--!strict
-- Lets every client hear a sound at a place in the world (an enemy attacking, the bell...).
-- `name` is a key of Config/Sounds.effects; the clients decide what is too far or too much
-- (shared/SoundPlayer).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local WorldSound = {}

function WorldSound.play(name: string, position: Vector3, pitch: number?)
	assert(Sounds.effects[name], `Unknown sound "{name}": add it to Config/Sounds.luau`)
	Remotes.get("WorldSound"):FireAllClients(name, position, pitch)
end

return WorldSound
