--!strict
-- Weapon tiers, worst to best. Every weapon you own has one tier: finding the same weapon in a higher
-- tier replaces it. The tier multiplies the damage of Config/Weapons; attachments come on top.

export type TierConfig = {
	damage: number, -- multiplier on damage (and burn damage)
	color: Color3, -- weapon card, menus and the glowing mark on the weapon
	glow: boolean, -- the lines on the weapon give light
	sparks: number, -- sparks per second around the weapon
}

local rgb = Color3.fromRGB

local WeaponTiers = {
	order = { "F", "E", "D", "C", "B", "A", "S", "SS", "SSS" },
	list = {
		F = { damage = 1, color = rgb(150, 150, 155), glow = false, sparks = 0 },
		E = { damage = 1.25, color = rgb(120, 190, 110), glow = false, sparks = 0 },
		D = { damage = 1.55, color = rgb(60, 175, 165), glow = false, sparks = 0 },
		C = { damage = 1.9, color = rgb(70, 140, 235), glow = false, sparks = 0 },
		B = { damage = 2.4, color = rgb(120, 100, 240), glow = true, sparks = 0 },
		A = { damage = 3, color = rgb(195, 85, 230), glow = true, sparks = 0 },
		S = { damage = 3.7, color = rgb(245, 170, 40), glow = true, sparks = 5 },
		SS = { damage = 4.6, color = rgb(255, 95, 45), glow = true, sparks = 10 },
		SSS = { damage = 5.8, color = rgb(255, 50, 110), glow = true, sparks = 18 },
	} :: { [string]: TierConfig },
}

return WeaponTiers
