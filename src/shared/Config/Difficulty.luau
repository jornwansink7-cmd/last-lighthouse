--!strict
-- Difficulty modes, chosen at the board next to the lighthouse on day 1.

export type DifficultyConfig = {
	displayName: string,
	description: string,
	enemyHealth: number, -- multiplier on enemy (and boss) health
	enemyDamage: number, -- multiplier on damage to the door
	reward: number, -- multiplier on doubloon rewards
	relics: boolean, -- whether relics can be found
}

local Difficulty = {
	order = { "Calm", "Storm", "Hurricane" },
	default = "Calm",
	list = {
		Calm = {
			displayName = "Kalm",
			description = "Normale vijanden en beloningen",
			enemyHealth = 1,
			enemyDamage = 1,
			reward = 1,
			relics = false,
		},
		Storm = {
			displayName = "Storm",
			description = "Vijanden x1,5 sterker, beloning x1,5",
			enemyHealth = 1.5,
			enemyDamage = 1.5,
			reward = 1.5,
			relics = false,
		},
		Hurricane = {
			displayName = "Orkaan",
			description = "Vijanden x2,5 sterker, beloning x2,5, relikwieën",
			enemyHealth = 2.5,
			enemyDamage = 2.5,
			reward = 2.5,
			relics = true,
		},
	} :: { [string]: DifficultyConfig },
}

return Difficulty
