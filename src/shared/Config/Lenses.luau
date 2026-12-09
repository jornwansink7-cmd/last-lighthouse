--!strict
-- Lenses for the lighthouse beam. A lens's value = baseValue x rarity multiplier x grade multiplier.

export type LensConfig = {
	displayName: string,
	baseValue: number,
	maxValue: number, -- cap on the value
	beamColor: Color3, -- beam colour while this lens is active
}

local Lenses = {
	order = { "Burn", "Freeze" },
	list = {
		-- Burn: damage per second to every enemy in the light.
		Burn = { displayName = "Rode lens", baseValue = 4, maxValue = 25, beamColor = Color3.fromRGB(255, 120, 80) },
		-- Freeze: extra slowdown on top of the normal light slowdown (0.1 = 10 percentage points).
		Freeze = { displayName = "Blauwe lens", baseValue = 0.08, maxValue = 0.35, beamColor = Color3.fromRGB(140, 205, 255) },
	} :: { [string]: LensConfig },

	slots = 1,
	minSpeedMultiplier = 0.1, -- enemies never walk slower than 10% of their speed
}

return Lenses
