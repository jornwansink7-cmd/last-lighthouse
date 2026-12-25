--!strict
-- Difficulty modes. Hard opens after Normal was cleared on that location, Nightmare after Hard.

export type DifficultyConfig = {
	displayName: string,
	enemyHealth: number, -- multiplier on enemy and boss health
	enemyDamage: number, -- multiplier on enemy and boss damage
	coins: number, -- multiplier on coins per kill
	requires: string?, -- difficulty id that must be cleared first on the same location
}

-- Extra multipliers on top of the difficulty: per Defense location (DefenseLocations.scaling) and
-- per story stage (StoryStages.scaling).
export type Scaling = {
	health: number, -- enemy and boss health
	damage: number, -- enemy and boss damage
	coins: number, -- coins per kill
	speed: number?, -- enemy walk speed (default 1)
}

local Difficulty = {
	order = { "Normal", "Hard", "Nightmare" },
	endless = "Endless", -- not in `order`: it cannot be cleared (Config/Endless)
	default = "Normal",
	-- Co-op: enemy and boss health goes up by this much for every player beyond the first
	-- (damage stays the same). 0.4 = +40% per extra player.
	coopHealthPerPlayer = 0.4,
	list = {
		Normal = {
			displayName = "Normaal",
			enemyHealth = 1,
			enemyDamage = 1,
			coins = 1,
			requires = nil,
		},
		Hard = {
			displayName = "Hard",
			enemyHealth = 1.8,
			enemyDamage = 1.5,
			coins = 2,
			requires = "Normal",
		},
		Nightmare = {
			displayName = "Nightmare",
			enemyHealth = 3,
			enemyDamage = 2, -- less than the health: a player has about 100 HP
			coins = 4,
			requires = "Hard",
		},
		-- Starts as strong as Normal and grows (Config/Endless)
		Endless = {
			displayName = "Eindeloos",
			enemyHealth = 1,
			enemyDamage = 1,
			coins = 1,
			requires = "Hard",
		},
	} :: { [string]: DifficultyConfig },
}

return Difficulty
