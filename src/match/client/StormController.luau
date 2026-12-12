--!strict
-- The storm (story stage 12, Defense Wolkeneiland) on this client: a white lightning flash when the server knocks out the
-- lights (ReplicatedStorage attribute StormOutage, match/server/StormService). The flashlight
-- switching on meanwhile is done by FlashlightController.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.Attributes

local FLASH_BRIGHTNESS = 0.9

local StormController = {}

local flash: ColorCorrectionEffect

local function onOutageChanged()
	if ReplicatedStorage:GetAttribute(Attr.StormOutage) ~= true then
		return
	end
	flash.Brightness = FLASH_BRIGHTNESS
	TweenService:Create(flash, TweenInfo.new(StoryStages.storm.flashTime), { Brightness = 0 }):Play()
end

function StormController:Start()
	flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "StormFlash"
	flash.Brightness = 0
	flash.Parent = Lighting
	ReplicatedStorage:GetAttributeChangedSignal(Attr.StormOutage):Connect(onOutageChanged)
end

return StormController
