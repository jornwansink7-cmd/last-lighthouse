--!strict
-- Weapon stats, keyed by weapon id. Bought in the lobby weapon shop (after upgrade WeaponShop),
-- and only for sale once the player cleared story stage `unlockStage`. Bought weapons are kept forever.
-- Attachments (Config/Attachments) add percentage bonuses on top of these stats.

export type WeaponConfig = {
	displayName: string,
	description: string,
	order: number, -- order in the shop
	price: number, -- coins; 0 = you start with it
	unlockStage: number, -- story stage to clear before it is for sale; 0 = from the start
	damage: number, -- per bullet (per pellet for shotguns)
	fireRate: number, -- shots per second (for the Minigun: after spinning up)
	magazineSize: number,
	reloadTime: number, -- seconds
	spread: number, -- degrees, max angle away from where you aim (hip fire)
	aimSpread: number, -- degrees while aiming with the right mouse button
	range: number, -- studs
	pellets: number, -- bullets per shot (more than 1 = shotgun)
	pierce: number, -- enemies one bullet can pass through (1 = stops at the first)
	explosionRadius: number, -- studs; 0 = no explosion
	weakSpotMultiplier: number, -- damage multiplier on a boss weak spot
	burnDamagePerSecond: number, -- 0 = no burning
	burnDuration: number, -- seconds
	slowMultiplier: number, -- 1 = no slow; 0.6 = hit enemies walk at 60% speed
	slowDuration: number, -- seconds
	spinUpTime: number, -- seconds of holding the trigger before it fires at full rate; 0 = none
	spinUpStartRate: number, -- fraction of fireRate the first shot fires at while spinning up (Minigun)
	aimFov: number, -- camera field of view while aiming
	scope: boolean, -- true = the weapon hides and a scope overlay shows while aiming
	shotVisual: string, -- how a shot looks: "Tracer", "Harpoon", "Flare" or "Beam" (Config/Combat.shotVisuals)
	recoil: number, -- multiplier on the viewmodel kick per shot (Config/Viewmodel); Grip attachments lower it
}

local DEFAULTS = {
	pellets = 1,
	pierce = 1,
	explosionRadius = 0,
	weakSpotMultiplier = 2,
	burnDamagePerSecond = 0,
	burnDuration = 0,
	slowMultiplier = 1,
	slowDuration = 0,
	spinUpTime = 0,
	spinUpStartRate = 1,
	aimFov = 50,
	scope = false,
	shotVisual = "Tracer",
	recoil = 1,
}

local Weapons: { [string]: WeaponConfig } = {
	Pistol = {
		displayName = "Pistool",
		description = "Allround: betrouwbaar en makkelijk",
		order = 1,
		price = 0,
		unlockStage = 0,
		damage = 25,
		fireRate = 4,
		magazineSize = 12,
		reloadTime = 1.4,
		spread = 1.2,
		aimSpread = 0.4,
		range = 250,
	} :: any,
	Revolver = {
		displayName = "Revolver",
		description = "Veel schade per schot, maar traag",
		order = 2,
		price = 400,
		unlockStage = 1,
		damage = 70,
		fireRate = 1.6,
		magazineSize = 6,
		reloadTime = 2.2,
		spread = 1,
		aimSpread = 0.2,
		range = 280,
	} :: any,
	SMG = {
		displayName = "SMG",
		description = "Snelvuur met weinig schade per kogel",
		order = 3,
		price = 1000,
		unlockStage = 2,
		damage = 14,
		fireRate = 12,
		magazineSize = 35,
		reloadTime = 1.8,
		spread = 3,
		aimSpread = 1.5,
		range = 180,
	} :: any,
	HuntingShotgun = {
		displayName = "Jachtgeweer",
		description = "Hagel: heel sterk van dichtbij, zwak op afstand",
		order = 4,
		price = 1800,
		unlockStage = 4,
		damage = 14,
		fireRate = 1.2,
		magazineSize = 6,
		reloadTime = 2.6,
		spread = 7,
		aimSpread = 5,
		range = 70,
		pellets = 8,
	} :: any,
	HarpoonGun = {
		displayName = "Harpoengeweer",
		description = "Zware harpoen die door 3 vijanden heen gaat",
		order = 5,
		price = 3000,
		unlockStage = 5,
		damage = 120,
		fireRate = 0.9,
		magazineSize = 1,
		reloadTime = 1.2,
		spread = 0.5,
		aimSpread = 0.1,
		range = 250,
		pierce = 3,
		shotVisual = "Harpoon",
	} :: any,
	AssaultRifle = {
		displayName = "Aanvalsgeweer",
		description = "Allround sterk: snel en raak",
		order = 6,
		price = 4500,
		unlockStage = 7,
		damage = 32,
		fireRate = 8,
		magazineSize = 30,
		reloadTime = 2,
		spread = 1.8,
		aimSpread = 0.6,
		range = 300,
	} :: any,
	FlareLauncher = {
		displayName = "Signaalwerper",
		description = "Vuurpijlen die vijanden in brand zetten",
		order = 7,
		price = 6500,
		unlockStage = 9,
		damage = 60,
		fireRate = 1,
		magazineSize = 4,
		reloadTime = 2.5,
		spread = 1,
		aimSpread = 0.4,
		range = 200,
		explosionRadius = 6,
		burnDamagePerSecond = 40,
		burnDuration = 4,
		shotVisual = "Flare",
	} :: any,
	SniperRifle = {
		displayName = "Sluipschuttergeweer",
		description = "Groot bereik en extra schade op zwakke plekken",
		order = 8,
		price = 9000,
		unlockStage = 11,
		damage = 260,
		fireRate = 0.7,
		magazineSize = 5,
		reloadTime = 3,
		spread = 4,
		aimSpread = 0,
		range = 800,
		pierce = 2,
		weakSpotMultiplier = 3,
		aimFov = 20,
		scope = true,
	} :: any,
	Minigun = {
		displayName = "Minigun",
		description = "Moet even opwarmen, daarna extreem snel",
		order = 9,
		price = 14000,
		unlockStage = 13,
		damage = 22,
		fireRate = 25,
		magazineSize = 200,
		reloadTime = 5,
		spread = 3.5,
		aimSpread = 2.5,
		range = 220,
		spinUpTime = 1,
		spinUpStartRate = 0.2, -- starts at 5 shots per second and speeds up to 25 in 1 second
	} :: any,
	LighthouseRay = {
		displayName = "Vuurtorenstraal",
		description = "Een lichtstraal die alles vertraagt wat hij raakt",
		order = 10,
		price = 25000,
		unlockStage = 15,
		damage = 45,
		fireRate = 10,
		magazineSize = 60,
		reloadTime = 2.5,
		spread = 0,
		aimSpread = 0,
		range = 260,
		pierce = 5,
		slowMultiplier = 0.5,
		slowDuration = 1.5,
		shotVisual = "Beam",
	} :: any,
}

-- Fill in the fields a weapon leaves out.
for _, weapon in Weapons do
	local fields = weapon :: any
	for key, value in DEFAULTS do
		if fields[key] == nil then
			fields[key] = value
		end
	end
end

return Weapons
