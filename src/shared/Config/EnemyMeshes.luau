--!strict
-- The voxel 3D models of the enemies (role id -> model). A role without an entry here keeps its
-- grey placeholder (shared/EnemyShapes).
--   * Made in Blender (assets/blender), exported with assets/blender/export_enemy.py, imported once
--     in Studio by hand; the ids below come from that import.
--   * match/server/EnemyModels builds one template per role at server start from these values.
--   * match/client/EnemyAnimationController swings the joints.
-- Positions are in studs from the feet (bottom centre); the body faces -Z, so its left is -X.

export type PartConfig = {
	mesh: string,
	size: Vector3,
	center: Vector3, -- centre of the part
	joint: Vector3, -- the point it turns around (shoulder, hip, neck)
	parent: string?, -- the part it hangs on (nil = the HumanoidRootPart)
	glow: Color3?, -- Neon in this colour instead of the texture; bullets pass through
}

export type ModelConfig = {
	texture: string,
	rootSize: Vector3, -- invisible HumanoidRootPart
	rootHeight: number, -- its centre above the feet
	parts: { [string]: PartConfig },
}

export type AnimationConfig = {
	maxDistance: number,
	blendSpeed: number,
	strideLength: number,
	legSwing: number,
	armSwing: number,
	bodySway: number,
	idleSpeed: number,
	idleArmSwing: number,
	headTilt: number,
	attackTime: number,
	attackArmLift: number,
	attackLean: number,
	dripSpeed: number,
	dripFall: number,
}

local rgb = Color3.fromRGB

local EnemyMeshes = {
	animation = {
		maxDistance = 180, -- studs from the camera: further away enemies are not animated
		blendSpeed = 8, -- how fast it goes from standing to walking (per second)
		strideLength = 6, -- studs walked per full swing (left + right step)
		legSwing = 32, -- degrees forwards and backwards
		armSwing = 18,
		bodySway = 4, -- degrees the body rocks sideways per step
		idleSpeed = 1.6, -- slow breathing while standing still (radians per second)
		idleArmSwing = 4,
		headTilt = 5,
		attackTime = 0.45, -- seconds of one hit
		attackArmLift = 95, -- degrees the arms go up before they slam down
		attackLean = 14, -- degrees the body leans into the hit
		dripSpeed = 0.9, -- drops per second
		dripFall = 0.35, -- studs a drop falls
	} :: AnimationConfig,

	models = {
		-- Verdronkene: 5.5 studs high, about 2,500 triangles
		Walker = {
			texture = "rbxassetid://115059423438224",
			rootSize = Vector3.new(1.5, 2.5, 1),
			rootHeight = 2.5,
			parts = {
				Torso = { mesh = "rbxassetid://131178587522384", size = Vector3.new(2, 2.5, 1.125), center = Vector3.new(0, 2.5, -0.0625), joint = Vector3.new(0, 1.75, 0) },
				Head = { mesh = "rbxassetid://120958441805597", size = Vector3.new(2, 1.75, 1.75), center = Vector3.new(0, 4.625, -0.125), joint = Vector3.new(0, 3.75, 0), parent = "Torso" },
				Eyes = { mesh = "rbxassetid://139060363943925", size = Vector3.new(1.25, 0.25, 0.125), center = Vector3.new(0, 4.625, -0.8125), joint = Vector3.new(0, 3.75, 0), parent = "Head", glow = rgb(255, 226, 61) },
				LeftArm = { mesh = "rbxassetid://110272335523992", size = Vector3.new(1, 3.375, 1.75), center = Vector3.new(-1.375, 2.0625, -0.625), joint = Vector3.new(-1.375, 3.375, 0), parent = "Torso" },
				RightArm = { mesh = "rbxassetid://117940713642588", size = Vector3.new(1, 3.375, 1.75), center = Vector3.new(1.375, 1.9375, -0.625), joint = Vector3.new(1.375, 3.375, 0), parent = "Torso" },
				LeftLeg = { mesh = "rbxassetid://88469482529808", size = Vector3.new(0.75, 1.75, 0.75), center = Vector3.new(-0.375, 0.875, 0), joint = Vector3.new(-0.375, 1.75, 0) },
				RightLeg = { mesh = "rbxassetid://112414877361246", size = Vector3.new(0.75, 1.75, 0.75), center = Vector3.new(0.375, 0.875, 0), joint = Vector3.new(0.375, 1.75, 0) },
				Drips = { mesh = "rbxassetid://123308127739140", size = Vector3.new(3.125, 2.625, 0.5), center = Vector3.new(-0.0625, 2.3125, -0.875), joint = Vector3.new(0, 0, 0), parent = "Torso", glow = rgb(123, 230, 242) },
			},
		},
	} :: { [string]: ModelConfig },
}

return EnemyMeshes
