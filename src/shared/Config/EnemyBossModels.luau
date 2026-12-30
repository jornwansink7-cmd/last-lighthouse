--!strict
-- The voxel bodies of the bosses (Config/Bosses `model` says which boss uses which one). Shapes:
-- assets/blender/boss_shapes_*.py; parts: EnemyMeshParts. `special` in a motion is how the boss moves
-- during its special attacks, per kind of attack (Stomp, Laser, RocketRain, Summon): so you can see
-- on its body what is coming.

local EnemyMotions = require(script.Parent.EnemyMotions)

local v = Vector3.new

-- The palettes (assets/blender/voxel_kit.py) as imported with each group.
local TEXTURE_BOSS_A = "rbxassetid://126275481945973"
local TEXTURE_BOSS_B = "rbxassetid://93704852830496"
local TEXTURE_BOSS_C = "rbxassetid://118516029806288"
local TEXTURE_BOSS_EXP_A = "rbxassetid://73473153709827" -- Schrootexpeditie bosses, one import per area
local TEXTURE_BOSS_EXP_B = "rbxassetid://108094168805859"
local TEXTURE_BOSS_EXP_C = "rbxassetid://110766754883235"

local function bossA(id: string, changes: EnemyMotions.Changes): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, "boss", TEXTURE_BOSS_A, changes)
end

local function bossB(id: string, changes: EnemyMotions.Changes): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, "boss", TEXTURE_BOSS_B, changes)
end

local function bossC(id: string, changes: EnemyMotions.Changes): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, "boss", TEXTURE_BOSS_C, changes)
end

local function bossExpA(id: string, changes: EnemyMotions.Changes): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, "boss", TEXTURE_BOSS_EXP_A, changes)
end

local function bossExpB(id: string, changes: EnemyMotions.Changes): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, "boss", TEXTURE_BOSS_EXP_B, changes)
end

local function bossExpC(id: string, changes: EnemyMotions.Changes): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, "boss", TEXTURE_BOSS_EXP_C, changes)
end

