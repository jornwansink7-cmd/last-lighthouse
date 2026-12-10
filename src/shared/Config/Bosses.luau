--!strict
-- Bosses: the wave 7 boss of every Defense location (later also the story bosses). A boss uses the
-- "Boss" role of Config/Enemies (health, coins, walking, melee hit on the goal) plus its own special
-- attacks from this file. Each special attack is first announced (text in the middle of the screen
-- and a red marking on the ground) and then follows. Health and damage are multiplied by the
-- difficulty like every other enemy.
-- Weak points: neon parts of the boss model with the attribute WEAK_POINT_ATTRIBUTE = true take
-- weakPointMultiplier times the damage.

local rgb = Color3.fromRGB

export type StompConfig = {
	windup: number, -- seconds of warning
	radius: number, -- studs the shockwave travels
	travelTime: number, -- seconds the shockwave needs to reach its radius
	ringWidth: number, -- studs: players this close to the passing ring are hit (unless they jump)
	damage: number,
	text: string, -- {boss} is replaced by the boss name
}

export type LaserConfig = {
	windup: number,
	sweepTime: number, -- seconds the beam takes to sweep across
	sweepAngle: number, -- degrees, centred on the target
	length: number, -- studs along the ground
	width: number, -- studs: players this close to the beam are hit
	damage: number, -- once per player per sweep
	text: string,
}

export type RocketRainConfig = {
	windup: number, -- seconds the markers show before the rockets land
	rocketsPerPlayer: number, -- the first lands where the player stood, the others around it
	spread: number, -- studs around the player for the other rockets
	radius: number, -- studs of each impact
	fallTime: number, -- seconds a rocket takes to come down
	damage: number,
	text: string,
}

export type BossConfig = {
	attacks: { string }, -- special attacks it picks from at random: "Stomp", "Laser", "RocketRain"
	specialRange: number, -- studs: only uses specials when a player is this close
	firstSpecialAfter: number, -- seconds after spawning
	specialInterval: number, -- seconds between two specials (counted from the end of the last one)
	weakPointColor: Color3, -- placeholder model
	accentColor: Color3, -- placeholder model
}

local Bosses = {
	WEAK_POINT_ATTRIBUTE = "WeakPoint",
	weakPointMultiplier = 2,

	markerColor = rgb(255, 50, 40), -- red warnings on the ground
	markerTransparency = 0.45,
	laserColor = rgb(255, 40, 60),
	shockwaveColor = rgb(80, 235, 255),
	rocketColor = rgb(60, 60, 70),
	announceTime = 2.2, -- seconds the attack text stays on screen

	attacks = {
		Stomp = {
			windup = 1.4,
			radius = 45,
			travelTime = 1.1,
			ringWidth = 3,
			damage = 30,
			text = "{boss} heft zijn voet: spring over de schokgolf!",
		} :: StompConfig,
		Laser = {
			windup = 1.4,
			sweepTime = 2,
			sweepAngle = 100,
			length = 75,
			width = 3,
			damage = 35,
			text = "{boss} laadt zijn laser: ontwijk de rode lijn!",
		} :: LaserConfig,
		RocketRain = {
			windup = 2,
			rocketsPerPlayer = 3,
			spread = 9,
			radius = 6,
			fallTime = 0.4,
			damage = 30,
			text = "{boss} vuurt een raketregen af: weg uit de rode cirkels!",
		} :: RocketRainConfig,
	},

	list = {
		MechaKolos = {
			attacks = { "Stomp", "Laser", "RocketRain" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 5,
			weakPointColor = rgb(70, 235, 225),
			accentColor = rgb(255, 70, 220),
		},
	} :: { [string]: BossConfig },
	default = "MechaKolos", -- used when a location has no bossId yet
}

return Bosses
