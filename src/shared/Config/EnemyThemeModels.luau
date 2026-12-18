--!strict
-- The enemies that belong to one Defense location or Story stage (`models` in Config/DefenseLocations and
-- Config/StoryStages says which role uses which model). Shapes: assets/blender/theme_shapes_*.py and story_shapes_*.py; parts: EnemyMeshParts; movements: the
-- kinds in EnemyMotions, with what is different here.

local EnemyMotions = require(script.Parent.EnemyMotions)

local v = Vector3.new

-- The palette (assets/blender/voxel_kit.py) as imported with each group.
local TEXTURE_A = "rbxassetid://72868734284162"
local TEXTURE_B = "rbxassetid://127411672999907"
local TEXTURE_C = "rbxassetid://135510722420827"
local TEXTURE_D = "rbxassetid://83278088823667"
local TEXTURE_STORY_A = "rbxassetid://102147600468288" -- Story sets have their own colours
local TEXTURE_STORY_B = "rbxassetid://128757975801477"
local TEXTURE_STORY_C = "rbxassetid://73049667743361"
local TEXTURE_EXPEDITION_A = "rbxassetid://139795237244511" -- Schrootexpeditie areas have their own colours too
local TEXTURE_EXPEDITION_B = "rbxassetid://75840701346313"
local TEXTURE_EXPEDITION_C = "rbxassetid://116166993411828"

local ROTOR: EnemyMotions.Motion = { spin = v(0, 1100, 0) }

local function a(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_A, changes)
end

local function b(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_B, changes)
end

local function c(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_C, changes)
end

local function d(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_D, changes)
end

local function storyA(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_STORY_A, changes)
end

local function storyB(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_STORY_B, changes)
end

local function storyC(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_STORY_C, changes)
end

local function expeditionA(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_EXPEDITION_A, changes)
end

local function expeditionB(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_EXPEDITION_B, changes)
end

