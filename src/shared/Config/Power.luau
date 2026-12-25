--!strict
-- How strong weapons and enemies are, on one scale: the power level. 0 = a weapon of tier F, 1 = tier E,
-- up to 8 = tier SSS (Config/WeaponTiers.order). One level higher is `tierStep` times as strong, for the
-- damage of weapons and for the health of enemies alike. So with a weapon of the right tier a fight
-- takes about as long everywhere, and one tier too low takes `tierStep` times as long.
-- Which level a place has: DefenseLocations.power, StoryStages.power and Expeditions.power.

local Power = {
	tierStep = 3, -- F to SSS: x6561
}

-- The multiplier on damage or health at a power level (may lie between two tiers).
function Power.factor(level: number): number
	return Power.tierStep ^ level
end

return Power
