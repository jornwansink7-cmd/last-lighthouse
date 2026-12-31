--!strict
-- Coins that do not come from enemies (lucky wheel, the treasure in Story; not dismantling an attachment, that has fixed prices)
-- grow along with what an enemy gives, so they stay worth it. Amounts in Config are for a new player;
-- `factor` says how much more a kill gives at the furthest place this player has won. The lucky wheel
-- counts in won matches instead: `win`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local GameState = require(ReplicatedStorage.Shared.GameState)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)

local CoinUtil = {}

-- From the saved progress: levels won in Defense and the highest story stage cleared (on Normal).
function CoinUtil.factor(levels: DefenseProgress.Levels, storyCleared: number): number
	local best = 1
	for _, location in DefenseLocations.list do
		local won = DefenseProgress.levelsWon(levels, location.id, Difficulty.default)
		if won > 0 then
			best = math.max(best, DefenseLocations.scaling(location.id, won).coins)
		end
	end
	if storyCleared > 0 then
		best = math.max(best, StoryStages.scaling(math.min(storyCleared, #StoryStages.list), Difficulty.default).coins)
	end
	return best
end

-- What winning a level in Defense gives on Normal: every enemy, the boss and the bonus for winning.
function CoinUtil.levelCoins(locationId: string, level: number): number
	local coins = 0
	for _, wave in Waves.forLevel(locationId, level) do
		for roleId, count in wave.enemies do
			coins += Enemies.roles[roleId].coins * count
		end
		if wave.boss then
			coins += Enemies.roles.Boss.coins * DefenseLevels.list[level].bossScale
		end
	end
	return coins * DefenseLocations.scaling(locationId, level).coins * (1 + DefenseLevels.list[level].winBonus)
end

-- What a win gives at the furthest place the player has won. A story stage counts as the first level
-- at that strength (Story itself gives fewer coins: its reward is the chest).
function CoinUtil.win(levels: DefenseProgress.Levels, storyCleared: number): number
	local first = CoinUtil.levelCoins(DefenseLocations.list[1].id, 1)
	local best = first * CoinUtil.factor({}, storyCleared)
	for _, location in DefenseLocations.list do
		local won = DefenseProgress.levelsWon(levels, location.id, Difficulty.default)
		if won > 0 then
			best = math.max(best, CoinUtil.levelCoins(location.id, won))
		end
	end
	return best
end

-- The same two from a player's attributes (client and server).
local function progress(player: Player): (DefenseProgress.Levels, number)
	local cleared = player:GetAttribute(GameState.PlayerAttributes.StoryStageCleared)
	return DefenseProgress.decode(player:GetAttribute(GameState.PlayerAttributes.DefenseLevels)),
		if typeof(cleared) == "number" then cleared else 0
end

function CoinUtil.factorOf(player: Player): number
	return CoinUtil.factor(progress(player))
end

function CoinUtil.winOf(player: Player): number
	return CoinUtil.win(progress(player))
end

-- An amount from Config times the factor, rounded to two digits (230, 1.900, 460K).
function CoinUtil.scaled(amount: number, factor: number): number
	local value = amount * factor
	if value < 100 then
		return math.floor(value + 0.5)
	end
	local step = 10 ^ (math.floor(math.log10(value)) - 1)
	return math.floor(value / step + 0.5) * step
end

return CoinUtil
