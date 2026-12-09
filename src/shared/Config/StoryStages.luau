--!strict
-- The 15 story stages. Enemies get `scalingPerStage` more health and damage every stage
-- (stage 1 = x1). Stages 6-10 need upgrade Boathouse, 11-15 upgrade RadioTower.
-- Stages 1-14 end with a clue in the last building; stage 15 ends with rescuing the survivors.

export type StageConfig = {
	displayName: string,
	theme: string, -- key in Config/Themes
	enemies: string, -- who you meet there (description)
	special: string, -- what makes this island different
	bossName: string?, -- stages 5, 10 and 15
	clue: string?, -- what you find in the last building
}

local StoryStages = {
	scalingPerStage = 1.15,
	searchTime = 3, -- seconds to hold "Doorzoeken"
	-- Upgrade needed for a stage range (first stage of the range -> upgrade id).
	requirements = {
		{ fromStage = 6, upgrade = "Boathouse" },
		{ fromStage = 11, upgrade = "RadioTower" },
	},
	list = {
		{ displayName = "Krabbeneiland", theme = "StoryCoast", enemies = "Krabben, schildkrabben, reuzenkrab", special = "Tutorial", clue = "Een natte dagboekpagina" },
		{ displayName = "Meeuwenrots", theme = "StoryCoast", enemies = "Meeuwen, zombie-vissers", special = "Vliegende vijanden", clue = "Een kapotte radio" },
		{ displayName = "Mangrovemoeras", theme = "StorySwamp", enemies = "Moeraszombies, bloedzuigers", special = "Smalle paden, water vertraagt", clue = "Een kaart met een kruis" },
		{ displayName = "Scheepswrakbaai", theme = "StoryCoast", enemies = "Verdronken matrozen, palingen", special = "Doorzoek de wrakken", clue = "Het logboek van een kapitein" },
		{ displayName = "Spookschipkust", theme = "Ghost", enemies = "Spookmatrozen", special = "Boss", bossName = "De Spookkapitein", clue = "Een brief in een fles" },
		{ displayName = "Mijneneiland", theme = "StoryMine", enemies = "Mijnwerkerzombies, vleermuizen", special = "Donkere tunnels", clue = "Een mijnkaart" },
		{ displayName = "IJsschots", theme = "Polar", enemies = "IJszombies, zeehonden", special = "Gladde ondergrond", clue = "Een bevroren dagboek" },
		{ displayName = "Pirateneiland", theme = "Jungle", enemies = "Skeletpiraten, papegaaien", special = "Verborgen schatkamer", clue = "Een schatkaart" },
		{ displayName = "Kwallenlagune", theme = "Underwater", enemies = "Kwallen, elektrische palingen", special = "Elektrisch water", clue = "Een radiobericht" },
		{ displayName = "Vervallen havenstad", theme = "StoryTown", enemies = "Veel stadszombies", special = "Boss", bossName = "De Rioolreus", clue = "Een noodsignaal" },
		{ displayName = "Paddenstoelenwoud", theme = "StorySwamp", enemies = "Sporenzombies", special = "Gifwolken", clue = "Een tekening van een haven" },
		{ displayName = "Stormklif", theme = "Cloud", enemies = "Bliksemwezens", special = "Onweer schakelt licht uit", clue = "Een kompas" },
		{ displayName = "Lavakust", theme = "Volcano", enemies = "Lavasalamanders", special = "Lava op de route", clue = "Coördinaten op een steen" },
		{ displayName = "Mistarchipel", theme = "StoryMist", enemies = "Mistgeesten", special = "Alleen zichtbaar met je zaklamp", clue = "Een lichtsignaal in de verte" },
		{ displayName = "De Laatste Haven", theme = "Abyss", enemies = "Alles door elkaar", special = "Boss, daarna mensen redden", bossName = "De Leviathan" },
	} :: { StageConfig },
}

-- Health and damage multiplier for a stage (1 for stage 1).
function StoryStages.scaling(stage: number): number
	return StoryStages.scalingPerStage ^ (stage - 1)
end

-- The upgrade a stage needs, or nil.
function StoryStages.requiredUpgrade(stage: number): string?
	local required: string? = nil
	for _, requirement in StoryStages.requirements do
		if stage >= requirement.fromStage then
			required = requirement.upgrade
		end
	end
	return required
end

return StoryStages
