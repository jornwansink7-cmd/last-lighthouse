--!strict
-- Dark stages (Config/StoryStages `dark = true`: the mine tunnels of stage 6, the mist of stage 14)
-- and storm outages (stage 12 and Wolkeneiland, attribute StormOutage), and dark Defense locations
-- (Config/DefenseLocations `dark = true`): a flashlight on the weapon that lights up
-- where you look. Only on this client: everyone has their own light.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.Attributes

local LIGHT_OFFSET = CFrame.new(0.8, -0.6, -1) -- from the camera: roughly where the weapon is

local FlashlightController = {}

local holder: Part? = nil
local connection: RBXScriptConnection? = nil

local function turnOff()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if holder then
		holder:Destroy()
		holder = nil
	end
end

local function turnOn(brightness: number)
	if holder then
		(holder:FindFirstChildOfClass("SpotLight") :: SpotLight).Brightness = brightness
		return
	end
	local settings = StoryStages.flashlight
	local part = Instance.new("Part")
	part.Name = "Flashlight"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range = settings.range
	light.Angle = settings.angle
	light.Brightness = brightness
	light.Color = settings.color
	light.Shadows = true
	light.Parent = part
	part.Parent = workspace.CurrentCamera
	holder = part
	connection = RunService.RenderStepped:Connect(function()
		part.CFrame = workspace.CurrentCamera.CFrame * LIGHT_OFFSET
	end)
end

local function refresh()
	local stage = ReplicatedStorage:GetAttribute(Attr.StoryStage)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	local stormOut = ReplicatedStorage:GetAttribute(Attr.StormOutage) == true -- only set where it storms
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	local location = if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
	local dark = (config ~= nil and config.dark == true) or (location ~= nil and location.dark == true)
		or ReplicatedStorage:GetAttribute(Attr.SearchLight) == true -- a step with marks seen only in the beam
		or ReplicatedStorage:GetAttribute(Attr.BossDark) == true
	if dark or stormOut then
		local bossId = ReplicatedStorage:GetAttribute(Attr.BossId)
		local bossHere = (ReplicatedStorage:GetAttribute(Attr.BossName) or "") ~= ""
		local boss = if bossHere and typeof(bossId) == "string" then Bosses.list[bossId] else nil
		turnOn((boss and boss.flashlightBrightness) or (location and location.flashlightBrightness) or StoryStages.flashlight.brightness)
	else
		turnOff()
	end
end

function FlashlightController:Start()
	ReplicatedStorage:GetAttributeChangedSignal(Attr.StoryStage):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.StormOutage):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.SearchLight):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.BossDark):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.LocationId):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.BossName):Connect(refresh)
	Players.LocalPlayer.CharacterAdded:Connect(refresh)
	refresh()
end

return FlashlightController
