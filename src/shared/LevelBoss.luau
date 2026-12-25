--!strict
-- Which boss a Defense level ends with: a captain (Config/Captains), the special boss of
-- level 5 (Config/SpecialBosses), or the boss of the location. Used by
-- the match and by the location menu.

local Bosses = require(script.Parent.Config.Bosses)
local Captains = require(script.Parent.Config.Captains)
local DefenseLevels = require(script.Parent.Config.DefenseLevels)
local DefenseLocations = require(script.Parent.Config.DefenseLocations)
local SpecialBosses = require(script.Parent.Config.SpecialBosses)

export type LevelBoss = {
	id: string, -- key in Config/Bosses.list
	name: string,
	scale: number, -- on its health and coins
	rages: boolean, -- gets furious at half its health (Config/BossRage)
	main: boolean, -- the real boss of the location: counts for the trophy hall
}

local LevelBoss = {}

-- `level` nil = endless mode.
function LevelBoss.of(location: DefenseLocations.LocationConfig, level: number?): LevelBoss
	local bossId = location.bossId or Bosses.default
	local config = if level then DefenseLevels.list[level] else nil
	if not level or not config or config.boss == "Main" then
		return { id = bossId, name = location.bossName, scale = if config then config.bossScale else 1, rages = level ~= nil, main = true }
	end
	local captain = if config.boss == "Captain" then Captains.of(location.id, level) else nil
	if captain then
		return { id = captain.id, name = captain.name, scale = config.bossScale, rages = false, main = false }
	end
	local special = if config.boss == "Special" then SpecialBosses.of(location.id) else nil
	if special then
		return { id = special.id, name = special.name, scale = config.bossScale, rages = false, main = false }
	end
	return { id = bossId, name = `Jonge {location.bossName}`, scale = config.bossScale, rages = false, main = false }
end

return LevelBoss
