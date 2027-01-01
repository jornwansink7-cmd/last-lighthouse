--!strict
-- The 10 Defense locations, in unlock order: the next one opens after the previous one was
-- cleared on Normal. `names` gives each enemy role its look and name here (missing roles use the
-- default name from Config/Enemies). `theme` is a key in Config/Themes.
-- `models` gives a role an own 3D model (Config/EnemyThemeModels); the location's waves are in
-- Config/Waves.byLocation. `map` is the map in ServerStorage.DefenseMaps (src/world/DefenseMaps, tools/generate_defense_maps.ps1)
-- that DefenseMatchService puts in Workspace as "Map". `skin` colours the placeholder enemies
-- (match/server/EnemyModels). Special rules come from the map (lava: Map.Lava, poison: Map.PoisonClouds, slow
-- water: Map.Water, ice: material Ice)
-- or from here (`gravity`: workspace.Gravity during the match, `jumpHeight`,
-- `sandstorm`: defense/server/SandstormService, `dark`: match/client/FlashlightController).

local DefenseLevels = require(script.Parent.DefenseLevels)
local Difficulty = require(script.Parent.Difficulty)
local Enemies = require(script.Parent.Enemies)
local Power = require(script.Parent.Power)

local rgb = Color3.fromRGB

export type LocationConfig = {
	id: string,
	displayName: string,
	rule: string, -- what is different here, in one or two sentences (location menu)
	theme: string,
	bossName: string,
	bossId: string?, -- key in Config/Bosses (its attacks); nil = Bosses.default until that boss is built
	names: { [string]: string }, -- role id -> enemy name at this location
	models: { [string]: string }?, -- role id -> key in Config/EnemyThemeModels (nil = the shared models)
	map: string, -- child of ServerStorage.DefenseMaps
	skin: Enemies.EnemySkin?, -- nil = plain grey placeholders
	gravity: number?, -- studs/s²; nil = the normal workspace.Gravity
	jumpHeight: number?, -- studs players jump (Humanoid.JumpHeight); nil = normal
	sandstorm: boolean?, -- a sandstorm blows over now and then (DefenseLocations.sandstorm)
	dark: boolean?, -- everyone gets a flashlight on their weapon
	flashlightBrightness: number?, -- nil = StoryStages.flashlight.brightness (stronger for dark enemies)
	storm: boolean?, -- lightning knocks out the lanterns now and then (match/server/StormService)
	ghosts: boolean?, -- enemies are only visible in your flashlight or the lighthouse beam (match/client/MistGhostController)
	enemyGlow: Enemies.EnemyGlow?, -- a soft light round every enemy, so you see them coming in the dark
}

