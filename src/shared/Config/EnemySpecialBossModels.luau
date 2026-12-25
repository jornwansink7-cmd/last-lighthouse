--!strict
-- The voxel bodies of the special bosses of level 5 (Config/SpecialBosses). Shapes:
-- assets/blender/boss_shapes_s1.py and _s2.py; all ten are imported together (BossSpecial.fbx). As long as
-- their meshes are not in EnemyMeshParts they are left out here and the bosses keep their placeholder.
-- Bodies move only a little during attacks: the server aims at the weak points in their resting place.

local EnemyMeshParts = require(script.Parent.EnemyMeshParts)
local EnemyMotions = require(script.Parent.EnemyMotions)

local v = Vector3.new

local TEXTURE = "rbxassetid://99336580811881" -- the palette as imported with BossSpecial.fbx

local ON_TORSO = {
	Core = "Torso",
	LeftVent = "Torso",
	RightVent = "Torso",
	Head = "Torso",
	SecondHead = "Torso",
	LeftArm = "Torso",
	RightArm = "Torso",
	Cape = "Torso",
	Jaw = "Head",
}

local configs: { [string]: EnemyMotions.Changes } = {
	-- Throws his arms up for sparks, points his sceptre with the beam, stamps the current into the floor
	PowerKing = {
		scale = 0.8,
		back = 2,
		rootSize = v(9, 16, 5),
		rootHeight = 17,
		parents = ON_TORSO,
		motions = {
			LeftLeg = { walk = v(15, 0, 0) },
			RightLeg = { walk = v(-15, 0, 0), special = { Stomp = { angles = v(30, 0, 0), move = v(0, 3, -1) } } },
			Torso = {
				walk = v(0, 3, 2),
				attack = v(-8, 0, 0),
				special = { Stomp = { angles = v(4, 0, 3), hit = v(-6, 0, 0) }, Laser = { turn = 0.25 }, RocketRain = { angles = v(4, 0, 0), shake = v(0, 1, 1) } },
			},
			Cape = { idle = v(-3, 0, 0), lean = v(-8, 0, 0) },
			Head = { idle = v(0, 7, 0), special = { Laser = { turn = 0.4 }, RocketRain = { angles = v(12, 0, 0) } } },
			LeftArm = {
				walk = v(-11, 0, 0),
				idle = v(2, 0, 0),
				attack = v(90, 0, 0),
				special = { Stomp = { angles = v(-18, 0, 0) }, RocketRain = { angles = v(150, 0, 0), shake = v(6, 0, 0) } },
			},
			RightArm = {
				walk = v(5, 0, 0),
				special = { Stomp = { angles = v(20, 0, 0), hit = v(-20, 0, 0) }, Laser = { angles = v(45, 0, 0), turn = 0.6 }, RocketRain = { angles = v(60, 0, 0), shake = v(4, 0, 0) } },
			},
		},
	},
	-- Beats the ground with both fists, scoops up lava, tucks in its head and rolls forward
	LavaGolem = {
		scale = 0.8,
		back = 2,
		rootSize = v(10, 15, 6),
		rootHeight = 16,
		parents = ON_TORSO,
		motions = {
			LeftLeg = { walk = v(14, 0, 0) },
			RightLeg = { walk = v(-14, 0, 0) },
			Torso = {
				walk = v(0, 4, 3),
				attack = v(-8, 0, 0),
				special = { Stomp = { angles = v(7, 0, 0), hit = v(-8, 0, 0) }, RocketRain = { angles = v(5, 0, 0) }, Charge = { angles = v(-9, 0, 0), shake = v(0, 2, 2) } },
			},
			Head = { idle = v(0, 6, 0), special = { Charge = { angles = v(-14, 0, 0) }, RocketRain = { angles = v(10, 0, 0) } } },
			LeftArm = {
				walk = v(-13, 0, 0),
				attack = v(90, 0, 0),
				special = { Stomp = { angles = v(150, 0, 0), hit = v(-10, 0, 0) }, RocketRain = { angles = v(140, 0, 0), hit = v(-60, 0, 0) }, Charge = { angles = v(-35, 0, 0) } },
			},
			RightArm = {
				walk = v(13, 0, 0),
				attack = v(90, 0, 0),
				special = { Stomp = { angles = v(150, 0, 0), hit = v(-10, 0, 0) }, RocketRain = { angles = v(40, 0, 0), hit = v(20, 0, 0) }, Charge = { angles = v(-35, 0, 0) } },
			},
		},
	},
	-- Walks on its feelers; the ring turns all the time
	MotherShip = {
		scale = 0.8,
		back = 2,
		rootSize = v(14, 8, 14),
		rootHeight = 16,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Ring = "Body", Dome = "Body", Head = "Body", LeftArm = "Body", RightArm = "Body", LeftLeg = "Body", RightLeg = "Body" },
		motions = {
			Body = {
				idleMove = v(0, 0.4, 0),
				special = { Laser = { turn = 0.2 }, Summon = { shake = v(1, 0, 1) }, RocketRain = { angles = v(3, 0, 0), shake = v(0, 1, 1) } },
			},
			Ring = { spin = v(0, 45, 0) },
			Head = { idle = v(0, 14, 0), special = { Laser = { turn = 0.6 }, Summon = { shake = v(8, 0, 0) } } },
			LeftArm = { walk = v(16, 0, 0), attack = v(55, 0, 0), special = { Summon = { angles = v(10, 0, -12) }, RocketRain = { angles = v(30, 0, 0) } } },
			RightArm = { walk = v(-16, 0, 0), attack = v(55, 0, 0), special = { Summon = { angles = v(10, 0, 12) }, RocketRain = { angles = v(30, 0, 0) } } },
			LeftLeg = { walk = v(-16, 0, 0) },
			RightLeg = { walk = v(16, 0, 0) },
		},
	},
	-- Throws with one arm, lets itself fall, shakes the snow out of its fur
	SnowGiant = {
		scale = 0.8,
		back = 2,
		rootSize = v(10, 16, 6),
		rootHeight = 17,
		parents = ON_TORSO,
		motions = {
			LeftLeg = { walk = v(16, 0, 0) },
			RightLeg = { walk = v(-16, 0, 0) },
			Torso = {
				walk = v(0, 4, 3),
				attack = v(-8, 0, 0),
				special = { RocketRain = { angles = v(4, 6, 0) }, Stomp = { angles = v(6, 0, 0), move = v(0, 2, 0), hit = v(-7, 0, 0) }, Summon = { shake = v(0, 7, 3) } },
			},
			Head = { idle = v(0, 7, 0), special = { RocketRain = { angles = v(12, 0, 0) }, Summon = { shake = v(0, 12, 0) } } },
			LeftArm = {
				walk = v(-14, 0, 0),
				attack = v(85, 0, 0),
				special = { RocketRain = { angles = v(30, 0, 0) }, Stomp = { angles = v(120, 0, 0), hit = v(-20, 0, 0) }, Summon = { angles = v(15, 0, -20), shake = v(10, 0, 0) } },
			},
			RightArm = {
				walk = v(14, 0, 0),
				attack = v(85, 0, 0),
				special = { RocketRain = { angles = v(155, 0, 0), hit = v(-90, 0, 0) }, Stomp = { angles = v(120, 0, 0), hit = v(-20, 0, 0) }, Summon = { angles = v(15, 0, 20), shake = v(10, 0, 0) } },
			},
		},
	},
	-- Sways, bites, sweeps with its tail; pulls its head in before it dives
	GiantMoray = {
		scale = 0.8,
		back = 5,
		rootSize = v(9, 14, 9),
		rootHeight = 15,
		parents = { Tail = "Body", Neck = "Body", Core = "Neck", LeftVent = "Neck", RightVent = "Neck", Head = "Neck", Jaw = "Head" },
		motions = {
			Body = { walk = v(0, 5, 0) },
			Tail = { walk = v(0, 14, 0), idle = v(0, 6, 0), special = { Laser = { angles = v(0, 15, 0), turn = 0.8 }, Charge = { shake = v(0, 10, 0) } } },
			Neck = {
				idle = v(2, 0, 2),
				attack = v(-12, 0, 0),
				special = { Dive = { angles = v(-6, 0, 0) }, Laser = { turn = 0.15 }, Charge = { angles = v(5, 0, 0), hit = v(-12, 0, 0) }, RocketRain = { angles = v(5, 0, 0) } },
			},
			Head = {
				idle = v(0, 6, 0),
				attack = v(-10, 0, 0),
				special = { Dive = { angles = v(-30, 0, 0) }, Laser = { turn = 0.4 }, RocketRain = { angles = v(28, 0, 0), shake = v(3, 0, 0) } },
			},
			Jaw = { idle = v(4, 0, 0), attack = v(16, 0, 0), special = { RocketRain = { angles = v(-10, 0, 0) }, Dive = { angles = v(16, 0, 0) }, Charge = { angles = v(-8, 0, 0), hit = v(24, 0, 0) } } },
		},
	},
	-- Walks on four legs, spreads her wings for the riddle and before the leap
	Sphinx = {
		scale = 0.8,
		back = 4,
		rootSize = v(10, 12, 14),
		rootHeight = 16,
		strideLength = 18,
		parents = { Core = "Body", LeftVent = "Body", RightVent = "Body", Head = "Body", LeftWing = "Body", RightWing = "Body", Tail = "Body" },
		motions = {
			LeftFrontLeg = { walk = v(18, 0, 0), special = { Charge = { angles = v(35, 0, 0) } } },
			RightFrontLeg = {
				walk = v(-18, 0, 0),
				attack = v(60, 0, 0),
				special = { Stomp = { angles = v(65, 0, 0), hit = v(-10, 0, 0) }, Charge = { angles = v(35, 0, 0) } },
			},
			LeftBackLeg = { walk = v(-18, 0, 0), special = { Charge = { angles = v(-25, 0, 0) } } },
			RightBackLeg = { walk = v(18, 0, 0), special = { Charge = { angles = v(-25, 0, 0) } } },
			Body = { walk = v(1, 0, 2), special = { Stomp = { angles = v(5, 0, 3) }, Charge = { angles = v(4, 0, 0) } } },
			Head = { idle = v(0, 8, 0), special = { Laser = { turn = 0.7 }, Decoys = { angles = v(8, 0, 0) } } },
			LeftWing = { idle = v(0, 0, 4), special = { Decoys = { angles = v(0, 0, 35) }, Charge = { angles = v(0, 0, 40), shake = v(0, 0, 6) }, Stomp = { angles = v(0, 0, 18) } } },
			RightWing = { idle = v(0, 0, -4), special = { Decoys = { angles = v(0, 0, -35) }, Charge = { angles = v(0, 0, -40), shake = v(0, 0, 6) }, Stomp = { angles = v(0, 0, -18) } } },
			Tail = { idle = v(0, 14, 0), walk = v(0, 10, 0) },
		},
	},
	-- Floats; the shards keep circling round her
	MirrorGhost = {
		scale = 0.8,
		back = 2,
		rootSize = v(9, 16, 5),
		rootHeight = 18,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", LeftArm = "Torso", RightArm = "Torso", Skirt = "Torso", Shards = "Torso" },
		motions = {
			Torso = {
				idleMove = v(0, 0.6, 0),
				lean = v(-5, 0, 0),
				special = { Laser = { turn = 0.2 }, RocketRain = { angles = v(4, 0, 0) }, Summon = { shake = v(0, 3, 0) }, Decoys = { shake = v(0, 5, 0) } },
			},
			Skirt = { idle = v(3, 0, 2), lean = v(-10, 0, 0) },
			Shards = { spin = v(0, 30, 0) },
			Head = { idle = v(0, 8, 3), special = { Laser = { turn = 0.4 }, RocketRain = { angles = v(16, 0, 0) }, Summon = { angles = v(-12, 0, 0) } } },
			LeftArm = {
				idle = v(4, 0, 0),
				attack = v(70, 0, 0),
				special = { Decoys = { angles = v(20, 0, -50) }, RocketRain = { angles = v(110, 0, 0) }, Laser = { angles = v(25, 0, 0) }, Summon = { angles = v(60, 0, 0), shake = v(8, 0, 0) } },
			},
			RightArm = {
				idle = v(-4, 0, 0),
				attack = v(70, 0, 0),
				special = { Decoys = { angles = v(20, 0, 50) }, RocketRain = { angles = v(110, 0, 0) }, Laser = { angles = v(25, 0, 0) }, Summon = { angles = v(60, 0, 0), shake = v(8, 0, 0) } },
			},
		},
	},
	-- Rocks on its roots, throws its head back to spit, lashes with both vines
	CarnivorePlant = {
		scale = 0.8,
		back = 4,
		rootSize = v(9, 15, 8),
		rootHeight = 16,
		parents = ON_TORSO,
		motions = {
			LeftLeg = { walk = v(8, 6, 0) },
			RightLeg = { walk = v(-8, 6, 0) },
			Torso = { idle = v(2, 0, 2), walk = v(0, 3, 3), special = { Laser = { turn = 0.2 }, RocketRain = { angles = v(4, 0, 0) }, Summon = { shake = v(2, 0, 2) } } },
			Head = { idle = v(3, 6, 0), attack = v(-16, 0, 0), special = { RocketRain = { angles = v(30, 0, 0), hit = v(-30, 0, 0) }, Laser = { turn = 0.3 }, Summon = { shake = v(0, 8, 0) } } },
			Jaw = { idle = v(-5, 0, 0), attack = v(-22, 0, 0), special = { RocketRain = { angles = v(-18, 0, 0) }, Summon = { angles = v(-12, 0, 0) } } },
			LeftArm = {
				idle = v(6, 0, 3),
				attack = v(40, 0, 0),
				special = { Laser = { angles = v(15, 0, -20), turn = 0.7 }, Summon = { angles = v(40, 0, -15), shake = v(8, 0, 0) }, RocketRain = { angles = v(20, 0, 0) } },
			},
			RightArm = {
				idle = v(-6, 0, 3),
				attack = v(40, 0, 0),
				special = { Laser = { angles = v(15, 0, 20), turn = 0.7 }, Summon = { angles = v(40, 0, 15), shake = v(8, 0, 0) }, RocketRain = { angles = v(20, 0, 0) } },
			},
		},
	},
	-- Swims through the air above its own rain
	CloudWhale = {
		scale = 0.75,
		back = 9,
		rootSize = v(10, 10, 16),
		rootHeight = 17,
		parents = { Head = "Body", Core = "Head", LeftVent = "Head", RightVent = "Head", Jaw = "Head", LeftFin = "Body", RightFin = "Body", Tail = "Body", Rain = "Body" },
		motions = {
			Body = {
				idleMove = v(0, 0.8, 0),
				idle = v(1, 0, 1),
				special = { Stomp = { angles = v(3, 0, 0), hit = v(-4, 0, 0) }, RocketRain = { angles = v(3, 0, 0) }, Summon = { shake = v(0, 0, 2) } },
			},
			Head = { idle = v(1, 2, 0), special = { RocketRain = { angles = v(5, 0, 0) }, Summon = { angles = v(4, 0, 0) } } },
			Jaw = { idle = v(-3, 0, 0), attack = v(-18, 0, 0), special = { Summon = { angles = v(-16, 0, 0), shake = v(4, 0, 0) }, RocketRain = { angles = v(-8, 0, 0) } } },
			LeftFin = { idle = v(0, 0, 12), walk = v(0, 0, 8), special = { Dive = { angles = v(0, 0, -30) }, Stomp = { angles = v(0, 0, 20) } } },
			RightFin = { idle = v(0, 0, -12), walk = v(0, 0, -8), special = { Dive = { angles = v(0, 0, 30) }, Stomp = { angles = v(0, 0, -20) } } },
			Tail = { idle = v(9, 0, 0), walk = v(6, 0, 0), special = { Stomp = { angles = v(-30, 0, 0), hit = v(35, 0, 0) }, Dive = { angles = v(-25, 0, 0) } } },
			Rain = { fall = 3 },
		},
	},
	-- Two heads that look different ways, two scythes that move in turn
	ShadowTwins = {
		scale = 0.8,
		back = 2,
		rootSize = v(9, 16, 5),
		rootHeight = 17,
		parents = { Core = "Torso", LeftVent = "Torso", RightVent = "Torso", Head = "Torso", SecondHead = "Torso", LeftArm = "Torso", RightArm = "Torso", Robe = "Torso" },
		motions = {
			Torso = {
				idleMove = v(0, 0.4, 0),
				lean = v(-5, 0, 0),
				attack = v(-6, 0, 0),
				special = { Laser = { turn = 0.25 }, Charge = { angles = v(-7, 0, 0) }, RocketRain = { angles = v(4, 0, 0), shake = v(0, 2, 0) } },
			},
			Robe = { idle = v(3, 0, 2), lean = v(-10, 0, 0) },
			Head = { idle = v(0, 9, 4), idleSpeed = 1.3, special = { Laser = { turn = 0.5 }, RocketRain = { angles = v(14, 0, 0) } } },
			SecondHead = { idle = v(3, -8, 3), idleSpeed = 1.7, special = { Laser = { turn = 0.5 }, RocketRain = { angles = v(-10, 0, 0) } } },
			LeftArm = {
				idle = v(3, 0, 0),
				attack = v(45, 0, 0),
				special = { Laser = { angles = v(25, 0, 0), turn = 0.4 }, Charge = { angles = v(60, 0, 0), hit = v(-50, 0, 0) }, RocketRain = { angles = v(90, 0, 0) } },
			},
			RightArm = {
				idle = v(-3, 0, 0),
				attack = v(70, 0, 0),
				special = { Laser = { angles = v(25, 0, 0), turn = 0.4 }, Charge = { angles = v(60, 0, 0), hit = v(-50, 0, 0) }, RocketRain = { angles = v(90, 0, 0) } },
			},
		},
	},
}

local models: { [string]: EnemyMotions.ModelConfig } = {}
for id, changes in configs do
	if EnemyMeshParts[id] then
		models[id] = EnemyMotions.model(id, "boss", TEXTURE, changes)
	end
end

return models