local function expeditionC(id: string, kind: string, changes: EnemyMotions.Changes?): EnemyMotions.ModelConfig
	return EnemyMotions.model(id, kind, TEXTURE_EXPEDITION_C, changes)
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

	-- Ghost
	Skeleton = c("Skeleton", "zombie"),
	GhostHound = c("GhostHound", "galloper", { rootHeight = 1.9 }),
	VampireBat = c("VampireBat", "bird", {
		rootSize = v(2, 2.4, 2),
		rootHeight = 1.5,
		motions = { -- quick, nervous flapping
			LeftWing = { idle = v(0, 0, 45), idleSpeed = 13 },
			RightWing = { idle = v(0, 0, -45), idleSpeed = 13 },
			Body = { idleMove = v(0, 0.25, 0), idleSpeed = 13, attack = v(-25, 0, 0), attackMove = v(0, 0, -0.8) },
		},
	}),
	CrawlingGhost = c("CrawlingGhost", "crawler", { -- drags itself along by its claws
		rootSize = v(1.7, 1.7, 2.6),
		rootHeight = 1.3,
		strideLength = 4,
		parents = { Tail = "Body" },
		motions = {
			Body = { walk = v(0, 8, 4), idleMove = v(0, 0.1, 0), attackMove = v(0, 0, -0.5) },
			LeftClaw = { walk = v(30, 0, 0), walkLift = v(15, 0, 0), attack = v(60, 0, 0) },
			RightClaw = { walk = v(30, 0, 0), walkLift = v(15, 0, 0), walkPhase = 0.5, attack = v(60, 0, 0) },
			Tail = { idle = v(0, 18, 0), idleSpeed = 3 },
		},
	}),
	CauldronWitch = c("CauldronWitch", "spitter", {
		rootSize = v(1.8, 3.2, 1.8),
		motions = { RightArm = { walk = v(8, 0, 0), idle = v(-8, 0, 6), attack = v(70, 0, 0) }, LeftArm = { idle = v(4, 0, 0) } }, -- throws with its ladle
	}),
	BurningPumpkin = c("BurningPumpkin", "waddler", { rootSize = v(2.4, 2.4, 2.4) }),
	GraveKnight = c("GraveKnight", "shieldBearer"),
	GhostNurse = c("GhostNurse", "healer", {
		motions = { RightArm = { idle = v(-4, 0, 0), attack = v(35, 0, 0) } }, -- the infusion stand stays upright
	}),
	GraveGiant = c("GraveGiant", "giant", { rootSize = v(6, 10, 4), rootHeight = 8 }),

	-- Jungle
	ApeZombie = c("ApeZombie", "zombie", {
		rootSize = v(1.8, 2.8, 1.3),
		motions = { -- its arms hang low, so they swing further and come down from above
			LeftArm = { walk = v(-26, 0, 0), idle = v(4, 0, 0), attack = v(110, 0, 0) },
			RightArm = { walk = v(26, 0, 0), idle = v(-4, 0, 0), attack = v(110, 0, 0) },
			Torso = { walk = v(0, 0, 8), attack = v(-16, 0, 0) },
		},
	}),
	Jaguar = c("Jaguar", "galloper", { strideLength = 10 }),
	MadParrot = c("MadParrot", "bird", { rootSize = v(2, 2.2, 2.2), rootHeight = 1.4 }),
	TreeFrog = c("TreeFrog", "crawler", {
		rootSize = v(2, 1.6, 2.2),
		rootHeight = 1.1,
		strideLength = 4,
		motions = { -- hops: front and back legs work in turn
			Body = { walk = v(9, 0, 0), idleMove = v(0, 0.08, 0), attackMove = v(0, 0.2, -0.6) },
			LeftClaw = { walk = v(24, 0, 0), attack = v(50, 0, 0) },
			RightClaw = { walk = v(24, 0, 0), attack = v(50, 0, 0) },
			LeftLeg = { walk = v(-28, 0, 0) },
			RightLeg = { walk = v(-28, 0, 0) },
		},
	}),
	JungleViper = c("JungleViper", "spitter", {
		rootSize = v(1.8, 3.6, 1.8),
		parents = { Tail = "Torso" },
		motions = { -- the pillar shuffles along, the head searches and strikes
			Torso = { walk = v(0, 10, 3), idle = v(0, 0, 1.5), attack = v(-8, 0, 0) },
			Head = { walk = v(0, -10, -3), idle = v(5, 12, 0), attack = v(-30, 0, 0), attackMove = v(0, 0, -0.5) },
			Tail = { idle = v(0, 20, 0), idleSpeed = 9 },
		},
	}),
	StinkFlower = c("StinkFlower", "waddler", { rootSize = v(2.2, 2.8, 1.6), rootHeight = 2.2 }),
	TempleGuard = c("TempleGuard", "shieldBearer"),
	TreeSpirit = c("TreeSpirit", "healer", {
		rootSize = v(1.6, 4, 1.4),
		motions = { RightArm = { idle = v(-4, 0, 0), attack = v(35, 0, 0) } },
	}),
	GorillaGiant = c("GorillaGiant", "giant", {
		rootSize = v(7, 10, 5),
		rootHeight = 8,
		motions = { -- walks on its fists
			LeftArm = { walk = v(-18, 0, 0), attack = v(120, 0, 0) },
			RightArm = { walk = v(18, 0, 0), attack = v(120, 0, 0) },
		},
	}),

	-- Cloud
	StormPilot = d("StormPilot", "zombie"),
	WindFox = d("WindFox", "galloper", {
		strideLength = 11,
		motions = { Tail = { idle = v(8, 22, 0), idleSpeed = 5 } },
	}),
	LightningBird = d("LightningBird", "bird", { rootSize = v(2, 2, 2.2), rootHeight = 1.3 }),
	CloudCrawler = d("CloudCrawler", "crawler", {
		rootSize = v(2.4, 1.6, 1.8),
		rootHeight = 1.6,
		motions = { Body = { walk = v(0, 0, 5), idleMove = v(0, 0.12, 0), attackMove = v(0, 0, -0.5) } },
	}),
	ThunderCloud = d("ThunderCloud", "spitter", { -- floats on its lightning; roars when it spits
		rootSize = v(2.4, 4, 2),
		rootHeight = 2.7,
		motions = {
			Torso = { idleMove = v(0, 0.2, 0), idle = v(0, 0, 2), attack = v(-10, 0, 0) },
			Head = { idle = v(3, 6, 0), attack = v(-22, 0, 0), attackMove = v(0, 0, -0.4) },
			LeftArm = { idle = v(10, 0, 0), attack = v(45, 0, 0) },
			RightArm = { idle = v(-10, 0, 0), attack = v(45, 0, 0) },
		},
	}),
	BallLightning = d("BallLightning", "waddler", { -- hovers and crackles
		rootSize = v(2.2, 2.4, 2.2),
		motions = {
			Body = { walk = v(0, 0, 12), idleMove = v(0, 0.25, 0), idleSpeed = 5 },
			LeftArm = { idle = v(25, 0, 14), idleSpeed = 19 },
			RightArm = { idle = v(-25, 0, 14), idleSpeed = 23 },
		},
	}),
	CloudKnight = d("CloudKnight", "shieldBearer"),
	RainFairy = d("RainFairy", "healer", {
		motions = {
			Torso = { idleMove = v(0, 0.3, 0), idle = v(0, 0, 3), lean = v(-8, 0, 0) },
			RightArm = { idle = v(-4, 0, 3), attack = v(40, 0, 0) },
		},
	}),
	ThunderGiant = d("ThunderGiant", "giant", { rootSize = v(6, 10, 4), rootHeight = 8 }),

	-- Abyss
	ShadowBeing = d("ShadowBeing", "zombie", {
		rootSize = v(1.5, 3.2, 1.2),
		rootHeight = 2.9,
		motions = { -- sways like smoke
			Torso = { walk = v(0, 6, 6), idle = v(0, 0, 3), attack = v(-18, 0, 0) },
			LeftArm = { walk = v(-12, 0, 0), idle = v(10, 5, 0), attack = v(65, 0, 0) },
			RightArm = { walk = v(12, 0, 0), idle = v(-10, -5, 0), attack = v(65, 0, 0) },
		},
	}),
	RiftHound = d("RiftHound", "galloper", { rootHeight = 1.8 }),
	ShadowWraith = d("ShadowWraith", "bird", {
		rootSize = v(2, 2, 2.4),
		rootHeight = 1.4,
		motions = { -- glides on slow wings
			LeftWing = { idle = v(0, 0, 26), idleSpeed = 4 },
			RightWing = { idle = v(0, 0, -26), idleSpeed = 4 },
			Tail = { idle = v(0, 16, 0), idleSpeed = 4 },
			Body = { idleMove = v(0, 0.3, 0), idleSpeed = 4, attack = v(-30, 0, 0), attackMove = v(0, 0, -1) },
		},
	}),
	VoidSpider = d("VoidSpider", "crawler", { rootSize = v(1.8, 1.6, 2.6), rootHeight = 1.3 }),
	EyeMonster = d("EyeMonster", "spitter", {
		rootSize = v(2.4, 4, 2.4),
		rootHeight = 2.6,
		motions = { -- slides on its tentacles; the eye looks around
			Torso = { walk = v(0, 16, 0), idle = v(0, 4, 0), attack = v(-6, 0, 0) },
			Head = { walk = v(0, -16, 0), idle = v(4, 14, 0), attack = v(-18, 0, 0), attackMove = v(0, 0, -0.5) },
		},
	}),
	CurseOrb = d("CurseOrb", "waddler", {
		rootSize = v(2.2, 2.2, 2.2),
		motions = {
			Body = { walk = v(0, 0, 8), idleMove = v(0, 0.25, 0), idle = v(0, 8, 0), idleSpeed = 2 },
			LeftArm = { idle = v(8, 6, 0) },
			RightArm = { idle = v(-8, -6, 0) },
		},
	}),
	BlackKnight = d("BlackKnight", "shieldBearer"),
	ShadowPriest = d("ShadowPriest", "healer", {
		motions = { LeftArm = { idle = v(9, 0, 0) }, RightArm = { idle = v(-4, 0, 0), attack = v(35, 0, 0) } },
	}),
	ShadowGiant = d("ShadowGiant", "giant", { rootSize = v(6, 10, 4), rootHeight = 8.5 }),
	-- Story stage 1: Krabbeneiland
	BeachCrab = storyA("BeachCrab", "crawler", { -- waves its big claw and slams it down
		rootSize = v(2.8, 2, 1.8),
		rootHeight = 1.9,
		strideLength = 4,
		motions = {
			LeftClaw = { idle = v(9, 0, 5), attack = v(-65, 0, 0) },
			RightClaw = { idle = v(-8, 6, 0), attack = v(25, 0, 0) },
		},
	}),
	ScallopCrab = storyA("ScallopCrab", "crawler", {
		rootSize = v(2.4, 3.4, 2.4),
		rootHeight = 2.4,
		strideLength = 4,
		parents = { Shield = "Body", ShieldCracks = "Shield" },
		motions = {
			RightClaw = { idle = v(6, 0, 4), attack = v(-70, 0, 0) },
			Shield = { idleMove = v(0, 0.05, 0) },
		},
	}),
	BoatCrabGiant = storyA("BoatCrabGiant", "crawler", { -- heavy steps; both claws come down
		scale = 0.75, -- at full size you stand under it when it attacks
		rootSize = v(6, 6, 6),
		rootHeight = 6,
		strideLength = 10,
		attackTime = 0.9,
		motions = {
			Body = { walk = v(0, 0, 3), idleMove = v(0, 0.25, 0), attack = v(-8, 0, 0), attackMove = v(0, 0, -1.2) },
			LeftClaw = { walk = v(6, 0, 0), idle = v(4, 3, 0), attack = v(50, 0, 0) },
			RightClaw = { walk = v(-6, 0, 0), idle = v(-4, -3, 0), attack = v(50, 0, 0) },
		},
	}),

	-- Story stage 2: Meeuwenrots
	Seagull = storyA("Seagull", "bird", {
		rootSize = v(1.8, 2, 2.4),
		rootHeight = 1.5,
		motions = { Head = { idle = v(5, 10, 0), attack = v(-35, 0, 0) } },
	}),
	ZombieFisher = storyA("ZombieFisher", "zombie"),
	NetThrower = storyA("NetThrower", "spitter", { -- throws the net in its right hand
		rootSize = v(2, 3.4, 1.6),
		rootHeight = 2.6,
		motions = {
			RightArm = { walk = v(8, 0, 0), idle = v(-5, 0, 4), attack = v(75, 0, 0) },
			Torso = { walk = v(0, 0, 7), attack = v(-12, 14, 0) },
		},
	}),

	-- Story stage 3: Mangrovemoeras
	SwampZombie = storyA("SwampZombie", "zombie", {
		strideLength = 5,
		motions = { -- sways like a tree
			Torso = { walk = v(0, 5, 8), idle = v(0, 0, 2), attack = v(-18, 0, 0) },
			Head = { idle = v(0, 8, 8) },
		},
	}),
	Leech = storyA("Leech", "galloper", { -- crawls like an inchworm
		rootSize = v(1.5, 1.4, 3.6),
		rootHeight = 0.95,
		strideLength = 5,
		motions = {
			Body = { walk = v(6, 0, 0), idleMove = v(0, 0.04, 0), attackMove = v(0, 0.1, -0.9) },
			Head = { walk = v(-14, 0, 0), idle = v(5, 12, 0), attack = v(16, 0, 0) },
			Tail = { walk = v(-14, 0, 0), walkPhase = 0.25, idle = v(0, 10, 0) },
		},
	}),

	-- Story stage 4: Scheepswrakbaai
	DrownedSailor = storyA("DrownedSailor", "zombie", { rootSize = v(1.8, 2.8, 1.4), rootHeight = 2.6 }),
	Eel = storyA("Eel", "galloper", { -- winds like a snake
		rootSize = v(1.3, 1.4, 4),
		rootHeight = 0.9,
		strideLength = 5,
		parents = { TailTip = "Tail" },
		motions = {
			Body = { walk = v(0, 12, 0), idle = v(0, 2, 0), attackMove = v(0, 0.1, -1) },
			Head = { walk = v(0, -16, 0), walkPhase = 0.85, idle = v(3, 8, 0), attack = v(14, 0, 0) },
			Tail = { walk = v(0, -24, 0), walkPhase = 0.15, idle = v(0, 6, 0) },
			TailTip = { walk = v(0, -28, 0), walkPhase = 0.35, idle = v(0, 10, 0) },
		},
	}),
	AnchorBearer = storyA("AnchorBearer", "shieldBearer", {
		motions = { Torso = { walk = v(0, 0, 5), attack = v(0, -10, 0) } },
	}),

	-- Story stage 5: Spookschipkust
	GhostSailor = storyA("GhostSailor", "zombie", { -- floats and slashes with its cutlass
		rootSize = v(1.6, 3.4, 1.2),
		rootHeight = 2.8,
		motions = {
			Torso = { idleMove = v(0, 0.22, 0), idle = v(0, 0, 3), lean = v(-9, 0, 0), attack = v(-12, 12, 0) },
			Head = { idle = v(4, 6, 0), lean = v(6, 0, 0) },
			LeftArm = { idle = v(9, 4, 0), attack = v(20, 0, 0) },
			RightArm = { idle = v(-5, 0, 0), attack = v(-60, 0, 0) },
		},
	}),
	GhostGunner = storyA("GhostGunner", "spitter", { -- limps on its wooden leg; the blunderbuss kicks back
		rootSize = v(2, 3.2, 1.8),
		rootHeight = 2.4,
		motions = {
			LeftLeg = { walk = v(30, 0, 0) },
			RightLeg = { walk = v(-18, 0, 0) },
			Torso = { walk = v(0, 0, 9), attack = v(10, 0, 0), attackMove = v(0, 0, 0.25) },
			Head = { idle = v(3, 0, 3), attack = v(-6, 0, 0) },
			LeftArm = { idle = v(2, 0, 0), attack = v(8, 0, 0), attackMove = v(0, 0, 0.4) },
			RightArm = { idle = v(2, 0, 0), attack = v(8, 0, 0), attackMove = v(0, 0, 0.4) },
		},
	}),
	-- Story stage 6: Mijneneiland
	MinerZombie = storyB("MinerZombie", "zombie", { -- swings its pickaxe down
		motions = { RightArm = { walk = v(6, 0, 0), idle = v(-4, 0, 0), attack = v(-60, 0, 0) } },
	}),
	CaveMoth = storyB("CaveMoth", "bird", { -- flutters with big wings
		rootSize = v(2, 1.8, 2.4),
		rootHeight = 1.3,
		motions = {
			LeftWing = { idle = v(0, 0, 32), idleSpeed = 11 },
			RightWing = { idle = v(0, 0, -32), idleSpeed = 11 },
			Body = { idleMove = v(0.1, 0.3, 0), idleSpeed = 5, attack = v(-25, 0, 0), attackMove = v(0, 0, -0.8) },
		},
	}),
	MineGiant = storyB("MineGiant", "giant", { -- stabs with its drill
		scale = 0.85,
		rootSize = v(6, 10, 4),
		rootHeight = 7.5,
		motions = {
			LeftArm = { walk = v(-12, 0, 0), idle = v(3, 0, 0), attack = v(80, 0, 0) },
			RightArm = { walk = v(8, 0, 0), idle = v(-3, 0, 0), attack = v(45, 0, 0), attackMove = v(0, 0, -1.2) },
		},
	}),

	-- Story stage 7: IJsschots
	FrozenExplorer = storyB("FrozenExplorer", "zombie", { -- drags its frozen leg along
		strideLength = 5,
		motions = {
			LeftLeg = { walk = v(13, 0, 0) },
			RightLeg = { walk = v(-34, 0, 0) },
			Torso = { walk = v(0, 5, 7), attack = v(-14, 0, 0) },
			RightArm = { walk = v(9, 0, 0), idle = v(-2, 0, 0), attack = v(40, 0, 0) },
		},
	}),
	LeopardSeal = storyB("LeopardSeal", "galloper", { -- hops on its front flippers
		rootSize = v(1.6, 1.8, 3.8),
		rootHeight = 1.3,
		strideLength = 6,
		motions = {
			Body = { walk = v(11, 0, 0), idleMove = v(0, 0.04, 0), attackMove = v(0, 0.2, -0.9) },
			Head = { walk = v(-12, 0, 0), idle = v(4, 9, 0), attack = v(18, 0, 0) },
			LeftFrontLeg = { walk = v(32, 0, 0), walkPhase = 0.2 },
			RightFrontLeg = { walk = v(32, 0, 0), walkPhase = 0.2 },
			Tail = { walk = v(-16, 0, 0), walkPhase = 0.2, idle = v(0, 8, 0) },
		},
	}),
	PolarBearGiant = storyB("PolarBearGiant", "galloper", { -- walks on four legs; rears up and strikes with a paw
		scale = 0.62,
		rootSize = v(4.5, 5, 7),
		rootHeight = 4.8,
		strideLength = 10,
		attackTime = 0.9,
		motions = {
			Body = { walk = v(2, 0, 3), idleMove = v(0, 0.1, 0), attack = v(14, 0, 0), attackMove = v(0, 0.6, -0.6) },
			Head = { walk = v(3, 0, 0), idle = v(3, 8, 0), attack = v(-12, 0, 0) },
			LeftFrontLeg = { walk = v(24, 0, 0), attack = v(60, 0, 0) },
			RightFrontLeg = { walk = v(24, 0, 0), walkPhase = 0.5, attack = v(15, 0, 0) },
			LeftBackLeg = { walk = v(24, 0, 0), walkPhase = 0.5, attack = v(-14, 0, 0) },
			RightBackLeg = { walk = v(24, 0, 0), attack = v(-14, 0, 0) },
		},
	}),

	-- Story stage 8: Pirateneiland
	BonePirate = storyB("BonePirate", "zombie", {
		motions = { -- rattles; chops with its axe
			Torso = { walk = v(0, 5, 6), attack = v(-12, 14, 0) },
			Head = { idle = v(4, 0, 7), idleSpeed = 4 },
			RightArm = { walk = v(8, 0, 0), idle = v(-5, 0, 0), attack = v(-60, 0, 0) },
		},
	}),
	PirateCrow = storyB("PirateCrow", "bird", {
		rootSize = v(1.8, 2.2, 2.4),
		rootHeight = 1.6,
		motions = { Head = { idle = v(6, 14, 0), attack = v(-35, 0, 0) } },
	}),
	Cannoneer = storyB("Cannoneer", "spitter", { -- fires its head: the cannon kicks back
		rootSize = v(2.2, 3.4, 1.8),
		rootHeight = 2.5,
		motions = {
			Head = { idle = v(2, 5, 0), attack = v(14, 0, 0), attackMove = v(0, 0, 0.5) },
			Torso = { walk = v(0, 0, 7), attack = v(8, 0, 0) },
			RightArm = { walk = v(6, 0, 0), idle = v(-2, 0, 0) },
			LeftArm = { walk = v(-6, 0, 0), idle = v(3, 0, 0) },
		},
	}),

	-- Story stage 9: Kwallenlagune
	FireJelly = storyB("FireJelly", "hover", { -- pulses; its threads trail behind it
		rootSize = v(2.4, 3.2, 2.4),
		rootHeight = 2.2,
		parents = { LeftTentacles = "Body", RightTentacles = "Body" },
		motions = {
			Body = { idleMove = v(0, 0.35, 0), idle = v(0, 0, 4), idleSpeed = 3, lean = v(-10, 0, 0), attack = v(-25, 0, 0), attackMove = v(0, 0, -0.8) },
			LeftTentacles = { idle = v(8, 0, 12), idleSpeed = 3, lean = v(-18, 0, 0), attack = v(45, 0, 0) },
			RightTentacles = { idle = v(-8, 0, -12), idleSpeed = 3, lean = v(-18, 0, 0), attack = v(45, 0, 0) },
		},
	}),
	VoltEel = storyB("VoltEel", "galloper", { -- winds over the ground with its head up, then strikes
		rootSize = v(1.5, 3, 2.6),
		rootHeight = 1.8,
		strideLength = 5,
		parents = { Neck = "Body", Head = "Neck", TailTip = "Tail" },
		motions = {
			Body = { walk = v(0, 10, 0), idle = v(0, 2, 0), attackMove = v(0, 0, -0.5) },
			Neck = { walk = v(0, 0, 9), walkPhase = 0.2, idle = v(4, 0, 4), attack = v(-40, 0, 0) },
			Head = { walk = v(0, -8, -7), walkPhase = 0.2, idle = v(-3, 8, 0), attack = v(30, 0, 0) },
			Tail = { walk = v(0, -22, 0), walkPhase = 0.2, idle = v(0, 6, 0) },
			TailTip = { walk = v(0, -28, 0), walkPhase = 0.4, idle = v(0, 12, 0) },
		},
	}),
	LagoonZombie = storyB("LagoonZombie", "zombie", { -- flaps along on its flippers
		motions = { LeftLeg = { walk = v(40, 0, 0) }, RightLeg = { walk = v(-40, 0, 0) }, Torso = { walk = v(0, 0, 8), attack = v(-14, 0, 0) } },
	}),

	-- Story stage 10: Vervallen havenstad
	CityZombie = storyB("CityZombie", "zombie", { -- swings its briefcase
		motions = {
			RightArm = { walk = v(22, 0, 0), idle = v(-3, 0, 0), attack = v(95, 0, 0) },
			Head = { idle = v(0, 0, 10) },
		},
	}),
	SewerRat = storyB("SewerRat", "galloper", { rootSize = v(1.5, 1.8, 3.4), rootHeight = 1.5, strideLength = 7 }),
	GasZombie = storyB("GasZombie", "waddler", { rootSize = v(2.4, 3, 2.2), rootHeight = 2.4 }),

	-- Story stage 11: Paddenstoelenwoud
	SporeZombie = storyC("SporeZombie", "zombie", { -- its big mushroom head wobbles
		rootSize = v(1.8, 3, 1.4),
		rootHeight = 2.6,
		motions = { Head = { walk = v(0, 0, 7), idle = v(4, 0, 6), attack = v(-12, 0, 0) } },
	}),
	SporeBoar = storyC("SporeBoar", "galloper", { -- charges with its head down, then tosses its tusks up
		rootSize = v(1.7, 2.2, 3.4),
		rootHeight = 1.6,
		strideLength = 6,
		motions = { Head = { walk = v(-7, 0, 0), lean = v(-8, 0, 0), idle = v(4, 6, 0), attack = v(32, 0, 0) } },
	}),
	SporeBall = storyC("SporeBall", "waddler", { rootSize = v(2.6, 3, 2.4), rootHeight = 2.4 }),

	-- Story stage 12: Stormklif
	LightningBeing = storyC("LightningBeing", "hover", { -- strikes with both arms
		rootSize = v(2.2, 4.4, 1.8),
		rootHeight = 2.7,
		parents = { Eyes = "Head", LeftArm = "Body", RightArm = "Body" },
		motions = {
			Body = { idleMove = v(0.08, 0.25, 0), idle = v(0, 0, 4), idleSpeed = 4, lean = v(-12, 0, 0), attack = v(-22, 0, 0), attackMove = v(0, 0, -0.7) },
			Head = { idle = v(4, 8, 0), idleSpeed = 3 },
			LeftArm = { idle = v(12, 0, 8), idleSpeed = 4, attack = v(80, 0, 0) },
			RightArm = { idle = v(-12, 0, -8), idleSpeed = 4, attack = v(80, 0, 0) },
		},
	}),
	ShockedSailor = storyC("ShockedSailor", "zombie", { -- keeps shaking; hits with its umbrella
		rootSize = v(1.8, 3, 1.4),
		rootHeight = 2.7,
		motions = {
			Torso = { walk = v(0, 0, 5), idle = v(0, 0, 2), idleSpeed = 22, attack = v(-14, 0, 0) },
			Head = { idle = v(0, 0, 5), idleSpeed = 22 },
			RightArm = { walk = v(6, 0, 0), idle = v(-3, 0, 0), attack = v(-60, 0, 0) },
		},
	}),
	StormGunner = storyC("StormGunner", "spitter", { -- its lightning cannon kicks back
		rootSize = v(2, 3.4, 1.8),
		rootHeight = 2.6,
		motions = {
			Torso = { walk = v(0, 0, 6), attack = v(9, 0, 0), attackMove = v(0, 0, 0.2) },
			Head = { idle = v(3, 6, 3), attack = v(-6, 0, 0) },
			LeftArm = { idle = v(2, 0, 0), attack = v(8, 0, 0), attackMove = v(0, 0, 0.4) },
			RightArm = { idle = v(2, 0, 0), attack = v(8, 0, 0), attackMove = v(0, 0, 0.4) },
		},
	}),

	-- Story stage 13: Lavakust
	LavaSalamander = storyC("LavaSalamander", "zombie", { -- waddles; bites with its big mouth
		rootSize = v(2, 3, 1.8),
		rootHeight = 2.6,
		strideLength = 5,
		parents = { Tail = "Torso" },
		motions = {
			Torso = { walk = v(0, 6, 8), attack = v(-12, 0, 0), attackMove = v(0, 0, -0.5) },
			Head = { walk = v(0, -6, 0), idle = v(3, 6, 0), attack = v(16, 0, 0) },
			LeftArm = { walk = v(-18, 0, 0), idle = v(4, 0, 0), attack = v(30, 0, 0) },
			RightArm = { walk = v(18, 0, 0), idle = v(-4, 0, 0), attack = v(30, 0, 0) },
			Tail = { walk = v(0, -16, 0), idle = v(0, 12, 0) },
		},
	}),
	GlowCrab = storyC("GlowCrab", "crawler", { -- runs; both claws grab
		rootSize = v(2.8, 2.6, 2.4),
		rootHeight = 1.8,
		strideLength = 4,
		motions = {
			LeftClaw = { idle = v(7, 5, 0), attack = v(35, 0, 0) },
			RightClaw = { idle = v(-7, -5, 0), attack = v(35, 0, 0) },
		},
	}),
	VolcanoTurtleGiant = storyC("VolcanoTurtleGiant", "galloper", { -- slow steps on four legs; stretches its neck to bite
		scale = 0.62,
		back = 1.9, -- giants stop 6.3 studs from you: keeps its head in front of you
		rootSize = v(6, 6.5, 7),
		rootHeight = 5,
		strideLength = 9,
		attackTime = 0.9,
		motions = {
			Body = { walk = v(2, 0, 4), idleMove = v(0, 0.08, 0), attack = v(6, 0, 0), attackMove = v(0, 0.3, -0.5) },
			Head = { walk = v(3, 4, 0), idle = v(4, 8, 0), attack = v(14, 0, 0), attackMove = v(0, 0, -0.8) },
			LeftFrontLeg = { walk = v(22, 0, 0), attack = v(40, 0, 0) },
			RightFrontLeg = { walk = v(22, 0, 0), walkPhase = 0.5 },
			LeftBackLeg = { walk = v(22, 0, 0), walkPhase = 0.5 },
			RightBackLeg = { walk = v(22, 0, 0) },
			Tail = { idle = v(0, 14, 0) },
		},
	}),

	-- Story stage 14: Mistarchipel
	MistGhost = storyC("MistGhost", "zombie", { -- glides; its long arms come up to grab you
		rootSize = v(1.8, 4.4, 1.4),
		rootHeight = 3,
		motions = {
			Torso = { idleMove = v(0, 0.2, 0), idle = v(0, 0, 3), lean = v(-8, 0, 0), attack = v(-12, 0, 0) },
			Head = { idle = v(3, 6, 4), lean = v(5, 0, 0) },
			LeftArm = { idle = v(7, 0, -4), lean = v(-10, 0, 0), attack = v(95, 0, 0) },
			RightArm = { idle = v(-7, 0, 4), lean = v(-10, 0, 0), attack = v(95, 0, 0) },
		},
	}),
	MistHorse = storyC("MistHorse", "galloper", { -- rears up and kicks with its front legs
		rootSize = v(1.6, 3.2, 3.4),
		rootHeight = 2.5,
		motions = {
			Body = { walk = v(8, 0, 0), idleMove = v(0, 0.06, 0), attack = v(22, 0, 0), attackMove = v(0, 0.5, -0.5) },
			Head = { walk = v(-9, 0, 0), idle = v(4, 6, 0), attack = v(-14, 0, 0) },
			LeftFrontLeg = { walk = v(48, 0, 0), attack = v(75, 0, 0) },
			RightFrontLeg = { walk = v(48, 0, 0), walkPhase = 0.12, attack = v(55, 0, 0) },
		},
	}),
	MistWidow = storyC("MistWidow", "hover", { -- sways with its lantern and swings it at you
		rootSize = v(2, 3.6, 2),
		rootHeight = 2.2,
		parents = { LeftArm = "Body", RightArm = "Body" },
		motions = {
			Body = { idleMove = v(0.1, 0.25, 0), idle = v(0, 5, 4), idleSpeed = 2, lean = v(-10, 0, 0), attack = v(-20, 0, 0), attackMove = v(0, 0, -0.7) },
			LeftArm = { idle = v(8, 0, 0), attack = v(35, 0, 0) },
			RightArm = { idle = v(-10, 0, 6), attack = v(60, 0, 0) },
		},
	}),

	-- Schrootexpeditie area 1: Verlaten buitenwijk
	Resident = expeditionA("Resident", "zombie", { -- shuffles in its slippers; throws the mug arm forward
		motions = {
			LeftLeg = { walk = v(18, 0, 0) },
			RightLeg = { walk = v(-18, 0, 0) },
			RightArm = { walk = v(6, 0, 0), idle = v(-3, 0, 0), attack = v(85, 0, 0) },
		},
	}),
	StrayDog = expeditionA("StrayDog", "galloper", { -- lunges and snaps
		rootSize = v(1.4, 2, 3.4),
		rootHeight = 1.6,
		strideLength = 7,
		motions = {
			Head = { walk = v(-6, 0, 0), idle = v(4, 8, 0), attack = v(-28, 0, 0) },
			Tail = { idle = v(0, 30, 0), idleSpeed = 9 },
		},
	}),
	Gardener = expeditionA("Gardener", "spitter", { -- aims the spray wand
		motions = { RightArm = { idle = v(-3, 0, 0), attack = v(12, 0, 0), attackMove = v(0, 0, -0.3) } },
	}),
	BagMan = expeditionA("BagMan", "waddler", { rootSize = v(2.6, 3.4, 2.4), rootHeight = 2.4 }),
	RiotCop = expeditionA("RiotCop", "shieldBearer", { -- hits with the baton from behind the shield
		motions = { RightArm = { walk = v(10, 0, 0), idle = v(-3, 0, 0), attack = v(90, 0, 0) } },
	}),
	BinGiant = expeditionA("BinGiant", "giant", { -- the container on its back sways with each heavy step
		scale = 0.7,
		rootSize = v(6, 10, 4),
		rootHeight = 7,
		motions = { Torso = { walk = v(0, 4, 4), attack = v(-14, 0, 0) } },
	}),

	-- Schrootexpeditie area 2: Industriële fabriek
	FactoryWorker = expeditionB("FactoryWorker", "zombie", { -- swings the wrench arm down
		motions = { RightArm = { walk = v(6, 0, 0), idle = v(-3, 0, 0), attack = v(85, 0, 0) } },
	}),
	ScrapHound = expeditionB("ScrapHound", "galloper", {
		rootSize = v(1.4, 2, 3.4),
		rootHeight = 1.6,
		strideLength = 7,
		motions = {
			Head = { walk = v(-6, 0, 0), idle = v(4, 8, 0), attack = v(-28, 0, 0) },
			Tail = { idle = v(0, 25, 0), idleSpeed = 8 },
		},
	}),
	Welder = expeditionB("Welder", "spitter", { -- points the torch
		motions = { RightArm = { idle = v(-3, 0, 0), attack = v(12, 0, 0), attackMove = v(0, 0, -0.3) } },
	}),
	BarrelZombie = expeditionB("BarrelZombie", "waddler", { rootSize = v(2.6, 3.2, 2.4), rootHeight = 2.2 }),
	FactoryGuard = expeditionB("FactoryGuard", "shieldBearer", {
		motions = { RightArm = { walk = v(10, 0, 0), idle = v(-3, 0, 0), attack = v(90, 0, 0) } },
	}),
	ForkliftGiant = expeditionB("ForkliftGiant", "giant", { -- rolls on its wheels and rams with the forks
		scale = 0.7,
		rootSize = v(6, 10, 5),
		rootHeight = 7,
		motions = {
			LeftLeg = { walk = v(0, 0, 0) },
			RightLeg = { walk = v(0, 0, 0) },
			Torso = { walk = v(0, 2, 1.5), attack = v(-12, 0, 0), attackMove = v(0, 0, -1) },
		},
	}),

	-- Schrootexpeditie area 3: Militair onderzoekscomplex
	Soldier = expeditionC("Soldier", "zombie", { -- hits with the rifle butt
		motions = { RightArm = { walk = v(6, 0, 0), idle = v(-3, 0, 0), attack = v(80, 0, 0) } },
	}),
	GuardDog = expeditionC("GuardDog", "galloper", {
		rootSize = v(1.4, 2, 3.4),
		rootHeight = 1.6,
		strideLength = 7,
		motions = {
			Head = { walk = v(-6, 0, 0), idle = v(4, 8, 0), attack = v(-28, 0, 0) },
			Tail = { idle = v(0, 30, 0), idleSpeed = 9 },
		},
	}),
	ArmyDrone = expeditionC("ArmyDrone", "hover", {
		parents = { LeftFrontRotor = "Body", RightFrontRotor = "Body", LeftBackRotor = "Body", RightBackRotor = "Body" },
		motions = { LeftFrontRotor = ROTOR, RightFrontRotor = ROTOR, LeftBackRotor = ROTOR, RightBackRotor = ROTOR },
	}),
	Flamethrower = expeditionC("Flamethrower", "spitter", {
		motions = { RightArm = { idle = v(-3, 0, 0), attack = v(10, 0, 0), attackMove = v(0, 0, -0.3) } },
	}),
	MineZombie = expeditionC("MineZombie", "waddler", { rootSize = v(2.6, 3.2, 2.4), rootHeight = 2.2 }),
	RiotSoldier = expeditionC("RiotSoldier", "shieldBearer", {
		motions = { RightArm = { walk = v(10, 0, 0), idle = v(-3, 0, 0), attack = v(90, 0, 0) } },
	}),
	ArmyMedic = expeditionC("ArmyMedic", "healer"),
	ArmourGiant = expeditionC("ArmourGiant", "giant", {
		scale = 0.7,
		rootSize = v(6, 10, 4),
		rootHeight = 7,
		motions = { Torso = { walk = v(0, 4, 3), attack = v(-14, 0, 0) } },
	}),
} :: { [string]: EnemyMotions.ModelConfig }