return {
	-- Walking harbour crane: stamps with one leg, throws both arms up for its rockets
	MechaKolos = bossA("MechaKolos", {
		scale = 0.8,
		rootSize = v(9, 16, 5),
		rootHeight = 17,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso" },
		motions = {
			LeftLeg = { walk = v(17, 0, 0) },
			RightLeg = {
				walk = v(-17, 0, 0),
				special = { Stomp = { angles = v(34, 0, 0), move = v(0, 4, -1) } },
			},
			Torso = {
				walk = v(0, 3, 2),
				attack = v(-9, 0, 0),
				special = {
					Stomp = { angles = v(5, 0, 4), hit = v(-7, 0, 0) },
					Laser = { turn = 0.3 },
					RocketRain = { angles = v(6, 0, 0) },
					Summon = { shake = v(0, 4, 0) },
				},
			},
			Head = {
				idle = v(0, 7, 0),
				special = { Laser = { angles = v(-8, 0, 0), turn = 0.4 }, RocketRain = { angles = v(14, 0, 0) } },
			},
			LeftArm = {
				walk = v(-11, 0, 0),
				idle = v(2, 0, 0),
				attack = v(95, 0, 0),
				special = { Stomp = { angles = v(-18, 0, 0) }, Laser = { angles = v(-12, 0, 0) }, RocketRain = { angles = v(140, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(30, 0, 0) } },
			},
			RightArm = {
				walk = v(11, 0, 0),
				idle = v(-2, 0, 0),
				attack = v(95, 0, 0),
				special = { Stomp = { angles = v(-18, 0, 0) }, Laser = { angles = v(-12, 0, 0) }, RocketRain = { angles = v(140, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(120, 0, 0), shake = v(12, 0, 0) } },
			},
		},
	}),

	-- Dragon: rears up and lands with a blow, breathes fire from left to right
	VolcanoDragon = bossA("VolcanoDragon", {
		scale = 0.85,
		back = 3,
		rootSize = v(9, 11, 10),
		rootHeight = 15,
		strideLength = 12,
		parents = { Neck = "Body", Core = "Neck", Head = "Neck", LeftVent = "Body", RightVent = "Body", LeftWing = "Body", RightWing = "Body", Tail = "Body" },
		motions = {
			Body = {
				walk = v(0, 0, 2.5),
				idleMove = v(0, 0.15, 0),
				attack = v(8, 0, 0),
				special = {
					Stomp = { angles = v(15, 0, 0), move = v(0, 3, 0), hit = v(-5, 0, 0), hitMove = v(0, -1, 0) },
					RocketRain = { angles = v(9, 0, 0), move = v(0, 1, 0) },
					Summon = { angles = v(5, 0, 0) },
				},
			},
			Neck = {
				idle = v(2, 3, 0),
				attack = v(-30, 0, 0),
				special = { Stomp = { angles = v(8, 0, 0), hit = v(-14, 0, 0) }, Laser = { angles = v(-6, 0, 0), turn = 0.35 }, RocketRain = { angles = v(10, 0, 0) }, Summon = { angles = v(8, 0, 0) }, FireFlight = { angles = v(-22, 0, 0) } },
			},
			Head = {
				idle = v(3, 5, 0),
				attack = v(-12, 0, 0),
				special = { Laser = { angles = v(-16, 0, 0), turn = 0.4 }, RocketRain = { angles = v(28, 0, 0), shake = v(3, 0, 0) }, Summon = { angles = v(24, 0, 0), shake = v(5, 0, 0) }, FireFlight = { angles = v(-14, 0, 0) } },
			},
			LeftWing = {
				idle = v(0, 0, 9),
				idleSpeed = 2.2,
				special = { Stomp = { angles = v(0, 0, -24), hit = v(0, 0, 34) }, Laser = { angles = v(0, 0, 12) }, RocketRain = { angles = v(0, 0, -20), shake = v(0, 0, 12) }, Summon = { shake = v(0, 0, 22) }, FireFlight = { angles = v(0, 0, 10), shake = v(0, 0, 30) } },
			},
			RightWing = {
				idle = v(0, 0, -9),
				idleSpeed = 2.2,
				special = { Stomp = { angles = v(0, 0, 24), hit = v(0, 0, -34) }, Laser = { angles = v(0, 0, -12) }, RocketRain = { angles = v(0, 0, 20), shake = v(0, 0, -12) }, Summon = { shake = v(0, 0, -22) }, FireFlight = { angles = v(0, 0, -10), shake = v(0, 0, -30) } },
			},
			Tail = { walk = v(0, 8, 0), idle = v(0, 10, 0), idleSpeed = 1.2 },
			LeftFrontLeg = { walk = v(22, 0, 0), attack = v(40, 0, 0), special = { Stomp = { angles = v(38, 0, 0), move = v(0, 6, 0) } } },
			RightFrontLeg = { walk = v(-22, 0, 0), special = { Stomp = { angles = v(38, 0, 0), move = v(0, 6, 0) } } },
			LeftBackLeg = { walk = v(-22, 0, 0) },
			RightBackLeg = { walk = v(22, 0, 0) },
		},
	}),

	-- Worm: pulls itself forward with its scythes; dives into the ground and shoots up again
	CraterWorm = bossA("CraterWorm", {
		scale = 0.85,
		back = 2,
		rootSize = v(8, 14, 6),
		rootHeight = 11,
		strideLength = 10,
		parents = { Neck = "Body", LeftVent = "Neck", RightVent = "Neck", Head = "Neck", Core = "Head", LeftArm = "Body", RightArm = "Body" },
		motions = {
			Body = {
				walk = v(3, 0, 0),
				idle = v(1, 0, 1.5),
				special = { Stomp = { move = v(0, -13, 0), shake = v(0, 0, 2), hitMove = v(0, 4, 0) }, Summon = { shake = v(0, 4, 0) } },
			},
			Neck = {
				walk = v(5, 0, 0),
				idle = v(3, 0, 3),
				idleSpeed = 1.2,
				attack = v(-24, 0, 0),
				special = { Laser = { angles = v(5, 0, 0), turn = 0.25 }, RocketRain = { angles = v(12, 0, 0) }, Summon = { angles = v(-12, 0, 0) } },
			},
			Head = {
				idle = v(4, 4, 0),
				idleSpeed = 1.5,
				attack = v(-14, 0, 0),
				special = { Laser = { angles = v(-12, 0, 0), turn = 0.4 }, RocketRain = { angles = v(22, 0, 0), shake = v(4, 0, 0) } },
			},
			LeftArm = {
				walk = v(24, 0, 0),
				idle = v(3, 0, 0),
				attack = v(-35, 0, 0),
				special = { Stomp = { angles = v(40, 0, 0) }, RocketRain = { angles = v(50, 0, 0), hit = v(-10, 0, 0) }, Summon = { angles = v(20, 0, 0), shake = v(22, 0, 0) } },
			},
			RightArm = {
				walk = v(-24, 0, 0),
				idle = v(-3, 0, 0),
				attack = v(-35, 0, 0),
				special = { Stomp = { angles = v(40, 0, 0) }, RocketRain = { angles = v(50, 0, 0), hit = v(-10, 0, 0) }, Summon = { angles = v(20, 0, 0), shake = v(-22, 0, 0) } },
			},
			Tail = {
				idle = v(0, 12, 4),
				idleSpeed = 1.2,
				special = { Stomp = { move = v(0, -16, 0), hitMove = v(0, 3, 0) }, Summon = { shake = v(0, 14, 0) } },
			},
		},
	}),

	-- Mammoth: rears, blows ice through its trunk, shakes the icicles off the ship
	IceMammoth = bossA("IceMammoth", {
		scale = 0.8,
		back = 11.5,
		rootSize = v(9, 12, 8),
		rootHeight = 15,
		strideLength = 13,
		parents = { LeftVent = "Body", RightVent = "Body", Ship = "Body", Tail = "Body", Head = "Body", Core = "Head", Trunk = "Head", LeftEar = "Head", RightEar = "Head" },
		motions = {
			Body = {
				walk = v(0, 0, 3),
				idleMove = v(0, 0.12, 0),
				special = {
					Stomp = { angles = v(16, 0, 0), move = v(0, 2.5, 0), hit = v(-4, 0, 0), hitMove = v(0, -0.8, 0) },
					RocketRain = { shake = v(0, 0, 5) },
				},
			},
			Ship = { walk = v(0, 0, 1.5), special = { RocketRain = { shake = v(0, 0, 4) } } },
			Head = {
				walk = v(3, 0, 0),
				idle = v(2, 4, 0),
				attack = v(24, 0, 0),
				special = { Stomp = { angles = v(10, 0, 0), hit = v(-10, 0, 0) }, Laser = { angles = v(-6, 0, 0), turn = 0.4 }, RocketRain = { shake = v(0, 7, 0) }, Summon = { angles = v(16, 0, 0) } },
			},
			Trunk = {
				idle = v(5, 0, 5),
				attack = v(40, 0, 0),
				special = { Stomp = { angles = v(40, 0, 0) }, Laser = { angles = v(42, 0, 0) }, Summon = { angles = v(85, 0, 0), shake = v(6, 0, 0) } },
			},
			LeftEar = { idle = v(0, 8, 0), idleSpeed = 2, special = { Summon = { shake = v(0, 18, 0) } } },
			RightEar = { idle = v(0, -8, 0), idleSpeed = 2, special = { Summon = { shake = v(0, -18, 0) } } },
			Tail = { idle = v(0, 0, 14), idleSpeed = 2 },
			LeftFrontLeg = { walk = v(20, 0, 0), special = { Stomp = { angles = v(34, 0, 0), move = v(0, 5, 0) } } },
			RightFrontLeg = { walk = v(-20, 0, 0), special = { Stomp = { angles = v(34, 0, 0), move = v(0, 5, 0) } } },
			LeftBackLeg = { walk = v(-20, 0, 0) },
			RightBackLeg = { walk = v(20, 0, 0) },
		},
	}),

	-- Kraken: six arms walk, two fight: one slaps, the other swings half a ship
	Kraken = bossA("Kraken", {
		scale = 0.85,
		back = 3,
		rootSize = v(8, 11, 8),
		rootHeight = 14,
		strideLength = 9,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Eyes = "Body", Mantle = "Body", LeftArm = "Body", RightArm = "Body" },
		motions = {
			Body = {
				walk = v(0, 0, 2),
				idleMove = v(0, 0.3, 0),
				special = { Stomp = { move = v(0, 1.5, 0), hitMove = v(0, -1.5, 0) }, Laser = { turn = 0.2 }, Summon = { shake = v(0, 4, 0) } },
			},
			Mantle = {
				idle = v(3, 0, 2),
				walk = v(5, 0, 0),
				special = { Stomp = { angles = v(6, 0, 0), hit = v(-12, 0, 0) }, Laser = { angles = v(-7, 0, 0) }, RocketRain = { angles = v(8, 0, 0) } },
			},
			LeftArm = {
				idle = v(6, 0, 4),
				attack = v(-60, 0, 0),
				special = { Stomp = { angles = v(22, 0, 0), hit = v(-70, 0, 0) }, RocketRain = { angles = v(14, 0, 0), shake = v(8, 0, 0) }, Summon = { shake = v(0, 0, 14) } },
			},
			RightArm = {
				idle = v(-5, 0, 4),
				special = { Stomp = { angles = v(18, 0, 0), hit = v(-60, 0, 0) }, RocketRain = { angles = v(18, 0, 0), shake = v(12, 0, 0) }, Summon = { angles = v(10, 0, 0) } },
			},
			LeftLeg1 = { walk = v(0, -14, 0), walkLift = v(0, 0, -14) },
			LeftLeg2 = { walk = v(0, -14, 0), walkLift = v(0, 0, -14), walkPhase = 0.5 },
			LeftLeg3 = { walk = v(0, -14, 0), walkLift = v(0, 0, -14) },
			RightLeg1 = { walk = v(0, 14, 0), walkLift = v(0, 0, 14), walkPhase = 0.5 },
			RightLeg2 = { walk = v(0, 14, 0), walkLift = v(0, 0, 14) },
			RightLeg3 = { walk = v(0, 14, 0), walkLift = v(0, 0, 14), walkPhase = 0.5 },
		},
	}),

	-- Pharaoh on a lion's body: rears up, his sun disc turns along with the beam
	SandPharaoh = bossB("SandPharaoh", {
		scale = 0.85,
		back = 3,
		rootSize = v(9, 14, 9),
		rootHeight = 16,
		strideLength = 12,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Head = "Body", LeftArm = "Body", RightArm = "Body", Tail = "Body" },
		motions = {
			Body = {
				walk = v(0, 0, 2),
				idleMove = v(0, 0.12, 0),
				special = {
					Stomp = { angles = v(10, 0, 0), move = v(0, 1, 0), hit = v(-4, 0, 0), hitMove = v(0, -0.8, 0) },
					Laser = { turn = 0.25 },
					Summon = { shake = v(0, 3, 0) },
				},
			},
			Head = {
				idle = v(0, 6, 0),
				special = { Laser = { angles = v(-8, 0, 0), turn = 0.4 }, RocketRain = { angles = v(14, 0, 0) }, Summon = { angles = v(8, 0, 0) } },
			},
			LeftArm = {
				walk = v(-5, 0, 0),
				idle = v(3, 0, 0),
				special = { Stomp = { angles = v(25, 0, 0), hit = v(-15, 0, 0) }, Laser = { angles = v(18, 0, 0) }, RocketRain = { angles = v(75, 0, 0) }, Summon = { angles = v(45, 0, 0), shake = v(8, 0, 0) } },
			},
			RightArm = {
				walk = v(5, 0, 0),
				idle = v(-3, 0, 0),
				attack = v(70, 0, 0),
				special = { Stomp = { angles = v(50, 0, 0), hit = v(-25, 0, 0) }, Laser = { angles = v(-10, 0, 0) }, RocketRain = { angles = v(75, 0, 0), shake = v(6, 0, 0) }, Summon = { angles = v(20, 0, 0) } },
			},
			LeftFrontLeg = { walk = v(22, 0, 0), special = { Stomp = { angles = v(36, 0, 0), move = v(0, 5, 0) } } },
			RightFrontLeg = { walk = v(-22, 0, 0), special = { Stomp = { angles = v(36, 0, 0), move = v(0, 5, 0) } } },
			LeftBackLeg = { walk = v(-22, 0, 0) },
			RightBackLeg = { walk = v(22, 0, 0) },
			Tail = { idle = v(0, 12, 0), idleSpeed = 1.3, special = { Summon = { shake = v(0, 16, 0) } } },
		},
	}),

	-- Ghost with a lighthouse as its body: floats, lifts its lantern for the beam
	GhostKeeper = bossB("GhostKeeper", {
		scale = 0.8,
		back = 3,
		rootSize = v(9, 16, 8),
		rootHeight = 18,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Head = "Body", LeftArm = "Body", RightArm = "Body" },
		motions = {
			Body = {
				idleMove = v(0, 1, 0),
				idleSpeed = 1.4,
				idle = v(0, 0, 2),
				lean = v(-6, 0, 0),
				special = { Stomp = { move = v(0, 3, 0), hitMove = v(0, -1.5, 0) }, Laser = { turn = 0.3 }, RocketRain = { move = v(0, 2, 0) }, Summon = { shake = v(0, 5, 0) } },
			},
			Head = {
				idle = v(0, 10, 0),
				special = { Stomp = { angles = v(10, 0, 0), hit = v(-10, 0, 0) }, Laser = { angles = v(-8, 0, 0), turn = 0.4 }, RocketRain = { angles = v(12, 0, 0) }, Summon = { shake = v(0, 12, 0) } },
			},
			LeftArm = {
				idle = v(6, 0, 4),
				special = { Stomp = { angles = v(15, 0, 0) }, Laser = { angles = v(40, 0, 0), turn = 0.2 }, RocketRain = { angles = v(20, 0, 0) }, Summon = { angles = v(25, 0, 0), shake = v(0, 0, 14) } },
			},
			RightArm = {
				idle = v(-4, 0, 0),
				attack = v(55, 0, 0),
				special = { Stomp = { angles = v(30, 0, 0), move = v(0, 3, 0), hit = v(-8, 0, 0) }, RocketRain = { angles = v(65, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(15, 0, 0) } },
			},
		},
	}),

	-- Temple that walks on its fists: both fists up and down, its stones rattle
	TempleGolem = bossB("TempleGolem", {
		scale = 0.8,
		back = 1.5,
		rootSize = v(12, 14, 8),
		rootHeight = 16,
		strideLength = 12,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Head = "Body", LeftArm = "Body", RightArm = "Body" },
		motions = {
			Body = {
				walk = v(0, 3, 2),
				idleMove = v(0, 0.12, 0),
				attack = v(-5, 0, 0),
				special = { Stomp = { angles = v(12, 0, 0), move = v(0, 1, 0), hit = v(-7, 0, 0) }, Laser = { turn = 0.25 }, RocketRain = { shake = v(0, 0, 3) }, Summon = { shake = v(0, 3, 0) } },
			},
			Head = {
				idle = v(0, 6, 0),
				special = { Stomp = { angles = v(8, 0, 0), hit = v(-6, 0, 0) }, Laser = { angles = v(-5, 0, 0), turn = 0.4 }, RocketRain = { angles = v(12, 0, 0) }, Summon = { shake = v(4, 0, 0) } },
			},
			LeftArm = {
				walk = v(-16, 0, 0),
				attack = v(80, 0, 0),
				special = { Stomp = { angles = v(110, 0, 0), hit = v(5, 0, 0) }, RocketRain = { shake = v(5, 0, 0) }, Summon = { angles = v(40, 0, 0), shake = v(22, 0, 0) } },
			},
			RightArm = {
				walk = v(16, 0, 0),
				special = { Stomp = { angles = v(110, 0, 0), hit = v(5, 0, 0) }, RocketRain = { shake = v(-5, 0, 0) }, Summon = { angles = v(40, 0, 0), shake = v(-22, 0, 0) } },
			},
			LeftLeg = { walk = v(18, 0, 0) },
			RightLeg = { walk = v(-18, 0, 0) },
		},
	}),

	-- Thunderbird: jumps up and claps its wings together in front
	StormPhoenix = bossB("StormPhoenix", {
		scale = 0.85,
		back = 1,
		rootSize = v(10, 12, 9),
		rootHeight = 18,
		strideLength = 9,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Head = "Body", LeftWing = "Body", RightWing = "Body", Tail = "Body", LeftLeg = "Body", RightLeg = "Body" },
		motions = {
			Body = {
				walk = v(2, 0, 4),
				idleMove = v(0, 0.2, 0),
				attack = v(-16, 0, 0),
				special = { Stomp = { angles = v(10, 0, 0), move = v(0, 3, 0), hit = v(-6, 0, 0) }, Laser = { turn = 0.2 }, RocketRain = { angles = v(8, 0, 0), move = v(0, 2, 0) }, Summon = { angles = v(6, 0, 0) } },
			},
			Head = {
				walk = v(5, 0, 0),
				idle = v(3, 9, 0),
				attack = v(-26, 0, 0),
				special = { Stomp = { angles = v(10, 0, 0), hit = v(-12, 0, 0) }, Laser = { angles = v(-12, 0, 0), turn = 0.45 }, RocketRain = { angles = v(20, 0, 0) }, Summon = { angles = v(26, 0, 0), shake = v(4, 0, 0) } },
			},
			LeftWing = {
				idle = v(0, 0, 7),
				idleSpeed = 1.8,
				special = { Stomp = { angles = v(0, 25, -10), hit = v(0, -55, 25) }, Laser = { angles = v(0, 12, 8) }, RocketRain = { shake = v(0, 0, 14) }, Summon = { angles = v(0, 0, -8), shake = v(0, 0, 10) } },
			},
			RightWing = {
				idle = v(0, 0, -7),
				idleSpeed = 1.8,
				special = { Stomp = { angles = v(0, -25, 10), hit = v(0, 55, -25) }, Laser = { angles = v(0, -12, -8) }, RocketRain = { shake = v(0, 0, -14) }, Summon = { angles = v(0, 0, 8), shake = v(0, 0, -10) } },
			},
			Tail = { idle = v(4, 6, 0), idleSpeed = 1.2 },
			LeftLeg = { walk = v(26, 0, 0), special = { Stomp = { angles = v(-20, 0, 0) }, RocketRain = { angles = v(-20, 0, 0) } } },
			RightLeg = { walk = v(-26, 0, 0), special = { Stomp = { angles = v(-20, 0, 0) }, RocketRain = { angles = v(-20, 0, 0) } } },
		},
	}),

	-- King of shadows: plants his scythe, or sweeps it along with the dark beam
	ShadowKing = bossB("ShadowKing", {
		scale = 0.85,
		back = 2,
		rootSize = v(9, 16, 5),
		rootHeight = 18,
		strideLength = 15,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso", Cape = "Torso" },
		motions = {
			LeftLeg = { walk = v(20, 0, 0) },
			RightLeg = { walk = v(-20, 0, 0) },
			Torso = {
				walk = v(0, 4, 1.5),
				attack = v(-8, 0, 0),
				special = { Stomp = { angles = v(5, 0, 0), hit = v(-10, 0, 0) }, Laser = { turn = 0.15 }, RocketRain = { angles = v(6, 0, 0) }, Summon = { angles = v(-6, 0, 0) } },
			},
			Head = {
				idle = v(0, 7, 2),
				special = { Laser = { angles = v(-6, 0, 0), turn = 0.35 }, RocketRain = { angles = v(16, 0, 0) }, Summon = { angles = v(-10, 0, 0), shake = v(0, 5, 0) } },
			},
			LeftArm = {
				walk = v(-14, 0, 0),
				idle = v(3, 0, 0),
				special = { Stomp = { angles = v(-20, 0, 0) }, RocketRain = { angles = v(150, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(60, 0, 0), shake = v(8, 0, 0) } },
			},
			RightArm = {
				walk = v(6, 0, 0),
				idle = v(-2, 0, 0),
				attack = v(75, 0, 0),
				special = { Stomp = { angles = v(30, 0, 0), move = v(0, 5, 0), hitMove = v(0, -1, 0) }, Laser = { angles = v(55, 0, 0), turn = 0.6 }, RocketRain = { angles = v(15, 0, 0) }, Summon = { angles = v(15, 0, 0) } },
			},
			Cape = { walk = v(4, 0, 0), idle = v(-3, 0, 1.5), lean = v(-7, 0, 0), idleSpeed = 1.5, special = { Stomp = { hit = v(-14, 0, 0) }, Summon = { angles = v(-10, 0, 0), shake = v(-3, 0, 0) } } },
		},
	}),

	-- Captain on the bow of his ship: floats and rolls like a ship, shoots with his cannon arm
	GhostCaptain = bossC("GhostCaptain", {
		scale = 0.8,
		back = 5,
		rootSize = v(9, 16, 9),
		rootHeight = 18,
		parents = { LeftVent = "Body", RightVent = "Body", Sail = "Body", Torso = "Body", Core = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso" },
		motions = {
			Body = {
				idle = v(2, 0, 3),
				idleMove = v(0, 0.8, 0),
				idleSpeed = 1.2,
				lean = v(-4, 0, 0),
				special = { Stomp = { angles = v(8, 0, 0), move = v(0, 2, 0), hit = v(-5, 0, 0), hitMove = v(0, -1.2, 0) }, Summon = { shake = v(0, 0, 3) } },
			},
			Sail = { idle = v(4, 0, 0), idleSpeed = 1.6, lean = v(6, 0, 0), special = { Stomp = { hit = v(-10, 0, 0) }, Summon = { shake = v(6, 0, 0) } } },
			Torso = {
				idle = v(0, 3, 0),
				attack = v(-6, 0, 0),
				special = { Laser = { turn = 0.2 }, RocketRain = { angles = v(6, 0, 0) }, Summon = { angles = v(5, 0, 0) } },
			},
			Head = {
				idle = v(0, 8, 2),
				special = { Laser = { angles = v(-6, 0, 0), turn = 0.35 }, RocketRain = { angles = v(14, 0, 0) }, Summon = { angles = v(12, 0, 0), shake = v(0, 6, 0) } },
			},
			LeftArm = {
				idle = v(3, 0, 0),
				special = { Stomp = { angles = v(-10, 0, 0) }, RocketRain = { angles = v(55, 0, 0), shake = v(7, 0, 0) }, Summon = { angles = v(20, 0, 0) } },
			},
			RightArm = {
				idle = v(-3, 0, 2),
				attack = v(-75, 0, 0),
				special = { Stomp = { angles = v(25, 0, 0), hit = v(-85, 0, 0) }, Laser = { angles = v(-60, 0, 0), turn = 0.6 }, RocketRain = { angles = v(15, 0, 0) }, Summon = { angles = v(30, 0, 0), shake = v(0, 0, 10) } },
			},
		},
	}),

	-- Slime in a piece of sewer: waddles, slams its street lamp, sprays and shoots from its pipe arm
	SewerGiant = bossC("SewerGiant", {
		scale = 0.8,
		back = 2,
		rootSize = v(14, 16, 9),
		rootHeight = 17,
		strideLength = 12,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Head = "Body", LeftArm = "Body", RightArm = "Body" },
		motions = {
			LeftLeg = { walk = v(20, 0, 0) },
			RightLeg = { walk = v(-20, 0, 0) },
			Body = {
				walk = v(0, 3, 4),
				idleMove = v(0, 0.15, 0),
				attack = v(-6, 0, 0),
				special = { Stomp = { angles = v(8, 0, 0), hit = v(-7, 0, 0) }, Laser = { turn = 0.2 }, RocketRain = { angles = v(-4, 0, 0), shake = v(0, 0, 2) }, Summon = { shake = v(0, 3, 0) } },
			},
			Head = {
				walk = v(0, -3, 4),
				idle = v(0, 7, 3),
				special = { Stomp = { angles = v(6, 0, 0) }, Laser = { angles = v(-5, 0, 0), turn = 0.35 }, RocketRain = { angles = v(10, 0, 0) }, Summon = { angles = v(14, 0, 0), shake = v(4, 0, 0) } },
			},
			LeftArm = {
				walk = v(-10, 0, 0),
				idle = v(3, 0, 0),
				special = { Stomp = { angles = v(20, 0, 0) }, Laser = { angles = v(22, 0, 0), turn = 0.3 }, RocketRain = { angles = v(80, 0, 0), shake = v(8, 0, 0) }, Summon = { angles = v(30, 0, 0), shake = v(0, 0, 6) } },
			},
			RightArm = {
				walk = v(8, 0, 0),
				idle = v(-2, 0, 0),
				attack = v(-60, 0, 0),
				special = { Stomp = { angles = v(60, 0, 0), hit = v(-65, 0, 0) }, RocketRain = { angles = v(15, 0, 0) }, Summon = { angles = v(40, 0, 0), shake = v(10, 0, 0) } },
			},
		},
	}),

	-- Sea serpent: glides on its coil, opens its mouth for the water jet, spreads its fins to call the crew
	Leviathan = bossC("Leviathan", {
		scale = 0.82,
		back = 3.5,
		rootSize = v(12, 18, 12),
		rootHeight = 18,
		parents = { Neck = "Body", Core = "Neck", LeftVent = "Neck", RightVent = "Neck", LeftFin = "Neck", RightFin = "Neck", Head = "Neck", Jaw = "Head", Tail = "Body" },
		motions = {
			Body = {
				idle = v(0, 4, 0),
				idleSpeed = 1,
				special = { Stomp = { move = v(0, 1, 0), hitMove = v(0, -1.5, 0) } },
			},
			Neck = {
				idle = v(2, 0, 4),
				idleSpeed = 1.1,
				attack = v(-14, 0, 0),
				special = { Stomp = { angles = v(9, 0, 0), hit = v(-12, 0, 0) }, Laser = { turn = 0.15 }, RocketRain = { angles = v(5, 0, 0) }, Summon = { angles = v(5, 0, 0), shake = v(0, 0, 2) } },
			},
			Head = {
				idle = v(3, 7, 0),
				idleSpeed = 1.4,
				attack = v(-18, 0, 0),
				special = { Stomp = { angles = v(10, 0, 0), hit = v(-8, 0, 0) }, Laser = { angles = v(4, 0, 0), turn = 0.45 }, RocketRain = { angles = v(28, 0, 0) }, Summon = { angles = v(24, 0, 0), shake = v(3, 0, 0) } },
			},
			Jaw = {
				idle = v(-4, 0, 0),
				idleSpeed = 1.4,
				attack = v(-24, 0, 0),
				special = { Stomp = { angles = v(-12, 0, 0) }, Laser = { angles = v(-26, 0, 0) }, RocketRain = { angles = v(-20, 0, 0) }, Summon = { angles = v(-26, 0, 0), shake = v(4, 0, 0) } },
			},
			LeftFin = {
				idle = v(0, 7, 0),
				idleSpeed = 1.5,
				special = { Stomp = { angles = v(0, 18, 0), hit = v(0, -20, 0) }, RocketRain = { shake = v(0, 10, 0) }, Summon = { shake = v(0, 16, 0) } },
			},
			RightFin = {
				idle = v(0, -7, 0),
				idleSpeed = 1.5,
				special = { Stomp = { angles = v(0, -18, 0), hit = v(0, 20, 0) }, RocketRain = { shake = v(0, -10, 0) }, Summon = { shake = v(0, -16, 0) } },
			},
			Tail = { idle = v(4, 0, 9), idleSpeed = 1.2, special = { Stomp = { angles = v(0, 0, 10), hit = v(-22, 0, 0) }, RocketRain = { shake = v(0, 0, 12) } } },
		},
	}),
	-- De Sloper: demolition zombie in a digger cab, swings the wrecking ball
	Demolisher = bossExpA("Demolisher", {
		scale = 0.8,
		back = 2.5,
		rootSize = v(9, 16, 5),
		rootHeight = 17,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso" },
		motions = {
			LeftLeg = { walk = v(17, 0, 0) },
			RightLeg = { walk = v(-17, 0, 0), special = { Stomp = { angles = v(30, 0, 0), move = v(0, 3, -1) } } },
			Torso = {
				walk = v(0, 3, 2),
				attack = v(-9, 0, 0),
				special = { Stomp = { angles = v(5, 0, 3), hit = v(-7, 0, 0) }, Laser = { turn = 0.3 }, RocketRain = { angles = v(6, 0, 0) }, Summon = { shake = v(0, 4, 0) } },
			},
			Head = {
				idle = v(0, 7, 0),
				special = { Laser = { angles = v(-8, 0, 0), turn = 0.4 }, RocketRain = { angles = v(14, 0, 0) }, Summon = { angles = v(-10, 0, 0), shake = v(0, 5, 0) } },
			},
			LeftArm = {
				walk = v(-11, 0, 0),
				idle = v(2, 0, 0),
				special = { Stomp = { angles = v(-18, 0, 0) }, RocketRain = { angles = v(120, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(100, 0, 0), shake = v(10, 0, 0) } },
			},
			RightArm = {
				walk = v(11, 0, 0),
				idle = v(-2, 0, 0),
				attack = v(80, 0, 0),
				special = { Stomp = { angles = v(60, 0, 0), hit = v(-60, 0, 0) }, Laser = { angles = v(50, 0, 0), turn = 0.6 }, RocketRain = { angles = v(20, 0, 0) }, Summon = { angles = v(30, 0, 0) } },
			},
		},
	}),

	-- De Ploegbaas: zombie foreman grown into a mobile crane, grabs with the claw
	Foreman = bossExpB("Foreman", {
		scale = 0.8,
		back = 3,
		rootSize = v(9, 16, 5),
		rootHeight = 17,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso" },
		motions = {
			LeftLeg = { walk = v(17, 0, 0) },
			RightLeg = { walk = v(-17, 0, 0), special = { Stomp = { angles = v(30, 0, 0), move = v(0, 3, -1) } } },
			Torso = {
				walk = v(0, 3, 2),
				attack = v(-9, 0, 0),
				special = { Stomp = { angles = v(5, 0, 3), hit = v(-7, 0, 0) }, Laser = { turn = 0.3 }, RocketRain = { angles = v(6, 0, 0) }, Summon = { shake = v(0, 4, 0) } },
			},
			Head = {
				idle = v(0, 7, 0),
				special = { Laser = { angles = v(-8, 0, 0), turn = 0.4 }, RocketRain = { angles = v(14, 0, 0) }, Summon = { angles = v(-10, 0, 0), shake = v(0, 5, 0) } },
			},
			LeftArm = {
				walk = v(-11, 0, 0),
				idle = v(2, 0, 0),
				special = { Stomp = { angles = v(-18, 0, 0) }, RocketRain = { angles = v(120, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(100, 0, 0), shake = v(10, 0, 0) } },
			},
			RightArm = {
				walk = v(11, 0, 0),
				idle = v(-2, 0, 0),
				attack = v(80, 0, 0),
				special = { Stomp = { angles = v(60, 0, 0), hit = v(-60, 0, 0) }, Laser = { angles = v(50, 0, 0), turn = 0.6 }, RocketRain = { angles = v(20, 0, 0) }, Summon = { angles = v(30, 0, 0) } },
			},
		},
	}),

	-- De Proefreus: mutated soldier in a torn lab suit
	TestGiant = bossExpC("TestGiant", {
		scale = 0.8,
		back = 2,
		rootSize = v(9, 16, 5),
		rootHeight = 17,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso" },
		motions = {
			LeftLeg = { walk = v(17, 0, 0) },
			RightLeg = { walk = v(-17, 0, 0), special = { Stomp = { angles = v(30, 0, 0), move = v(0, 3, -1) } } },
			Torso = {
				walk = v(0, 3, 2),
				attack = v(-9, 0, 0),
				special = { Stomp = { angles = v(5, 0, 3), hit = v(-7, 0, 0) }, Laser = { turn = 0.3 }, RocketRain = { angles = v(6, 0, 0) }, Summon = { shake = v(0, 4, 0) } },
			},
			Head = {
				idle = v(0, 7, 0),
				special = { Laser = { angles = v(-8, 0, 0), turn = 0.4 }, RocketRain = { angles = v(14, 0, 0) }, Summon = { angles = v(-10, 0, 0), shake = v(0, 5, 0) } },
			},
			LeftArm = {
				walk = v(-11, 0, 0),
				idle = v(2, 0, 0),
				special = { Stomp = { angles = v(-18, 0, 0) }, RocketRain = { angles = v(120, 0, 0), shake = v(5, 0, 0) }, Summon = { angles = v(100, 0, 0), shake = v(10, 0, 0) } },
			},
			RightArm = {
				walk = v(11, 0, 0),
				idle = v(-2, 0, 0),
				attack = v(80, 0, 0),
				special = { Stomp = { angles = v(60, 0, 0), hit = v(-60, 0, 0) }, Laser = { angles = v(50, 0, 0), turn = 0.6 }, RocketRain = { angles = v(20, 0, 0) }, Summon = { angles = v(30, 0, 0) } },
			},
		},
	}),
} :: { [string]: EnemyMotions.ModelConfig }
