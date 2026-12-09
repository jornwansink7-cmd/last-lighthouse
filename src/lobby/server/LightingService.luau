--!strict
-- Lobby: night mood of your own island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local ThemeLighting = require(ReplicatedStorage.Shared.ThemeLighting)

local LightingService = {}

function LightingService:Start()
	workspace:WaitForChild("Lobby")
	ThemeLighting.apply(Lobby.theme)
end

return LightingService
