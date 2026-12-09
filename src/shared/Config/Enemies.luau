--!strict
-- Enemy stats, keyed by enemy id.

export type EnemyConfig = {
	displayName: string,
	maxHealth: number,
	walkSpeed: number, -- studs per second
	damage: number, -- damage per hit on the door
	attackInterval: number, -- seconds between hits
	attackRange: number, -- horizontal distance to the door (studs) at which it starts hitting
	bodyColor: Color3,
	walkAnimationId: string,
}

local Enemies: { [string]: EnemyConfig } = {
	Drowned = {
		displayName = "Verdronkene",
		maxHealth = 100,
		walkSpeed = 8,
		damage = 10,
		attackInterval = 1.5,
		attackRange = 8,
		bodyColor = Color3.fromRGB(86, 122, 98),
		walkAnimationId = "rbxassetid://180426354", -- Roblox default R6 walk
	},
}

return Enemies
