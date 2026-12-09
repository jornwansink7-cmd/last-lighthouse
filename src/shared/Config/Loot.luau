--!strict
-- Beach pickups during the day and smelting at the Wrakkenwerf.

export type SmeltOption = {
	pieces: number, -- driftwood used
	luck: number, -- tide luck for this amount
}

local Loot = {
	-- Pickups (spawn when a day starts, wash away when the night starts)
	driftwoodPerDay = 12,
	oilBarrelsPerDay = 3,
	oilPerBarrel = 15,
	pickupAreaMin = Vector2.new(-100, 12), -- X, Z corner of the beach area
	pickupAreaMax = Vector2.new(100, 75),
	groundHeight = 0.2,

	-- High tide: every Nth day more washes up and smelting luck counts double.
	tideEvery = 3,
	tidePickupMultiplier = 1.5,
	tideLuckMultiplier = 2,

	-- Smelting
	smeltOptions = {
		{ pieces = 1, luck = 1 },
		{ pieces = 5, luck = 1.6 },
		{ pieces = 10, luck = 2.4 },
		{ pieces = 25, luck = 4 },
	} :: { SmeltOption },
	smeltCooldown = 0.3, -- seconds between two smelts of one player
	inventoryLimit = 40, -- items a player can own
	lensChance = 0.3, -- chance that a smelt gives a lens instead of a mod

	-- Pearls: chance per smelt = pearlChanceBase + pearlChancePerPiece x pieces
	pearlChanceBase = 0.025,
	pearlChancePerPiece = 0.004,
	rerollCost = 1, -- pearls to reroll an item's type and grade
}

return Loot
