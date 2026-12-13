--!strict
-- The enemies that belong to one Defense location (Config/DefenseLocations `models` says which role
-- uses which model). Shapes: assets/blender/theme_shapes_*.py; parts: EnemyMeshParts; movements: the
-- kinds in EnemyMotions, with what is different here.

local EnemyMotions = require(script.Parent.EnemyMotions)

local v = Vector3.new

-- The palette (assets/blender/voxel_kit.py) as imported with each group.
local TEXTURE_A = "rbxassetid://72868734284162"

local ROTOR: EnemyMotions.Motion = { spin = v(0, 1100, 0) }

local function a(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_A, changes)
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
} :: { [string]: EnemyMotions.ModelConfig }
