--!strict
-- Defense: the mood of the location that is being defended (DefenseMatchService sets the
-- LocationId attribute; it can change once the first player's teleport data has been read).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ThemeLighting = require(ReplicatedStorage.Shared.ThemeLighting)

local LOCATION_ATTRIBUTE = GameState.Attributes.LocationId

local LightingService = {}

local function applyLocation()
	local locationId = ReplicatedStorage:GetAttribute(LOCATION_ATTRIBUTE)
	local location = (if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil)
		or DefenseLocations.list[1]
	ThemeLighting.apply(location.theme)
end

function LightingService:Start()
	workspace:WaitForChild("Map")
	applyLocation()
	ReplicatedStorage:GetAttributeChangedSignal(LOCATION_ATTRIBUTE):Connect(applyLocation)
end

return LightingService
