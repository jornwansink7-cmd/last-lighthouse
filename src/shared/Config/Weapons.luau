--!strict
-- Weapon stats, keyed by weapon id. Filled in from Phase 2.

export type WeaponConfig = {
	displayName: string,
	damage: number,
	fireRate: number, -- shots per second
	magazineSize: number,
	reloadTime: number, -- seconds
	spread: number, -- degrees
	range: number, -- studs
}

local Weapons: { [string]: WeaponConfig } = {}

return Weapons
