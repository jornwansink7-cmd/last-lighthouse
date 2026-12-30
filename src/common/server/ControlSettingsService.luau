--!strict
-- Saves how a player likes to play: whether the weapon fires by itself on a touch screen
-- (match/client/TouchController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local ControlSettingsService = {}

function ControlSettingsService:Start()
	Remotes.get("SetAutoFire").OnServerEvent:Connect(function(player: Player, on: any)
		if typeof(on) == "boolean" then
			DataService.setAutoFire(player, on)
		end
	end)
end

return ControlSettingsService
