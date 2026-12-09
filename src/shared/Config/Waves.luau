--!strict
-- Day/night timing and wave composition. Filled in from Phase 3.

export type SpawnGroup = {
	enemy: string, -- key in Config/Enemies
	count: number,
	side: string, -- spawn area, e.g. "Sea" or "Cliffs"
}

export type WaveConfig = {
	groups: { SpawnGroup },
}

local Waves = {
	dayLength = 90, -- seconds of preparation per day
	wavesPerNight = 5,
	nights = {} :: { { WaveConfig } }, -- nights[night][wave]
}

return Waves
