--!strict
-- The special boss of level 5 at every Defense location: its own body, its own attacks and one rule that
-- makes the fight different (match/server/BossTricks):
--   Guard  - shoot the three crystals first
--   Split  - breaks into two smaller bosses at half its health
--   Dive   - goes under and comes up at a player
--   Decoys - three of them, only the real one has glowing weak points
-- Config/Bosses makes a boss of each one (id `<location>5`). Health and coins: the location's boss times
-- DefenseLevels.bossScale.

local DefenseLocations = require(script.Parent.DefenseLocations)

local rgb = Color3.fromRGB

export type SpecialConfig = {
	name: string,
	model: string, -- key in Config/EnemySpecialBossModels; until it is imported the placeholder in these colours
	color: Color3, -- its attacks, its weak points and what goes with its rule
	bodyColor: Color3, -- placeholder
	speedScale: number?,
	flashlightBrightness: number?, -- of the players' flashlight while it is there (a light body in a dark location)
	trick: any?, -- Bosses.TrickConfig without the colour
	favourite: number?, -- index in `attacks`: used every other time
	attacks: { any }, -- like in Config/Bosses.attacks
}

local function guard(text: string): any
	return { kind = "Guard", at = 0.5, text = text, radius = 16, count = 3, hits = 10, stun = 4 }
end

local function split(text: string): any
	return { kind = "Split", at = 0.5, text = text, radius = 9, scale = 0.7 }
end

local function dive(text: string): any
	return { kind = "Dive", windup = 1, hidden = 1.8, riseTime = 0.5, radius = 11, damage = 40, text = text }
end

local function decoys(text: string): any
	return { kind = "Decoys", windup = 1, distance = 24, duration = 14, health = 0.05, damageScale = 0.4, text = text }
end

local function stomp(radius: number, damage: number, text: string): any
	return { kind = "Stomp", windup = 1.3, radius = radius, travelTime = 1.1, ringWidth = 3, damage = damage, text = text }
end

local function sweep(angle: number, length: number, damage: number, text: string, swing: string?): any
	return { kind = "Laser", style = if swing then "Swing" else nil, model = swing, windup = 1.3, sweepTime = 1.8, sweepAngle = angle, length = length, width = 3.5, damage = damage, text = text }
end

local function rain(model: string, count: number, radius: number, damage: number, text: string): any
	return { kind = "RocketRain", model = model, windup = 1.9, rocketsPerPlayer = count, spread = 10, radius = radius, fallTime = 0.4, damage = damage, text = text }
end

local function summon(roleId: string, count: number, text: string): any
	return { kind = "Summon", windup = 1.4, roleId = roleId, count = count, distance = 11, markerRadius = 2.5, text = text }
end

local function charge(length: number, damage: number, text: string): any
	return { kind = "Charge", windup = 1.3, dashTime = 0.8, length = length, width = 6, damage = damage, text = text }
end

