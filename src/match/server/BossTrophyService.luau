--!strict
-- Remembers every boss that dies for all players in the server: a statue in the Trofeeënhal.

local Players = game:GetService("Players")

local DataService = require(script.Parent.Parent.Common.DataService)
local EnemyService = require(script.Parent.EnemyService)

local BOSS_ROLE_ID = "Boss"

local BossTrophyService = {}

function BossTrophyService:Start()
	EnemyService.Killed.Event:Connect(function(_model: Model, roleId: string)
		if roleId ~= BOSS_ROLE_ID then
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
