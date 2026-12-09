--!strict
-- Defense mode: 7 waves per location. Waves 1-6 have 12 enemies each; wave 7 is the boss.
-- Role ids are keys in Config/Enemies.roles.

export type WaveConfig = {
	enemies: { [string]: number }, -- role id -> how many
	boss: boolean, -- spawns the location's boss
}

local Waves = {
	pauseBetweenWaves = 15, -- seconds
	spawnInterval = 1.2, -- seconds between two enemies of the same wave
	list = {
		{ boss = false, enemies = { Walker = 8, Runner = 4 } },
		{ boss = false, enemies = { Walker = 6, Runner = 3, Flyer = 3 } },
		{ boss = false, enemies = { Walker = 4, Runner = 2, Flyer = 2, Climber = 2, Spitter = 2 } },
		{ boss = false, enemies = { Walker = 3, Flyer = 2, Spitter = 2, Exploder = 2, ShieldBearer = 2, Giant = 1 } },
		{ boss = false, enemies = { Runner = 2, Climber = 2, Spitter = 2, ShieldBearer = 2, Healer = 2, Giant = 2 } },
		{ boss = false, enemies = { Flyer = 2, Climber = 2, Exploder = 2, ShieldBearer = 2, Healer = 1, Giant = 3 } },
		{ boss = true, enemies = { Walker = 6 } },
	} :: { WaveConfig },
}

return Waves
