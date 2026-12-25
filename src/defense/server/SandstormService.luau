--!strict
-- The sandstorm of locations with `sandstorm = true` (Config/DefenseLocations, the
-- Woestijnvuurtoren): during a match the air fills with dust every now and then, so everyone can
-- only see nearby. Lighting replicates, so all players see the same storm. Between storms the
-- Atmosphere goes back to the location's theme (Config/Themes).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Themes = require(ReplicatedStorage.Shared.Config.Themes)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local CHECK_INTERVAL = 1 -- seconds

local SandstormService = {}

local function currentLocation(): DefenseLocations.LocationConfig?
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	return if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
end

local function playing(): boolean
	return ReplicatedStorage:GetAttribute(Attr.MatchState) == GameState.MatchStates.Playing
end

local function raging(): boolean
	return ReplicatedStorage:GetAttribute(Attr.BossRaging) == true
end

local function fadeTo(density: number, haze: number, color: Color3)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		local info = TweenInfo.new(DefenseLocations.sandstorm.fadeTime, Enum.EasingStyle.Sine)
		TweenService:Create(atmosphere, info, { Density = density, Haze = haze, Color = color }):Play()
	end
end

-- Waits `seconds`, but stops early when the match is no longer being played.
local function waitWhilePlaying(seconds: number): boolean
	local endsAt = os.clock() + seconds
	while os.clock() < endsAt do
		if not playing() then
			return false
		end
		task.wait(math.min(CHECK_INTERVAL, seconds))
	end
	return playing()
end

local function storm(location: DefenseLocations.LocationConfig)
	local settings = DefenseLocations.sandstorm
	for _, player in Players:GetPlayers() do
		Remotes.get("Toast"):FireClient(player, settings.text, GameState.AnnouncementKinds.Bad)
	end
	fadeTo(settings.density, settings.haze, settings.color)
	waitWhilePlaying(settings.duration)
	if raging() then
		return -- the furious boss keeps the storm going (match/server/BossRage)
	end
	local calm = Themes[location.theme].atmosphere
	fadeTo(calm.density, calm.haze, calm.color)
end

function SandstormService:Start()
	while true do
		local location = currentLocation()
		if location and location.sandstorm and playing() then
			if waitWhilePlaying(DefenseLocations.sandstorm.interval) and not raging() then
				storm(location)
			end
		else
			task.wait(CHECK_INTERVAL)
		end
	end
end

return SandstormService
