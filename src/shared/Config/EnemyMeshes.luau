--!strict
-- The voxel 3D models of the enemies (role id -> model) and how they move. A role without an entry
-- here (the Boss) keeps its placeholder (shared/EnemyShapes).
--   * Made in Blender (assets/blender), imported once in Studio by hand; the mesh ids of every part
--     except the Walker's are in EnemyMeshParts (generated).
--   * match/server/EnemyModels builds one template per role at server start from these values.
--   * match/client/EnemyAnimationController plays the motions below.
-- Positions are in studs from the feet (bottom centre); the body faces -Z, so its left is -X.

local EnemyMeshParts = require(script.Parent.EnemyMeshParts)

-- How one part moves around its joint. Angles are degrees around X, Y and Z (+X swings an arm or
-- leg forwards and leans a body backwards). Everything adds up.
export type Motion = {
	walk: Vector3?, -- swings back and forth with the steps
	walkPhase: number?, -- 0..1: how far this part is ahead in the walk cycle
	walkLift: Vector3?, -- angle while the part moves forwards (crab legs leave the ground)
	lean: Vector3?, -- held as long as it walks
	idle: Vector3?, -- slow swing that never stops
	idleMove: Vector3?, -- the same, in studs
	idleSpeed: number?, -- radians per second (default animation.idleSpeed)
	attack: Vector3?, -- at the top of a hit
	attackMove: Vector3?, -- the same, in studs
	fall: number?, -- falls this many studs over and over (drops)
}

export type ModelConfig = {
	texture: string,
	rootSize: Vector3, -- invisible HumanoidRootPart (bullets hit it too)
	rootHeight: number, -- its centre above the feet
	parts: { [string]: EnemyMeshParts.Part },
	parents: { [string]: string }, -- the part it hangs on (not listed = the HumanoidRootPart)
	strideLength: number, -- studs walked per full swing (left + right step)
	attackTime: number, -- seconds of one hit
	motions: { [string]: Motion },
}

local v = Vector3.new
local TEXTURE = "rbxassetid://75087386655574" -- the palette of assets/blender/voxel_kit.py

-- Head, eyes and arms on the torso; torso and legs on the root.
local HUMAN_PARENTS = { Head = "Torso", Eyes = "Head", LeftArm = "Torso", RightArm = "Torso" }

