--!strict
-- The storm of story stage 12 (Config/StoryStages `storm = true`) and the Defense Wolkeneiland
-- (Config/DefenseLocations `storm = true`): every storm.interval seconds the
-- lightning strikes and all lights in Map.Lanterns and Map.Boat go out for storm.outage seconds.
-- While they are out ReplicatedStorage attribute StormOutage is true: clients show the flash and
-- switch on the flashlight (match/client/StormController, FlashlightController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local States = GameState.MatchStates

local LIGHT_FOLDERS = { "Lanterns", "Boat" }
local GLOW_NAMES = { LanternGlow = true, Lantern = true } -- neon parts that look lit

local StormService = {}

local function currentLocation(): DefenseLocations.LocationConfig?
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	return if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
end

local function stormy(): boolean
	local stage = ReplicatedStorage:GetAttribute(Attr.StoryStage)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	local location = currentLocation()
	return (config ~= nil and config.storm == true) or (location ~= nil and location.storm == true)
end

-- Story shows its own text at the top; Defense uses a small message.
local function announce(text: string)
	if currentLocation() then
		for _, player in Players:GetPlayers() do
			Remotes.get("Toast"):FireClient(player, text, GameState.AnnouncementKinds.Bad)
		end
	else
		Remotes.get("StoryText"):FireAllClients(text)
	end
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

-- The lights of the map out, with flashlights on for everyone, or back on (also match/server/BossRage).
function StormService.setOutage(out: boolean)
	ReplicatedStorage:SetAttribute(Attr.StormOutage, out)
	setLights(not out)
end

local function strike()
	local settings = StoryStages.storm
	announce(settings.text)
	StormService.setOutage(true)
	task.wait(settings.outage)
	StormService.setOutage(false)
end

function StormService:Start()
	ReplicatedStorage:SetAttribute(Attr.StormOutage, false)
	task.spawn(function()
		while true do
			task.wait(StoryStages.storm.interval)
			if stormy() and ReplicatedStorage:GetAttribute(Attr.MatchState) == States.Playing then
				strike()
			end
		end
	end)
end

return StormService
