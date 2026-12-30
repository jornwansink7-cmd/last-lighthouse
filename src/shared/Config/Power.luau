--!strict
-- How strong weapons and enemies are, on one scale: the power level. 0 = a weapon of tier F, 1 = tier E,
-- up to 8 = tier SSS (Config/WeaponTiers.order). One level higher is `tierStep` times as strong, for the
-- damage of weapons and for the health of enemies alike. So with a weapon of the right tier a fight
-- takes about as long everywhere, and one tier too low takes `tierStep` times as long.
-- Which level a place has: DefenseLocations.power, StoryStages.power and Expeditions.power.

local Power = {
	-- Every Defense location has 4x the health and 3x the coins of the one before. Ten locations take
	-- nine steps for the tiers F to SS (seven), so a tier is a little more than one location.
	tierStep = 4 ^ (9 / 7), -- 5.9; F to SSS: x1.6 million
	coinStep = 3 ^ (9 / 7), -- 4.1; coins per kill for every level (DefenseLocations.coinsPerLocation)
}

-- The multiplier on damage or health at a power level (may lie between two tiers).
function Power.factor(level: number): number
	return Power.tierStep ^ level
end

-- The multiplier on the coins of a kill at a power level (Story and the Schrootexpeditie).
function Power.coins(level: number): number
	return Power.coinStep ^ level
end

-- The other way round: how many levels a multiplier on health is (2.5 -> about half a tier).
function Power.level(multiplier: number): number
	return math.log(multiplier) / math.log(Power.tierStep)
end

return Power
