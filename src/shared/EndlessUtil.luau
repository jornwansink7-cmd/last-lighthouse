--!strict
-- Rules of the endless mode (Config/Endless), shared by the server and the menus.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Endless = require(ReplicatedStorage.Shared.Config.Endless)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)

export type Best = { [string]: number } -- location id -> most waves beaten
export type Entry = { name: string, wave: number }
export type Ranking = { [string]: { Entry } } -- location id -> the best players

local EndlessUtil = {}

-- Wave `index` of a location, also past its last one: the same waves again with more enemies.
function EndlessUtil.wave(locationId: string, index: number): Waves.WaveConfig
	local list = Waves.forLocation(locationId)
	local config = list[(index - 1) % #list + 1]
	local round = (index - 1) // #list
	if round == 0 then
		return config
	end
	local total = 0
	for _, count in config.enemies do
		total += count
	end
	local factor = math.min(1 + Endless.extraEnemies * round, Endless.maxEnemies / total)
	local enemies: { [string]: number } = {}
	for roleId, count in config.enemies do
		enemies[roleId] = math.floor(count * factor + 0.5)
	end
	return { boss = config.boss, enemies = enemies }
end

-- How much stronger the enemies of wave `index` are than those of the first round.
function EndlessUtil.scaling(locationId: string, index: number): Difficulty.Scaling
	local steps = math.max(0, index - #Waves.forLocation(locationId))
	return {
		health = (1 + Endless.healthPerWave) ^ steps,
		damage = (1 + Endless.damagePerWave) ^ steps,
		coins = (1 + Endless.coinsPerWave) ^ steps,
	}
end

-- The difficulty whose chances the attachment after `waves` beaten waves has; nil = none now.
function EndlessUtil.attachmentChances(waves: number): string?
	if waves <= 0 or waves % Endless.attachmentEvery ~= 0 then
		return nil
	end
	local list = Endless.attachmentChances
	return list[math.min(waves // Endless.attachmentEvery, #list)]
end

function EndlessUtil.cleanBest(value: any): Best
	local result: Best = {}
	if typeof(value) == "table" then
		for id, wave in value do
			if DefenseLocations.byId[id] and typeof(wave) == "number" and wave >= 1 then
				result[id] = math.floor(wave)
			end
		end
	end
	return result
end

function EndlessUtil.encode(value: Best | Ranking): string
	return HttpService:JSONEncode(value)
end

local function decode(text: any): any
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	local ok, result = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return if ok and typeof(result) == "table" then result else {}
end

function EndlessUtil.decodeBest(text: any): Best
	return decode(text)
end

function EndlessUtil.decodeRanking(text: any): Ranking
	return decode(text)
end

return EndlessUtil
