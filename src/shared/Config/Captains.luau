--!strict
-- Captains (aanvoerders): the bosses of levels 1-4 and 6 in Defense. A captain is a big, strong version of
-- one of the location's own enemies, with a glowing weak point, a health bar and own special attacks.
-- `roles` says per level which enemy it is and how it fights; `byLocation` gives every captain its
-- name and the text of its own (first) attack. Config/Bosses makes a boss of each one, Config/EnemyCaptainModels
-- its body. Health and coins: the location's boss times DefenseLevels.bossScale.

local DefenseLocations = require(script.Parent.DefenseLocations)

local rgb = Color3.fromRGB

export type RoleConfig = {
	role: string, -- the enemy it is a big version of (its model at the location)
	scale: number, -- times the size of that enemy
	back: number, -- studs its body stands behind its feet point (a long head would end up in the player)
	speedScale: number, -- on the Boss role's walk speed (Config/Enemies)
	shieldHits: number?, -- shots its shield can take
	attacks: { any }, -- values like in Config/Bosses.attacks; the first gets the text of byLocation
}

export type NameConfig = {
	name: string,
	text: string, -- its own attack; {boss} is replaced by the name
}

local Captains = {
	damageScale = 0.7, -- on all damage of a captain, compared to a real boss
	weakPointMargin = 0.3, -- studs: like Bosses.weakPointMargin, for bodies this small
	attackRange = 12.5, -- studs of its blow (the Boss role's own range is for much bigger bodies)
	specialRange = 70,
	firstSpecialAfter = 3,
	specialInterval = 5,
	glowRange = 2, -- times the range of DefenseLocations.enemyGlow

	-- By level (Config/DefenseLevels, those with boss = "Captain")
	roles = {
		[1] = {
			role = "Walker",
			scale = 2.2,
			back = 0,
			speedScale = 1.1,
			attacks = {
				{ kind = "Summon", windup = 1.4, roleId = "Walker", count = 3, distance = 9, markerRadius = 2.5, text = "" },
				{ kind = "Stomp", windup = 1.4, radius = 28, travelTime = 1, ringWidth = 2.5, damage = 26, text = "{boss} stampt op de grond: spring over de schokgolf!" },
			},
		},
		[2] = {
			role = "Runner",
			scale = 2.5,
			back = 1.5,
			speedScale = 1.8,
			attacks = {
				{ kind = "Charge", windup = 1.2, dashTime = 0.7, length = 45, width = 4, damage = 34, text = "" },
				{ kind = "Summon", windup = 1.3, roleId = "Runner", count = 3, distance = 9, markerRadius = 2.5, text = "{boss} roept zijn roedel erbij!" },
			},
		},
		[3] = {
			role = "Spitter",
			scale = 2.2,
			back = 0,
			speedScale = 1,
			attacks = {
				{ kind = "RocketRain", windup = 1.8, rocketsPerPlayer = 3, spread = 9, radius = 5.5, fallTime = 0.5, damage = 30, text = "" },
				{ kind = "Laser", style = "Spray", windup = 1.4, sweepTime = 1.8, sweepAngle = 100, length = 45, width = 3.5, damage = 32, text = "{boss} spuugt een lange straal: ga uit de rode lijn!" },
			},
		},
		[4] = {
			role = "ShieldBearer",
			scale = 2.2,
			back = 0,
			speedScale = 1,
			shieldHits = 15,
			attacks = {
				{ kind = "Stomp", windup = 1.3, radius = 36, travelTime = 1, ringWidth = 3, damage = 32, text = "" },
				{ kind = "Charge", windup = 1.4, dashTime = 0.9, length = 38, width = 5, damage = 36, text = "{boss} stormt naar voren met zijn schild: spring opzij!" },
			},
		},
		[6] = {
			role = "Giant",
			scale = 1.25,
			back = 1.5,
			speedScale = 1.1,
			attacks = {
				{ kind = "RocketRain", windup = 1.8, rocketsPerPlayer = 4, spread = 10, radius = 6.5, fallTime = 0.5, damage = 36, text = "" },
				{ kind = "Stomp", windup = 1.3, radius = 46, travelTime = 1.1, ringWidth = 3, damage = 36, text = "{boss} springt omhoog: spring over de schokgolf!" },
				{ kind = "Summon", windup = 1.4, roleId = "Runner", count = 4, distance = 10, markerRadius = 2.5, text = "{boss} brult: de snelste komen meteen!" },
			},
		},
	} :: { [number]: RoleConfig },

	-- `color`: its attacks and its weak point; `falling`: what the captains of levels 3 and 6 throw up
	byLocation = {
		NeonLighthouse = {
			color = rgb(70, 235, 225),
			falling = { [3] = "FallSpark", [6] = "FallBattery" },
			captains = {
				[1] = { name = "Hoofdrobot", text = "{boss} seint: zijn robots melden zich!" },
				[2] = { name = "Alfahond X9", text = "{boss} zet zijn turbo aan: ga uit de rode baan!" },
				[3] = { name = "De Lasermeester", text = "{boss} schiet plasmaballen: weg uit de rode cirkels!" },
				[4] = { name = "Commissaris Staal", text = "{boss} ramt zijn schild in de grond: spring over de stroomgolf!" },
				[6] = { name = "Titanrobot", text = "{boss} gooit met accu's: weg uit de rode cirkels!" },
			},
		},
		VolcanoLighthouse = {
			color = rgb(255, 200, 60),
			falling = { [3] = "FallLava", [6] = "FallLava" },
			captains = {
				[1] = { name = "Lavakapitein", text = "{boss} slaat op de rots: er kruipen lavazombies uit!" },
				[2] = { name = "Vuurstaart", text = "{boss} trekt een vuurspoor: ga uit de rode baan!" },
				[3] = { name = "Kratermond", text = "{boss} hoest gloeiende stenen op: weg uit de rode cirkels!" },
				[4] = { name = "Heer Obsidiaan", text = "{boss} slaat zijn schild in de lava: spring over de vuurgolf!" },
				[6] = { name = "De Magmakoning", text = "{boss} gooit brokken magma: weg uit de rode cirkels!" },
			},
		},
		MoonBase = {
			color = rgb(120, 255, 120),
			falling = { [3] = "FallMoonRock", [6] = "FallMoonRock" },
			captains = {
				[1] = { name = "Commandant Stof", text = "{boss} plant zijn vlag: maanzombies kruipen uit het stof!" },
				[2] = { name = "Alfa-alien", text = "{boss} zet zich af: ga uit de rode baan!" },
				[3] = { name = "Stenenspuwer", text = "{boss} spuugt maanstenen omhoog: weg uit de rode cirkels!" },
				[4] = { name = "Kolonel Raketdeur", text = "{boss} laat zijn raketdeur vallen: spring over de stofgolf!" },
				[6] = { name = "De Maankolos", text = "{boss} plukt meteorieten uit de lucht: weg uit de rode cirkels!" },
			},
		},
		PolarLighthouse = {
			color = rgb(80, 200, 255),
			falling = { [3] = "FallSnowball", [6] = "FallHail" },
			captains = {
				[1] = { name = "IJskapitein", text = "{boss} breekt het ijs: zijn mannen klimmen eruit!" },
				[2] = { name = "Witte Alfawolf", text = "{boss} huilt en springt: ga uit de rode baan!" },
				[3] = { name = "Sneeuwpopkoning", text = "{boss} gooit reuzensneeuwballen: weg uit de rode cirkels!" },
				[4] = { name = "Generaal Walrus", text = "{boss} laat zich op zijn schild vallen: spring over de ijsgolf!" },
				[6] = { name = "Opa Yeti", text = "{boss} smijt met ijsblokken: weg uit de rode cirkels!" },
			},
		},
		UnderwaterDome = {
			color = rgb(255, 240, 120),
			falling = { [3] = "FallCoral", [6] = "FallCoral" },
			captains = {
				[1] = { name = "Kapitein Graat", text = "{boss} blaast op zijn schelp: de viszombies komen!" },
				[2] = { name = "Hamerkaak", text = "{boss} ruikt bloed: ga uit de rode baan!" },
				[3] = { name = "Moeder Anemoon", text = "{boss} schiet haar stekels omhoog: weg uit de rode cirkels!" },
				[4] = { name = "Oude Schildpad", text = "{boss} bonkt met zijn schild: spring over de waterkolk!" },
				[6] = { name = "De Krabbenkoning", text = "{boss} gooit met rotsen en schelpen: weg uit de rode cirkels!" },
			},
		},
		DesertLighthouse = {
			color = rgb(80, 230, 220),
			falling = { [3] = "FallBubble", [6] = "FallSandBlock" },
			captains = {
				[1] = { name = "De Eerste Mummie", text = "{boss} leest de vloek voor: de mummies staan op!" },
				[2] = { name = "Zwarte Jakhals", text = "{boss} schiet door het zand: ga uit de rode baan!" },
				[3] = { name = "Koningscobra", text = "{boss} spuwt gif in de lucht: weg uit de rode cirkels!" },
				[4] = { name = "Moeder Schorpioen", text = "{boss} slaat haar scharen in het zand: spring over de zandgolf!" },
				[6] = { name = "De Zandkolos", text = "{boss} gooit met zandsteen: weg uit de rode cirkels!" },
			},
		},
		GhostLighthouse = {
			color = rgb(120, 255, 190),
			falling = { [3] = "FallBubble", [6] = "FallCoffin" },
			captains = {
				[1] = { name = "Kapitein Knekel", text = "{boss} rammelt met zijn botten: de graven gaan open!" },
				[2] = { name = "De Hellehond", text = "{boss} gromt in het donker: ga uit de rode baan!" },
				[3] = { name = "De Opperheks", text = "{boss} gooit haar ketel leeg: weg uit de rode cirkels!" },
				[4] = { name = "Graaf Grafsteen", text = "{boss} plant zijn grafsteen: spring over de spookgolf!" },
				[6] = { name = "De Doodgraver", text = "{boss} gooit met grafkisten: weg uit de rode cirkels!" },
			},
		},
		JungleTemple = {
			color = rgb(255, 230, 80),
			falling = { [3] = "FallBubble", [6] = "FallTrunk" },
			captains = {
				[1] = { name = "De Apenkoning", text = "{boss} roffelt op zijn borst: zijn apen komen!" },
				[2] = { name = "Zwarte Klauw", text = "{boss} sluipt laag en springt: ga uit de rode baan!" },
				[3] = { name = "De Gifkoningin", text = "{boss} spuwt gifballen: weg uit de rode cirkels!" },
				[4] = { name = "Opperwachter", text = "{boss} slaat op de tempelstenen: spring over de schokgolf!" },
				[6] = { name = "Zilverrug", text = "{boss} trekt bomen los en gooit ze: weg uit de rode cirkels!" },
			},
		},
		CloudIsland = {
			color = rgb(255, 235, 110),
			falling = { [3] = "FallHail", [6] = "FallBolt" },
			captains = {
				[1] = { name = "Piloot Donder", text = "{boss} roept in zijn radio: zijn bemanning springt eruit!" },
				[2] = { name = "De Stormvos", text = "{boss} wordt een windvlaag: ga uit de rode baan!" },
				[3] = { name = "Moeder Onweer", text = "{boss} laat het hagelen: weg uit de rode cirkels!" },
				[4] = { name = "Ridder Nimbus", text = "{boss} slaat op zijn schild: spring over de donderslag!" },
				[6] = { name = "Donderbeuker", text = "{boss} smijt met bliksemschichten: weg uit de rode cirkels!" },
			},
		},
		TheAbyss = {
			color = rgb(255, 60, 110),
			falling = { [3] = "FallVoid", [6] = "FallVoid" },
			captains = {
				[1] = { name = "De Eerste Schaduw", text = "{boss} deelt zich op: er komen meer schaduwen!" },
				[2] = { name = "De Scheurhond", text = "{boss} springt door een scheur: ga uit de rode baan!" },
				[3] = { name = "Het Grote Oog", text = "{boss} huilt zwarte tranen: weg uit de rode cirkels!" },
				[4] = { name = "Zwarte Maarschalk", text = "{boss} breekt de grond open: spring over de schaduwgolf!" },
				[6] = { name = "De Nachtreus", text = "{boss} scheurt stukken uit de grond: weg uit de rode cirkels!" },
			},
		},
	} :: { [string]: { color: Color3, falling: { [number]: string }, captains: { [number]: NameConfig } } },
}

export type Captain = {
	id: string, -- key in Config/Bosses.list and Config/EnemyMeshes.models
	name: string,
	text: string,
	color: Color3,
	bossId: string, -- the location's real boss: its health counts
	modelId: string, -- the enemy model it is made of
	config: RoleConfig,
	falling: string?, -- model of its RocketRain
}

-- Every captain by id ("<location><level>").
local byId: { [string]: Captain } = {}
for _, location in DefenseLocations.list do
	local own = Captains.byLocation[location.id]
	for level, config in Captains.roles do
		local name = own and own.captains[level]
		local modelId = location.models and location.models[config.role]
		if name and modelId and location.bossId then
			local id = `{location.id}{level}`
			byId[id] = { id = id, name = name.name, text = name.text, color = own.color, bossId = location.bossId, modelId = modelId, config = config, falling = own.falling[level] }
		end
	end
end
Captains.byId = byId

function Captains.of(locationId: string, level: number): Captain?
	return byId[`{locationId}{level}`]
end

return Captains
