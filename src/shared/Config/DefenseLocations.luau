--!strict
-- The 10 Defense locations, in unlock order: the next one opens after the previous one was
-- cleared on Normal. `names` gives each enemy role its look and name here (missing roles use the
-- default name from Config/Enemies). `theme` is a key in Config/Themes.

export type LocationConfig = {
	id: string,
	displayName: string,
	theme: string,
	bossName: string,
	bossId: string?, -- key in Config/Bosses (its attacks); nil = Bosses.default until that boss is built
	names: { [string]: string }, -- role id -> enemy name at this location
}

local DefenseLocations = {
	list = {
		{
			id = "NeonLighthouse",
			displayName = "Neon-vuurtoren",
			theme = "Neon",
			bossName = "Mecha-Kolos",
			bossId = "MechaKolos",
			names = { Walker = "Robotzombie", Flyer = "Drone", Spitter = "Laserspuwer", Giant = "Mecha-reus" },
		},
		{
			id = "VolcanoLighthouse",
			displayName = "Vulkaanvuurtoren",
			theme = "Volcano",
			bossName = "De Vulkaandraak",
			names = { Walker = "Lavazombie", Flyer = "Vuurvogel", Spitter = "Magmaspuwer", Giant = "Magmareus" },
		},
		{
			id = "MoonBase",
			displayName = "Maanbasis",
			theme = "Moon",
			bossName = "De Kraterwurm",
			names = { Walker = "Maanzombie", Flyer = "Alien-drone", Spitter = "Kraterspuwer", Giant = "Ruimtereus" },
		},
		{
			id = "PolarLighthouse",
			displayName = "Poolvuurtoren",
			theme = "Polar",
			bossName = "De IJsmammoet",
			names = { Walker = "IJszombie", Flyer = "Sneeuwuil", Exploder = "IJspinguïn", Giant = "Yeti" },
		},
		{
			id = "UnderwaterDome",
			displayName = "Onderwaterkoepel",
			theme = "Underwater",
			bossName = "De Kraken",
			names = { Walker = "Viszombie", Runner = "Haai", Healer = "Kwal", Giant = "Krabbenreus" },
		},
		{
			id = "DesertLighthouse",
			displayName = "Woestijnvuurtoren",
			theme = "Desert",
			bossName = "De Zandfarao",
			names = { Walker = "Mummie", Flyer = "Gier", ShieldBearer = "Schorpioen", Giant = "Zandreus" },
		},
		{
			id = "GhostLighthouse",
			displayName = "Spookvuurtoren",
			theme = "Ghost",
			bossName = "De Spookwachter",
			names = { Walker = "Skelet", Flyer = "Vleermuis", Climber = "Geest", Giant = "Grafreus" },
		},
		{
			id = "JungleTemple",
			displayName = "Jungletempel",
			theme = "Jungle",
			bossName = "De Tempelgolem",
			names = { Walker = "Apenzombie", Flyer = "Papegaai", Spitter = "Gifslang", Giant = "Gorillareus" },
		},
		{
			id = "CloudIsland",
			displayName = "Wolkeneiland",
			theme = "Cloud",
			bossName = "De Stormfeniks",
			names = { Walker = "Stormzombie", Flyer = "Bliksemvogel", Climber = "Wolkengeest", Giant = "Donderreus" },
		},
		{
			id = "TheAbyss",
			displayName = "De Afgrond",
			theme = "Abyss",
			bossName = "De Schaduwkoning",
			names = { Walker = "Schaduwwezen", Runner = "Schaduwrenner", Flyer = "Schaduwvlieger", Giant = "Schaduwreus" },
		},
	} :: { LocationConfig },
	byId = {} :: { [string]: LocationConfig },
}

for _, location in DefenseLocations.list do
	DefenseLocations.byId[location.id] = location
end

return DefenseLocations
