--!strict
-- Story: the mood of the island of this stage. Follows the StoryStage attribute that
-- StoryMatchService sets (from the teleport data, or Config/Studio in Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ThemeLighting = require(ReplicatedStorage.Shared.ThemeLighting)

local STAGE_ATTRIBUTE = GameState.Attributes.StoryStage

local LightingService = {}

local function applyStage()
	local stage = ReplicatedStorage:GetAttribute(STAGE_ATTRIBUTE)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	ThemeLighting.apply((config or StoryStages.list[1]).theme)
end

function LightingService:Start()
	applyStage()
	ReplicatedStorage:GetAttributeChangedSignal(STAGE_ATTRIBUTE):Connect(applyStage)
	-- A new map (restart, other stage) brings new lanterns to colour.
	workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Map" then
			applyStage()
		end
	end)
end

return LightingService
