--!strict
-- First-person viewmodel: the blocky arms and weapon shown big at the bottom-right of your screen.
-- Only your own client draws it; other players see the held weapon in your character's hand.
-- The weapons and hands are voxel models (shared/WeaponModels, Config/WeaponMeshParts); the blocks and arm
-- sizes here only show while a model loads or when it cannot load.
-- All offsets are in studs relative to the camera: X = right, Y = up, Z = forward is negative.

export type Block = {
	name: string,
	size: Vector3,
	offset: Vector3, -- from the weapon's grip point
	color: Color3,
	material: Enum.Material,
	spin: boolean?, -- true = turns around the shape's spinAxis while firing (Minigun barrels)
}

export type WeaponShape = {
	blocks: { Block },
	muzzle: Vector3, -- where the bullet and the flash come out, from the grip point
	leftHand: Vector3, -- the palm of the left hand, from the grip point
	spinAxis: Vector3?, -- a point on the forward axis the spinning blocks turn around
}

local rgb = Color3.fromRGB
local v3 = Vector3.new
local M = Enum.Material

local METAL = rgb(70, 70, 76)
local DARK = rgb(40, 40, 46)
local WOOD = rgb(110, 76, 48)
local BRASS = rgb(190, 150, 70)
local SAND = rgb(176, 152, 108)
local GREEN = rgb(78, 88, 62)
local GREY = rgb(150, 150, 155)
local GLOW_BLUE = rgb(120, 200, 255)

local function block(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material, spin: boolean?): Block
	return { name = name, size = size, offset = offset, color = color, material = material, spin = spin }
end

