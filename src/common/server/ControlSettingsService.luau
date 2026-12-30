--!strict
-- Saves how a player likes to play: whether the weapon fires by itself on a touch screen
-- (match/client/TouchController) and how much the game draws per kind of device
-- (common/client/GraphicsController). Also remembers that they saw the opening film.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Graphics = require(ReplicatedStorage.Shared.Config.Graphics)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local ControlSettingsService = {}

function ControlSettingsService:Start()
	Remotes.get("SetAutoFire").OnServerEvent:Connect(function(player: Player, on: any)
		if typeof(on) == "boolean" then
			DataService.setAutoFire(player, on)
		end
	end)
	Remotes.get("IntroDone").OnServerEvent:Connect(function(player: Player)
		DataService.setIntroSeen(player)
	end)
	Remotes.get("SetGraphics").OnServerEvent:Connect(function(player: Player, device: any, mode: any)
		if table.find(DataService.DEVICES, device) and table.find(Graphics.modes, mode) then
			DataService.setGraphics(player, device, mode)
		end
	end)
end

return ControlSettingsService
