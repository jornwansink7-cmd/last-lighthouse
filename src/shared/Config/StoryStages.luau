--!strict
-- The 15 story stages. Enemies get more health (`power`) and `damagePerStage` more damage every stage
-- (stage 1 = x1). Stages 6-10 need upgrade Boathouse, 11-15 upgrade RadioTower.
-- One story: five people (Config/Survivors) fled in the storm. Stages 1-14 each end with a clue that
-- leads to the next island; in stage 15 you find them and bring them to the boat.

local Difficulty = require(script.Parent.Difficulty)
local StorySearch = require(script.Parent.StorySearch)
local Power = require(script.Parent.Power)

export type StageConfig = {
	displayName: string,
	theme: string, -- key in Config/Themes
	enemies: string, -- who you meet there (description)
	rule: string, -- what makes this island different, in one or two sentences (story menu)
	arrival: string?, -- story line when you arrive (it follows from the clue of the stage before)
	bossName: string?, -- stages 5, 10 and 15
	bossId: string?, -- key in Config/Bosses (its attacks and look); nil = Bosses.default
	clue: string?, -- what the last step gives, in a few words (story menu)
	-- Playable stages also have (nil = not built yet, the stage menu shows "Nog niet gebouwd"):
	map: string?, -- model in ServerStorage.StoryMaps (src/world/StoryMaps/<map>.model.json)
	names: { [string]: string }?, -- enemy role id -> name on this island
	models: { [string]: string }?, -- enemy role id -> key in Config/EnemyThemeModels (nil = the shared models)
	encounters: { Encounter }?, -- the groups along the route
	clueText: string?, -- shown when the last step is done; the story menu keeps it to read again
	tutorial: { string }?, -- help texts at the start (stage 1)
	dark: boolean?, -- dark tunnels: everyone gets a flashlight on their weapon (match/client/FlashlightController)
	ghosts: boolean?, -- enemies are only visible inside your flashlight beam (match/client/MistGhostController)
	storm: boolean?, -- now and then the storm knocks out all lights (match/server/StormService)
	rescue: boolean?, -- the last step frees the survivors; all of them must be at the boat, winning rescues them
	replay: Replay?, -- other texts when everyone has saved the survivors before (steps: `replay` too)
	escort: Escort?, -- groups that come on the way back to the boat (from Map.Escort)
	-- The steps of the stage in order (Config/StorySearch; maps from tools/generate_story_maps.py). When
	-- the last step is done, `clueText` shows and the boat can leave.
	steps: { StorySearch.Step }?,
}

export type Replay = { arrival: string, rule: string, clueText: string }

-- A group of enemies that comes when a player walks into `zone` (Map.Zones.<zone>).
export type Encounter = {
	zone: string,
	enemies: { [string]: number }, -- role id -> how many
}

-- `groups` groups of `enemies`, one every `interval` seconds once the clue is found.
export type Escort = { interval: number, groups: number, enemies: { [string]: number } }

-- Gives a step table its type, so missing optional fields are fine.
local function step(value: StorySearch.Step): StorySearch.Step
	return value
end

