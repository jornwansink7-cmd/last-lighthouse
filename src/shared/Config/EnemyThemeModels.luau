--!strict
-- The enemies that belong to one Defense location (Config/DefenseLocations `models` says which role
-- uses which model). Shapes: assets/blender/theme_shapes_*.py; parts: EnemyMeshParts; movements: the
-- kinds in EnemyMotions, with what is different here.

local EnemyMotions = require(script.Parent.EnemyMotions)

local v = Vector3.new

-- The palette (assets/blender/voxel_kit.py) as imported with each group.
local TEXTURE_A = "rbxassetid://72868734284162"
local TEXTURE_B = "rbxassetid://127411672999907"

local ROTOR: EnemyMotions.Motion = { spin = v(0, 1100, 0) }

local function a(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_A, changes)
end

local function b(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_B, changes)
end

return {
	-- Neon
	NeonZombie = a("NeonZombie", "zombie"),
	RoboDog = a("RoboDog", "galloper"),
	NeonDrone = a("NeonDrone", "hover", {
		parents = { LeftFrontRotor = "Body", RightFrontRotor = "Body", LeftBackRotor = "Body", RightBackRotor = "Body" },
		motions = { LeftFrontRotor = ROTOR, RightFrontRotor = ROTOR, LeftBackRotor = ROTOR, RightBackRotor = ROTOR },
	}),
	MagnetSpider = a("MagnetSpider", "crawler"),
	NeonSpitter = a("NeonSpitter", "spitter"),
	BrokenBattery = a("BrokenBattery", "waddler"),
	PoliceRobot = a("PoliceRobot", "shieldBearer"),
	RepairRobot = a("RepairRobot", "healer"),
	NeonGiant = a("NeonGiant", "giant"),

	-- Volcano
	LavaZombie = a("LavaZombie", "zombie"),
	FireLizard = a("FireLizard", "galloper", { rootSize = v(1.4, 1.3, 3.6), rootHeight = 1.1, strideLength = 6 }),
	FireBird = a("FireBird", "bird"),
	LavaCentipede = a("LavaCentipede", "crawler", {
		rootSize = v(1.8, 1.2, 4),
		rootHeight = 0.8,
		parents = { Segment1 = "Body", Segment2 = "Segment1", Segment3 = "Segment2", LeftLeg2 = "Segment1", RightLeg2 = "Segment1", LeftLeg3 = "Segment2", RightLeg3 = "Segment2" },
		motions = { -- winds like a snake
			Body = { walk = v(0, 6, 0), attackMove = v(0, 0, -0.4) },
			Segment1 = { walk = v(0, -9, 0), walkPhase = 0.1, idle = v(0, 2, 0) },
			Segment2 = { walk = v(0, -9, 0), walkPhase = 0.3, idle = v(0, 3, 0) },
			Segment3 = { walk = v(0, -12, 0), walkPhase = 0.5, idle = v(0, 5, 0) },
		},
	}),
	MagmaSpitter = a("MagmaSpitter", "spitter"),
	LavaBomb = a("LavaBomb", "waddler", { rootSize = v(2.1, 2, 2.1), rootHeight = 1.8 }),
	ObsidianKnight = a("ObsidianKnight", "shieldBearer"),
	FireShaman = a("FireShaman", "healer"),
	MagmaGiant = a("MagmaGiant", "giant"),

	-- Moon
	MoonZombie = a("MoonZombie", "zombie"),
	SixLeggedAlien = a("SixLeggedAlien", "sixLeggedRunner"),
	AlienDrone = a("AlienDrone", "hover", {
		parents = { Eyes = "Head" },
		motions = { Ring = { spin = v(0, 110, 0) }, Head = { idle = v(0, 14, 0) } },
	}),
	AlienSquid = a("AlienSquid", "crawler", { rootSize = v(1.8, 2, 1.8), rootHeight = 1.2 }),
	CraterSpitter = a("CraterSpitter", "spitter"),
	OxygenTank = a("OxygenTank", "waddler"),
	HatchAstronaut = a("HatchAstronaut", "shieldBearer"),
	AlienDoctor = a("AlienDoctor", "healer"),
	SpaceGiant = a("SpaceGiant", "giant"),

	-- Polar
	IceZombie = b("IceZombie", "zombie"),
	PolarWolf = b("PolarWolf", "galloper"),
	SnowOwl = b("SnowOwl", "bird", { rootSize = v(2, 2.2, 2), rootHeight = 1.4 }),
	IceSpider = b("IceSpider", "crawler", { rootSize = v(1.8, 1.8, 2.4), rootHeight = 1.2 }),
	SnowmanSpitter = b("SnowmanSpitter", "spitter", {
		rootSize = v(2, 3.4, 1.8),
		motions = { Torso = { walk = v(0, 0, 10), attack = v(-10, 0, 0) } }, -- waddles on its round feet
	}),
	IcePenguin = b("IcePenguin", "waddler"),
	WalrusGuard = b("WalrusGuard", "shieldBearer"),
	IceWitch = b("IceWitch", "healer"),
	YetiGiant = b("YetiGiant", "giant"),

	-- Underwater
	FishZombie = b("FishZombie", "zombie"),
	SharkRunner = b("SharkRunner", "galloper", {
		rootSize = v(1.5, 1.8, 3.2),
		strideLength = 7,
		motions = { Tail = { walk = v(0, 18, 0), idle = v(0, 8, 0), idleSpeed = 4 } },
	}),
	AnglerFish = b("AnglerFish", "bird", {
		rootSize = v(1.8, 1.8, 2.4),
		rootHeight = 1.2,
		parents = { Eyes = "Body" },
		motions = { -- swims instead of flapping
			Body = { idle = v(0, 6, 0), idleMove = v(0, 0.2, 0), idleSpeed = 4, attack = v(-15, 0, 0), attackMove = v(0, 0, -0.9) },
			LeftWing = { idle = v(0, 0, 22), idleSpeed = 4 },
			RightWing = { idle = v(0, 0, -22), idleSpeed = 4 },
			Tail = { idle = v(0, -28, 0), idleSpeed = 4 },
		},
	}),
	Octopus = b("Octopus", "crawler", { rootSize = v(1.8, 2.6, 2), rootHeight = 1.7 }),
	SeaAnemone = b("SeaAnemone", "spitter", {
		rootSize = v(2, 3, 2),
		parents = { Eyes = "Torso" },
		motions = { Head = { idle = v(5, 0, 5), attack = v(-22, 0, 0) } },
	}),
	PufferFish = b("PufferFish", "waddler", { rootSize = v(2.2, 2.2, 2.2) }),
	TurtleGuard = b("TurtleGuard", "shieldBearer"),
	JellyHealer = b("JellyHealer", "healer", {
		motions = { LeftArm = { idle = v(12, 0, 8) }, RightArm = { idle = v(-10, 0, 6), attack = v(60, 0, 0) } },
	}),
	CrabGiant = b("CrabGiant", "giant", { rootSize = v(6, 9, 4), rootHeight = 8 }),

	-- Desert
	Mummy = b("Mummy", "zombie"),
	Jackal = b("Jackal", "galloper", { rootSize = v(1.2, 1.6, 3), rootHeight = 2.1 }),
	Vulture = b("Vulture", "bird", {
		motions = { -- slow, heavy wing beats
			LeftWing = { idle = v(0, 0, 30), idleSpeed = 5 },
			RightWing = { idle = v(0, 0, -30), idleSpeed = 5 },
			Body = { idleMove = v(0, 0.25, 0), idleSpeed = 5, attack = v(-25, 0, 0), attackMove = v(0, 0, -0.8) },
		},
	}),
	Scarab = b("Scarab", "crawler", { rootSize = v(2, 1.5, 2.6), rootHeight = 1.1 }),
	CobraSpitter = b("CobraSpitter", "spitter", {
		rootSize = v(1.8, 3.6, 1.8),
		parents = { Tail = "Torso" },
		motions = { -- sways from side to side, then strikes
			Torso = { walk = v(0, 8, 4), idle = v(0, 0, 3), attack = v(-12, 0, 0) },
			Head = { walk = v(0, -8, -4), idle = v(0, 6, -3), attack = v(-30, 0, 0), attackMove = v(0, 0, -0.4) },
			Tail = { idle = v(0, 16, 0), idleSpeed = 7 },
		},
	}),
	CursedVase = b("CursedVase", "waddler", { rootSize = v(2.1, 2.4, 2.1) }),
	ScorpionGuard = b("ScorpionGuard", "crawler", { -- its claws are the shield; it stings over them
		rootSize = v(1.8, 1.5, 3),
		rootHeight = 1.4,
		strideLength = 4,
		parents = { Tail = "Body", Shield = "Body", ShieldCracks = "Shield" },
		motions = {
			Tail = { idle = v(3, 5, 0), attack = v(-32, 0, 0), attackMove = v(0, 0, -0.5) },
			Shield = { idleMove = v(0, 0.05, 0) },
		},
	}),
	SandPriest = b("SandPriest", "healer"),
	SandGiant = b("SandGiant", "giant"),
} :: { [string]: EnemyMotions.ModelConfig }
