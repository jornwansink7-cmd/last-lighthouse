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
}

export type WeaponShape = {
	blocks: { Block },
	muzzle: Vector3, -- where the bullet and the flash come out, from the grip point
}

local rgb = Color3.fromRGB

local METAL = rgb(70, 70, 76)
local DARK = rgb(40, 40, 46)
local WOOD = rgb(110, 76, 48)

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

	-- Weapon shapes per weapon id (Config/Weapons). Weapons without a shape use the Pistol shape.
	shapes = {
		Pistol = {
			blocks = {
				{ name = "Grip", size = Vector3.new(0.22, 0.5, 0.26), offset = Vector3.new(0, -0.18, 0.05), color = WOOD, material = Enum.Material.Wood },
				{ name = "Body", size = Vector3.new(0.24, 0.26, 0.85), offset = Vector3.new(0, 0.14, -0.2), color = METAL, material = Enum.Material.Metal },
				{ name = "Barrel", size = Vector3.new(0.14, 0.14, 0.3), offset = Vector3.new(0, 0.17, -0.75), color = DARK, material = Enum.Material.Metal },
				{ name = "Sight", size = Vector3.new(0.06, 0.06, 0.06), offset = Vector3.new(0, 0.3, -0.55), color = rgb(255, 230, 120), material = Enum.Material.Neon },
			},
			muzzle = Vector3.new(0, 0.17, -0.92),
		},
	} :: { [string]: WeaponShape },
}

return Viewmodel