local EnemyMeshes = {
	maxDistance = 180, -- studs from the camera: enemies further away are not animated
	blendSpeed = 8, -- how fast it goes from standing to walking (per second)
	idleSpeed = 1.6, -- radians per second
	fallsPerSecond = 0.9,
	attackPeak = 0.35, -- fraction of attackTime in which the arms go up; the rest is the slam

	-- Parts that are invisible until something shows them (CombatService: cracks in the shield).
	hiddenParts = { ShieldCracks = true } :: { [string]: boolean },

	models = {
		-- Verdronkene (assets/blender/build_verdronkene.py)
		Walker = {
			texture = "rbxassetid://115059423438224",
			rootSize = v(1.5, 2.5, 1),
			rootHeight = 2.5,
			strideLength = 6,
			attackTime = 0.45,
			parts = {
				Torso = { mesh = "rbxassetid://131178587522384", size = v(2, 2.5, 1.125), center = v(0, 2.5, -0.0625), joint = v(0, 1.75, 0) },
				Head = { mesh = "rbxassetid://120958441805597", size = v(2, 1.75, 1.75), center = v(0, 4.625, -0.125), joint = v(0, 3.75, 0) },
				Eyes = { mesh = "rbxassetid://139060363943925", size = v(1.25, 0.25, 0.125), center = v(0, 4.625, -0.8125), joint = v(0, 3.75, 0), glow = Color3.fromRGB(255, 226, 61) },
				LeftArm = { mesh = "rbxassetid://110272335523992", size = v(1, 3.375, 1.75), center = v(-1.375, 2.0625, -0.625), joint = v(-1.375, 3.375, 0) },
				RightArm = { mesh = "rbxassetid://117940713642588", size = v(1, 3.375, 1.75), center = v(1.375, 1.9375, -0.625), joint = v(1.375, 3.375, 0) },
				LeftLeg = { mesh = "rbxassetid://88469482529808", size = v(0.75, 1.75, 0.75), center = v(-0.375, 0.875, 0), joint = v(-0.375, 1.75, 0) },
				RightLeg = { mesh = "rbxassetid://112414877361246", size = v(0.75, 1.75, 0.75), center = v(0.375, 0.875, 0), joint = v(0.375, 1.75, 0) },
				Drips = { mesh = "rbxassetid://123308127739140", size = v(3.125, 2.625, 0.5), center = v(-0.0625, 2.3125, -0.875), joint = v(0, 0, 0), glow = Color3.fromRGB(123, 230, 242) },
			},
			parents = { Head = "Torso", Eyes = "Head", LeftArm = "Torso", RightArm = "Torso", Drips = "Torso" },
			motions = {
				LeftLeg = { walk = v(32, 0, 0) },
				RightLeg = { walk = v(-32, 0, 0) },
				LeftArm = { walk = v(-18, 0, 0), idle = v(4, 0, 0), attack = v(95, 0, 0) },
				RightArm = { walk = v(18, 0, 0), idle = v(-4, 0, 0), attack = v(95, 0, 0) },
				Torso = { walk = v(0, 0, 4), attack = v(-14, 0, 0) },
				Head = { idle = v(0, 0, 5) },
				Drips = { fall = 0.35 },
			},
		},
		-- Drowned swimmer: big fast steps
		Runner = {
			texture = TEXTURE,
			rootSize = v(1, 2.2, 0.8),
			rootHeight = 2,
			strideLength = 8,
			attackTime = 0.35,
			parts = EnemyMeshParts.Runner,
			parents = HUMAN_PARENTS,
			motions = {
				LeftLeg = { walk = v(50, 0, 0) },
				RightLeg = { walk = v(-50, 0, 0) },
				LeftArm = { walk = v(-45, 0, 0), idle = v(5, 0, 0), attack = v(80, 0, 0) },
				RightArm = { walk = v(45, 0, 0), idle = v(-5, 0, 0), attack = v(80, 0, 0) },
				Torso = { walk = v(0, 8, 3), lean = v(-12, 0, 0), attack = v(-10, 0, 0) },
				Head = { lean = v(10, 0, 0), idle = v(0, 8, 0) },
			},
		},
		-- Ghostly ray: flaps its fins; the root is taller than the flat body, so it stays easy to hit
		Flyer = {
			texture = TEXTURE,
			rootSize = v(2, 1.6, 2.4),
			rootHeight = 0.7,
			strideLength = 12,
			attackTime = 0.5,
			parts = EnemyMeshParts.Flyer,
			parents = { Head = "Body", Eyes = "Head", LeftWing = "Body", RightWing = "Body", Tail = "Body" },
			motions = {
				Body = { idleMove = v(0, 0.2, 0), idleSpeed = 5, attack = v(-25, 0, 0), attackMove = v(0, 0, -0.8) },
				LeftWing = { idle = v(0, 0, 28), idleSpeed = 5 },
				RightWing = { idle = v(0, 0, -28), idleSpeed = 5 },
				Tail = { idle = v(6, 18, 0), idleSpeed = 3 },
				Head = { idle = v(4, 0, 0), attack = v(20, 0, 0) },
			},
		},
		-- Crab: six legs in two alternating groups of three
		Climber = {
			texture = TEXTURE,
			rootSize = v(1.8, 1.2, 1.6),
			rootHeight = 0.9,
			strideLength = 3,
			attackTime = 0.5,
			parts = EnemyMeshParts.Climber,
			parents = { Eyes = "Body", LeftClaw = "Body", RightClaw = "Body" },
			motions = {
				Body = { walk = v(0, 0, 3), idleMove = v(0, 0.05, 0) },
				LeftClaw = { idle = v(8, 0, 0), attack = v(45, 0, 0) },
				RightClaw = { idle = v(-8, 0, 0), attack = v(45, 0, 0) },
				LeftLeg1 = { walk = v(0, -22, 0), walkLift = v(0, 0, -22) },
				LeftLeg2 = { walk = v(0, -22, 0), walkLift = v(0, 0, -22), walkPhase = 0.5 },
				LeftLeg3 = { walk = v(0, -22, 0), walkLift = v(0, 0, -22) },
				RightLeg1 = { walk = v(0, 22, 0), walkLift = v(0, 0, 22), walkPhase = 0.5 },
				RightLeg2 = { walk = v(0, 22, 0), walkLift = v(0, 0, 22) },
				RightLeg3 = { walk = v(0, 22, 0), walkLift = v(0, 0, 22), walkPhase = 0.5 },
			},
		},
		-- Fat jellyfish man: throws its head forwards when it spits
		Spitter = {
			texture = TEXTURE,
			rootSize = v(1.6, 3, 1.2),
			rootHeight = 2.3,
			strideLength = 5,
			attackTime = 0.5,
			parts = EnemyMeshParts.Spitter,
			parents = { Head = "Torso", Eyes = "Head", Throat = "Torso", LeftArm = "Torso", RightArm = "Torso" },
			motions = {
				LeftLeg = { walk = v(28, 0, 0) },
				RightLeg = { walk = v(-28, 0, 0) },
				LeftArm = { walk = v(-15, 0, 0), idle = v(8, 0, -6) },
				RightArm = { walk = v(15, 0, 0), idle = v(-8, 0, 6) },
				Torso = { walk = v(0, 0, 6), attack = v(-12, 0, 0) },
				Throat = { idleMove = v(0, 0, 0.1), idleSpeed = 3, attackMove = v(0, 0, -0.35) },
				Head = { idle = v(3, 0, 3), attack = v(-22, 0, 0), attackMove = v(0, 0, -0.35) },
			},
		},
		-- Sea mine on short legs: waddles; the server makes the fuse blink (Roles/Exploder)
		Exploder = {
			texture = TEXTURE,
			rootSize = v(2, 2, 2),
			rootHeight = 1.9,
			strideLength = 4,
			attackTime = 0.5,
			parts = EnemyMeshParts.Exploder,
			parents = { Eyes = "Body", Fuse = "Body" },
			motions = {
				LeftLeg = { walk = v(45, 0, 0) },
				RightLeg = { walk = v(-45, 0, 0) },
				Body = { walk = v(0, 0, 10), idleMove = v(0, 0.04, 0), idleSpeed = 4 },
			},
		},
		-- Boatswain behind a ship's hatch: hits with his right arm, the shield stays in front
		ShieldBearer = {
			texture = TEXTURE,
			rootSize = v(2, 3, 1),
			rootHeight = 2.7,
			strideLength = 5.5,
			attackTime = 0.5,
			parts = EnemyMeshParts.ShieldBearer,
			parents = { Head = "Torso", Eyes = "Head", LeftArm = "Torso", RightArm = "Torso", Shield = "Torso", ShieldCracks = "Shield" },
			motions = {
				LeftLeg = { walk = v(26, 0, 0) },
				RightLeg = { walk = v(-26, 0, 0) },
				RightArm = { walk = v(20, 0, 0), idle = v(-3, 0, 0), attack = v(110, 0, 0) },
				Torso = { walk = v(0, 0, 3), attack = v(0, -8, 0) },
				Head = { idle = v(0, 8, 0) },
				Shield = { idleMove = v(0, 0.05, 0) },
			},
		},
		-- Floating robe with a lantern: no legs
		Healer = {
			texture = TEXTURE,
			rootSize = v(1.4, 4, 1),
			rootHeight = 2.7,
			strideLength = 8,
			attackTime = 0.5,
			parts = EnemyMeshParts.Healer,
			parents = { Cross = "Torso", Head = "Torso", Eyes = "Head", LeftArm = "Torso", RightArm = "Torso", LanternFrame = "LeftArm", Lantern = "LanternFrame" },
			motions = {
				Torso = { idleMove = v(0, 0.18, 0), idle = v(0, 0, 2), lean = v(-8, 0, 0) },
				Head = { idle = v(4, 0, 0), lean = v(6, 0, 0) },
				LeftArm = { idle = v(5, 0, 0) },
				RightArm = { idle = v(-6, 0, 0), attack = v(100, 0, 0) },
				LanternFrame = { idle = v(14, 0, 8), idleSpeed = 2.2 },
			},
		},
		-- Hulk with an anchor (big voxels)
		Giant = {
			texture = TEXTURE,
			rootSize = v(5, 10, 3),
			rootHeight = 8.5,
			strideLength = 14,
			attackTime = 0.9,
			parts = EnemyMeshParts.Giant,
			parents = HUMAN_PARENTS,
			motions = {
				LeftLeg = { walk = v(24, 0, 0) },
				RightLeg = { walk = v(-24, 0, 0) },
				LeftArm = { walk = v(-14, 0, 0), idle = v(3, 0, 0), attack = v(100, 0, 0) },
				RightArm = { walk = v(14, 0, 0), idle = v(-3, 0, 0), attack = v(100, 0, 0) },
				Torso = { walk = v(0, 4, 3), attack = v(-12, 0, 0) },
				Head = { idle = v(0, 8, 0) },
			},
		},
	} :: { [string]: ModelConfig },
}

return EnemyMeshes
