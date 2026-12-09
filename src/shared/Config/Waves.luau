--!strict
-- Day/night timing, lighting and what each night's waves send at you.

export type SpawnGroup = {
	enemy: string, -- key in Config/Enemies
	count: number,
	side: string, -- folder name in Workspace.Map.EnemySpawns: "Sea" or "Cliffs"
	interval: number, -- seconds between two spawns of this group
	delay: number?, -- seconds after the wave starts before this group begins (default 0)
}

export type WaveConfig = { SpawnGroup }

export type NightConfig = {
	enemyHealthMultiplier: number,
	waves: { WaveConfig },
}

local Waves = {
	dayLength = 90, -- seconds of preparation per day
	nightIntroTime = 4, -- seconds between "Nacht X" and the first wave
	breakBetweenWaves = 5, -- seconds of quiet between two waves
	resultTime = 6, -- seconds the "night survived / lost" message stays before moving on

	skipDayKey = Enum.KeyCode.N, -- starts the night early during the day
	announcementTime = 3, -- seconds a big on-screen message stays visible

	lighting = {
		dayStartClock = 7, -- Lighting.ClockTime when a day begins
		dayEndClock = 18.5, -- ClockTime when the day ends (sunset)
		nightClock = 23, -- ClockTime during the night
		transitionTime = 3, -- seconds to fade between day and night
	},

	-- nights[n].waves[w] = list of spawn groups for wave w of night n.
	nights = {
		{ -- Night 1
			enemyHealthMultiplier = 1,
			waves = {
				{ { enemy = "Drowned", count = 4, side = "Sea", interval = 1.5 } },
				{ { enemy = "Drowned", count = 5, side = "Sea", interval = 1.4 } },
				{ { enemy = "Drowned", count = 6, side = "Sea", interval = 1.3 } },
				{
					{ enemy = "Drowned", count = 5, side = "Sea", interval = 1.3 },
					{ enemy = "Drowned", count = 2, side = "Cliffs", interval = 2, delay = 4 },
				},
				{
					{ enemy = "Drowned", count = 6, side = "Sea", interval = 1.2 },
					{ enemy = "Drowned", count = 3, side = "Cliffs", interval = 2, delay = 3 },
				},
			},
		},
		{ -- Night 2
			enemyHealthMultiplier = 1.15,
			waves = {
				{ { enemy = "Drowned", count = 6, side = "Sea", interval = 1.3 } },
				{
					{ enemy = "Drowned", count = 5, side = "Sea", interval = 1.2 },
					{ enemy = "Drowned", count = 2, side = "Cliffs", interval = 2 },
				},
				{ { enemy = "Drowned", count = 8, side = "Sea", interval = 1.1 } },
				{
					{ enemy = "Drowned", count = 6, side = "Sea", interval = 1.1 },
					{ enemy = "Drowned", count = 3, side = "Cliffs", interval = 1.8, delay = 3 },
				},
				{
					{ enemy = "Drowned", count = 8, side = "Sea", interval = 1 },
					{ enemy = "Drowned", count = 4, side = "Cliffs", interval = 1.6, delay = 2 },
				},
			},
		},
		{ -- Night 3
			enemyHealthMultiplier = 1.3,
			waves = {
				{ { enemy = "Drowned", count = 8, side = "Sea", interval = 1.1 } },
				{
					{ enemy = "Drowned", count = 6, side = "Sea", interval = 1 },
					{ enemy = "Drowned", count = 3, side = "Cliffs", interval = 1.6 },
				},
				{ { enemy = "Drowned", count = 10, side = "Sea", interval = 0.9 } },
				{
					{ enemy = "Drowned", count = 8, side = "Sea", interval = 1 },
					{ enemy = "Drowned", count = 4, side = "Cliffs", interval = 1.5, delay = 2 },
				},
				{
					{ enemy = "Drowned", count = 10, side = "Sea", interval = 0.9 },
					{ enemy = "Drowned", count = 5, side = "Cliffs", interval = 1.4, delay = 2 },
				},
			},
		},
		{ -- Night 4
			enemyHealthMultiplier = 1.5,
			waves = {
				{ { enemy = "Drowned", count = 10, side = "Sea", interval = 0.9 } },
				{
					{ enemy = "Drowned", count = 8, side = "Sea", interval = 0.9 },
					{ enemy = "Drowned", count = 4, side = "Cliffs", interval = 1.4 },
				},
				{ { enemy = "Drowned", count = 12, side = "Sea", interval = 0.8 } },
				{
					{ enemy = "Drowned", count = 10, side = "Sea", interval = 0.8 },
					{ enemy = "Drowned", count = 5, side = "Cliffs", interval = 1.3, delay = 2 },
				},
				{
					{ enemy = "Drowned", count = 12, side = "Sea", interval = 0.8 },
					{ enemy = "Drowned", count = 6, side = "Cliffs", interval = 1.2, delay = 2 },
				},
			},
		},
		{ -- Night 5
			enemyHealthMultiplier = 1.75,
			waves = {
				{ { enemy = "Drowned", count = 12, side = "Sea", interval = 0.8 } },
				{
					{ enemy = "Drowned", count = 10, side = "Sea", interval = 0.8 },
					{ enemy = "Drowned", count = 5, side = "Cliffs", interval = 1.2 },
				},
				{ { enemy = "Drowned", count = 15, side = "Sea", interval = 0.7 } },
				{
					{ enemy = "Drowned", count = 12, side = "Sea", interval = 0.7 },
					{ enemy = "Drowned", count = 6, side = "Cliffs", interval = 1.1, delay = 2 },
				},
				{
					{ enemy = "Drowned", count = 15, side = "Sea", interval = 0.6 },
					{ enemy = "Drowned", count = 8, side = "Cliffs", interval = 1, delay = 2 },
				},
			},
		},
	} :: { NightConfig },
}

return Waves
