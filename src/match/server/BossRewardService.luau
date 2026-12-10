--!strict
-- Boss rewards: when a boss dies, every player in the server gets one random attachment
-- (Config/Attachments). The rarity follows the match difficulty (the DifficultyId attribute;
-- without one, e.g. in Story, Attachments.storyDifficulty). With a full inventory it is
-- dismantled for coins at once. The player's MatchAttachment attribute tells the HUD what
-- dropped; the match service clears it when a new match starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local DataService = require(script.Parent.Parent.Common.DataService)
local EnemyService = require(script.Parent.EnemyService)

local BOSS_ROLE_ID = "Boss"

local BossRewardService = {}

local random = Random.new()

local function difficultyId(): string
	local id = ReplicatedStorage:GetAttribute(GameState.Attributes.DifficultyId)
	return if typeof(id) == "string" and Attachments.chances[id] then id else Attachments.storyDifficulty
end

local function reward(player: Player)
	local rolled = AttachmentUtil.roll(difficultyId(), random)
	local stored, scrapCoins = DataService.grantAttachment(player, rolled)
	local result: AttachmentUtil.Reward = { attachment = stored or rolled, scrapCoins = scrapCoins }
	player:SetAttribute(GameState.PlayerAttributes.MatchAttachment, AttachmentUtil.encodeReward(result))
end

function BossRewardService:Start()
	EnemyService.Killed.Event:Connect(function(_model: Model, roleId: string)
		if roleId ~= BOSS_ROLE_ID then
			return
		end
		local bossName = EnemyService.getName(BOSS_ROLE_ID)
		for _, player in Players:GetPlayers() do
			if DataService.isLoaded(player) then
				reward(player)
				DataService.markBossDefeated(player, bossName) -- a statue in the Trofeeënhal
			end
		end
	end)
end

return BossRewardService
