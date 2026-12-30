--!strict
-- How attacks and blasts look: everything is made of blocks (match/server/BlockFx puts them in the
-- world, match/client/BlockFxController draws them). Looks only. Studs and seconds.

local rgb = Color3.fromRGB

return {
	tag = "BlockFx",
	glow = { GroundFire = 0.6, GroundFireB = 0.6 } :: { [string]: number }, -- models whose glowing parts are made darker, or many of them side by side become one bright patch
	dim = 0.35, -- towards black for blocks that glow: brighter ones blur into round spots of light
	disc = { -- a warning on the ground, or a puddle
		rows = 6, -- the width of one row is the radius divided by this ...
		minRow = 1, -- ... between these two
		maxRow = 3,
		height = 0.2,
		edgeStep = 3, -- one block per this many studs along the edge
		maxEdge = 40,
		edgeSize = 0.7,
		pulse = 1.6, -- times per second the edge goes up and down
		poolBlocks = 9, -- blocks that bob in a puddle
	},
	ring = { -- a shockwave
		step = 3.4, -- one block per this many studs along the widest ring
		minBlocks = 14,
		maxBlocks = 52,
		depth = 1.3,
		trail = 2.6, -- studs the second, lower row runs behind
		transparency = 0.1,
	},
	rocket = {
		height = 45, -- studs it falls
		size = Vector3.new(1.2, 3, 1.2), -- when the attack has none of its own
		flame = rgb(216, 130, 40),
		spin = 200, -- degrees per second of a lump that tumbles
	},
	-- Models of set DefenseK that bosses let fall: their size at an impact radius of `fallingRadius`. Until
	-- the set is imported a lump of blocks of this size falls, made of light when `glowing`.
	fallingRadius = 6,
	falling = {
		FallRocket = { size = Vector3.new(2, 6, 2) },
		FallCannonball = { size = Vector3.new(3.2, 3.2, 3.2) },
		FallRubble = { size = Vector3.new(3.2, 3, 2.4) },
		FallBarrel = { size = Vector3.new(3, 4, 3) },
		FallGrenade = { size = Vector3.new(2.4, 3.4, 2.4) },
		FallLava = { size = Vector3.new(3.4, 3.4, 3.4), glowing = true },
		FallMoonRock = { size = Vector3.new(3.4, 3.4, 3.4) },
		FallIcicle = { size = Vector3.new(2.2, 7, 2.2) },
		FallSnowball = { size = Vector3.new(3.6, 3.6, 3.6) },
		FallCoral = { size = Vector3.new(3.6, 3.8, 3.6) },
		FallSandBlock = { size = Vector3.new(3.2, 3.2, 3.2) },
		FallTombstone = { size = Vector3.new(3.2, 4.8, 1.4) },
		FallTemple = { size = Vector3.new(2.8, 3.2, 2.8) },
		FallBolt = { size = Vector3.new(1.2, 8.8, 1.2), glowing = true },
		FallVoid = { size = Vector3.new(2.4, 6.4, 2.4), glowing = true },
		FallSpark = { size = Vector3.new(2, 5.2, 2), glowing = true },
		FallMirror = { size = Vector3.new(2.2, 5.6, 0.8) },
		FallBubble = { size = Vector3.new(3.4, 3.2, 3.4), glowing = true },
		FallSeed = { size = Vector3.new(2.8, 4, 2.8) },
		FallHail = { size = Vector3.new(3.6, 3.4, 3.6) },
		FallBattery = { size = Vector3.new(2.6, 4.4, 2.6) },
		FallCoffin = { size = Vector3.new(2.8, 5.4, 2.2) },
		FallTrunk = { size = Vector3.new(2.6, 6.6, 2.6) },
	} :: { [string]: { size: Vector3, glowing: boolean? } },
	shot = { spin = 500, tail = 3, splash = 7, splashTime = 0.35, splashSpread = 3 }, -- what a Spuger spits
	-- Models of set DefenseM; until it is imported all of these are plain blocks.
	-- By the model of the Spuger (Config/EnemyMeshes): what it spits, the colour of its tail and splash, and
	-- how it flies ("tumble" head over heels, "roll" round its own axis, "straight").
	shots = {
		Spitter = { model = "ShotSlime", color = rgb(124, 180, 70), fly = "straight" },
		NeonSpitter = { model = "ShotPlasma", color = rgb(50, 190, 220), fly = "roll" },
		MagmaSpitter = { model = "ShotMagma", color = rgb(232, 100, 30), fly = "tumble" },
		CraterSpitter = { model = "ShotMoon", color = rgb(110, 220, 120), fly = "tumble" },
		SnowmanSpitter = { model = "ShotSnow", color = rgb(220, 232, 246), fly = "tumble" },
		SeaAnemone = { model = "ShotInk", color = rgb(74, 52, 128), fly = "straight" },
		CobraSpitter = { model = "ShotVenom", color = rgb(134, 180, 50), fly = "straight" },
		CauldronWitch = { model = "ShotPotion", color = rgb(220, 80, 200), fly = "tumble" },
		JungleViper = { model = "ShotThorn", color = rgb(130, 190, 82), fly = "roll" },
		ThunderCloud = { model = "ShotBolt", color = rgb(240, 210, 80), fly = "roll" },
		EyeMonster = { model = "ShotEye", color = rgb(192, 80, 240), fly = "straight" },
		NetThrower = { model = "ShotNet", color = rgb(200, 172, 116), fly = "roll" },
		GhostGunner = { model = "ShotGhost", color = rgb(92, 220, 168), fly = "straight" },
		Cannoneer = { model = "ShotCannon", color = rgb(118, 124, 138), fly = "tumble" },
		StormGunner = { model = "ShotHarpoon", color = rgb(50, 190, 220), fly = "roll" },
		Gardener = { model = "ShotPot", color = rgb(184, 96, 62), fly = "tumble" },
		Welder = { model = "ShotWeld", color = rgb(120, 180, 255), fly = "tumble" },
		Flamethrower = { model = "ShotFire", color = rgb(255, 140, 40), fly = "roll" },
	} :: { [string]: { model: string, color: Color3, fly: string } },
	-- An attack without a `model` of its own (Config/Bosses): what fits the location, or else `looks`.
	looks = { wave = "WaveRock", spray = "SprayToxic", beam = "BeamLaser" } :: { [string]: string },
	locations = {
		NeonLighthouse = { wave = "WaveSpark", spray = "SpraySpark", beam = "BeamBolt" },
		VolcanoLighthouse = { wave = "WaveFire", spray = "SprayFire" },
		MoonBase = { wave = "WaveRock", spray = "SprayToxic" },
		PolarLighthouse = { wave = "WaveIce", spray = "SprayFrost" },
		UnderwaterDome = { wave = "WaveWater", spray = "SprayInk", pool = "PoolWater" },
		DesertLighthouse = { wave = "WaveSand", spray = "SprayToxic", beam = "BeamSun" },
		GhostLighthouse = { wave = "WaveGhost", spray = "SprayGhost", beam = "BeamSun" },
		JungleTemple = { wave = "WaveRock", spray = "SprayToxic", beam = "BeamJewel", pool = "PoolToxic" },
		CloudIsland = { wave = "WaveSpark", spray = "SpraySpark", beam = "BeamBolt" },
		TheAbyss = { wave = "WaveVoid", spray = "SprayVoid", beam = "BeamShadow", pool = "PoolVoid" },
	} :: { [string]: { [string]: string } },
	pulse = "WavePulse", -- the ring of a Genezer
	-- Sizes of the models as they were drawn, to stretch them to the attack.
	waveModel = { width = 4.6, height = 2 },
	poolModel = { radius = 6, height = 0.5, transparency = 0.1, bob = 0.2 },
	pieces = 0.6, -- a blast or cloud of models has this part of the number of blocks
	smoke = { blocks = 28, time = 0.9, size = 5, spread = 13 },
	blast = {
		blocksPerStud = 3,
		minBlocks = 14,
		maxBlocks = 30,
		time = 0.75,
		size = 0.22, -- times the radius: the biggest block
		colors = { rgb(225, 186, 96), rgb(214, 128, 34), rgb(196, 66, 24), rgb(80, 74, 72) },
		light = 5,
	},
	maxBlocks = 900, -- of all effects together; blasts are left out above this
}
