--!strict
-- Potions from the island (Config/Potions) in a match. The match services call `start` when a match
-- begins: everyone's potion then loses one match and works until `finish`. Who joins later drinks when
-- their data has loaded. The attribute MatchPotion says what works right now.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.Parent.Common.DataService)

local PlayerAttr = GameState.PlayerAttributes

local TOP_DIFFICULTY = Difficulty.order[#Difficulty.order]

local PotionService = {}

local random = Random.new()
local running = false
local active: { [Player]: string } = {} -- everyone who started this match; "" = without a potion

local function drink(player: Player)
	if not running or active[player] or player.Parent ~= Players or not DataService.isLoaded(player) then
		return
	end
	active[player] = "" -- first: usePotion fires Changed, which comes back here
	local kind, left = DataService.usePotion(player)
	active[player] = kind
	player:SetAttribute(PlayerAttr.PotionCoins, 0)
	player:SetAttribute(PlayerAttr.MatchPotion, kind)
	if kind ~= "" then
		local rest = if left > 0 then `nog {PotionUtil.matchesText(left)} hierna` else "dit is het laatste potje"
		Remotes.get("Toast"):FireClient(player, `{Potions.kinds[kind].displayName} werkt ({rest})`, GameState.AnnouncementKinds.Good)
	end
end

-- A match begins. Calling it again during the same match changes nothing.
function PotionService.start()
	running = true
	for _, player in Players:GetPlayers() do
		drink(player)
	end
end

-- The match is over and the rewards are given.
function PotionService.finish()
	running = false
	table.clear(active)
	for _, player in Players:GetPlayers() do
		player:SetAttribute(PlayerAttr.MatchPotion, "")
	end
end

local function has(player: Player, kind: Potions.Kind): boolean
	return active[player] == kind
end

-- `coins` for this player, with their potion; what it adds goes to the attribute PotionCoins.
function PotionService.coins(player: Player, coins: number): number
	if not has(player, "Coins") then
		return coins
	end
	local extra = math.floor(coins * Potions.coinBonus + 0.5)
	local before = player:GetAttribute(PlayerAttr.PotionCoins)
	player:SetAttribute(PlayerAttr.PotionCoins, (if typeof(before) == "number" then before else 0) + extra)
	return coins + extra
end

function PotionService.scrap(player: Player, scrap: number): number
	return if has(player, "Scrap") then math.floor(scrap * (1 + Potions.scrapBonus) + 0.5) else scrap
end

function PotionService.damageFactor(player: Player): number
	return if has(player, "Strength") then 1 + Potions.damageBonus else 1
end

function PotionService.healthFactor(player: Player): number
	return if has(player, "Health") then 1 + Potions.healthBonus else 1
end

-- Times the luck of the level when an attachment is drawn.
function PotionService.luck(player: Player): number
	return if has(player, "Luck") then Potions.luck else 1
end

-- Story: the chest this player gets for winning on `difficultyId` (its difficulty, and how many).
function PotionService.chest(player: Player, difficultyId: string, count: number): (string, number)
	if not has(player, "Luck") then
		return difficultyId, count
	end
	if difficultyId == TOP_DIFFICULTY then
		return difficultyId, count + (if random:NextNumber() < Potions.extraChest then 1 else 0)
	end
	return Difficulty.order[(table.find(Difficulty.order, difficultyId) or 1) + 1], count
end

function PotionService:Init()
	DataService.Changed.Event:Connect(drink)
	Players.PlayerRemoving:Connect(function(player: Player)
		active[player] = nil
	end)
end

return PotionService