local StoryStages = {
	-- What every stage asks for on Normal, in weapon tiers (Config/Power; the enemies' health follows from
	-- it): 0 = F, 1 = E ... 8 = SSS. A weapon of exactly this tier is comfortable, half a tier less is hard
	-- work, a whole tier less (x4.8) does not get there. Good attachments are worth 0.3 (Uncommon) to 0.6
	-- (Legendary) and almost a whole tier (Mythic), so on some stages they replace a better weapon.
	powers = {
		0, 0.35, -- F
		1.1, -- E (in the mud you cannot run away from anyone)
		1.9, -- E with very good attachments, or D
		2.15, -- D
		2.95, -- D with good attachments, or C
		3.3, 3.65, -- C
		4.0, -- C with good attachments, or B
		4.2, 4.7, -- B
		5.0, -- B with good attachments, or A
		5.5, -- A
		6.1, -- A with good attachments, or S
		7.0, -- S with good attachments, or SS
	},
	-- Every next stage multiplies this once more (stage 1 = 1, stage 15 = the 14th power).
	coinsPerStage = 1.832, -- stage 15: x4,800
	damagePerStage = 1.05, -- stage 15: x2 (players keep about 100 HP and do not respawn)
	enemySpeed = 1.3, -- enemies walk this much faster than in Config/Enemies
	enemyTopSpeed = 16.5, -- studs per second: that makes nobody faster than this (a player walks 16)
	-- Every group (zones, search steps, the way back) has this many times the ordinary enemies. Not the
	-- Runners: they are as fast as a player, more of them left a tier E weapon no chance on stage 3.
	crowd = { factor = 1.35, roles = { Walker = true, Flyer = true } :: { [string]: boolean } },
	-- When the clue is found, groups come between the players and the boat, from the spawn points of the
	-- zones (a stage with its own `escort` has that instead). `extraRoles`: the first one the stage has.
	wayBack = {
		groups = 2,
		firstAfter = 3, -- seconds
		interval = 12, -- seconds
		walkers = 2,
		extraRoles = { "Runner", "Flyer", "Spitter" },
		near = 25, -- studs from the nearest player at least
		far = 90, -- and at most
		points = 3, -- the closest spawn points that fit
		boatDistance = 22, -- no more groups when everyone is this close to the boat
	},
	huntRange = 140, -- studs: on an island enemies come for players this far away (no lighthouse goal)
	boatPartName = "Hull", -- part in Map.Boat with the "Wegvaren" prompt
	promptDistance = 10, -- studs
	tutorialInterval = 6, -- seconds between the tutorial texts
	spawnInterval = 0.4, -- seconds between two enemies of a group
	-- The enemies of the first search step wait until someone is on their way: this many studs from
	-- the boat, or this many seconds after the first player stands there.
	startCalm = { distance = 25, time = 20 },
	-- Water parts with the attribute SlowWater (stage 3): players standing in them walk this much of
	-- their speed (enemies are not slowed).
	waterSlowMultiplier = 0.6,
	-- Ice (stage 7, parts with material Ice): players keep sliding. Per second this share of the
	-- difference between their speed and the speed they want is made up (higher = more grip).
	iceGrip = 1.8,
	-- Flashlight on the weapon in dark stages (`dark = true`).
	flashlight = { range = 60, angle = 45, brightness = 3, color = Color3.fromRGB(255, 240, 210) },
	-- Electric water (stage 9, parts with attribute ElectricWater or in Map.ElectricWater): every
	-- `interval` seconds it flickers for `warning` seconds, then shocks players standing in it.
	electricWater = { interval = 6, warning = 1.5, damage = 20, flickerColor = Color3.fromRGB(230, 255, 120) },
	-- What everyone hears about when a search step gives coins (step field `coins`, stage 8).
	coinsText = "+{coins} coins voor iedereen!",
	-- Ice water (stage 7, Map.IceWater or attribute IceWater): slow like other water, and this cold.
	iceWater = { damage = 4, interval = 1 },
	-- The mine lift (stage 6, story/server/MapLift).
	lift = { seconds = 7, onColor = Color3.fromRGB(110, 255, 120), offColor = Color3.fromRGB(255, 80, 60) },
	-- Poison clouds (stage 11, Map.PoisonClouds or attribute PoisonCloud) and lava (stage 13,
	-- Map.Lava or attribute Lava): players standing in them take `damage` every `interval` seconds
	-- (story/server/HazardService). Enemies are not hurt.
	poisonCloud = { damage = 6, interval = 1 },
	lava = { damage = 15, interval = 0.5 },
	-- Storm (stage 12): every `interval` seconds a lightning flash, then all lights of Map.Lanterns and
	-- Map.Boat are out for `outage` seconds (the flashlight switches on meanwhile).
	storm = { interval = 16, outage = 6, flashTime = 0.25, text = "De bliksem slaat in: het licht valt uit!" },
	-- Mist ghosts (stage 14): visible within the flashlight's angle and this range.
	ghostRange = 55,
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
			arrival = "Hier, op het Krabbeneiland, spoelde een roeiboot van het spookschip aan. Zijn ze ontsnapt?",
			rule = "Je eerste eiland. Volg het pad over de duinen, open kasten en kisten in het vissersdorp en vaar weg met wat je vindt.",
			clue = "Een zeekaart",
			-- The map (tools/generate_story_maps.py): open cupboards in the village, beat the giant
			-- crab at the harbour master's house, then search his house.
			steps = {
				step({
					id = "Village",
					kind = "containers",
					text = "Open kasten en kisten in het vissersdorp ({n}/{total})",
					find = 2,
					itemTexts = {
						"Een natte dagboekpagina, half gescheurd: \"...we wachten niet langer op de boot...\"",
						"De andere helft: \"...de havenmeester op de duin heeft de kaart. Daar gaan we eerst heen.\"",
					},
					emptyTexts = {
						"Leeg. Alleen een paar visgraten.",
						"Natte netten en een kapotte lamp.",
						"Een blikje bonen, al lang over de datum.",
						"Krabbensporen in het stof. Verder niets.",
						"Een oude jas. De zakken zijn leeg.",
					},
				}),
				step({
					id = "Harbourmaster",
					kind = "clear",
					zone = "Zone4",
					text = "Versla de krabben bij het huis van de havenmeester",
					doneText = "Het is stil bij het huis op de duin. Ga naar binnen!",
				}),
				step({
					id = "Harbourmaster",
					kind = "containers",
					text = "Doorzoek het huis van de havenmeester",
					find = 1,
					itemTexts = { "Onder in zijn kist ligt een opgerolde zeekaart." },
					emptyTexts = { "Papieren over getijden. Niets bruikbaars.", "Een verroest kompas. De naald zit vast.", "Een logboek. De laatste bladzijde is eruit gescheurd." },
				}),
			},
			map = "Stage1",
			names = { Walker = "Krab", ShieldBearer = "Schildkrab", Giant = "Reuzenkrab" },
			models = { Walker = "BeachCrab", ShieldBearer = "ScallopCrab", Giant = "BoatCrabGiant" },
			-- Walking into a zone (map Zones.<zone>.Trigger) sends this group from its spawn points.
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 3 } },
				{ zone = "Zone2", enemies = { Walker = 5, ShieldBearer = 1 } },
				{ zone = "Zone3", enemies = { Walker = 6, ShieldBearer = 2 } },
				{ zone = "Zone4", enemies = { Giant = 1, Walker = 4 } },
			},
			-- What searching a building gives (the last building gives the clue).
			clueText = "Op de kaart staat een kruis bij de Meeuwenrots, met erbij: \"Volg het licht. Mara.\"",
			-- Short help on screen, in order, the first stage only.
			tutorial = {
				"Klik om te schieten, R om te herladen, rechtermuisknop om te richten",
				"Volg het pad en de lantaarns naar het vissersdorp",
				"Open kasten en kisten: houd E ingedrukt",
			},
		},
		{
			displayName = "Meeuwenrots",
			theme = "StoryCoast",
			enemies = "Meeuwen, zombie-vissers",
			arrival = "Het kruis op de kaart. Boven op de rots staat een oude radiohut.",
			rule = "Klim langs het zigzagpad de rots op. Breng de radio-onderdelen naar de hut: zolang je iets draagt kun je niet schieten.",
			clue = "Een kapotte radio",
			-- The map (tools/generate_story_maps.py): a zigzag path up four ledges to the radio hut.
			steps = {
				step({
					id = "Parts",
					kind = "carry",
					text = "Breng de radio-onderdelen naar de hut ({n}/{total})",
					hint = "De onderdelen geven een beetje licht. Kijk ook op de lagere richels, bij het pad omhoog.",
					startText = "De radio in de hut is kapot. Zoek de antenne, de accu en de luidspreker, verspreid over de rots.",
					itemTexts = { "Een onderdeel zit erin. Nog twee.", "Nog één onderdeel!", "De radio is compleet." },
					enemies = { Flyer = 3 },
				}),
				step({
					id = "Radio",
					kind = "radio",
					text = "Stem de radio in de hut af",
					startText = "De radio bromt. Zoek de juiste zender.",
				}),
			},
			map = "Stage2",
			names = { Flyer = "Meeuw", Walker = "Zombie-visser", Spitter = "Netwerper" },
			models = { Flyer = "Seagull", Walker = "ZombieFisher", Spitter = "NetThrower" },
			encounters = {
				{ zone = "Zone1", enemies = { Flyer = 3, Walker = 2 } },
				{ zone = "Zone2", enemies = { Flyer = 4, Walker = 3 } },
				{ zone = "Zone3", enemies = { Flyer = 4, Walker = 3, Spitter = 1 } },
				{ zone = "Zone4", enemies = { Flyer = 4, Walker = 4, Spitter = 2 } },
			},
			clueText = "De radio kraakt: \"...hier Mara... we zijn met z'n vijven... naar de mangroven... wacht daar op ons...\"",
		},
		{
			displayName = "Mangrovemoeras",
			theme = "StorySwamp",
			enemies = "Moeraszombies, bloedzuigers",
			arrival = "\"Wacht daar op ons\", zei de stem. Maar het moeras is stil. Te stil.",
			rule = "Een doolhof van vlonderpaden over het moeras. Het water vertraagt je. Volg de natte voetsporen.",
			clue = "Een kaart met een kruis",
			-- The map (tools/generate_story_maps.py): boardwalks with dead ends, three trails (one is
			-- real), a stilt house with its door nailed shut.
			steps = {
				step({
					id = "Trail",
					kind = "trail",
					text = "Volg de natte voetsporen",
					startText = "Natte voetsporen op de planken. Iemand is hier niet lang geleden langsgekomen.",
					itemTexts = { "Een achtergelaten tas. Erin een briefje: \"De bloedzuigers zitten overal. We hebben ons opgesloten in de paalwoning in het noorden.\"" },
				}),
				step({
					id = "Door",
					kind = "debris",
					text = "Haal de planken voor de deur van de paalwoning weg",
					startText = "De deur is dichtgetimmerd. Schiet de planken kapot of trek ze los.",
					hits = 3,
					enemies = { Runner = 2 },
				}),
				step({
					id = "House",
					kind = "containers",
					text = "Doorzoek de paalwoning ({n}/{total})",
					find = 2,
					itemTexts = { "Een natte jas. In de zak een briefje van Tobias: \"Kijk achterin.\"", "Achter in de kast: een kaart met een rood kruis." },
					emptyTexts = { "Een kookpot vol modder.", "Natte dekens. Hier sliep iemand.", "Bloedzuigers in een pot. Op het etiket: \"niet in het water lopen\".", "Een kapotte lamp en een lege fles." },
				}),
			},
			map = "Stage3",
			names = { Walker = "Moeraszombie", Runner = "Bloedzuiger" },
			models = { Walker = "SwampZombie", Runner = "Leech" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4 } },
				{ zone = "Zone2", enemies = { Walker = 4, Runner = 3 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 5, Runner = 3 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Walker = 6, Runner = 4 } :: { [string]: number } },
			},
			clueText = "Een kaart met een kruis bij een baai vol wrakken: \"Hier verzamelen. Bram.\"",
		},
		{
			displayName = "Scheepswrakbaai",
			theme = "StoryCoast",
			enemies = "Verdronken matrozen, palingen",
			arrival = "Hier wilden ze verzamelen. Er liggen alleen nog wrakken op de zandbank.",
			rule = "Een zandbank tussen gestrande wrakken. Duik in de geulen naar de bladzijden: let op je adem.",
			clue = "Het logboek van een kapitein",
			-- The map (tools/generate_story_maps.py): a sandbank between four wrecks, deep gullies.
			steps = {
				step({
					id = "Pages",
					hint = "De geulen liggen tussen de wrakken. Loop het water in en duik naar de bladzijden die glimmen.",
					kind = "dive",
					text = "Duik naar de logboekbladzijden ({n}/{total})",
					startText = "Losse bladzijden zijn in de diepe geulen gezonken. Ze glimmen in het donker.",
					itemTexts = {
						"\"Dag 12. Het schip zit vast op de zandbank.\"",
						"\"Dag 15. De kapitein bewaart zijn logboek in een kist aan boord.\"",
						"\"Dag 16. Er komen dingen uit het water. We gaan weg.\"",
					},
					enemies = { Runner = 2 },
				}),
				step({
					id = "Wrecks",
					hint = "Je kunt in alle vier de wrakken lopen. Zoek de opening in de romp.",
					kind = "containers",
					text = "Doorzoek de wrakken: vind de sleutel en het logboek ({n}/{total})",
					find = 2,
					itemTexts = { "Een roestige sleutel met een anker erop. Van de kist van de kapitein!", "Onder een natte deken: het logboek van de kapitein." },
					emptyTexts = { "Kisten met eten, nog dicht.", "Een lege kooi en een natte deken.", "Touw en een gebroken kompas.", "Zout water. Verder niets.", "Krassen op het hout: vijf streepjes." },
				}),
			},
			map = "Stage4",
			names = { Walker = "Verdronken matroos", Runner = "Paling", ShieldBearer = "Ankerdrager" },
			models = { Walker = "DrownedSailor", Runner = "Eel", ShieldBearer = "AnchorBearer" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4, Runner = 2 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 5, Runner = 3 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 5, Runner = 3, ShieldBearer = 1 } },
				{ zone = "Zone4", enemies = { Walker = 5, Runner = 3, ShieldBearer = 2 } },
			},
			clueText = "De kapitein schreef: \"Vijf mensen kwamen aan boord. Ze zijn verder naar de spookkust. Niemand komt daar ooit terug.\"",
		},
		{
			displayName = "Spookschipkust",
			theme = "Ghost",
			enemies = "Spookmatrozen",
			arrival = "De spookkust uit het logboek. Aan de kade ligt een schip dat al honderd jaar gezonken is.",
			rule = "Een donkere kust met een spookschip aan de kade. Tekens zie je alleen in je zaklamp. De kapitein laat je niet zomaar gaan.",
			bossName = "De Spookkapitein",
			bossId = "Spookkapitein",
			clue = "Een brief in een fles",
			-- The map (tools/generate_story_maps.py): coast path, graveyard, chapel, quay with the
			-- ghost ship; opening the cabin wakes the captain.
			steps = {
				step({
					id = "Marks",
					kind = "marks",
					text = "Zoek de tekens met je zaklamp ({n}/{total})",
					startText = "Krassen op de stenen langs het pad. Je ziet ze alleen in het licht van je zaklamp.",
					itemTexts = { "In de kapel, op het altaar: een roestige sleutel met een schedel erop." },
				}),
				step({
					id = "Cabin",
					kind = "lock",
					text = "Breek het slot van de kajuit op het spookschip open",
					startText = "De sleutel past niet meer: het slot is verroest. Breek het open.",
					doneText = "De deur zwaait open. Op het dek klinkt gelach...",
					failEnemies = { Walker = 2 },
				}),
				step({
					id = "Boss",
					kind = "clear",
					zone = "Zone4",
					text = "Versla De Spookkapitein",
					startText = "De kapitein is wakker. Hij laat je niet zomaar gaan!",
					doneText = "Het spookschip wordt stil. Op de tafel in de kajuit ligt een fles.",
				}),
			},
			map = "Stage5",
			names = { Walker = "Spookmatroos", Spitter = "Spookschutter" },
			models = { Walker = "GhostSailor", Spitter = "GhostGunner" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 5 } },
				{ zone = "Zone2", enemies = { Walker = 5, Spitter = 2 } },
				{ zone = "Zone3", enemies = { Walker = 6, Spitter = 2 } },
				-- Inside the cabin: the boss and some crew appear on the quay and the deck.
				{ zone = "Zone4", enemies = { Boss = 1, Walker = 3 } },
			},
			clueText = "Een brief in een fles: \"We leven nog, alle vijf. We gaan naar het eiland met de mijnen. Ilse.\"",
		},
		{
			displayName = "Mijneneiland",
			theme = "StoryMine",
			enemies = "Mijnwerkerzombies, grotmotten",
			arrival = "Ze leven nog, schreven ze. In de oude mijn kun je schuilen.",
			rule = "In de mijn brandt bijna geen licht. Zet de lift aan en daal af naar de diepe laag.",
			clue = "Een mijnkaart",
			-- The map (tools/story_stages_b.py).
			steps = {
				step({
					id = "Levers",
					hint = "Het bord met de volgorde hangt ergens in de mijngangen. De hendels staan bij de lift.",
					kind = "levers",
					text = "Zet de hendels bij de lift in de goede volgorde ({n}/{total})",
					startText = "De lift heeft geen stroom. Ergens in de mijn hangt een bord met de volgorde van de hendels.",
					doneText = "De kabels komen strak te staan. De lift doet het!",
					failEnemies = { Walker = 1, Flyer = 1 },
				}),
				step({
					id = "Rubble",
					kind = "debris",
					text = "Neem de lift naar beneden en ruim de ingestorte gang op ({n}/{total})",
					startText = "Beneden is een gang ingestort. Door de kieren schijnt licht.",
					doneText = "De gang is open. Er brandt een vuurtje!",
					hits = 4,
				}),
				step({
					id = "Camp",
					kind = "containers",
					text = "Doorzoek het kamp van de overlevenden ({n}/{total})",
					find = 2,
					itemTexts = {
						"Een helm met vijf streepjes erin gekrast. Ze zijn er alle vijf nog.",
						"Onder in de kist ligt een kaart. De uitgang naar het strand is nu ook open!",
					},
					emptyTexts = {
						"Lege blikjes. Iemand heeft ze netjes opgestapeld.",
						"Een deken, nog een beetje warm.",
						"Dynamiet. Beter laten liggen.",
						"Kaarsstompjes en een potlood.",
					},
				}),
			},
			map = "Stage6",
			dark = true,
			names = { Walker = "Mijnwerkerzombie", Flyer = "Grotmot", Giant = "Mijnreus" },
			models = { Walker = "MinerZombie", Flyer = "CaveMoth", Giant = "MineGiant" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4, Flyer = 2 } },
				{ zone = "Zone2", enemies = { Walker = 5, Flyer = 3 } },
				{ zone = "Zone3", enemies = { Walker = 6, Flyer = 4 } },
				{ zone = "Zone4", enemies = { Walker = 6, Flyer = 4, Giant = 1 } },
			},
			clueText = "Op de mijnkaart tekende Tobias een ijsschots: \"Daar is het veilig. Daar zijn geen gangen.\"",
		},
		{
			displayName = "IJsschots",
			theme = "Polar",
			enemies = "Bevroren poolreizigers, zeehonden",
			arrival = "Het ijs kraakt. Ergens op deze schotsen stond hun kamp.",
			rule = "Op het ijs glijd je door, en het water is ijskoud: klim er snel weer uit.",
			clue = "Een bevroren dagboek",
			-- The map (tools/story_stages_b.py).
			steps = {
				step({
					id = "Trail",
					kind = "trail",
					text = "Volg de voetsporen in de sneeuw",
					startText = "Verse voetsporen in de sneeuw. Iemand liep hier met een zware rugzak.",
					itemTexts = {
						"Een verloren rugzak met een briefje: \"We hebben de rest begraven. Te zwaar.\"",
					},
				}),
				step({
					id = "Dig",
					kind = "dig",
					text = "Zoek met de detector onder de sneeuw ({n}/{total})",
					find = 3,
					itemTexts = {
						"Een blik met noodrantsoen. Er zijn vijf porties uit.",
						"Een kompas. De naald wijst naar het kamp in het noorden.",
						"Een sleutelbos met een label: \"Poolkamp\".",
					},
					enemies = { Runner = 3 },
				}),
				step({
					id = "Bear",
					kind = "clear",
					zone = "Zone4",
					text = "Ga naar het poolkamp en versla de IJsbeerreus",
					startText = "In het kamp in het noorden beweegt iets groots...",
					doneText = "Het is stil in het kamp. Alleen de wind.",
				}),
				step({
					id = "Tent",
					kind = "containers",
					text = "Doorzoek het poolkamp",
					find = 1,
					itemTexts = {
						"In een slaapzak gerold: een dagboek, stijf bevroren.",
					},
					emptyTexts = {
						"Bevroren sokken.",
						"Een kookpot met een blok ijs erin.",
						"Een vlag van een piratenschip, gebruikt als deken.",
					},
				}),
			},
			map = "Stage7",
			names = { Walker = "Bevroren poolreiziger", Runner = "Zeehond", Giant = "IJsbeerreus" },
			models = { Walker = "FrozenExplorer", Runner = "LeopardSeal", Giant = "PolarBearGiant" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4, Runner = 2 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 5, Runner = 4 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 6, Runner = 4 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Walker = 6, Runner = 5, Giant = 1 } },
			},
			clueText = "Het bevroren dagboek van Bram: \"De piraten hebben een boot. We gaan met ze mee.\"",
		},
		{
			displayName = "Pirateneiland",
			theme = "Jungle",
			enemies = "Skeletpiraten, piratenkraaien",
			arrival = "De piraten namen ze mee. Van de piraten zelf zijn alleen de botten over.",
			rule = "Graaf de stukken van de schatkaart op en vind de code van het fort. Daarbinnen is een muur gebarsten...",
			clue = "Een schatkaart",
			-- The map (tools/story_stages_b.py).
			steps = {
				step({
					id = "Map",
					kind = "dig",
					text = "Graaf de stukken van de schatkaart op ({n}/{total})",
					find = 3,
					startText = "De piraten hebben hun schatkaart in stukken gescheurd en begraven.",
					itemTexts = {
						"Een stuk kaart: een dorp met een rode vlag.",
						"Een stuk kaart: een fort op een heuvel, met een slot op de poort.",
						"Het laatste stuk: \"De code staat ergens in het dorp, sufferd.\"",
					},
					enemies = { Walker = 2, Flyer = 1 },
				}),
				step({
					id = "Gate",
					hint = "De code staat ergens in het dorp met de rode vlag. Typ hem in bij de poort van het fort.",
					kind = "code",
					text = "Zoek de code in het dorp en open de fortpoort",
					itemTexts = {
						"De poort van het fort zwaait open!",
					},
					failEnemies = { Walker = 2, Spitter = 1 },
				}),
				step({
					id = "Wall",
					hint = "De gebarsten muur zit achter in het fort. Schiet erop, of trek de stenen weg met E.",
					kind = "debris",
					text = "Schiet de gebarsten muur in het fort kapot ({n}/{total})",
					startText = "Achter in het fort zit een muur vol barsten. Het klinkt er hol.",
					doneText = "De muur stort in. Daarachter glinstert iets!",
					hits = 3,
				}),
				step({
					id = "Treasure",
					kind = "containers",
					text = "Open de schatkisten",
					find = 1,
					coins = 150, -- times what a kill gives more here (scaling)
					itemTexts = {
						"Een kist vol goud! En onderin een opgerolde kaart.",
					},
					emptyTexts = {
						"Een skelet. Het lacht je uit.",
						"Alleen een natte hoed en een ooglapje.",
					},
				}),
			},
			map = "Stage8",
			names = { Walker = "Skeletpiraat", Flyer = "Piratenkraai", Spitter = "Kanonnier" },
			models = { Walker = "BonePirate", Flyer = "PirateCrow", Spitter = "Cannoneer" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4, Flyer = 2 } },
				{ zone = "Zone2", enemies = { Walker = 5, Flyer = 3, Spitter = 1 } },
				{ zone = "Zone3", enemies = { Walker = 6, Flyer = 4, Spitter = 2 } },
				{ zone = "Zone4", enemies = { Walker = 7, Flyer = 4, Spitter = 2 } },
			},
			clueText = "Een kaart van een lagune vol kwallen. Achterop schreef Ilse: \"Wacht bij de radio.\"",
		},
		{
			displayName = "Kwallenlagune",
			theme = "Underwater",
			enemies = "Vuurkwallen, elektrische palingen",
			arrival = "\"Wacht bij de radio.\" Maar het water knettert, en de radio is weg.",
			rule = "Het water in de lagune staat onder stroom. Als het flikkert, moet je eruit zijn.",
			clue = "Een radiobericht",
			-- The map (tools/story_stages_b.py).
			steps = {
				step({
					id = "Fish",
					kind = "fish",
					text = "Hengel de radio-onderdelen uit de lagune ({n}/{total})",
					find = 3,
					startText = "De radio is gesloopt en in de lagune gegooid. Op de steigers liggen hengels.",
					itemTexts = {
						"Een spoel, vol kwallenslijm.",
						"Een radiobuis. Hij is nog heel!",
						"Een koptelefoon. Er zit een krab in.",
					},
					failEnemies = { Runner = 2 },
				}),
				step({
					id = "Antennas",
					kind = "switches",
					text = "Zet de antennes op de eilandjes aan ({n}/{total})",
					hold = 4,
					startText = "De radio heeft bereik nodig: zet de drie antennes aan.",
					enemies = { Flyer = 3 },
				}),
				step({
					id = "Radio",
					kind = "radio",
					text = "Stem de radio af op het eiland in het midden",
					doneText = "Een stem kraakt door de ruis. Het bericht is nog niet compleet!",
				}),
				step({
					id = "Message",
					kind = "defend",
					text = "Houd stand tot het bericht compleet is ({n}/{total} s)",
					duration = 35,
					interval = 12,
					enemies = { Flyer = 2, Runner = 2, Walker = 1 },
				}),
			},
			map = "Stage9",
			names = { Flyer = "Vuurkwal", Runner = "Elektrische paling", Walker = "Lagunezombie" },
			models = { Flyer = "FireJelly", Runner = "VoltEel", Walker = "LagoonZombie" },
			encounters = {
				{ zone = "Zone1", enemies = { Flyer = 3, Runner = 2, Walker = 2 } },
				{ zone = "Zone2", enemies = { Flyer = 4, Runner = 3, Walker = 3 } },
				{ zone = "Zone3", enemies = { Flyer = 5, Runner = 4, Walker = 3 } },
				{ zone = "Zone4", enemies = { Flyer = 5, Runner = 4, Walker = 3 } },
			},
			clueText = "Een radiobericht van Mara: \"...havenstad... de riolen... help...\"",
		},
		{
			displayName = "Vervallen havenstad",
			theme = "StoryTown",
			enemies = "Veel stadszombies",
			arrival = "Het bericht kwam uit deze stad. Iedereen loopt hier nog rond. Levend is niemand.",
			rule = "De straten zitten vol zombies, en onder de stad woont iets groters.",
			bossName = "De Rioolreus",
			bossId = "Rioolreus",
			clue = "Een noodsignaal",
			-- The map (tools/story_stages_b.py).
			steps = {
				step({
					id = "Key",
					hint = "Je kunt in de huizen en winkels langs de straten. Kijk in elke kast en kist.",
					kind = "containers",
					text = "Doorzoek de huizen en winkels ({n}/{total})",
					find = 2,
					startText = "Uit het riool klinkt geklop. Ergens in de stad ligt vast gereedschap.",
					itemTexts = {
						"Een brief: \"Ze zitten onder het gemaal. Wij gaan verder naar het noorden.\"",
						"Een breekijzer! Daarmee krijg je het rioolhek op het plein open.",
					},
					emptyTexts = {
						"Lege schappen.",
						"Een kalender, open op de dag van de storm.",
						"Verband en pillen zijn weg. Iemand heeft voor een groep ingepakt.",
						"Een brief aan jou, de vuurtorenwachter. Hij is nooit verstuurd.",
						"Stof en een kapotte klok.",
					},
				}),
				step({
					id = "Grate",
					kind = "lock",
					text = "Breek het rioolhek op het plein open",
					doneText = "Het hek gaat open. Van beneden komt een diep gegrom...",
					failEnemies = { Walker = 2, Runner = 1 },
				}),
				step({
					id = "Boss",
					hint = "De Rioolreus zit in de grote hal onder het plein. Neem de trap achter het rioolhek.",
					kind = "clear",
					zone = "Zone4",
					text = "Daal af in het riool en versla De Rioolreus",
					doneText = "De Rioolreus zakt weg in het slijk. Aan de muur knippert een lampje: een noodzender.",
				}),
			},
			map = "Stage10",
			names = { Walker = "Stadszombie", Runner = "Rioolrat", Exploder = "Gaszombie" },
			models = { Walker = "CityZombie", Runner = "SewerRat", Exploder = "GasZombie" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 5, Runner = 2 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 6, Runner = 3, Exploder = 1 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 5, Runner = 2, Exploder = 1 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Boss = 1, Walker = 3 } :: { [string]: number } },
			},
			clueText = "Een noodsignaal, nog aan: \"Wie dit hoort: we zitten verder naar het noorden, in het bos dat licht geeft.\"",
		},
		{
			displayName = "Paddenstoelenwoud",
			theme = "StorySwamp",
			enemies = "Sporenzombies, sporenrenners",
			arrival = "Het noodsignaal komt uit dit bos. De lucht smaakt naar gif.",
			rule = "Je ontvanger piept sneller bij het noodsignaal. Gifwolken hangen tussen de paddenstoelen: loop eromheen.",
			clue = "Een tekening van een haven",
			-- The map (tools/story_stages_c.py).
			steps = {
				step({
					id = "Find",
					kind = "signal",
					text = "Volg de ontvanger naar de zender",
					startText = "Je ontvanger vangt een zwak noodsignaal op. Hoe sneller hij piept, hoe dichterbij.",
					itemTexts = {
						"De noodzender! Hij doet niets meer: de accu is leeg.",
					},
					enemies = { Runner = 2 },
				}),
				step({
					id = "Battery",
					hint = "De accu staat in een van de huisjes. Loop om de gifwolken heen, terug naar de zender.",
					kind = "carry",
					text = "Breng een volle accu naar de zender",
					goalAt = "Find",
					startText = "In een van de huisjes van de onderzoekers staat vast nog een accu.",
					itemTexts = {
						"De zender zoemt. De stem van een meisje: \"...hier Noor... kijk onder mijn tekening...\"",
					},
					enemies = { Walker = 3 },
				}),
				step({
					id = "Drawing",
					kind = "containers",
					text = "Zoek de tekening in de huisjes",
					find = 1,
					itemTexts = {
						"Onder in de la: een kindertekening, zorgvuldig opgevouwen.",
					},
					emptyTexts = {
						"Glazen potjes vol sporen. Dicht laten.",
						"Gasmaskers. Eentje ontbreekt.",
						"Een schrift vol paddenstoelen, met namen erbij.",
					},
					enemies = { Exploder = 2, Walker = 2 },
				}),
			},
			map = "Stage11",
			names = { Walker = "Sporenzombie", Runner = "Sporenrenner", Exploder = "Sporenbol" },
			models = { Walker = "SporeZombie", Runner = "SporeBoar", Exploder = "SporeBall" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 5, Runner = 2 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 6, Runner = 3, Exploder = 2 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 6, Runner = 3, Exploder = 2 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Walker = 7, Runner = 3, Exploder = 2 } :: { [string]: number } },
			},
			clueText = "Een tekening van Noor: een haven met hijskranen, en een bliksemschicht erboven.",
		},
		{
			displayName = "Stormklif",
			theme = "Cloud",
			enemies = "Bliksemwezens, stormschieters",
			arrival = "De haven van de tekening ligt ergens achter deze storm. Vanaf de top kun je verder kijken.",
			rule = "Een pad draait om de rots omhoog. Bij elke bliksem valt het licht uit en springt je zaklamp aan.",
			clue = "Een kompas",
			-- The map (tools/story_stages_c.py).
			steps = {
				step({
					id = "Switches",
					kind = "switches",
					text = "Zet beide generatoren aan ({n}/{total})",
					hold = 4,
					startText = "Het hek op de rots werkt op stroom. Langs het pad staan twee generatoren.",
					doneText = "Het hek op de rots klikt open.",
					enemies = { Walker = 2 },
				}),
				step({
					id = "Scratches",
					kind = "marks",
					text = "Zoek krassen op de stenen met je zaklamp ({n}/{total})",
					startText = "Iemand heeft krassen op de stenen langs het pad achtergelaten. Je ziet ze alleen in het licht van je zaklamp.",
					itemTexts = {
						"Een sleutel aan een touwtje. Het weerstation op de top is nu open!",
					},
					enemies = { Flyer = 3 },
				}),
				step({
					id = "Station",
					kind = "containers",
					text = "Doorzoek het weerstation op de top",
					find = 1,
					itemTexts = {
						"Een kompas. De naald trilt, maar wijst niet naar het noorden.",
					},
					emptyTexts = {
						"Weerkaarten. De storm trekt naar het zuiden, naar een vulkaan.",
						"Verbrande kabels.",
						"Een regenjas in kindermaat.",
					},
				}),
			},
			map = "Stage12",
			storm = true,
			names = { Flyer = "Bliksemwezen", Walker = "Geëlektrocuteerde matroos", Spitter = "Stormschieter" },
			models = { Flyer = "LightningBeing", Walker = "ShockedSailor", Spitter = "StormGunner" },
			encounters = {
				{ zone = "Zone1", enemies = { Flyer = 3, Walker = 3 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Flyer = 4, Walker = 4, Spitter = 1 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Flyer = 5, Walker = 5, Spitter = 2 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Flyer = 5, Walker = 5, Spitter = 2 } :: { [string]: number } },
			},
			clueText = "Een kompas dat niet naar het noorden wijst, maar naar een gloeiende kust.",
		},
		{
			displayName = "Lavakust",
			theme = "Volcano",
			enemies = "Lavasalamanders, gloeiende krabben",
			arrival = "Het kompas wijst recht naar de vulkaan. Iemand heeft hier gemeten en gerekend.",
			rule = "Lava stroomt over de route: spring over de stapstenen. Zolang je een meting draagt kun je niet schieten.",
			clue = "Coördinaten op een steen",
			-- The map (tools/story_stages_c.py).
			steps = {
				step({
					id = "Posts",
					kind = "debris",
					text = "Maak de drie meetposten vrij ({n}/{total})",
					hits = 3,
					startText = "Hier hebben ze de vulkaan gemeten. De meetposten liggen onder het puin.",
					doneText = "In elke meetpost zit nog een rol met metingen.",
					enemies = { Walker = 2, Runner = 1 },
				}),
				step({
					id = "Readings",
					hint = "Pak bij elke meetpost de rol met metingen. Het observatorium ligt voorbij de lava.",
					kind = "carry",
					text = "Breng de metingen naar het observatorium ({n}/{total})",
					itemTexts = {
						"De eerste rol past. Op de kaart gaat een lampje aan.",
						"Nog een meting.",
						"De drie lijnen kruisen elkaar. Achter het observatorium schuift een hek open!",
					},
					enemies = { Runner = 3 },
				}),
				step({
					id = "Turtle",
					kind = "clear",
					text = "Versla de Vulkaanschildpad in de krater",
					zone = "Zone4",
					startText = "In de krater achter het observatorium beweegt een heuvel...",
					doneText = "De schildpad zakt weg. Onder zijn schild lag een steen vol krassen.",
				}),
			},
			map = "Stage13",
			names = { Walker = "Lavasalamander", Runner = "Gloeiende krab", Giant = "Vulkaanschildpad" },
			models = { Walker = "LavaSalamander", Runner = "GlowCrab", Giant = "VolcanoTurtleGiant" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 5, Runner = 2 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 6, Runner = 4 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 6, Runner = 3, Giant = 1 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Walker = 7, Runner = 4, Giant = 1 } :: { [string]: number } },
			},
			clueText = "Coördinaten in een steen gekrast: een eilandengroep vol mist.",
		},
		{
			displayName = "Mistarchipel",
			theme = "StoryMist",
			enemies = "Mistgeesten",
			arrival = "De coördinaten kloppen, maar je ziet geen hand voor ogen.",
			rule = "Mistgeesten zie je alleen in het licht van je zaklamp. Elke lantaarn die je aansteekt maakt de mist dunner.",
			clue = "Een lichtsignaal in de verte",
			-- The map (tools/story_stages_c.py).
			steps = {
				step({
					id = "Lanterns",
					kind = "lanterns",
					text = "Steek de lantaarns op de eilandjes aan ({n}/{total})",
					startText = "Drie lantaarnhuizen in de mist. Begin waar je wilt.",
					itemTexts = {
						"De eerste lantaarn brandt. De mist wordt iets dunner.",
						"De tweede lantaarn brandt. Je ziet de eilandjes nu liggen.",
						"Alle lantaarns branden!",
					},
					failEnemies = { Walker = 2, Runner = 1 },
				}),
				step({
					id = "Signs",
					kind = "marks",
					text = "Zoek de tekens die nu oplichten ({n}/{total})",
					startText = "In het licht van de lantaarns glinstert iets op de stenen. Schijn erop met je zaklamp.",
					itemTexts = {
						"Een verrekijker op een standaard. In de verte knippert een licht: kort, kort, lang.",
					},
					enemies = { Flyer = 3 },
				}),
			},
			map = "Stage14",
			dark = true,
			ghosts = true,
			names = { Walker = "Mistgeest", Runner = "Snelle mistgeest", Flyer = "Zwevende mistgeest" },
			models = { Walker = "MistGhost", Runner = "MistHorse", Flyer = "MistWidow" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 4, Runner = 2 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 5, Runner = 3, Flyer = 2 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 6, Runner = 3, Flyer = 3 } :: { [string]: number } },
				{ zone = "Zone4", enemies = { Walker = 7, Runner = 4, Flyer = 3 } :: { [string]: number } },
			},
			clueText = "Een lichtsignaal in de verte: de laatste haven. Daar zijn ze!",
		},
		{
			displayName = "De Laatste Haven",
			theme = "Abyss",
			enemies = "Alles door elkaar",
			arrival = "De hijskranen van de tekening. Dit is het: De Laatste Haven.",
			rule = "Versla De Leviathan en zoek de vijf overlevenden in het fort. Ze kunnen vallen: help ze overeind en breng iedereen naar de boot.",
			bossName = "De Leviathan",
			bossId = "Leviathan",
			-- The map (tools/story_stages_c.py).
			steps = {
				step({
					id = "Boss",
					hint = "De Leviathan komt op de grote kade voor het fort. Loop door de haven naar het noorden.",
					kind = "clear",
					text = "Vecht je door de haven en versla De Leviathan",
					zone = "Zone4",
					startText = "Op de muur van het fort zwaait iemand met een lamp. Ze leven nog!",
					doneText = "De Leviathan zakt terug in zee. De poort van het fort gaat op een kier.",
					replay = { startText = "In het fort beweegt weer iemand. Maar de vijf zitten thuis bij het kampvuur..." },
				}),
				step({
					id = "Rescue",
					kind = "rescue",
					text = "Volg de voetsporen en bevrijd de overlevenden ({n}/{total})",
					hits = 3,
					startText = "Vijf sporen lopen het fort in, elk een andere kant op.",
					failEnemies = { Walker = 2, Runner = 1 },
					enemies = { Walker = 2, Flyer = 1 },
					replay = {
						text = "Volg de voetsporen en ruim de zombies in de cellen op ({n}/{total})",
						startText = "Achter de celdeuren wordt gebonkt en gegromd. Dat zijn geen mensen meer.",
						prisoners = { Walker = 2 },
					},
				}),
			},
			map = "Stage15",
			rescue = true,
			replay = {
				arrival = "De Laatste Haven. Iedereen is gered, en toch brandt er weer licht in het fort.",
				rule = "Versla De Leviathan en ruim de zombies op die nu in de cellen van het fort zitten.",
				clueText = "Alle cellen zijn leeg. Het fort is weer stil. Terug naar de boot!",
			},
			escort = { interval = 14, groups = 5, enemies = { Walker = 2, Runner = 1, Flyer = 1 } },
			-- No `models`: this stage has the shared models of Config/EnemyMeshes, one per role.
			names = { Walker = "Verdronkene", Runner = "Verdronken zwemmer", Flyer = "Spookrog", Spitter = "Kwallenman", ShieldBearer = "Bootsman", Exploder = "Zeemijn", Healer = "Zeeheks", Giant = "Wrakreus" },
			encounters = {
				{ zone = "Zone1", enemies = { Walker = 3, Runner = 1, Flyer = 1 } :: { [string]: number } },
				{ zone = "Zone2", enemies = { Walker = 3, Spitter = 1, ShieldBearer = 1, Exploder = 1 } :: { [string]: number } },
				{ zone = "Zone3", enemies = { Walker = 2, Runner = 1, Healer = 1, Giant = 1 } :: { [string]: number } },
				-- De Leviathan and his crew; the gate of the fort only opens once they are all gone.
				{ zone = "Zone4", enemies = { Boss = 1, Walker = 2 } :: { [string]: number } },
			},
			clueText = "Alle vijf zijn vrij. \"Je bent gekomen!\" Breng ze naar de boot en blijf bij ze.",
		},
	} :: { StageConfig },
}

