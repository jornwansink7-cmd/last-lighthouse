--!strict
-- Defense: the mood of the location that is being defended.
-- (Until teleporting from the lobby exists, the location comes from Config/Studio.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local ThemeLighting = require(ReplicatedStorage.Shared.ThemeLighting)

local LightingService = {}

function LightingService:Start()
	workspace:WaitForChild("Map")
	local location = DefenseLocations.byId[Studio.defenseLocation] or DefenseLocations.list[1]
	ThemeLighting.apply(location.theme)
end

return LightingService
