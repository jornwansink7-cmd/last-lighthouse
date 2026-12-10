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
	bossId: string?, -- key in Config/Bosses (its attacks and look); nil = Bosses.default
	clue: string?, -- what you find in the last building
	-- Playable stages also have (nil = not built yet, the stage menu shows "Nog niet gebouwd"):
	map: string?, -- model in ServerStorage.StoryMaps (src/world/StoryMaps/<map>.model.json)
	names: { [string]: string }?, -- enemy role id -> name on this island
	encounters: { Encounter }?, -- the groups along the route
	searchTexts: { [string]: string }?, -- building name -> what you find there
	clueText: string?, -- shown when the last building is searched
	tutorial: { string }?, -- help texts at the start (stage 1)
}

-- A group of enemies that comes when a player walks into `zone` (Map.Zones.<zone>).
export type Encounter = {
	zone: string,
	enemies: { [string]: number }, -- role id -> how many
	guardsClue: boolean?, -- the last building can only be searched once this group is defeated
}

local StoryStages = {
	scalingPerStage = 1.15,
	searchTime = 3, -- seconds to hold "Doorzoeken"
	huntRange = 140, -- studs: on an island enemies come for players this far away (no lighthouse goal)
	lastBuildingName = "LastHouse", -- building in Map.Buildings that holds the clue
	boatPartName = "Hull", -- part in Map.Boat with the "Wegvaren" prompt
	promptDistance = 10, -- studs
	tutorialInterval = 6, -- seconds between the tutorial texts
	spawnInterval = 0.4, -- seconds between two enemies of a group
	-- Water parts with the attribute SlowWater (stage 3): players and enemies standing in them walk
	-- this much of their speed.
	waterSlowMultiplier = 0.6,
	-- Upgrade needed for a stage range (first stage of the range -> upgrade id).
	requirements = {
		{ fromStage = 6, upgrade = "Boathouse" },
		{ fromStage = 11, upgrade = "RadioTower" },
	},
	list = {
		{
			displayName = "Krabbeneiland",
			theme = "StoryCoast",
			enemies = "Krabben, schildkrabben, reuzenkrab",
			special = "Tutorial",
			clue = "Een natte dagboekpagina",
			map = "Stage1",
			names = { Walker = "Krab", ShieldBearer = "Schildkrab", Giant = "Reuzenkrab" },
			-- Walking into a zone (map Zones.<zone>.Trigger) sends this group from its spawn points.
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 3 } },
				{ zone = "Zone2", enemies = { Walker = 5, ShieldBearer = 1 } },
				{ zone = "Zone3", enemies = { Walker = 6, ShieldBearer = 2 } },
				{ zone = "Zone4", enemies = { Giant = 1, Walker = 4 }, guardsClue = true },
			},
			-- What searching a building gives (the last building gives the clue).
			searchTexts = {
				Hut1 = "Een omgevallen stoel en een koude kachel. Hier is al lang niemand geweest.",
				Hut2 = "Krabbensporen over de vloer. Iemand heeft de deur van binnen gebarricadeerd.",
				Hut3 = "Een lege voorraadkast. Op de muur staat gekrast: \"naar het noorden\".",
			},
			clueText = "Een natte dagboekpagina: \"We varen naar de Meeuwenrots. Volg het licht.\"",
			-- Short help on screen, in order, the first stage only.
			tutorial = {
				"Klik om te schieten, R om te herladen, rechtermuisknop om te richten",
				"Volg de lantaarns over het eiland",
				"Doorzoek de huizen: houd E ingedrukt",
			},
		},
		{
			displayName = "Meeuwenrots",
			theme = "StoryCoast",
			enemies = "Meeuwen, zombie-vissers",
			special = "Vliegende vijanden",
			clue = "Een kapotte radio",
			map = "Stage2",
			names = { Flyer = "Meeuw", Walker = "Zombie-visser", Spitter = "Netwerper" },
			encounters = {
				{ zone = "Zone1", enemies = { Flyer = 3, Walker = 2 } },
				{ zone = "Zone2", enemies = { Flyer = 4, Walker = 4 } },
				{ zone = "Zone3", enemies = { Flyer = 5, Walker = 4, Spitter = 1 } },
				{ zone = "Zone4", enemies = { Flyer = 6, Walker = 5, Spitter = 2 }, guardsClue = true },
			},
			searchTexts = {
				Shed1 = "Vislijnen en een omgevallen emmer. De netten zijn kapotgepikt.",
				Shed2 = "Veren overal. Iemand heeft de ramen met planken dichtgespijkerd.",
				Watchpost = "Een verrekijker gericht op het zuidoosten. Daar ligt een moeras.",
			},
			clueText = "Een kapotte radio kraakt: \"...mangroven... wacht daar op ons...\"",
		},
		{
			displayName = "Mangrovemoeras",
			theme = "StorySwamp",
			enemies = "Moeraszombies, bloedzuigers",
			special = "Smalle paden, water vertraagt",
			clue = "Een kaart met een kruis",
			map = "Stage3",
			names = { Walker = "Moeraszombie", Runner = "Bloedzuiger" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4 } },
				{ zone = "Zone2", enemies = { Walker = 4, Runner = 3 } },
				{ zone = "Zone3", enemies = { Walker = 6, Runner = 4 } },
				{ zone = "Zone4", enemies = { Walker = 8, Runner = 5 }, guardsClue = true },
			},
			searchTexts = {
				Hut1 = "Natte voetstappen naar binnen, geen naar buiten.",
				Hut2 = "Een kookpot vol modder. Het vuur is al weken uit.",
				Hut3 = "Bloedzuigers in een pot. Op het etiket staat: \"niet in het water lopen\".",
			},
			clueText = "Een kaart met een kruis bij een baai vol wrakken: \"Hier verzamelen.\"",
		},
		{
			displayName = "Scheepswrakbaai",
			theme = "StoryCoast",
			enemies = "Verdronken matrozen, palingen",
			special = "Doorzoek de wrakken",
			clue = "Het logboek van een kapitein",
			map = "Stage4",
			names = { Walker = "Verdronken matroos", Runner = "Paling", ShieldBearer = "Bootsman" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4, Runner = 2 } },
				{ zone = "Zone2", enemies = { Walker = 5, Runner = 3 } },
				{ zone = "Zone3", enemies = { Walker = 5, Runner = 4, ShieldBearer = 1 } },
				{ zone = "Zone4", enemies = { Walker = 6, Runner = 4, ShieldBearer = 2 }, guardsClue = true },
			},
			searchTexts = {
				Wreck1 = "Een lege kooi en een natte deken. Hier sliep iemand.",
				Wreck2 = "Kisten met eten, nog dicht. Ze zijn haastig vertrokken.",
				Wreck3 = "Krassen op de mast: vijf streepjes. Vijf overlevenden?",
			},
			clueText = "Het logboek van de kapitein: \"We zijn naar de spookkust. Niemand komt daar ooit terug.\"",
		},
		{
			displayName = "Spookschipkust",
			theme = "Ghost",
			enemies = "Spookmatrozen",
			special = "Boss",
			bossName = "De Spookkapitein",
			bossId = "Spookkapitein",
			clue = "Een brief in een fles",
			map = "Stage5",
			names = { Walker = "Spookmatroos", Spitter = "Spookschutter" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 5 } },
				{ zone = "Zone2", enemies = { Walker = 6, Spitter = 2 } },
				{ zone = "Zone3", enemies = { Walker = 8, Spitter = 3 } },
				-- The boss and some crew; the ghost ship can only be searched once they are all gone.
				{ zone = "Zone4", enemies = { Boss = 1, Walker = 4 }, guardsClue = true },
			},
			searchTexts = {
				Shack1 = "Kettingen aan de muur en een koude wind, terwijl alle ramen dicht zijn.",
				Shack2 = "Een spiegel zonder spiegelbeeld. Snel verder.",
				Chapel = "Een gebed op de muur: \"Laat het licht ons terugbrengen.\"",
			},
			clueText = "Een brief in een fles: \"We leven nog. Zoek het eiland met de mijnen.\"",
		},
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

-- True when the stage has a map and can be played.
function StoryStages.isBuilt(stage: number): boolean
	local config = StoryStages.list[stage]
	return config ~= nil and config.map ~= nil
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
