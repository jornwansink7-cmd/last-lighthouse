--!strict
-- Enemy stats, keyed by enemy id.
-- behavior: "Walk" walks to the door with pathfinding, "Fly" flies straight over everything,
-- "Spit" stops at attackRange and spits seawater at the door from a distance.

export type EnemyConfig = {
	displayName: string,
	behavior: string, -- "Walk", "Fly" or "Spit"
	maxHealth: number,
	walkSpeed: number, -- studs per second (also the flying speed)
	damage: number, -- damage per hit on the door
	attackInterval: number, -- seconds between hits
	attackRange: number, -- horizontal distance to the door (studs) at which it starts hitting
	scale: number, -- model size (1 = normal)
	armor: number, -- 0-1: less damage taken while NOT in the lighthouse beam
	rewardMultiplier: number, -- times the normal kill reward
	flyHeight: number, -- "Fly": height above the ground while flying (studs)
	projectileSpeed: number, -- "Spit": studs per second of the spit
	bodyColor: Color3,
	transparency: number,
	glow: boolean, -- a soft light around the body, so it is visible at night
	walkAnimationId: string,
}

local WALK_ANIMATION = "rbxassetid://180426354" -- Roblox default R6 walk

local Enemies: { [string]: EnemyConfig } = {
	Drowned = {
		displayName = "Verdronkene",
		behavior = "Walk",
		maxHealth = 100,
		walkSpeed = 8,
		damage = 10,
		attackInterval = 1.5,
		attackRange = 8,
		scale = 1,
		armor = 0,
		rewardMultiplier = 1,
		flyHeight = 0,
		projectileSpeed = 0,
		bodyColor = Color3.fromRGB(86, 122, 98),
		transparency = 0,
		glow = false,
		walkAnimationId = WALK_ANIMATION,
	},
	CrabRunner = {
		displayName = "Krabbenloper",
		behavior = "Walk",
		maxHealth = 45,
		walkSpeed = 16,
		damage = 4,
		attackInterval = 0.8,
		attackRange = 7,
		scale = 0.6,
		armor = 0,
		rewardMultiplier = 0.6,
		flyHeight = 0,
		projectileSpeed = 0,
		bodyColor = Color3.fromRGB(205, 92, 62),
		transparency = 0,
		glow = false,
		walkAnimationId = WALK_ANIMATION,
	},
	CoralGiant = {
		displayName = "Koraalreus",
		behavior = "Walk",
		maxHealth = 450,
		walkSpeed = 5,
		damage = 35,
		attackInterval = 2.2,
		attackRange = 9,
		scale = 1.7,
		armor = 0.5, -- shine the light on it!
		rewardMultiplier = 4,
		flyHeight = 0,
		projectileSpeed = 0,
		bodyColor = Color3.fromRGB(226, 120, 150),
		transparency = 0,
		glow = false,
		walkAnimationId = WALK_ANIMATION,
	},
	GhostGull = {
		displayName = "Spookmeeuw",
		behavior = "Fly",
		maxHealth = 60,
		walkSpeed = 11,
		damage = 8,
		attackInterval = 1.2,
		attackRange = 6,
		scale = 0.8,
		armor = 0,
		rewardMultiplier = 1.2,
		flyHeight = 10,
		projectileSpeed = 0,
		bodyColor = Color3.fromRGB(200, 245, 255),
		transparency = 0.15,
		glow = true,
		walkAnimationId = WALK_ANIMATION,
	},
	Spitter = {
		displayName = "Spuwer",
		behavior = "Spit",
		maxHealth = 140,
		walkSpeed = 7,
		damage = 14,
		attackInterval = 2.5,
		attackRange = 32,
		scale = 1.1,
		armor = 0,
		rewardMultiplier = 2,
		flyHeight = 0,
		projectileSpeed = 45,
		bodyColor = Color3.fromRGB(70, 150, 140),
		transparency = 0,
		glow = false,
		walkAnimationId = WALK_ANIMATION,
	},
}

return Enemies
