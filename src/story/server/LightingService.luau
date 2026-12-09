--!strict
-- Story: the mood of the island of this stage.
-- (Until teleporting from the lobby exists, the stage comes from Config/Studio.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local ThemeLighting = require(ReplicatedStorage.Shared.ThemeLighting)

local LightingService = {}

function LightingService:Start()
	workspace:WaitForChild("Map")
	local stage = StoryStages.list[Studio.storyStage] or StoryStages.list[1]
	ThemeLighting.apply(stage.theme)
end

return LightingService