local DefenseLocations = {
	-- The weapon tier a location asks for (Config/Power; the enemies' health follows from it): location 1
	-- starts at 0 (F) and location 10 at 8 (SSS), and within a location it goes up a little every level.
	-- Keep powerPerLocation above powerInLocation + the power of Hard: then the last level on
	-- Hard has weaker enemies than the first level of the next location.
	powerPerLocation = 8 / 9, -- health x4 (Power.tierStep)
	powerInLocation = Power.level(1.58), -- from level 1 to level 7: +8% health every level
	-- Health on top of that per location (Verdedigen only, not the Schrootexpeditie that follows `power`):
	-- what the attachments of a player who got this far are worth. Nothing in the game says so; a bare
	-- weapon of the right tier just falls behind. For level 1 and endless mode; it fades out towards
	-- level 7 (`fading`), where the level itself is heavy enough to ask for them. What a full set is worth
	-- (Attachments.setBonus counted): Common F x1.5, Uncommon C x1.7, Rare C x2.0, Mythic S x5.8.
	-- The nine tiers do not fall together with the ten locations: in the middle the weapon you have by
	-- then is stronger than the place, so those get more. One step down may be at most 1.6 times, also for
	-- extraHealth x bossHealth: then Hard stays weaker than the next location.
	extraHealth = { 1, 1, 1.4, 1.8, 2, 1.8, 1.25, 1.25, 1.6, 2 },
	-- On top of extraHealth, for the boss only.
	bossHealth = { 1, 1, 1.5, 2, 1.7, 1.2, 1.1, 1, 1, 1 },
	-- Every next location multiplies these once more (location 1 = 1, location 10 = the 9th power).
	damagePerLocation = 1.08, -- location 10: x2 (a Giant still leaves you alive on Normal)
	coinsPerLocation = 3, -- goes up evenly over the levels: location 10 level 1 x19.683 (Power.coinStep goes along)

	-- Sandstorm (locations with sandstorm = true): first a calm of `interval` seconds, then the air
	-- fills with dust for `duration` seconds, so you only see enemies when they are close.
	sandstorm = {
		interval = 35,
		duration = 14,
		fadeTime = 2.5, -- seconds the dust takes to come up and to settle
		density = 0.75, -- Atmosphere.Density at full strength
		haze = 8, -- Atmosphere.Haze at full strength
		color = rgb(190, 140, 90),
		text = "Er komt een zandstorm aan!",
	},

	list = {
		{
			id = "NeonLighthouse",
			displayName = "Neon-vuurtoren",
			rule = "De eerste vuurtoren, zonder verrassingen. Houd de deur vrij en schiet op de bel als je klaar bent.",
			theme = "Neon",
			bossName = "Mecha-Kolos",
			bossId = "MechaKolos",
			map = "NeonLighthouse",
			names = { Walker = "Robotzombie", Runner = "Robothond", Flyer = "Drone", Climber = "Magneetspin", Spitter = "Laserspuwer", Exploder = "Kapotte batterij", ShieldBearer = "Politierobot", Healer = "Reparatierobot", Giant = "Mecha-reus" },
			models = { Walker = "NeonZombie", Runner = "RoboDog", Flyer = "NeonDrone", Climber = "MagnetSpider", Spitter = "NeonSpitter", Exploder = "BrokenBattery", ShieldBearer = "PoliceRobot", Healer = "RepairRobot", Giant = "NeonGiant" },
		},
		{
			id = "VolcanoLighthouse",
			displayName = "Vulkaanvuurtoren",
			rule = "Lava stroomt over het eiland en verbrandt je. Blijf op de bruggen.",
			theme = "Volcano",
			bossName = "De Vulkaandraak",
			bossId = "Vulkaandraak",
			map = "VolcanoLighthouse",
			skin = { body = rgb(110, 45, 35), bodyMix = 0.6, eyes = rgb(255, 170, 40), piece = "LavaCrust", pieceColor = rgb(255, 110, 30) },
			names = { Walker = "Lavazombie", Runner = "Vuurhagedis", Flyer = "Vuurvogel", Climber = "Lavaduizendpoot", Spitter = "Magmaspuwer", Exploder = "Lavabom", ShieldBearer = "Obsidiaanridder", Healer = "Vuursjamaan", Giant = "Magmareus" },
			models = { Walker = "LavaZombie", Runner = "FireLizard", Flyer = "FireBird", Climber = "LavaCentipede", Spitter = "MagmaSpitter", Exploder = "LavaBomb", ShieldBearer = "ObsidianKnight", Healer = "FireShaman", Giant = "MagmaGiant" },
		},
		{
			id = "MoonBase",
			displayName = "Maanbasis",
			rule = "Lage zwaartekracht: iedereen springt hoog en valt langzaam.",
			theme = "Moon",
			bossName = "De Kraterwurm",
			bossId = "Kraterwurm",
			map = "MoonBase",
			skin = { body = rgb(170, 175, 190), bodyMix = 0.6, eyes = rgb(120, 255, 120), piece = "Antenna", pieceColor = rgb(120, 255, 120) },
			gravity = 70, -- low gravity: everyone jumps high (normal is 196.2)
			jumpHeight = 16, -- the normal 7.2 would stay 7.2: Roblox keeps the jump height, not the speed
			names = { Walker = "Maanzombie", Runner = "Zespotige alien", Flyer = "Alien-drone", Climber = "Alien-inktvis", Spitter = "Kraterspuwer", Exploder = "Lekke zuurstoftank", ShieldBearer = "Astronaut met raketdeur", Healer = "Alien-dokter", Giant = "Ruimtereus" },
			models = { Walker = "MoonZombie", Runner = "SixLeggedAlien", Flyer = "AlienDrone", Climber = "AlienSquid", Spitter = "CraterSpitter", Exploder = "OxygenTank", ShieldBearer = "HatchAstronaut", Healer = "AlienDoctor", Giant = "SpaceGiant" },
		},
		{
			id = "PolarLighthouse",
			displayName = "Poolvuurtoren",
			rule = "Op de ijsvlakken glijd je door. Vijanden hebben daar geen last van.",
			theme = "Polar",
			bossName = "De IJsmammoet",
			bossId = "IJsmammoet",
			map = "PolarLighthouse",
			skin = { body = rgb(170, 210, 235), bodyMix = 0.55, eyes = rgb(80, 200, 255), piece = "Icicles", pieceColor = rgb(200, 240, 255) },
			names = { Walker = "IJszombie", Runner = "Poolwolf", Flyer = "Sneeuwuil", Climber = "IJsspin", Spitter = "Boze sneeuwpop", Exploder = "IJspinguïn", ShieldBearer = "Walrus", Healer = "IJsheks", Giant = "Yeti" },
			models = { Walker = "IceZombie", Runner = "PolarWolf", Flyer = "SnowOwl", Climber = "IceSpider", Spitter = "SnowmanSpitter", Exploder = "IcePenguin", ShieldBearer = "WalrusGuard", Healer = "IceWitch", Giant = "YetiGiant" },
		},
		{
			id = "UnderwaterDome",
			displayName = "Onderwaterkoepel",
			rule = "Waterplassen vertragen jou en de vijanden. Blijf op de houten paden om snel te blijven.",
			theme = "Underwater",
			bossName = "De Kraken",
			bossId = "Kraken",
			map = "UnderwaterDome",
			skin = { body = rgb(60, 130, 125), bodyMix = 0.6, eyes = rgb(255, 240, 120), piece = "Seaweed", pieceColor = rgb(60, 170, 90) },
			names = { Walker = "Viszombie", Runner = "Haai op poten", Flyer = "Lantaarnvis", Climber = "Octopus", Spitter = "Zeeanemoon", Exploder = "Kogelvis", ShieldBearer = "Schildpad", Healer = "Kwal", Giant = "Krabbenreus" },
			models = { Walker = "FishZombie", Runner = "SharkRunner", Flyer = "AnglerFish", Climber = "Octopus", Spitter = "SeaAnemone", Exploder = "PufferFish", ShieldBearer = "TurtleGuard", Healer = "JellyHealer", Giant = "CrabGiant" },
		},
		{
			id = "DesertLighthouse",
			displayName = "Woestijnvuurtoren",
			rule = "Af en toe trekt een zandstorm over. Dan zie je vijanden pas als ze dichtbij zijn.",
			theme = "Desert",
			bossName = "De Zandfarao",
			bossId = "Zandfarao",
			map = "DesertLighthouse",
			skin = { body = rgb(205, 180, 130), bodyMix = 0.6, eyes = rgb(80, 230, 220), piece = "HeadWrap", pieceColor = rgb(225, 210, 170) },
			sandstorm = true,
			names = { Walker = "Mummie", Runner = "Jakhals", Flyer = "Gier", Climber = "Scarabee", Spitter = "Cobra", Exploder = "Vervloekte vaas", ShieldBearer = "Schorpioen", Healer = "Zandpriester", Giant = "Zandreus" },
			models = { Walker = "Mummy", Runner = "Jackal", Flyer = "Vulture", Climber = "Scarab", Spitter = "CobraSpitter", Exploder = "CursedVase", ShieldBearer = "ScorpionGuard", Healer = "SandPriest", Giant = "SandGiant" },
		},
		{
			id = "GhostLighthouse",
			displayName = "Spookvuurtoren",
			rule = "Het is hier pikdonker. Gebruik je zaklamp en het licht van de vuurtoren.",
			theme = "Ghost",
			bossName = "De Spookwachter",
			bossId = "Spookwachter",
			map = "GhostLighthouse",
			skin = { body = rgb(205, 215, 205), bodyMix = 0.6, eyes = rgb(120, 255, 190), piece = "GhostFlame", pieceColor = rgb(120, 255, 190) },
			dark = true,
			names = { Walker = "Skelet", Runner = "Spookhond", Flyer = "Vleermuis", Climber = "Geest", Spitter = "Heks", Exploder = "Brandende pompoen", ShieldBearer = "Grafridder", Healer = "Spookverpleegster", Giant = "Grafreus" },
			models = { Walker = "Skeleton", Runner = "GhostHound", Flyer = "VampireBat", Climber = "CrawlingGhost", Spitter = "CauldronWitch", Exploder = "BurningPumpkin", ShieldBearer = "GraveKnight", Healer = "GhostNurse", Giant = "GraveGiant" },
		},
		{
			id = "JungleTemple",
			displayName = "Jungletempel",
			rule = "Het moeras is giftig. Blijf op de stenen paden.",
			theme = "Jungle",
			bossName = "De Tempelgolem",
			bossId = "Tempelgolem",
			map = "JungleTemple",
			skin = { body = rgb(95, 115, 60), bodyMix = 0.6, eyes = rgb(255, 230, 80), piece = "Leaves", pieceColor = rgb(80, 160, 60) },
			names = { Walker = "Apenzombie", Runner = "Jaguar", Flyer = "Papegaai", Climber = "Boomkikker", Spitter = "Gifslang", Exploder = "Stinkbloem", ShieldBearer = "Tempelwachter", Healer = "Boomgeest", Giant = "Gorillareus" },
			models = { Walker = "ApeZombie", Runner = "Jaguar", Flyer = "MadParrot", Climber = "TreeFrog", Spitter = "JungleViper", Exploder = "StinkFlower", ShieldBearer = "TempleGuard", Healer = "TreeSpirit", Giant = "GorillaGiant" },
		},
		{
			id = "CloudIsland",
			displayName = "Wolkeneiland",
			rule = "Bliksem slaat in en dooft de lantaarns. Je zaklamp springt dan aan.",
			theme = "Cloud",
			bossName = "De Stormfeniks",
			bossId = "Stormfeniks",
			map = "CloudIsland",
			skin = { body = rgb(170, 180, 215), bodyMix = 0.6, eyes = rgb(255, 240, 120), piece = "Lightning", pieceColor = rgb(255, 235, 110) },
			storm = true,
			names = { Walker = "Stormzombie", Runner = "Windvos", Flyer = "Bliksemvogel", Climber = "Wolkengeest", Spitter = "Donderwolk", Exploder = "Bliksembol", ShieldBearer = "Wolkenridder", Healer = "Regenfee", Giant = "Donderreus" },
			models = { Walker = "StormPilot", Runner = "WindFox", Flyer = "LightningBird", Climber = "CloudCrawler", Spitter = "ThunderCloud", Exploder = "BallLightning", ShieldBearer = "CloudKnight", Healer = "RainFairy", Giant = "ThunderGiant" },
		},
		{
			id = "TheAbyss",
			displayName = "De Afgrond",
			rule = "Vijanden zijn alleen te zien in je zaklamp of in de bundel van de vuurtoren.",
			theme = "Abyss",
			bossName = "De Schaduwkoning",
			bossId = "Schaduwkoning",
			map = "TheAbyss",
			skin = { body = rgb(35, 25, 50), bodyMix = 0.8, eyes = rgb(255, 60, 110), piece = "Horns", pieceColor = rgb(150, 70, 235) },
			dark = true,
			flashlightBrightness = 16,
			enemyGlow = { color = rgb(170, 90, 255), range = 16, brightness = 2.2 },
			ghosts = true,
			names = { Walker = "Schaduwwezen", Runner = "Schaduwrenner", Flyer = "Schaduwvlieger", Climber = "Schaduwspin", Spitter = "Oogmonster", Exploder = "Vloekbol", ShieldBearer = "Zwarte ridder", Healer = "Schaduwpriester", Giant = "Schaduwreus" },
			models = { Walker = "ShadowBeing", Runner = "RiftHound", Flyer = "ShadowWraith", Climber = "VoidSpider", Spitter = "EyeMonster", Exploder = "CurseOrb", ShieldBearer = "BlackKnight", Healer = "ShadowPriest", Giant = "ShadowGiant" },
		},
	} :: { LocationConfig },
	byId = {} :: { [string]: LocationConfig },
}

for _, location in DefenseLocations.list do
	DefenseLocations.byId[location.id] = location
end

-- Health, damage and coin multipliers of a location (all 1 for location 1).
-- Enemies walk this much slower in Verdedigen than their walkSpeed in Config/Enemies (the maps
-- are 1.5 times as big since 18-12-2026; bosses and flyers too).
DefenseLocations.enemySpeed = 0.75

-- The power a location asks for in a level (nil = endless mode, which starts like level 1). A
-- difficulty comes on top (Difficulty.list.power).
function DefenseLocations.power(locationId: string, level: number?): number
	local location = DefenseLocations.byId[locationId]
	local steps = (if location then table.find(DefenseLocations.list, location) or 1 else 1) - 1
	local progress = ((level or 1) - 1) / (#DefenseLevels.list - 1)
	return DefenseLocations.powerPerLocation * steps + DefenseLocations.powerInLocation * progress
end

-- The extra health of a location fades to 1 at the last level: slowly at first, faster at the end.
local function fading(extra: number, level: number?): number
	return extra ^ (1 - (((level or 1) - 1) / (#DefenseLevels.list - 1)) ^ 2)
end

function DefenseLocations.scaling(locationId: string, level: number?): Difficulty.Scaling
	local location = DefenseLocations.byId[locationId]
	local steps = (if location then table.find(DefenseLocations.list, location) or 1 else 1) - 1
	return {
		health = Power.factor(DefenseLocations.power(locationId, level)) * fading(DefenseLocations.extraHealth[steps + 1], level),
		bossHealth = fading(DefenseLocations.bossHealth[steps + 1], level),
		damage = DefenseLocations.damagePerLocation ^ steps,
		coins = DefenseLocations.coinsPerLocation ^ (steps + ((level or 1) - 1) / #DefenseLevels.list),
		speed = DefenseLocations.enemySpeed * (if level then DefenseLevels.list[level].speed else 1),
	}
end

return DefenseLocations
