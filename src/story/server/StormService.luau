--!strict
-- The storm of stage 12 (Config/StoryStages `storm = true`): every storm.interval seconds the
-- lightning strikes and all lights in Map.Lanterns and Map.Boat go out for storm.outage seconds.
-- While they are out ReplicatedStorage attribute StormOutage is true: clients show the flash and
-- switch on the flashlight (story/client/StormController, FlashlightController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local States = GameState.MatchStates

local LIGHT_FOLDERS = { "Lanterns", "Boat" }
local GLOW_NAMES = { LanternGlow = true, Lantern = true } -- neon parts that look lit

local StormService = {}

local function stormStage(): boolean
	local stage = ReplicatedStorage:GetAttribute(Attr.StoryStage)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	return config ~= nil and config.storm == true
end

-- Switches the lights of the current map off or on.
local function setLights(on: boolean)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, folderName in LIGHT_FOLDERS do
		local folder = map:FindFirstChild(folderName)
		if folder then
			for _, item in folder:GetDescendants() do
				if item:IsA("Light") then
					item.Enabled = on
				elseif item:IsA("BasePart") and GLOW_NAMES[item.Name] then
					item.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				end
			end
		end
	end
end

local function strike()
	local settings = StoryStages.storm
	Remotes.get("StoryText"):FireAllClients(settings.text)
	ReplicatedStorage:SetAttribute(Attr.StormOutage, true)
	setLights(false)
	task.wait(settings.outage)
	setLights(true)
	ReplicatedStorage:SetAttribute(Attr.StormOutage, false)
end

function StormService:Start()
	ReplicatedStorage:SetAttribute(Attr.StormOutage, false)
	task.spawn(function()
		while true do
			task.wait(StoryStages.storm.interval)
			if stormStage() and ReplicatedStorage:GetAttribute(Attr.MatchState) == States.Playing then
				strike()
			end
		end
	end)
end

return StormService
