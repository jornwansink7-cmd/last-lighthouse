--!strict
-- First-person viewmodel: the blocky arms and weapon shown big at the bottom-right of your screen.
-- Only your own client draws it; other players see the held weapon in your character's hand.
-- Weapon shapes are grey placeholders made of a few blocks; replace them with your own MeshParts later.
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
	spinAxis: Vector3?, -- a point on the forward axis the spinning blocks turn around
}

local rgb = Color3.fromRGB
local v3 = Vector3.new
local M = Enum.Material

local METAL = rgb(70, 70, 76)
local DARK = rgb(40, 40, 46)
local WOOD = rgb(110, 76, 48)
local BRASS = rgb(190, 150, 70)
local RED = rgb(170, 50, 40)
local RED_DARK = rgb(110, 32, 28)
local GLOW_YELLOW = rgb(255, 230, 120)
local GLOW_ORANGE = rgb(255, 140, 50)
local GLOW_BLUE = rgb(120, 200, 255)
local GLOW_LIGHT = rgb(210, 250, 255)

local function block(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material, spin: boolean?): Block
	return { name = name, size = size, offset = offset, color = color, material = material, spin = spin }
end

local Viewmodel = {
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

	-- Weapon shapes per weapon id (Config/Weapons). Weapons without a shape use the Pistol shape.
	-- Grey-ish placeholders of a few blocks; replace them with MeshParts later (same names).
	shapes = {
		Pistol = {
			blocks = {
				block("Grip", v3(0.22, 0.5, 0.26), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Body", v3(0.24, 0.26, 0.85), v3(0, 0.14, -0.2), METAL, M.Metal),
				block("Barrel", v3(0.14, 0.14, 0.3), v3(0, 0.17, -0.75), DARK, M.Metal),
				block("Sight", v3(0.06, 0.06, 0.06), v3(0, 0.3, -0.55), GLOW_YELLOW, M.Neon),
			},
			muzzle = v3(0, 0.17, -0.92),
		},
		Revolver = {
			blocks = {
				block("Grip", v3(0.22, 0.5, 0.26), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Frame", v3(0.2, 0.24, 0.45), v3(0, 0.12, -0.05), METAL, M.Metal),
				block("Cylinder", v3(0.32, 0.32, 0.3), v3(0, 0.16, -0.2), METAL, M.Metal),
				block("Barrel", v3(0.14, 0.14, 0.7), v3(0, 0.2, -0.65), DARK, M.Metal),
				block("Hammer", v3(0.08, 0.12, 0.1), v3(0, 0.33, 0.12), DARK, M.Metal),
			},
			muzzle = v3(0, 0.2, -1.02),
		},
		SMG = {
			blocks = {
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Body", v3(0.24, 0.3, 1.0), v3(0, 0.12, -0.3), DARK, M.Metal),
				block("Magazine", v3(0.16, 0.55, 0.2), v3(0, -0.2, -0.45), METAL, M.Metal),
				block("Barrel", v3(0.12, 0.12, 0.3), v3(0, 0.16, -0.95), METAL, M.Metal),
				block("Stock", v3(0.12, 0.2, 0.5), v3(0, 0.1, 0.42), DARK, M.Metal),
				block("Sight", v3(0.06, 0.06, 0.06), v3(0, 0.3, -0.6), GLOW_YELLOW, M.Neon),
			},
			muzzle = v3(0, 0.16, -1.12),
		},
		HuntingShotgun = {
			blocks = {
				block("Stock", v3(0.22, 0.32, 0.7), v3(0, 0.02, 0.4), WOOD, M.Wood),
				block("Grip", v3(0.2, 0.4, 0.22), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Receiver", v3(0.26, 0.3, 0.5), v3(0, 0.12, -0.2), METAL, M.Metal),
				block("BarrelLeft", v3(0.13, 0.13, 1.3), v3(-0.07, 0.17, -1.05), DARK, M.Metal),
				block("BarrelRight", v3(0.13, 0.13, 1.3), v3(0.07, 0.17, -1.05), DARK, M.Metal),
				block("Pump", v3(0.28, 0.16, 0.45), v3(0, 0.04, -0.8), WOOD, M.Wood),
			},
			muzzle = v3(0, 0.17, -1.72),
		},
		HarpoonGun = {
			blocks = {
				block("Stock", v3(0.24, 0.3, 0.9), v3(0, 0.08, -0.1), WOOD, M.Wood),
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.1), WOOD, M.Wood),
				block("Tube", v3(0.22, 0.22, 1.3), v3(0, 0.2, -0.9), METAL, M.Metal),
				block("Barb", v3(0.3, 0.06, 0.12), v3(0, 0.2, -1.62), BRASS, M.Metal),
				block("Tip", v3(0.1, 0.1, 0.35), v3(0, 0.2, -1.72), BRASS, M.Metal),
			},
			muzzle = v3(0, 0.2, -1.9),
		},
		AssaultRifle = {
			blocks = {
				block("Stock", v3(0.2, 0.3, 0.6), v3(0, 0.08, 0.45), DARK, M.Plastic),
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.05), DARK, M.Plastic),
				block("Body", v3(0.26, 0.32, 1.0), v3(0, 0.14, -0.35), METAL, M.Metal),
				block("Magazine", v3(0.18, 0.55, 0.25), v3(0, -0.22, -0.45), DARK, M.Metal),
				block("Handguard", v3(0.24, 0.24, 0.6), v3(0, 0.12, -1.1), DARK, M.Plastic),
				block("Barrel", v3(0.1, 0.1, 0.35), v3(0, 0.15, -1.55), METAL, M.Metal),
				block("Sight", v3(0.06, 0.06, 0.06), v3(0, 0.35, -0.55), GLOW_YELLOW, M.Neon),
			},
			muzzle = v3(0, 0.15, -1.73),
		},
		FlareLauncher = {
			blocks = {
				block("Grip", v3(0.22, 0.5, 0.26), v3(0, -0.18, 0.05), RED, M.Plastic),
				block("Body", v3(0.3, 0.32, 0.55), v3(0, 0.14, -0.15), RED, M.Plastic),
				block("Barrel", v3(0.42, 0.42, 0.7), v3(0, 0.2, -0.7), RED_DARK, M.Plastic),
				block("Tip", v3(0.3, 0.3, 0.05), v3(0, 0.2, -1.06), GLOW_ORANGE, M.Neon),
			},
			muzzle = v3(0, 0.2, -1.1),
		},
		SniperRifle = {
			blocks = {
				block("Stock", v3(0.22, 0.34, 0.8), v3(0, 0.05, 0.45), WOOD, M.Wood),
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.05), WOOD, M.Wood),
				block("Body", v3(0.24, 0.28, 0.9), v3(0, 0.12, -0.3), DARK, M.Metal),
				block("Barrel", v3(0.1, 0.1, 1.4), v3(0, 0.14, -1.45), METAL, M.Metal),
				block("Scope", v3(0.2, 0.2, 0.8), v3(0, 0.42, -0.3), DARK, M.Metal),
				block("ScopeLens", v3(0.16, 0.16, 0.04), v3(0, 0.42, -0.72), GLOW_BLUE, M.Neon),
			},
			muzzle = v3(0, 0.14, -2.16),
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
			},
			muzzle = v3(0, 0.1, -1.65),
			spinAxis = v3(0, 0.1, 0),
		},
		LighthouseRay = {
			blocks = {
				block("Grip", v3(0.2, 0.45, 0.22), v3(0, -0.18, 0.05), BRASS, M.Metal),
				block("Body", v3(0.3, 0.3, 0.7), v3(0, 0.14, -0.2), BRASS, M.Metal),
				block("Fins", v3(0.6, 0.06, 0.3), v3(0, 0.2, -0.4), BRASS, M.Metal),
				block("LensHousing", v3(0.4, 0.4, 0.3), v3(0, 0.18, -0.7), METAL, M.Metal),
				block("Lens", v3(0.32, 0.32, 0.05), v3(0, 0.18, -0.87), GLOW_LIGHT, M.Neon),
			},
			muzzle = v3(0, 0.18, -0.95),
		},
	} :: { [string]: WeaponShape },
}

return Viewmodel
