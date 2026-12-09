--!strict
-- Weapon stats, keyed by weapon id. Bought at the weapon rack, switched with keys 1-4 (`slot`).
-- Mods from the inventory work on every weapon.

export type WeaponConfig = {
	displayName: string,
	description: string,
	slot: number, -- key 1-4 and the order in the weapon rack
	price: number, -- doubloons; 0 = you start with it
	damage: number, -- per bullet (per pellet for shotguns)
	fireRate: number, -- shots per second
	magazineSize: number,
	reloadTime: number, -- seconds
	spread: number, -- degrees, max angle away from where you aim
	range: number, -- studs
	pellets: number, -- bullets per shot (more than 1 = shotgun)
	pierce: number, -- enemies one bullet can pass through (1 = stops at the first)
	explosionRadius: number, -- studs; 0 = no explosion
}

local Weapons: { [string]: WeaponConfig } = {
	ShipRifle = {
		displayName = "Scheepsgeweer",
		description = "Betrouwbaar allround geweer",
		slot = 1,
		price = 0,
		damage = 25,
		fireRate = 4,
		magazineSize = 12,
		reloadTime = 1.8,
		spread = 1,
		range = 300,
		pellets = 1,
		pierce = 1,
		explosionRadius = 0,
	},
	Blunderbuss = {
		displayName = "Donderbus",
		description = "7 hagelkorrels tegelijk: sterk dichtbij",
		slot = 2,
		price = 400,
		damage = 11,
		fireRate = 1.2,
		magazineSize = 4,
		reloadTime = 2.5,
		spread = 7,
		range = 70,
		pellets = 7,
		pierce = 1,
		explosionRadius = 0,
	},
	HarpoonGun = {
		displayName = "Harpoengeweer",
		description = "Zware harpoen die door 3 vijanden heen gaat",
		slot = 3,
		price = 700,
		damage = 90,
		fireRate = 0.9,
		magazineSize = 1,
		reloadTime = 1.1,
		spread = 0.3,
		range = 250,
		pellets = 1,
		pierce = 3,
		explosionRadius = 0,
	},
	HandCannon = {
		displayName = "Handkanon",
		description = "Ontploffende kogel: raakt alles in een kring van 8 studs",
		slot = 4,
		price = 1200,
		damage = 60,
		fireRate = 0.6,
		magazineSize = 2,
		reloadTime = 3,
		spread = 1.5,
		range = 200,
		pellets = 1,
		pierce = 1,
		explosionRadius = 8,
	},
}

return Weapons
