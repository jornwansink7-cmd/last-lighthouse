--!strict
-- Counts what players do in a match for their daily assignments (Config/Quests) and tells them when
-- they get further. Kills and bosses are counted here; the match services report the rest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.Parent.Common.DataService)
local EnemyService = require(script.Parent.EnemyService)

local QuestProgressService = {}

-- `amount` more of this event for one player.
function QuestProgressService.count(player: Player, event: Quests.Event, amount: number)
	if amount <= 0 or player.Parent ~= Players then
		return
	end
	for _, step in DataService.countQuests(player, event, amount) do
		local text = if step.done
			then `Opdracht klaar: {step.text}! Haal je Schroot op bij het prikbord.`
			else `Opdracht: {step.text} ({step.progress}/{step.goal})`
		Remotes.get("Toast"):FireClient(player, text, if step.done then GameState.AnnouncementKinds.Good else GameState.AnnouncementKinds.Info)
	end
end

-- Once for everyone in the server.
function QuestProgressService.countAll(event: Quests.Event)
	for _, player in Players:GetPlayers() do
		QuestProgressService.count(player, event, 1)
	end
end

function QuestProgressService:Start()
	EnemyService.Killed.Event:Connect(function(_model: Model, roleId: string, killer: Player?)
		if killer then
			QuestProgressService.count(killer, "Kill", 1)
		end
		if roleId == "Boss" then
			QuestProgressService.countAll("Boss")
		end
	end)
end

return QuestProgressService
