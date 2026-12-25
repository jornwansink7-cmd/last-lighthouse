--!strict
-- Weapon tiers, worst to best. Every weapon you own has one tier: finding the same weapon in a higher
-- tier replaces it. The tier multiplies the damage of Config/Weapons; attachments come on top.

export type TierConfig = {
	damage: number, -- multiplier on damage (and burn damage); filled in below
	color: Color3, -- weapon card, menus and the glowing mark on the weapon
	glow: boolean, -- the lines on the weapon give light
	sparks: number, -- sparks per second around the weapon
}

local Power = require(script.Parent.Power)

local rgb = Color3.fromRGB

local WeaponTiers = {
	order = { "F", "E", "D", "C", "B", "A", "S", "SS", "SSS" },
	list = {
		F = { damage = 0, color = rgb(150, 150, 155), glow = false, sparks = 0 },
		E = { damage = 0, color = rgb(120, 190, 110), glow = false, sparks = 0 },
		D = { damage = 0, color = rgb(60, 175, 165), glow = false, sparks = 0 },
		C = { damage = 0, color = rgb(70, 140, 235), glow = false, sparks = 0 },
		B = { damage = 0, color = rgb(120, 100, 240), glow = true, sparks = 0 },
		A = { damage = 0, color = rgb(195, 85, 230), glow = true, sparks = 0 },
		S = { damage = 0, color = rgb(245, 170, 40), glow = true, sparks = 5 },
		SS = { damage = 0, color = rgb(255, 95, 45), glow = true, sparks = 10 },
		SSS = { damage = 0, color = rgb(255, 50, 110), glow = true, sparks = 18 },
	} :: { [string]: TierConfig },
}

-- Every tier is Power.tierStep times as strong as the one before.
for index, tierId in WeaponTiers.order do
	WeaponTiers.list[tierId].damage = Power.factor(index - 1)
end

return WeaponTiers
