--!strict
-- Difficulty modes. Hard opens after Normal was cleared on that location, Nightmare after Hard.
-- Story bosses always roll attachments with Normal chances (see Config/Attachments).

export type DifficultyConfig = {
	displayName: string,
	enemyHealth: number, -- multiplier on enemy and boss health
	enemyDamage: number, -- multiplier on enemy and boss damage
	coins: number, -- multiplier on coins per kill
	requires: string?, -- difficulty id that must be cleared first on the same location
}

local Difficulty = {
	order = { "Normal", "Hard", "Nightmare" },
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
			enemyDamage = 1.8,
			coins = 2,
			requires = "Normal",
		},
		Nightmare = {
			displayName = "Nightmare",
			enemyHealth = 3,
			enemyDamage = 3,
			coins = 4,
			requires = "Hard",
		},
	} :: { [string]: DifficultyConfig },
}

return Difficulty
