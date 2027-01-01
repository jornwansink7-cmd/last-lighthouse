--!strict
-- Difficulty modes. Hard opens after Normal was cleared on that location, Nightmare after Hard.

export type DifficultyConfig = {
	displayName: string,
	power: number, -- weapon tiers more than Normal asks for (Config/Power)
	enemyHealth: number, -- multiplier on enemy and boss health; follows from `power`
	enemyDamage: number, -- multiplier on enemy and boss damage
	coins: number, -- multiplier on coins per kill
	requires: string?, -- difficulty id that must be cleared first on the same location
}

-- Story: what a difficulty does on a stage, on top of the stage itself (StoryStages.power and damagePerStage).
export type StoryDifficulty = {
	power: number, -- weapon tiers more than Normal asks for
	damage: number,
	coins: number, -- multiplier on coins per kill
	tierUp: number, -- chance (0..1) that the weapon in the chest you earn is one tier higher
	color: Color3, -- badge of its chests in the smithy
}

-- Schrootexpeditie: what a difficulty does in an area, on top of the area's own numbers (Config/Expeditions).
export type ExpeditionDifficulty = {
	power: number, -- weapon tiers more than Normal asks for
	damage: number,
	coins: number, -- multiplier on coins per kill
	scrap: number, -- multiplier on the scrap of every pile and the boss, and on the backpack
}

-- Extra multipliers on top of the difficulty: per Defense location (DefenseLocations.scaling) and
-- per story stage (StoryStages.scaling).
export type Scaling = {
	health: number, -- enemy and boss health
	bossHealth: number?, -- on top of `health`, for the boss only (default 1)
	damage: number, -- enemy and boss damage
	coins: number, -- coins per kill
	speed: number?, -- enemy walk speed (default 1)
	topSpeed: number?, -- studs per second: `speed` makes nobody faster than this
}

local Power = require(script.Parent.Power)

-- The same in every mode: enemies have 2.5 and 5 times the health of Normal.
local HARD, NIGHTMARE = Power.level(2.5), Power.level(5)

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
			power = 0,
			enemyHealth = 1,
			enemyDamage = 1,
			coins = 1,
			requires = nil,
		},
		Hard = {
			displayName = "Hard",
			-- Small, so level 7 on Hard stays easier than level 1 of the next location (DefenseLocations.powerPerLocation)
			power = HARD,
			enemyHealth = 1,
			enemyDamage = 1.07,
			coins = 3,
			requires = "Normal",
		},
		Nightmare = {
			displayName = "Nightmare",
			-- A little stronger than the next location, but it pays twice as much
			power = NIGHTMARE,
			enemyHealth = 1,
			enemyDamage = 1.5, -- far less than the health: a player has about 100 HP
			coins = 7,
			requires = "Hard",
		},
		-- Starts as strong as Normal and grows (Config/Endless)
		Endless = {
			displayName = "Eindeloos",
			power = 0,
			enemyHealth = 1,
			enemyDamage = 1,
			coins = 1,
			requires = "Hard",
		},
	} :: { [string]: DifficultyConfig },
	-- The same modes in Story (`order` and `requires` count per stage)
	story = {
		Normal = { power = 0, damage = 1, coins = 1, tierUp = 0, color = Color3.fromRGB(58, 112, 84) },
		Hard = { power = HARD, damage = 1.3, coins = 3, tierUp = 0.1, color = Color3.fromRGB(190, 100, 30) },
		Nightmare = { power = NIGHTMARE, damage = 1.5, coins = 7, tierUp = 0.25, color = Color3.fromRGB(120, 50, 140) },
	} :: { [string]: StoryDifficulty },
	-- And in the Schrootexpeditie (counted per area)
	expedition = {
		Normal = { power = 0, damage = 1, coins = 1, scrap = 1 },
		Hard = { power = HARD, damage = 1.3, coins = 3, scrap = 1.5 },
		Nightmare = { power = NIGHTMARE, damage = 1.5, coins = 7, scrap = 2.5 },
	} :: { [string]: ExpeditionDifficulty },
}

for _, config in Difficulty.list do
	config.enemyHealth = Power.factor(config.power)
end

return Difficulty