local SpecialBosses = {
	level = 5,
	damageScale = 0.85, -- on all their damage, compared to the boss of level 7
	specialRange = 95,
	firstSpecialAfter = 4,
	specialInterval = 4.5,

	byLocation = {
		NeonLighthouse = {
			name = "De Stroomkoning",
			model = "PowerKing",
			color = rgb(90, 220, 255),
			bodyColor = rgb(50, 55, 85),
			trick = guard("{boss} krijgt stroom: schiet de drie stroomkristallen kapot!"),
			attacks = {
				rain("FallSpark", 3, 6, 28, "{boss} laat vonken regenen: weg uit de rode cirkels!"),
				sweep(110, 70, 32, "{boss} zwaait met een stroomstraal: ga uit de rode lijn!"),
				stomp(42, 28, "{boss} zet de vloer onder stroom: spring!"),
			},
		},
		VolcanoLighthouse = {
			name = "De Lavagolem",
			model = "LavaGolem",
			color = rgb(255, 150, 40),
			bodyColor = rgb(70, 45, 40),
			trick = split("{boss} breekt doormidden: nu zijn het er twee!"),
			attacks = {
				stomp(42, 30, "{boss} bonkt op de rots: spring over de vuurgolf!"),
				rain("FallLava", 3, 6.5, 30, "{boss} gooit met lava: weg uit de rode cirkels!"),
				charge(45, 34, "{boss} rolt op je af: ga uit de rode baan!"),
			},
		},
		MoonBase = {
			name = "Het Moederschip",
			model = "MotherShip",
			color = rgb(130, 255, 140),
			bodyColor = rgb(135, 140, 155),
			trick = guard("{boss} heeft een schild: schiet de drie schildkristallen kapot!"),
			attacks = {
				sweep(120, 75, 32, "{boss} zoekt met zijn straal: ga uit de rode lijn!"),
				summon("Runner", 4, "{boss} straalt aliens naar beneden!"),
				rain("FallRocket", 3, 7, 30, "{boss} bombardeert de krater: weg uit de rode cirkels!"),
			},
		},
		PolarLighthouse = {
			name = "De Sneeuwreus",
			model = "SnowGiant",
			color = rgb(120, 215, 255),
			bodyColor = rgb(225, 235, 245),
			trick = split("{boss} valt in twee stukken uit elkaar: pas op!"),
			attacks = {
				rain("FallSnowball", 4, 6.5, 30, "{boss} gooit sneeuwballen zo groot als een huis: weg uit de rode cirkels!"),
				stomp(44, 30, "{boss} laat zich vallen: spring over de sneeuwgolf!"),
				summon("Walker", 3, "{boss} schudt zich uit: er zitten zombies in de sneeuw!"),
			},
		},
		UnderwaterDome = {
			name = "De Reuzenmurene",
			model = "GiantMoray",
			color = rgb(255, 215, 90),
			bodyColor = rgb(60, 95, 75),
			speedScale = 1.3,
			favourite = 1,
			attacks = {
				dive("{boss} duikt weg: let op de rode cirkel!"),
				sweep(130, 45, 34, "{boss} zwiept met zijn staart: ga uit de rode lijn!", "SwingTail"),
				charge(50, 36, "{boss} schiet vooruit: ga uit de rode baan!"),
				rain("FallBubble", 3, 6, 30, "{boss} blaast bellen vol gif: weg uit de rode cirkels!"),
			},
		},
		DesertLighthouse = {
			name = "De Sfinx",
			model = "Sphinx",
			color = rgb(80, 235, 220),
			bodyColor = rgb(205, 170, 105),
			favourite = 1,
			attacks = {
				decoys("{boss} geeft een raadsel op: welke is de echte?"),
				charge(48, 36, "{boss} springt naar voren: ga uit de rode baan!"),
				sweep(110, 70, 34, "{boss} kijkt je strak aan: ga uit de rode lijn!"),
				stomp(44, 32, "{boss} slaat met haar poot: spring over de zandgolf!"),
			},
		},
		GhostLighthouse = {
			name = "De Spiegelgeest",
			model = "MirrorGhost",
			color = rgb(150, 255, 215),
			bodyColor = rgb(75, 85, 105),
			favourite = 1,
			attacks = {
				decoys("{boss} stapt uit de spiegels: welke is de echte?"),
				rain("FallMirror", 4, 6, 30, "{boss} laat scherven vallen: weg uit de rode cirkels!"),
				sweep(120, 60, 34, "{boss} kaatst het licht terug: ga uit de rode lijn!"),
				summon("Walker", 3, "{boss} haalt geesten uit het glas!"),
			},
		},
		JungleTemple = {
			name = "De Vleesetende Plant",
			model = "CarnivorePlant",
			color = rgb(255, 110, 170),
			bodyColor = rgb(65, 120, 55),
			speedScale = 0.8,
			trick = guard("{boss} is geworteld: schiet de drie wortelkristallen kapot!"),
			attacks = {
				rain("FallSeed", 4, 6, 32, "{boss} spuugt zaden: weg uit de rode cirkels!"),
				sweep(140, 45, 36, "{boss} zwiept met haar ranken: ga uit de rode lijn!", "SwingVine"),
				summon("Runner", 4, "{boss} laat haar knoppen openspringen!"),
			},
		},
		CloudIsland = {
			name = "De Wolkenwalvis",
			model = "CloudWhale",
			color = rgb(255, 235, 130),
			bodyColor = rgb(170, 190, 225),
			favourite = 1,
			attacks = {
				dive("{boss} duikt in de wolken: let op de rode cirkel!"),
				rain("FallHail", 4, 6, 32, "{boss} blaast hagel omhoog: weg uit de rode cirkels!"),
				stomp(48, 32, "{boss} slaat met zijn staart: spring over de windgolf!"),
				summon("Flyer", 3, "{boss} zingt: zijn vrienden komen aanvliegen!"),
			},
		},
		TheAbyss = {
			name = "De Schaduwtweeling",
			model = "ShadowTwins",
			color = rgb(255, 80, 200),
			bodyColor = rgb(45, 30, 65),
			speedScale = 1.2,
			flashlightBrightness = 4,
			trick = split("{boss} laat elkaar los: nu vechten ze samen!"),
			attacks = {
				sweep(120, 65, 36, "{boss} trekt een lijn van schaduw: ga uit de rode lijn!"),
				charge(48, 38, "{boss} glijdt over de grond: ga uit de rode baan!"),
				rain("FallVoid", 4, 6, 34, "{boss} laat de duisternis vallen: weg uit de rode cirkels!"),
			},
		},
	} :: { [string]: SpecialConfig },
}

export type Special = { id: string, name: string, bossId: string, config: SpecialConfig }

SpecialBosses.byId = {} :: { [string]: Special }
for _, location in DefenseLocations.list do
	local config = SpecialBosses.byLocation[location.id]
	if config then
		local id = `{location.id}{SpecialBosses.level}`
		SpecialBosses.byId[id] = { id = id, name = config.name, bossId = location.bossId or "MechaKolos", config = config }
	end
end

function SpecialBosses.of(locationId: string): Special?
	return SpecialBosses.byId[`{locationId}{SpecialBosses.level}`]
end

return SpecialBosses
