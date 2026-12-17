--!strict
-- Schrootexpeditie: the mood of the area. Follows the ExpeditionArea attribute that
-- ExpeditionMatchService sets (from the teleport data, or Config/Studio in Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ThemeLighting = require(ReplicatedStorage.Shared.ThemeLighting)

local AREA_ATTRIBUTE = GameState.Attributes.ExpeditionArea

local LightingService = {}

local function applyArea()
	local areaId = ReplicatedStorage:GetAttribute(AREA_ATTRIBUTE)
	local index = if typeof(areaId) == "string" then Expeditions.index(areaId) else nil
	ThemeLighting.apply(Expeditions.list[index or 1].theme)
end

function LightingService:Start()
	applyArea()
	ReplicatedStorage:GetAttributeChangedSignal(AREA_ATTRIBUTE):Connect(applyArea)
	-- A new map (restart) brings new lanterns to colour.
	workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Map" then
			applyArea()
		end
	end)
end

return LightingService
