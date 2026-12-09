--!strict
-- Enemy stats, keyed by enemy id. Filled in from Phase 1 (Drowned).

export type EnemyConfig = {
	displayName: string,
	maxHealth: number,
	walkSpeed: number,
	damage: number, -- damage per hit on the door
	attackInterval: number, -- seconds between hits
}

local Enemies: { [string]: EnemyConfig } = {}

return Enemies
