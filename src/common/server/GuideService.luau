--!strict
-- Saves how far a player is with the guide for new players (Config/Guide): the client reports what
-- it showed (remote "GuideEvent"), and the guide is done once shared/GuideUtil has no step left.
-- Finishing opens the lucky wheel, so only this service sets Done.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guide = require(ReplicatedStorage.Shared.Config.Guide)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local GuideService = {}

function GuideService:Start()
	Remotes.get("GuideEvent").OnServerEvent:Connect(function(player: Player, flag: any)
		if typeof(flag) == "string" and Guide.fromClient[flag] then
			DataService.setGuideFlag(player, flag)
		end
	end)

	local function check(player: Player)
		local data = DataService.getData(player)
		if not data or data.Guide[Guide.flags.Done] then
			return
		end
		if not DataService.unfinishedGuideStep(player) then
			DataService.setGuideFlag(player, Guide.flags.Done)
		end
	end
	DataService.Changed.Event:Connect(check)
end

return GuideService
