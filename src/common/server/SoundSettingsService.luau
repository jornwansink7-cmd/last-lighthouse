--!strict
-- Saves the volumes a player chooses in the sound menu (common/client/SoundMenuController), so
-- they are the same in the lobby, Defense and Story.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local SoundSettingsService = {}

function SoundSettingsService:Start()
	Remotes.get("SetVolume").OnServerEvent:Connect(function(player: Player, group: any, volume: any)
		if typeof(group) ~= "string" or not table.find(Sounds.groups, group) then
			return
		end
		if typeof(volume) ~= "number" or volume ~= volume then -- also refuses NaN
			return
		end
		DataService.setVolume(player, group, volume)
	end)
end

return SoundSettingsService
