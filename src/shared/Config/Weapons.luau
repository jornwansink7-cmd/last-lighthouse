--!strict
-- Weapon stats, keyed by weapon id.

export type WeaponConfig = {
	displayName: string,
	damage: number,
	fireRate: number, -- shots per second
	magazineSize: number,
	reloadTime: number, -- seconds
	spread: number, -- degrees, max angle away from where you aim
	range: number, -- studs
}

local Weapons: { [string]: WeaponConfig } = {
	ShipRifle = {
		displayName = "Scheepsgeweer",
		damage = 25,
		fireRate = 4,
		magazineSize = 12,
		reloadTime = 1.8,
		spread = 1,
		range = 300,
	},
}

return Weapons