local Viewmodel = {
	-- An attachment that goes over a part the weapon already has (weapon id -> slot -> scale).
	mountScale = {
		BattleRifle = { Foregrip = v3(1.18, 1.02, 1.18) },
	} :: { [string]: { [string]: Vector3 } },

	-- How your character holds the weapon (what other players see), in studs from the middle of the upper torso.
	heldPose = {
		grip = v3(0.5, 0.25, -1.25), -- the grip of the weapon, against the right shoulder
		palm = v3(0, -0.1, -0.05), -- the grip in the right hand
		reach = 1.75, -- studs from the left shoulder to the left hand at most
		leftShoulder = v3(-0.9, 0.4, 0),
		smoothTime = 0.05,
	},

	hipOffset = CFrame.new(0.9, -0.85, -1.7), -- weapon grip point while not aiming
	aimOffset = CFrame.new(0, -0.42, -1.25), -- weapon grip point while aiming (centred under the crosshair)
	aimSpeed = 12, -- how fast the weapon moves between hip and aim (higher = faster)
	defaultFov = 70,
	aimFov = 50, -- default; a weapon can set its own aimFov in Config/Weapons
	aimSwayMultiplier = 0.3, -- sway and bob are weaker while aiming

	-- Sway when turning the camera
	swayAmount = 0.6, -- studs per radian of camera turn
	swayMax = 0.25, -- studs
	swayReturn = 10, -- how fast it settles (higher = faster)

	-- Bob while walking
	bobFrequency = 9, -- radians per second at walking speed
	bobSideAmount = 0.05, -- studs
	bobUpAmount = 0.04, -- studs

	-- Recoil per shot
	recoilBack = 0.18, -- studs the weapon moves back
	recoilUp = 6, -- degrees the weapon tilts up
	recoilRecover = 14, -- how fast it settles

	-- Reload animation (lasts as long as the weapon's reload time)
	reloadDip = 0.55, -- studs down
	reloadTilt = 35, -- degrees the weapon tilts

	-- Muzzle flash
	flashColor = rgb(255, 210, 120),
	flashSize = 0.35, -- studs
	flashTime = 0.05, -- seconds
	flashLightRange = 12,

	-- Arms (the sleeves and hands of the keeper)
	sleeveColor = rgb(60, 72, 96),
	handColor = rgb(214, 170, 130),
	rightArm = { size = Vector3.new(0.42, 0.42, 1.5), offset = Vector3.new(0.12, -0.25, 0.65) },
	leftArm = { size = Vector3.new(0.42, 0.42, 1.5), offset = Vector3.new(-0.45, -0.25, 0.25), angle = 25 },

	-- Minigun barrels: turns per second at full spin-up
	spinSpeed = 3,

	-- Voxel models
	texture = "rbxassetid://134562271620105", -- the palette (assets/models/weapons/Weapons_texture.png) as imported with Weapons.fbx
	rightWrist = CFrame.new(0, -0.12, 0.3) * CFrame.Angles(0, math.rad(8), 0) * CFrame.Angles(math.rad(14), 0, 0), -- from the grip point
	leftWrist = CFrame.new(0, -0.1, 0.3) * CFrame.Angles(0, math.rad(-20), 0) * CFrame.Angles(math.rad(22), 0, 0), -- from the left palm
	sparks = { size = 0.05, lifetime = NumberRange.new(0.3, 0.7), speed = NumberRange.new(0.2, 0.6) }, -- from tier S (Config/WeaponTiers)
	loadTimeout = 20, -- seconds
	fillLight = { offset = Vector3.new(-0.4, 0.8, 1.2), color = rgb(255, 232, 205), brightness = 3, range = 4.4 }, -- so the weapon is not black at night

	-- Weapon shapes per weapon id (Config/Weapons). Weapons without a shape use the Pistol shape.
	-- The blocks are the simple look while the voxel model loads; "TierMark" gets the colour of the tier.
	shapes = {
		Pistol = {
			blocks = {
				block("Grip", v3(0.2, 0.5, 0.26), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Slide", v3(0.22, 0.2, 0.95), v3(0, 0.17, -0.25), METAL, M.Metal),
				block("Frame", v3(0.2, 0.1, 0.75), v3(0, 0.04, -0.2), DARK, M.Plastic),
				block("Barrel", v3(0.1, 0.1, 0.12), v3(0, 0.17, -0.75), DARK, M.Metal),
				block("TierMark", v3(0.23, 0.05, 0.4), v3(0, 0.17, -0.3), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.2, -0.88),
			leftHand = v3(-0.04, -0.3, 0.02),
		},
		Revolver = {
			blocks = {
				block("Grip", v3(0.22, 0.5, 0.26), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Frame", v3(0.2, 0.24, 0.45), v3(0, 0.12, -0.05), METAL, M.Metal),
				block("Cylinder", v3(0.32, 0.32, 0.3), v3(0, 0.16, -0.2), METAL, M.Metal),
				block("Barrel", v3(0.14, 0.14, 0.7), v3(0, 0.2, -0.65), DARK, M.Metal),
				block("Hammer", v3(0.08, 0.12, 0.1), v3(0, 0.33, 0.12), DARK, M.Metal),
				block("TierMark", v3(0.33, 0.05, 0.2), v3(0, 0.16, -0.2), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.24, -1.12),
			leftHand = v3(-0.04, -0.3, 0.02),
		},
		CompactSMG = {
			blocks = {
				block("Grip", v3(0.2, 0.5, 0.24), v3(0, -0.18, 0), DARK, M.Plastic),
				block("Magazine", v3(0.14, 0.35, 0.18), v3(0, -0.58, 0), METAL, M.Metal),
				block("Body", v3(0.26, 0.3, 0.95), v3(0, 0.16, -0.15), METAL, M.Metal),
				block("Barrel", v3(0.1, 0.1, 0.25), v3(0, 0.16, -0.74), DARK, M.Metal),
				block("Sight", v3(0.05, 0.08, 0.05), v3(0, 0.35, -0.5), DARK, M.Metal),
				block("TierMark", v3(0.27, 0.05, 0.5), v3(0, 0.2, -0.2), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.2, -0.96),
			leftHand = v3(0, 0.04, -0.54),
		},
		HeavySMG = {
			blocks = {
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Body", v3(0.24, 0.3, 0.9), v3(0, 0.12, -0.25), DARK, M.Metal),
				block("Handguard", v3(0.26, 0.24, 0.45), v3(0, 0.1, -0.9), DARK, M.Plastic),
				block("Magazine", v3(0.15, 0.55, 0.2), v3(0, -0.25, -0.5), METAL, M.Metal),
				block("Barrel", v3(0.1, 0.1, 0.25), v3(0, 0.14, -1.22), METAL, M.Metal),
				block("Stock", v3(0.14, 0.26, 0.5), v3(0, 0.08, 0.45), DARK, M.Plastic),
				block("Sight", v3(0.06, 0.1, 0.06), v3(0, 0.31, -0.95), METAL, M.Metal),
				block("TierMark", v3(0.25, 0.05, 0.5), v3(0, 0.18, -0.25), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.12, -1.64),
			leftHand = v3(0, 0, -1.04),
		},
		PumpShotgun = {
			blocks = {
				block("Stock", v3(0.2, 0.32, 0.7), v3(0, 0, 0.45), DARK, M.Plastic),
				block("Grip", v3(0.2, 0.4, 0.22), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Receiver", v3(0.26, 0.32, 0.6), v3(0, 0.12, -0.2), METAL, M.Metal),
				block("Barrel", v3(0.14, 0.14, 1.3), v3(0, 0.2, -1.1), DARK, M.Metal),
				block("Tube", v3(0.12, 0.12, 1.1), v3(0, 0.05, -1), METAL, M.Metal),
				block("Pump", v3(0.26, 0.2, 0.5), v3(0, 0.04, -0.95), DARK, M.Plastic),
				block("TierMark", v3(0.27, 0.05, 0.35), v3(0, 0.18, -0.2), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.24, -1.96),
			leftHand = v3(0, -0.04, -1.08),
		},
		GrenadeLauncher = {
			blocks = {
				block("Stock", v3(0.22, 0.34, 0.7), v3(0, 0, 0.45), WOOD, M.Wood),
				block("Grip", v3(0.2, 0.4, 0.22), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Receiver", v3(0.24, 0.3, 0.4), v3(0, 0.12, -0.1), METAL, M.Metal),
				block("Barrel", v3(0.36, 0.36, 0.9), v3(0, 0.18, -0.75), DARK, M.Metal),
				block("Handguard", v3(0.28, 0.14, 0.6), v3(0, -0.04, -0.7), WOOD, M.Wood),
				block("Sight", v3(0.05, 0.12, 0.05), v3(0, 0.42, -0.6), METAL, M.Metal),
				block("TierMark", v3(0.37, 0.37, 0.08), v3(0, 0.18, -1), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.16, -1.28),
			leftHand = v3(0, -0.16, -0.68),
		},
		StormRifle = {
			blocks = {
				block("Stock", v3(0.2, 0.3, 0.7), v3(0, 0.02, 0.5), WOOD, M.Wood),
				block("Grip", v3(0.18, 0.45, 0.22), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Body", v3(0.24, 0.3, 0.9), v3(0, 0.14, -0.3), METAL, M.Metal),
				block("Magazine", v3(0.16, 0.45, 0.26), v3(0, -0.2, -0.5), DARK, M.Metal),
				block("MagazineTip", v3(0.16, 0.26, 0.26), v3(0, -0.46, -0.62), DARK, M.Metal),
				block("Handguard", v3(0.24, 0.22, 0.55), v3(0, 0.12, -1), WOOD, M.Wood),
				block("GasTube", v3(0.1, 0.1, 0.6), v3(0, 0.28, -1), DARK, M.Metal),
				block("Barrel", v3(0.09, 0.09, 0.5), v3(0, 0.14, -1.5), DARK, M.Metal),
				block("Sight", v3(0.05, 0.16, 0.05), v3(0, 0.26, -1.65), DARK, M.Metal),
				block("TierMark", v3(0.25, 0.05, 0.5), v3(0, 0.2, -0.25), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.14, -1.84),
			leftHand = v3(0, 0, -1),
		},
		ServiceRifle = {
			blocks = {
				block("Stock", v3(0.16, 0.3, 0.5), v3(0, 0.06, 0.5), DARK, M.Plastic),
				block("Grip", v3(0.18, 0.45, 0.22), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Body", v3(0.24, 0.3, 0.85), v3(0, 0.14, -0.3), DARK, M.Metal),
				block("Magazine", v3(0.15, 0.5, 0.24), v3(0, -0.22, -0.45), METAL, M.Metal),
				block("CarryHandle", v3(0.08, 0.08, 0.5), v3(0, 0.36, -0.25), METAL, M.Metal),
				block("Handguard", v3(0.24, 0.24, 0.6), v3(0, 0.14, -1), DARK, M.Plastic),
				block("Barrel", v3(0.09, 0.09, 0.45), v3(0, 0.15, -1.5), METAL, M.Metal),
				block("TierMark", v3(0.25, 0.05, 0.45), v3(0, 0.2, -0.3), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.14, -1.76),
			leftHand = v3(0, -0.02, -0.96),
		},
		BattleRifle = {
			blocks = {
				block("Stock", v3(0.2, 0.36, 0.55), v3(0, 0.06, 0.5), SAND, M.Plastic),
				block("Grip", v3(0.18, 0.45, 0.22), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Upper", v3(0.24, 0.2, 1.35), v3(0, 0.22, -0.5), SAND, M.Metal),
				block("Lower", v3(0.22, 0.16, 0.7), v3(0, 0.05, -0.3), SAND, M.Plastic),
				block("Magazine", v3(0.18, 0.5, 0.3), v3(0, -0.22, -0.48), DARK, M.Metal),
				block("Rail", v3(0.1, 0.05, 1.2), v3(0, 0.34, -0.5), DARK, M.Metal),
				block("Barrel", v3(0.1, 0.1, 0.5), v3(0, 0.18, -1.4), DARK, M.Metal),
				block("TierMark", v3(0.25, 0.05, 0.6), v3(0, 0.22, -0.45), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.18, -1.72),
			leftHand = v3(0, 0, -0.96),
		},
		SniperRifle = {
			blocks = {
				block("Stock", v3(0.22, 0.36, 0.8), v3(0, 0.05, 0.5), GREEN, M.Plastic),
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.05), GREEN, M.Plastic),
				block("Body", v3(0.24, 0.28, 1), v3(0, 0.12, -0.35), GREEN, M.Metal),
				block("Magazine", v3(0.16, 0.24, 0.3), v3(0, -0.12, -0.45), DARK, M.Metal),
				block("Barrel", v3(0.1, 0.1, 1.4), v3(0, 0.14, -1.5), DARK, M.Metal),
				block("MuzzleBrake", v3(0.16, 0.14, 0.2), v3(0, 0.14, -2.2), METAL, M.Metal),
				block("Scope", v3(0.2, 0.2, 0.8), v3(0, 0.42, -0.3), DARK, M.Metal),
				block("ScopeLens", v3(0.16, 0.16, 0.04), v3(0, 0.42, -0.72), GLOW_BLUE, M.Neon),
				block("TierMark", v3(0.25, 0.05, 0.6), v3(0, 0.17, -0.35), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.16, -2.32),
			leftHand = v3(0, -0.06, -0.86),
		},
		LightMachineGun = {
			blocks = {
				block("Stock", v3(0.22, 0.34, 0.6), v3(0, 0.06, 0.5), DARK, M.Plastic),
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.2, 0.05), DARK, M.Plastic),
				block("Body", v3(0.32, 0.36, 1.1), v3(0, 0.12, -0.35), METAL, M.Metal),
				block("AmmoBox", v3(0.4, 0.42, 0.42), v3(-0.06, -0.26, -0.5), GREEN, M.Metal),
				block("Belt", v3(0.2, 0.08, 0.22), v3(-0.2, 0.06, -0.5), BRASS, M.Metal),
				block("Barrel", v3(0.12, 0.12, 1), v3(0, 0.16, -1.35), DARK, M.Metal),
				block("Bipod", v3(0.34, 0.08, 0.5), v3(0, 0.02, -1.45), METAL, M.Metal),
				block("CarryHandle", v3(0.08, 0.1, 0.4), v3(0.12, 0.36, -0.85), DARK, M.Metal),
				block("TierMark", v3(0.33, 0.05, 0.6), v3(0, 0.22, -0.35), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.12, -1.92),
			leftHand = v3(0, -0.06, -1.14),
		},
		Minigun = {
			blocks = {
				block("Grip", v3(0.2, 0.4, 0.22), v3(0, -0.25, 0.1), DARK, M.Plastic),
				block("Body", v3(0.5, 0.5, 0.8), v3(0, 0.1, -0.1), DARK, M.Metal),
				block("Handle", v3(0.12, 0.12, 0.4), v3(0, 0.3, -0.05), METAL, M.Metal), -- low enough to keep the crosshair free while aiming
				block("BarrelTop", v3(0.12, 0.12, 1.2), v3(0, 0.25, -1.0), METAL, M.Metal, true),
				block("BarrelLeft", v3(0.12, 0.12, 1.2), v3(-0.13, 0.025, -1.0), METAL, M.Metal, true),
				block("BarrelRight", v3(0.12, 0.12, 1.2), v3(0.13, 0.025, -1.0), METAL, M.Metal, true),
				block("FrontRing", v3(0.44, 0.44, 0.08), v3(0, 0.1, -1.45), DARK, M.Metal, true),
				block("TierMark", v3(0.51, 0.06, 0.5), v3(0, 0.15, -0.1), GREY, M.SmoothPlastic),
			},
			muzzle = v3(0, 0.1, -1.72),
			leftHand = v3(0, -0.17, -0.42),
			spinAxis = v3(0, 0.1, 0),
		},
	} :: { [string]: WeaponShape },
}

return Viewmodel
