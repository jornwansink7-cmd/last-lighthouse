--!strict
-- The coasts players can sail to from the lobby. All use the same map for now;
-- later coasts send more and tougher enemies and pay more.

export type CoastConfig = {
	displayName: string,
	description: string,
	enemyHealth: number, -- multiplier on enemy health
	enemyCount: number, -- multiplier on the number of enemies per spawn group (rounded up)
	bossHealth: number, -- multiplier on the boss's health
	reward: number, -- multiplier on doubloon rewards
}

local Coasts = {
	order = { "RockyCoast", "FogBay", "StormCliffs" },
	default = "RockyCoast",
	list = {
		RockyCoast = {
			displayName = "Rotskust",
			description = "De eerste kust: goed om mee te beginnen",
			enemyHealth = 1,
			enemyCount = 1,
			bossHealth = 1,
			reward = 1,
		},
		FogBay = {
			displayName = "Mistbaai",
			description = "Meer en taaiere vijanden, beloning x1,5",
			enemyHealth = 1.4,
			enemyCount = 1.25,
			bossHealth = 1.5,
			reward = 1.5,
		},
		StormCliffs = {
			displayName = "Stormklif",
			description = "Voor ervaren wachters, beloning x2,25",
			enemyHealth = 2,
			enemyCount = 1.5,
			bossHealth = 2.2,
			reward = 2.25,
		},
	} :: { [string]: CoastConfig },
}

return Coasts
