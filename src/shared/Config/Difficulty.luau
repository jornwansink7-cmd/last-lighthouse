--!strict
-- Difficulty modes. Hard opens after Normal was cleared on that location, Nightmare after Hard.

export type DifficultyConfig = {
	displayName: string,
	enemyHealth: number, -- multiplier on enemy and boss health
	enemyDamage: number, -- multiplier on enemy and boss damage
	coins: number, -- multiplier on coins per kill
	requires: string?, -- difficulty id that must be cleared first on the same location
}

-- Story: what a difficulty does on a stage, on top of StoryStages.healthPerStage and damagePerStage.
export type StoryDifficulty = {
	health: number, -- multiplier on enemy and boss health
	damage: number,
	coins: number, -- multiplier on coins per kill
	tierUp: number, -- chance (0..1) that the weapon in the chest you earn is one tier higher
	color: Color3, -- badge of its chests in the smithy
}

-- Schrootexpeditie: what a difficulty does in an area, on top of the area's own numbers (Config/Expeditions).
export type ExpeditionDifficulty = {
	health: number, -- multiplier on enemy and boss health
	damage: number,
	scrap: number, -- multiplier on the scrap of every pile and the boss, and on the backpack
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
	-- The same modes in Story (`order` and `requires` count per stage)
	story = {
		Normal = { health = 1, damage = 1, coins = 1, tierUp = 0, color = Color3.fromRGB(58, 112, 84) },
		Hard = { health = 1.5, damage = 1.3, coins = 1.5, tierUp = 0.25, color = Color3.fromRGB(190, 100, 30) },
		Nightmare = { health = 2, damage = 1.5, coins = 2.5, tierUp = 0.5, color = Color3.fromRGB(120, 50, 140) },
	} :: { [string]: StoryDifficulty },
	-- And in the Schrootexpeditie (counted per area)
	expedition = {
		Normal = { health = 1, damage = 1, scrap = 1 },
		Hard = { health = 1.5, damage = 1.3, scrap = 1.5 },
		Nightmare = { health = 2, damage = 1.5, scrap = 2.5 },
	} :: { [string]: ExpeditionDifficulty },
}

return Difficulty
