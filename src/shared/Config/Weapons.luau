--!strict
-- Weapon stats, keyed by weapon id, at tier F. The tier of the weapon you own (Config/WeaponTiers)
-- multiplies the damage; attachments (Config/Attachments) add percentage bonuses on top.
-- Weapons come out of chests. At the same tier the nine normal weapons are about equally strong
-- (65-90 damage per second with reloading); the three best only exist from tier S.
-- The names are our own: real weapon names are often trademarks.

export type WeaponConfig = {
	displayName: string,
	description: string,
	order: number, -- order in the menus
	minTier: string, -- lowest tier it exists in (key in Config/WeaponTiers)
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
	shotVisual: string, -- how a shot looks: "Tracer" or "Grenade" (Config/Combat.shotVisuals)
	recoil: number, -- multiplier on the viewmodel kick per shot (Config/Viewmodel); Foregrip attachments lower it
	critChance: number, -- chance (0..1) of a critical hit (Attachments.criticalMultiplier); Laser attachments raise it
}

local DEFAULTS = {
	minTier = "F",
	pellets = 1,
	pierce = 1,
	explosionRadius = 0,
	weakSpotMultiplier = 1.5,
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
	critChance = 0,
}

-- With reloading counted every weapon does about the same damage per second (150-185 at tier F); the two
-- machine guns, only found from tier S, a little more. Keep it that way when you change one.
local Weapons: { [string]: WeaponConfig } = {
	Pistol = {
		displayName = "Pistool",
		description = "Allround: betrouwbaar en makkelijk",
		order = 1,
		damage = 60,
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
		damage = 160,
		fireRate = 1.6,
		magazineSize = 6,
		reloadTime = 2.2,
		spread = 1,
		aimSpread = 0.2,
		range = 280,
		recoil = 1.5,
	} :: any,
	CompactSMG = {
		displayName = "Kleine SMG",
		description = "Schiet heel snel, maar niet zo precies",
		order = 3,
		damage = 20,
		fireRate = 14,
		magazineSize = 30,
		reloadTime = 1.5,
		spread = 3.5,
		aimSpread = 1.8,
		range = 160,
		recoil = 0.6,
	} :: any,
	HeavySMG = {
		displayName = "Zware SMG",
		description = "Snel en goed onder controle",
		order = 4,
		damage = 26,
		fireRate = 11,
		magazineSize = 30,
		reloadTime = 1.9,
		spread = 2.2,
		aimSpread = 0.9,
		range = 210,
		recoil = 0.6,
	} :: any,
	PumpShotgun = {
		displayName = "Pompgeweer",
		description = "Hagel: heel sterk van dichtbij, zwak op afstand",
		order = 5,
		damage = 26,
		fireRate = 1.2,
		magazineSize = 6,
		reloadTime = 2.6,
		spread = 7,
		aimSpread = 5,
		range = 70,
		pellets = 8,
		recoil = 1.8,
	} :: any,
	GrenadeLauncher = {
		displayName = "Granaatwerper",
		description = "Een granaat die een hele groep raakt",
		order = 6,
		damage = 260,
		fireRate = 1,
		magazineSize = 1,
		reloadTime = 1.7,
		spread = 1,
		aimSpread = 0.3,
		range = 200,
		explosionRadius = 8,
		shotVisual = "Grenade",
		recoil = 2,
	} :: any,
	StormRifle = {
		displayName = "Stormgeweer",
		description = "Harde klappen, maar veel terugslag",
		order = 7,
		damage = 35,
		fireRate = 7.5,
		magazineSize = 30,
		reloadTime = 2.3,
		spread = 2.4,
		aimSpread = 0.9,
		range = 280,
		recoil = 1.1,
	} :: any,
	ServiceRifle = {
		displayName = "Legergeweer",
		description = "Snel en precies, ook op afstand",
		order = 8,
		damage = 28,
		fireRate = 10,
		magazineSize = 30,
		reloadTime = 2,
		spread = 1.6,
		aimSpread = 0.4,
		range = 320,
		recoil = 0.7,
	} :: any,
	BattleRifle = {
		displayName = "Gevechtsgeweer",
		description = "Zware kogels, rustig en raak",
		order = 9,
		damage = 50,
		fireRate = 5.5,
		magazineSize = 20,
		reloadTime = 2.2,
		spread = 1.6,
		aimSpread = 0.3,
		range = 380,
		recoil = 1.2,
	} :: any,
	SniperRifle = {
		displayName = "Sluipschuttergeweer",
		description = "Groot bereik en extra schade op zwakke plekken",
		order = 10,
		minTier = "S",
		damage = 330,
		fireRate = 0.7,
		magazineSize = 5,
		reloadTime = 3,
		spread = 4,
		aimSpread = 0,
		range = 800,
		pierce = 2,
		weakSpotMultiplier = 2,
		aimFov = 20,
		scope = true,
		recoil = 2,
	} :: any,
	LightMachineGun = {
		displayName = "Lichte mitrailleur",
		description = "Een enorm magazijn: blijf maar schieten",
		order = 11,
		minTier = "S",
		damage = 26,
		fireRate = 10,
		magazineSize = 100,
		reloadTime = 4.5,
		spread = 2.8,
		aimSpread = 1.2,
		range = 300,
		recoil = 0.8,
	} :: any,
	Minigun = {
		displayName = "Minigun",
		description = "Moet even opwarmen, daarna extreem snel",
		order = 12,
		minTier = "S",
		damage = 12,
		fireRate = 25,
		magazineSize = 200,
		reloadTime = 5,
		spread = 3.5,
		aimSpread = 2.5,
		range = 220,
		spinUpTime = 1,
		spinUpStartRate = 0.2,
		recoil = 0.5,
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
