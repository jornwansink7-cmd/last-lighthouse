--!strict
-- Weapon mods. A mod's value = baseValue x rarity multiplier x grade multiplier.

export type ModConfig = {
	displayName: string,
	stat: string, -- field in Config/Weapons it changes
	direction: string, -- "increase" (more is better) or "decrease" (less is better)
	baseValue: number, -- 0.06 = 6%
	label: string, -- shown after the percentage, e.g. "+12% schade"
}

local Mods = {
	order = { "Damage", "FireRate", "Magazine", "Reload", "Spread" },
	list = {
		Damage = { displayName = "Scherpe kogels", stat = "damage", direction = "increase", baseValue = 0.06, label = "schade" },
		FireRate = { displayName = "Snelle trekker", stat = "fireRate", direction = "increase", baseValue = 0.05, label = "vuursnelheid" },
		Magazine = { displayName = "Groot magazijn", stat = "magazineSize", direction = "increase", baseValue = 0.1, label = "magazijn" },
		Reload = { displayName = "Snelle handen", stat = "reloadTime", direction = "decrease", baseValue = 0.06, label = "herlaadtijd" },
		Spread = { displayName = "Vaste hand", stat = "spread", direction = "decrease", baseValue = 0.1, label = "spreiding" },
	} :: { [string]: ModConfig },

	slots = 2, -- mods you can equip at the same time
	minMultiplier = 0.3, -- "decrease" stats never drop below 30% of the weapon's base value
}

return Mods
