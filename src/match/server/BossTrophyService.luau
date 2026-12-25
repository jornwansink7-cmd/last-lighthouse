--!strict
-- Remembers every boss that dies for all players in the server: a statue in the Trofeeënhal. The small
-- bosses of the Defense levels do not count (attribute BossTrophy).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local DataService = require(script.Parent.Parent.Common.DataService)
local EnemyService = require(script.Parent.EnemyService)

local BOSS_ROLE_ID = "Boss"

local BossTrophyService = {}

function BossTrophyService:Start()
	EnemyService.Killed.Event:Connect(function(_model: Model, roleId: string)
		if roleId ~= BOSS_ROLE_ID or ReplicatedStorage:GetAttribute(GameState.Attributes.BossTrophy) == false then
			return
		end
		local bossName = EnemyService.getName(BOSS_ROLE_ID)
		for _, player in Players:GetPlayers() do
			if DataService.isLoaded(player) then
				DataService.markBossDefeated(player, bossName)
			end
		end
	end)
end

return BossTrophyService
