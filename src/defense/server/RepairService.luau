--!strict
-- Defense: the shop product RepairLighthouse (Config/Shop) gives the lighthouse a part of its health
-- back, once per match for the whole group. Not in endless mode, which has a ranking.
-- The button and panel are defense/client/RepairController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopService = require(script.Parent.Common.ShopService)
local DefenseMatchService = require(script.Parent.DefenseMatchService)

local Attr = GameState.Attributes
local States = GameState.MatchStates

local ITEM_ID = "RepairLighthouse"

local RepairService = {}

local function canRepair(_player: Player): boolean
	local health = ReplicatedStorage:GetAttribute(Attr.LighthouseHealth)
	local maxHealth = ReplicatedStorage:GetAttribute(Attr.LighthouseMaxHealth)
	return ReplicatedStorage:GetAttribute(Attr.MatchState) == States.Playing
		and ReplicatedStorage:GetAttribute(Attr.DifficultyId) ~= Difficulty.endless
		and ReplicatedStorage:GetAttribute(Attr.RepairUsed) ~= true
		and typeof(health) == "number"
		and typeof(maxHealth) == "number"
		and health > 0
		and health < maxHealth
end

local function repair(player: Player)
	ReplicatedStorage:SetAttribute(Attr.RepairUsed, true)
	DefenseMatchService.repairLighthouse(Shop.repair.fraction)
	for _, other in Players:GetPlayers() do
		Remotes.get("Toast"):FireClient(other, `{player.DisplayName} heeft de vuurtoren hersteld!`, GameState.AnnouncementKinds.Good)
	end
end

function RepairService:Init()
	ReplicatedStorage:SetAttribute(Attr.RepairUsed, false)
	ShopService.register(ITEM_ID, { canUse = canRepair, use = repair })
	-- Playing again starts with Waiting.
	ReplicatedStorage:GetAttributeChangedSignal(Attr.MatchState):Connect(function()
		if ReplicatedStorage:GetAttribute(Attr.MatchState) == States.Waiting then
			ReplicatedStorage:SetAttribute(Attr.RepairUsed, false)
		end
	end)
end

return RepairService
