--!strict
-- Relics: passive bonuses for the whole group, found only on Orkaan (Hurricane).
-- They last for the current run and are lost when the run restarts.

export type RelicConfig = {
	displayName: string,
	description: string,
	value: number,
}

local Relics = {
	order = { "SharkTooth", "AnchorChain", "WhaleOil", "PirateLoot", "Prism" },
	list = {
		SharkTooth = { displayName = "Haaientand", description = "+10% schade", value = 0.1 },
		AnchorChain = { displayName = "Ankerketting", description = "Deur krijgt 15% minder schade", value = 0.15 },
		WhaleOil = { displayName = "Walvistraan", description = "Licht verbruikt 25% minder olie", value = 0.25 },
		PirateLoot = { displayName = "Piratenbuit", description = "+50% doubloons per kill", value = 0.5 },
		Prism = { displayName = "Kristallen prisma", description = "+15% extra schade op vijanden in het licht", value = 0.15 },
	} :: { [string]: RelicConfig },

	maxActive = 3,
	chancePerNight = 0.35, -- chance to find one after a survived night (Orkaan only)
	bossDropsRelic = true, -- beating the boss on Orkaan always gives one (if there is room)
}

return Relics
