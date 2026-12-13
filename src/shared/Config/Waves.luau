--!strict
-- Defense mode: 7 waves per location. Waves 1-6 have 12 enemies each; wave 7 is the boss.
-- Role ids are keys in Config/Enemies.roles.

export type WaveConfig = {
	enemies: { [string]: number }, -- role id -> how many
	boss: boolean, -- spawns the location's boss
}

local Waves = {
	pauseBetweenWaves = 15, -- seconds; after all running waves are cleared the next one starts by itself
	spawnInterval = 1.2, -- seconds between two enemies of the same wave
	-- The wave bell: shoot it to start the next wave right away (wave 1 only starts this way).
	maxActiveWaves = 3, -- waves that may run at the same time
	bellCooldown = 1.5, -- seconds before the bell can start another wave
	bellSwingAngle = 25, -- degrees the bell swings when it is hit
	bellSwingTime = 0.25, -- seconds per swing
	list = {
		{ boss = false, enemies = { Walker = 8, Runner = 4 } },
		{ boss = false, enemies = { Walker = 6, Runner = 3, Flyer = 3 } },
		{ boss = false, enemies = { Walker = 4, Runner = 2, Flyer = 2, Climber = 2, Spitter = 2 } },
		{ boss = false, enemies = { Walker = 3, Flyer = 2, Spitter = 2, Exploder = 2, ShieldBearer = 2, Giant = 1 } },
		{ boss = false, enemies = { Runner = 2, Climber = 2, Spitter = 2, ShieldBearer = 2, Healer = 2, Giant = 2 } },
		{ boss = false, enemies = { Flyer = 2, Climber = 2, Exploder = 2, ShieldBearer = 2, Healer = 1, Giant = 3 } },
		{ boss = true, enemies = { Walker = 6 } },
	} :: { WaveConfig },

	-- Own waves per location (key in DefenseLocations; others play `list`). Also 7 waves of 12
	-- enemies, and per wave about the same total health as `list`.
	byLocation = {
		-- Many drones and riot police
		NeonLighthouse = {
			{ boss = false, enemies = { Walker = 8, Runner = 4 } },
			{ boss = false, enemies = { Walker = 5, Runner = 3, Flyer = 4 } },
			{ boss = false, enemies = { Walker = 4, Flyer = 4, Climber = 2, Spitter = 2 } },
			{ boss = false, enemies = { Walker = 3, Flyer = 3, Spitter = 2, Exploder = 1, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Runner = 2, Flyer = 2, Climber = 1, Spitter = 2, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Flyer = 3, Climber = 1, Exploder = 1, ShieldBearer = 3, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Walker = 4, Flyer = 2 } },
		},
		-- Fast lizards and lava bombs
		VolcanoLighthouse = {
			{ boss = false, enemies = { Walker = 7, Runner = 5 } },
			{ boss = false, enemies = { Walker = 5, Runner = 4, Exploder = 3 } },
			{ boss = false, enemies = { Walker = 3, Runner = 3, Flyer = 2, Spitter = 2, Exploder = 2 } },
			{ boss = false, enemies = { Walker = 3, Runner = 2, Spitter = 2, Exploder = 3, ShieldBearer = 1, Giant = 1 } },
			{ boss = false, enemies = { Runner = 3, Climber = 1, Spitter = 1, Exploder = 3, ShieldBearer = 1, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Runner = 2, Flyer = 1, Climber = 1, Exploder = 3, ShieldBearer = 1, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Walker = 3, Runner = 3 } },
		},
		-- Saucers in the air and squids on the tower
		MoonBase = {
			{ boss = false, enemies = { Walker = 7, Runner = 3, Flyer = 2 } },
			{ boss = false, enemies = { Walker = 4, Runner = 2, Flyer = 3, Climber = 3 } },
			{ boss = false, enemies = { Walker = 3, Flyer = 2, Climber = 4, Spitter = 3 } },
			{ boss = false, enemies = { Walker = 2, Flyer = 2, Climber = 3, Spitter = 2, ShieldBearer = 1, Healer = 1, Giant = 1 } },
			{ boss = false, enemies = { Runner = 1, Flyer = 2, Climber = 3, Spitter = 2, ShieldBearer = 1, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Flyer = 2, Climber = 3, Exploder = 1, ShieldBearer = 1, Healer = 2, Giant = 3 } },
			{ boss = true, enemies = { Walker = 4, Climber = 2 } },
		},
		-- Packs of wolves, with snowmen throwing from behind
		PolarLighthouse = {
			{ boss = false, enemies = { Walker = 7, Runner = 5 } },
			{ boss = false, enemies = { Walker = 4, Runner = 5, Spitter = 3 } },
			{ boss = false, enemies = { Walker = 3, Runner = 4, Flyer = 1, Spitter = 3, Exploder = 1 } },
			{ boss = false, enemies = { Walker = 3, Runner = 2, Flyer = 1, Spitter = 2, Exploder = 1, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Runner = 3, Flyer = 1, Climber = 1, Spitter = 2, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Runner = 2, Flyer = 1, Spitter = 2, Exploder = 1, ShieldBearer = 2, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Walker = 2, Runner = 4 } },
		},
		-- Octopuses on the tower, pufferfish that burst and jellyfish that heal
		UnderwaterDome = {
			{ boss = false, enemies = { Walker = 7, Climber = 2, Exploder = 3 } },
			{ boss = false, enemies = { Walker = 5, Flyer = 2, Climber = 3, Exploder = 2 } },
			{ boss = false, enemies = { Walker = 3, Runner = 2, Climber = 3, Spitter = 1, Exploder = 2, Healer = 1 } },
			{ boss = false, enemies = { Walker = 3, Climber = 2, Spitter = 1, Exploder = 2, ShieldBearer = 2, Healer = 1, Giant = 1 } },
			{ boss = false, enemies = { Runner = 1, Climber = 2, Spitter = 1, Exploder = 2, ShieldBearer = 2, Healer = 2, Giant = 2 } },
			{ boss = false, enemies = { Flyer = 1, Climber = 2, Exploder = 2, ShieldBearer = 2, Healer = 2, Giant = 3 } },
			{ boss = true, enemies = { Walker = 3, Climber = 2, Healer = 1 } },
		},
		-- Scarabs, spitting cobras and vultures circling above
		DesertLighthouse = {
			{ boss = false, enemies = { Walker = 7, Runner = 2, Climber = 3 } },
			{ boss = false, enemies = { Walker = 4, Flyer = 3, Climber = 3, Spitter = 2 } },
			{ boss = false, enemies = { Walker = 3, Runner = 1, Flyer = 2, Climber = 3, Spitter = 3 } },
			{ boss = false, enemies = { Walker = 3, Flyer = 2, Climber = 2, Spitter = 2, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Flyer = 2, Climber = 2, Spitter = 3, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Flyer = 2, Climber = 2, Spitter = 2, ShieldBearer = 2, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Walker = 3, Climber = 3 } },
		},
		-- Bats from the dark, ghosts up the tower and knights behind their tombstones
		GhostLighthouse = {
			{ boss = false, enemies = { Walker = 7, Runner = 2, Flyer = 3 } },
			{ boss = false, enemies = { Walker = 4, Runner = 2, Flyer = 4, Climber = 2 } },
			{ boss = false, enemies = { Walker = 3, Flyer = 3, Climber = 3, Spitter = 1, Exploder = 2 } },
			{ boss = false, enemies = { Walker = 3, Flyer = 2, Climber = 3, Spitter = 1, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Flyer = 2, Climber = 2, Spitter = 2, Exploder = 1, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Flyer = 2, Climber = 2, Spitter = 1, Exploder = 1, ShieldBearer = 2, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Walker = 3, Flyer = 2, Climber = 1 } },
		},
		-- Jaguars in front, vipers and stink flowers behind them
		JungleTemple = {
			{ boss = false, enemies = { Walker = 6, Runner = 3, Climber = 3 } },
			{ boss = false, enemies = { Walker = 4, Runner = 3, Flyer = 2, Spitter = 3 } },
			{ boss = false, enemies = { Walker = 2, Runner = 3, Flyer = 1, Climber = 1, Spitter = 3, Exploder = 2 } },
			{ boss = false, enemies = { Walker = 2, Runner = 2, Climber = 1, Spitter = 2, Exploder = 2, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Runner = 2, Flyer = 1, Spitter = 2, Exploder = 2, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Runner = 1, Climber = 1, Spitter = 2, Exploder = 2, ShieldBearer = 2, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Runner = 2, Spitter = 2, Exploder = 2 } },
		},
		-- Lightning birds in every wave, thunderclouds below them
		CloudIsland = {
			{ boss = false, enemies = { Walker = 6, Runner = 3, Flyer = 3 } },
			{ boss = false, enemies = { Walker = 4, Runner = 2, Flyer = 3, Climber = 1, Spitter = 2 } },
			{ boss = false, enemies = { Walker = 3, Runner = 2, Flyer = 3, Climber = 1, Spitter = 2, Exploder = 1 } },
			{ boss = false, enemies = { Walker = 2, Runner = 2, Flyer = 3, Climber = 1, Spitter = 1, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Runner = 1, Flyer = 3, Climber = 1, Spitter = 2, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Flyer = 3, Climber = 1, Spitter = 2, ShieldBearer = 2, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Walker = 1, Runner = 2, Flyer = 3 } },
		},
		-- Spiders and hounds that you only see when they are close
		TheAbyss = {
			{ boss = false, enemies = { Walker = 6, Runner = 3, Climber = 3 } },
			{ boss = false, enemies = { Walker = 4, Runner = 3, Climber = 3, Spitter = 2 } },
			{ boss = false, enemies = { Walker = 2, Runner = 3, Flyer = 1, Climber = 3, Spitter = 2, Exploder = 1 } },
			{ boss = false, enemies = { Walker = 2, Runner = 2, Flyer = 1, Climber = 2, Spitter = 1, Exploder = 1, ShieldBearer = 2, Giant = 1 } },
			{ boss = false, enemies = { Runner = 2, Climber = 2, Spitter = 2, Exploder = 1, ShieldBearer = 2, Healer = 1, Giant = 2 } },
			{ boss = false, enemies = { Runner = 1, Climber = 2, Spitter = 2, Exploder = 1, ShieldBearer = 2, Healer = 1, Giant = 3 } },
			{ boss = true, enemies = { Runner = 2, Climber = 3, Exploder = 1 } },
		},
	} :: { [string]: { WaveConfig } },
}

-- The waves of a location.
function Waves.forLocation(locationId: string): { WaveConfig }
	return Waves.byLocation[locationId] or Waves.list
end

return Waves