-- Studio test map with every way of searching (Studio.storySearchTest, map StorySearch.testMap).
-- Stations from south to north; each step's folder Map.Search.<id> holds what it needs.
StoryStages.searchTest = {
	displayName = "Zoektest",
	theme = "StoryCoast",
	enemies = "Krabben",
	special = "Alle zoekmanieren",
	rule = "Test van alle zoekmanieren (alleen in Studio).",
	map = StorySearch.testMap,
	names = { Walker = "Krab", ShieldBearer = "Schildkrab", Giant = "Reuzenkrab" },
	models = { Walker = "BeachCrab", ShieldBearer = "ScallopCrab", Giant = "BoatCrabGiant" },
	encounters = { { zone = "Zone1", enemies = { Walker = 3 } } },
	clueText = "Alle zoekmanieren gedaan. Vaar weg!",
	steps = {
		step({ id = "A", kind = "containers", text = "A: open de kasten ({n}/{total})", find = 1, itemTexts = { "A gevonden!" } }),
		step({ id = "B", kind = "dig", text = "B: graaf met de detector ({n}/{total})", find = 2 }),
		step({ id = "C", kind = "debris", text = "C: haal het puin weg ({n}/{total})", hits = 3 }),
		step({ id = "D", kind = "lock", text = "D: open het slot", failEnemies = { Walker = 2 } }),
		step({ id = "E", kind = "marks", text = "E: zoek de tekens met je zaklamp ({n}/{total})", itemTexts = { "E gevonden!" } }),
		step({ id = "F", kind = "trail", text = "F: volg de voetstappen", itemTexts = { "F gevonden!" } }),
		step({ id = "G1", kind = "levers", text = "G: trek de hendels in de goede volgorde ({n}/{total})", failEnemies = { Walker = 1 } }),
		step({ id = "G2", kind = "code", text = "G: zoek de code en open de kluis", failEnemies = { Walker = 2 } }),
		step({ id = "G3", kind = "switches", text = "G: houd de schakelaars vast ({n}/{total})", hold = 3 }),
		step({ id = "H1", kind = "fish", text = "H: hengel iets op", failEnemies = { Walker = 1 } }),
		step({ id = "H2", kind = "dive", text = "H: duik de spullen op ({n}/{total})" }),
		step({ id = "I", kind = "radio", text = "I: stem de radio af", doneText = "Een stem kraakt: \"...hier Mara... we zijn op weg naar het noorden...\"" }),
		step({ id = "J", kind = "carry", text = "J: breng de onderdelen naar de kist ({n}/{total})" }),
		step({ id = "K", kind = "defend", text = "Houd stand bij de vuurpijl ({n}/{total} s)", duration = 20, interval = 8, enemies = { Walker = 2 } }),
		step({ id = "L", kind = "clear", zone = "Zone1", text = "Versla de krabben bij de start" }),
	},
} :: StageConfig

-- The power a stage asks for on a difficulty (0 = weapon tier F, 8 = SSS).
function StoryStages.power(stage: number, difficultyId: string): number
	return (StoryStages.powers[stage] or 0) + Difficulty.story[difficultyId].power
end

-- Multipliers of a stage on a difficulty (Difficulty.story); all 1 for stage 1 on Normal.
function StoryStages.scaling(stage: number, difficultyId: string): Difficulty.Scaling
	local difficulty = Difficulty.story[difficultyId]
	return {
		health = Power.factor(StoryStages.power(stage, difficultyId)),
		damage = StoryStages.damagePerStage ^ (stage - 1) * difficulty.damage,
		coins = StoryStages.coinsPerStage ^ (stage - 1) * difficulty.coins,
		speed = StoryStages.enemySpeed,
		topSpeed = StoryStages.enemyTopSpeed,
	}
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
