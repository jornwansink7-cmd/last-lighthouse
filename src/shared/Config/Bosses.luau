--!strict
-- Bosses: the wave 7 boss of every Defense location (later also the story bosses). A boss uses the
-- "Boss" role of Config/Enemies (health, coins, walking, melee hit on the goal) plus its own special
-- attacks from this file. Each special attack is first announced (text in the middle of the screen
-- and a red marking on the ground) and then follows. Health and damage are multiplied by the
-- difficulty like every other enemy.
-- Weak points: neon parts of the boss model with the attribute WEAK_POINT_ATTRIBUTE = true take
-- weakSpotMultiplier times the damage (per weapon, Config/Weapons).

local BossSpecials = require(script.Parent.BossSpecials)
local Captains = require(script.Parent.Captains)
local EnemyMeshParts = require(script.Parent.EnemyMeshParts)
local SpecialBosses = require(script.Parent.SpecialBosses)

local rgb = Color3.fromRGB

export type StompConfig = {
	kind: string, -- which BossAttacks function plays it
	color: Color3?, -- nil = the default colour of that kind
	windup: number, -- seconds of warning
	radius: number, -- studs the shockwave travels
	travelTime: number, -- seconds the shockwave needs to reach its radius
	model: string?, -- how it looks (set DefenseM); nil = what fits the location (Config/BlockFx.locations)
	ringWidth: number, -- studs: players this close to the passing ring are hit (unless they jump)
	damage: number,
	text: string, -- {boss} is replaced by the boss name
}

export type LaserConfig = {
	kind: string, -- which BossAttacks function plays it
	color: Color3?, -- nil = the default colour of that kind
	windup: number,
	sweepTime: number, -- seconds the beam takes to sweep across
	sweepAngle: number, -- degrees, centred on the target
	length: number, -- studs along the ground
	width: number, -- studs: players this close to the beam are hit
	model: string?, -- a Beam*, Spray* or Swing* of set DefenseM; nil = what fits the location (not for a Swing)
	style: ("Beam" | "Spray" | "Swing")?, -- how it looks (match/client/BossLaserController); nil = Beam. Only a Swing passes walls
	damage: number, -- once per player per sweep
	text: string,
}

export type RocketRainConfig = {
	kind: string, -- which BossAttacks function plays it
	color: Color3?, -- nil = the default colour of that kind
	windup: number, -- seconds the markers show before the rockets land
	rocketsPerPlayer: number, -- the first lands where the player stood, the others around it
	spread: number, -- studs around the player for the other rockets
	radius: number, -- studs of each impact
	fallTime: number, -- seconds a rocket takes to come down
	model: string?, -- what falls (set DefenseK, Config/BlockFx.falling); it grows with the radius
	size: Vector3?, -- of what falls when it has no model; nil = a rocket
	glowing: boolean?, -- made of light instead of metal
	damage: number,
	text: string,
}

-- Rule of a level 5 boss (match/server/BossTricks)
export type TrickConfig = {
	kind: "Guard" | "Split",
	at: number, -- part of its health: Split happens then, the sources of Guard come back once
	text: string,
	color: Color3,
	radius: number?, -- studs: sources this far outside the moat; the halves this far to the side
	count: number?, -- Guard: sources
	hits: number?, -- Guard: shots each source takes
	stun: number?, -- Guard: seconds it stands still when the last one breaks
	scale: number?, -- Split: size of both halves
}

export type DiveConfig = {
	kind: string, -- "Dive"
	color: Color3,
	windup: number, -- seconds it takes to sink away
	hidden: number, -- seconds the red circle shows
	riseTime: number,
	radius: number,
	damage: number,
	text: string,
}

export type DecoysConfig = {
	kind: string, -- "Decoys"
	color: Color3,
	windup: number,
	distance: number, -- studs between the bodies
	duration: number, -- seconds the decoys stay
	health: number, -- of a decoy, as part of the boss's full health
	damageScale: number, -- on the blows of a decoy
	text: string,
}

export type BossConfig = {
	trick: TrickConfig?,
	signature: string?, -- its own attack (Config/BossSpecials), besides `attacks`
	favourite: string?, -- one of `attacks` that it uses every other time
	model: string?, -- its 3D model (key in Config/EnemyBossModels); nil = the grey placeholder
	attacks: { string }, -- ids in Bosses.attacks it picks from at random
	specialRange: number, -- studs: only uses specials when a player is this close
	firstSpecialAfter: number, -- seconds after spawning
	specialInterval: number, -- seconds between two specials (counted from the end of the last one)
	weakPointColor: Color3, -- placeholder model
	accentColor: Color3, -- placeholder model
	healthScale: number, -- multiplier on the Boss role's health (Config/Enemies), before difficulty or stage scaling
	bodyColor: Color3?, -- placeholder model; nil = the Boss role's colour (Config/Enemies)
	guardRadius: number?, -- studs: guards the place where it appeared; only comes for players this close to it and walks back otherwise (Schrootexpeditie). nil = hunts like the other enemies
	damageScale: number?, -- on all its damage; nil = 1
	blowScale: number?, -- on its ordinary blow only, which comes without a warning (Story: nobody respawns); nil = 1
	attackRange: number?, -- studs of its blow; nil = the Boss role's (Config/Enemies)
	speedScale: number?, -- on the Boss role's walk speed; nil = 1
	weakPointMargin: number?, -- studs; nil = Bosses.weakPointMargin
	flashlightBrightness: number?, -- of the players' flashlight while it is alive; nil = the location's
	shieldHits: number?, -- shots its shield (a part named Enemies.shieldPartName) can take; nil = like every shield
	glowRange: number?, -- gets the location's enemyGlow too, with the range times this
	guardAnger: number?, -- seconds a guarding boss keeps fighting after it was hit, wherever the players are (no sniping it from outside guardRadius)
}

-- A run in a straight line, never across a moat (match/server/BossAttacks)
export type ChargeConfig = {
	kind: string, -- "Charge"
	windup: number,
	dashTime: number, -- seconds over the whole length
	length: number, -- studs
	width: number, -- studs: players this close to it are hit
	damage: number, -- once per player
	text: string,
}

export type SummonConfig = {
	kind: string, -- "Summon"
	windup: number, -- seconds the red circles show before the enemies appear
	roleId: string, -- Config/Enemies role of the summoned enemies (named like that role on the island)
	count: number,
	distance: number, -- studs from the boss
	markerRadius: number, -- studs
	text: string,
}

local Bosses = {
	WEAK_POINT_ATTRIBUTE = "WeakPoint",
	WEAK_POINT_MARGIN_ATTRIBUTE = "WeakPointMargin", -- on a boss with its own weakPointMargin
	weakPointScale = 0.8, -- the glowing weak points are this much of the size they were modelled at
	weakPointMargin = 0.8, -- studs: a shot that hits the boss this close past a weak point still counts for it
	weakPointDepth = 6, -- studs the weak point may lie in front of or behind the spot that was hit

	markerColor = rgb(255, 50, 40), -- red warnings on the ground
	markerTransparency = 0.45,
	laserColor = rgb(255, 40, 60),
	shockwaveColor = rgb(80, 235, 255),
	rocketColor = rgb(60, 60, 70),
	announceTime = 2.2, -- seconds the attack text stays on screen

	attacks = {
		Stomp = {
			kind = "Stomp",
			windup = 1.4,
			radius = 45,
			travelTime = 1.1,
			ringWidth = 3,
			damage = 30,
			text = "{boss} heft zijn voet: spring over de schokgolf!",
		} :: StompConfig,
		Laser = {
			kind = "Laser",
			model = "BeamLaser",
			windup = 1.4,
			sweepTime = 2,
			sweepAngle = 100,
			length = 75,
			width = 3,
			damage = 35,
			text = "{boss} laadt zijn laser: ontwijk de rode lijn!",
		} :: LaserConfig,
		RocketRain = {
			kind = "RocketRain",
			model = "FallRocket",
			windup = 2,
			rocketsPerPlayer = 3,
			spread = 9,
			radius = 6,
			fallTime = 0.4,
			damage = 30,
			text = "{boss} vuurt een raketregen af: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		-- De Spookkapitein (story stage 5)
		GhostWave = {
			kind = "Stomp",
			model = "WaveGhost",
			color = rgb(120, 255, 190),
			windup = 1.4,
			radius = 40,
			travelTime = 1.2,
			ringWidth = 3,
			damage = 25,
			text = "{boss} stampt op het dek: spring over de spookgolf!",
		} :: StompConfig,
		GhostSaber = {
			kind = "Laser",
			model = "SwingSabre",
			style = "Swing",
			color = rgb(140, 255, 200),
			windup = 1.3,
			sweepTime = 1.4,
			sweepAngle = 140,
			length = 30,
			width = 3.5,
			damage = 30,
			text = "{boss} trekt zijn spooksabel: ga uit de rode lijn!",
		} :: LaserConfig,
		CannonVolley = {
			kind = "RocketRain",
			model = "FallCannonball",
			color = rgb(40, 50, 45),
			windup = 2.2,
			rocketsPerPlayer = 2,
			spread = 8,
			radius = 7,
			fallTime = 0.5,
			damage = 28,
			text = "{boss} roept: VUUR! Weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonCrew = {
			kind = "Summon",
			windup = 1.5,
			roleId = "Walker",
			count = 3,
			distance = 10,
			markerRadius = 2.5,
			text = "{boss} roept zijn bemanning op!",
		} :: SummonConfig,
		-- De Rioolreus (story stage 10)
		SewerWave = {
			kind = "Stomp",
			model = "WaveToxic",
			color = rgb(140, 170, 60),
			windup = 1.3,
			radius = 45,
			travelTime = 1.1,
			ringWidth = 3,
			damage = 30,
			text = "{boss} slaat op de putdeksels: spring over de rioolgolf!",
		} :: StompConfig,
		ToxicSpray = {
			kind = "Laser",
			model = "SprayToxic",
			style = "Spray",
			color = rgb(150, 255, 60),
			windup = 1.3,
			sweepTime = 1.8,
			sweepAngle = 110,
			length = 55,
			width = 4,
			damage = 32,
			text = "{boss} spuwt gif: ga uit de rode lijn!",
		} :: LaserConfig,
		RubbleRain = {
			kind = "RocketRain",
			model = "FallRubble",
			color = rgb(110, 90, 75),
			windup = 2,
			rocketsPerPlayer = 3,
			spread = 9,
			radius = 6,
			fallTime = 0.45,
			damage = 30,
			text = "{boss} gooit met puin: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonRats = {
			kind = "Summon",
			windup = 1.2,
			roleId = "Runner",
			count = 3,
			distance = 9,
			markerRadius = 2,
			text = "{boss} fluit: de ratten komen uit het riool!",
		} :: SummonConfig,
		-- De Sloper (Schrootexpeditie area 1)
		DemolishStomp = {
			kind = "Stomp",
			model = "WaveRock",
			color = rgb(230, 170, 40),
			windup = 1.3,
			radius = 40,
			travelTime = 1,
			ringWidth = 3,
			damage = 28,
			text = "{boss} stampt met zijn rupsbanden: spring over de schokgolf!",
		} :: StompConfig,
		BallSwing = {
			kind = "Laser",
			model = "SwingBall",
			style = "Swing",
			color = rgb(255, 120, 40),
			windup = 1.4,
			sweepTime = 1.4,
			sweepAngle = 140,
			length = 32,
			width = 7,
			damage = 34,
			text = "{boss} zwaait met de sloopkogel: ga uit de rode baan!",
		} :: LaserConfig,
		DebrisRain = {
			kind = "RocketRain",
			model = "FallRubble",
			color = rgb(150, 120, 95),
			windup = 1.8,
			rocketsPerPlayer = 3,
			spread = 9,
			radius = 6,
			fallTime = 0.5,
			damage = 26,
			text = "{boss} smijt met brokken muur: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		CallNeighbours = {
			kind = "Summon",
			windup = 1.2,
			roleId = "Walker",
			count = 4,
			distance = 9,
			markerRadius = 2,
			text = "{boss} toetert: de buren komen kijken!",
		} :: SummonConfig,
		-- De Ploegbaas (Schrootexpeditie area 2)
		ForemanStomp = {
			kind = "Stomp",
			model = "WaveRock",
			color = rgb(230, 120, 40),
			windup = 1.2,
			radius = 42,
			travelTime = 1,
			ringWidth = 3,
			damage = 32,
			text = "{boss} zet zijn steunpoten neer: spring over de schokgolf!",
		} :: StompConfig,
		ClawSwing = {
			kind = "Laser",
			model = "SwingClaw",
			style = "Swing",
			color = rgb(255, 150, 60),
			windup = 1.3,
			sweepTime = 1.3,
			sweepAngle = 160,
			length = 34,
			width = 7,
			damage = 38,
			text = "{boss} zwaait met de grijpklauw: ga uit de rode baan!",
		} :: LaserConfig,
		BarrelDrop = {
			kind = "RocketRain",
			model = "FallBarrel",
			color = rgb(210, 180, 40),
			windup = 1.7,
			rocketsPerPlayer = 4,
			spread = 10,
			radius = 6,
			fallTime = 0.5,
			damage = 28,
			text = "{boss} laat vaten uit zijn klauw vallen: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		CallWorkers = {
			kind = "Summon",
			windup = 1.2,
			roleId = "Walker",
			count = 5,
			distance = 9,
			markerRadius = 2,
			text = "{boss} roept door zijn megafoon: de ploeg komt eraan!",
		} :: SummonConfig,
		-- De Proefreus (Schrootexpeditie area 3)
		LabStomp = {
			kind = "Stomp",
			model = "WaveToxic",
			color = rgb(140, 255, 70),
			windup = 1.1,
			radius = 44,
			travelTime = 0.9,
			ringWidth = 3,
			damage = 36,
			text = "{boss} stampt op de grond: spring over de gifgolf!",
		} :: StompConfig,
		ToxicBeam = {
			kind = "Laser",
			model = "SprayToxic",
			style = "Spray",
			color = rgb(150, 255, 90),
			windup = 1.2,
			sweepTime = 1.2,
			sweepAngle = 170,
			length = 36,
			width = 7,
			damage = 42,
			text = "{boss} spuit een gifstraal: ga uit de groene baan!",
		} :: LaserConfig,
		GrenadeVolley = {
			kind = "RocketRain",
			model = "FallGrenade",
			color = rgb(255, 120, 50),
			windup = 1.6,
			rocketsPerPlayer = 5,
			spread = 11,
			radius = 6,
			fallTime = 0.5,
			damage = 30,
			text = "{boss} gooit een handvol granaten: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		CallSoldiers = {
			kind = "Summon",
			windup = 1.2,
			roleId = "Walker",
			count = 6,
			distance = 9,
			markerRadius = 2,
			text = "{boss} brult: de soldaten komen uit de kazernes!",
		} :: SummonConfig,
		-- De Leviathan (story stage 15)
		FloodWave = {
			kind = "Stomp",
			model = "WaveWater",
			color = rgb(60, 200, 255),
			windup = 1.3,
			radius = 50,
			travelTime = 1.2,
			ringWidth = 3.5,
			damage = 32,
			text = "{boss} duikt op: spring over de vloedgolf!",
		} :: StompConfig,
		WaterJet = {
			kind = "Laser",
			model = "SprayWater",
			style = "Spray",
			color = rgb(120, 230, 255),
			windup = 1.3,
			sweepTime = 2,
			sweepAngle = 120,
			length = 70,
			width = 4,
			damage = 35,
			text = "{boss} spuit een waterstraal: ga uit de rode lijn!",
		} :: LaserConfig,
		RockRain = {
			kind = "RocketRain",
			model = "FallMoonRock",
			color = rgb(70, 75, 80),
			windup = 2,
			rocketsPerPlayer = 3,
			spread = 10,
			radius = 7,
			fallTime = 0.45,
			damage = 32,
			text = "{boss} smijt rotsen omhoog: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonSailors = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Walker",
			count = 4,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} roept de verdronken matrozen uit de diepte!",
		} :: SummonConfig,
		-- De Vulkaandraak (Defense location 2)
		LavaStomp = {
			kind = "Stomp",
			model = "WaveFire",
			color = rgb(255, 120, 30),
			windup = 1.3,
			radius = 48,
			travelTime = 1.1,
			ringWidth = 3.5,
			damage = 32,
			text = "{boss} landt met een klap: spring over de lavagolf!",
		} :: StompConfig,
		FireBreath = {
			kind = "Laser",
			model = "SprayFire",
			style = "Spray",
			color = rgb(255, 160, 40),
			windup = 1.3,
			sweepTime = 1.9,
			sweepAngle = 110,
			length = 70,
			width = 4,
			damage = 36,
			text = "{boss} haalt diep adem: ontwijk het vuur!",
		} :: LaserConfig,
		MeteorRain = {
			kind = "RocketRain",
			model = "FallLava",
			color = rgb(90, 40, 30),
			windup = 2,
			rocketsPerPlayer = 3,
			spread = 10,
			radius = 7,
			fallTime = 0.45,
			damage = 32,
			text = "{boss} laat de vulkaan uitbarsten: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonFirebirds = {
			kind = "Summon",
			windup = 1.3,
			roleId = "Flyer",
			count = 4,
			distance = 10,
			markerRadius = 2.5,
			text = "{boss} krijst: de vuurvogels komen eraan!",
		} :: SummonConfig,
		-- De Kraterwurm (Defense location 3)
		QuakeRing = {
			kind = "Stomp",
			model = "WaveRock",
			color = rgb(190, 200, 220),
			windup = 1.5,
			radius = 50,
			travelTime = 1.3,
			ringWidth = 3.5,
			damage = 32,
			text = "{boss} duikt de grond in: spring over de schokgolf!",
		} :: StompConfig,
		AcidSpit = {
			kind = "Laser",
			model = "SprayToxic",
			style = "Spray",
			color = rgb(170, 255, 80),
			windup = 1.4,
			sweepTime = 2,
			sweepAngle = 120,
			length = 65,
			width = 4,
			damage = 34,
			text = "{boss} spuwt zuur: ga uit de rode lijn!",
		} :: LaserConfig,
		CraterRocks = {
			kind = "RocketRain",
			model = "FallMoonRock",
			color = rgb(120, 125, 135),
			windup = 2.2,
			rocketsPerPlayer = 4,
			spread = 11,
			radius = 6,
			fallTime = 0.6,
			damage = 28,
			text = "{boss} slingert maanstenen omhoog: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonMoonZombies = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Walker",
			count = 5,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} woelt de kraters om: maanzombies kruipen naar boven!",
		} :: SummonConfig,
		-- De IJsmammoet (Defense location 4)
		IceStomp = {
			kind = "Stomp",
			model = "WaveIce",
			color = rgb(170, 230, 255),
			windup = 1.4,
			radius = 50,
			travelTime = 1.2,
			ringWidth = 3.5,
			damage = 34,
			text = "{boss} steigert: spring over de ijsgolf!",
		} :: StompConfig,
		FrostBreath = {
			kind = "Laser",
			model = "SprayFrost",
			style = "Spray",
			color = rgb(140, 220, 255),
			windup = 1.4,
			sweepTime = 2.1,
			sweepAngle = 120,
			length = 70,
			width = 4.5,
			damage = 34,
			text = "{boss} blaast een ijsstorm: ga uit de rode lijn!",
		} :: LaserConfig,
		HailStorm = {
			kind = "RocketRain",
			model = "FallIcicle",
			color = rgb(230, 240, 250),
			windup = 2,
			rocketsPerPlayer = 4,
			spread = 10,
			radius = 6,
			fallTime = 0.5,
			damage = 28,
			text = "{boss} schudt de ijspegels los: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonPenguins = {
			kind = "Summon",
			windup = 1.3,
			roleId = "Exploder",
			count = 3,
			distance = 10,
			markerRadius = 2.5,
			text = "{boss} trompettert: de ijspinguïns glijden eraan!",
		} :: SummonConfig,
		-- De Kraken (Defense location 5)
		TentacleSlam = {
			kind = "Stomp",
			model = "WaveWater",
			color = rgb(70, 235, 225),
			windup = 1.4,
			radius = 50,
			travelTime = 1.2,
			ringWidth = 3.5,
			damage = 34,
			text = "{boss} slaat met zijn tentakels: spring over de golf!",
		} :: StompConfig,
		InkJet = {
			kind = "Laser",
			model = "SprayInk",
			style = "Spray",
			color = rgb(90, 60, 160),
			windup = 1.4,
			sweepTime = 2,
			sweepAngle = 120,
			length = 68,
			width = 4,
			damage = 34,
			text = "{boss} spuit inkt: ga uit de rode lijn!",
		} :: LaserConfig,
		CoralRain = {
			kind = "RocketRain",
			model = "FallCoral",
			color = rgb(255, 110, 150),
			windup = 2,
			rocketsPerPlayer = 4,
			spread = 10,
			radius = 6,
			fallTime = 0.6,
			damage = 28,
			text = "{boss} rukt het koraal los: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonSharks = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Runner",
			count = 4,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} lokt de haaien: daar komen ze!",
		} :: SummonConfig,
		-- De Zandfarao (Defense location 6)
		SandWave = {
			kind = "Stomp",
			model = "WaveSand",
			color = rgb(230, 190, 110),
			windup = 1.3,
			radius = 50,
			travelTime = 1.2,
			ringWidth = 3.5,
			damage = 34,
			text = "{boss} stampt het zand op: spring over de zandgolf!",
		} :: StompConfig,
		SunBeam = {
			kind = "Laser",
			model = "BeamSun",
			color = rgb(255, 220, 90),
			windup = 1.3,
			sweepTime = 1.9,
			sweepAngle = 115,
			length = 75,
			width = 4,
			damage = 36,
			text = "{boss} vangt het zonlicht: ontwijk de straal!",
		} :: LaserConfig,
		PyramidRain = {
			kind = "RocketRain",
			model = "FallSandBlock",
			color = rgb(200, 165, 105),
			windup = 2,
			rocketsPerPlayer = 3,
			spread = 10,
			radius = 7,
			fallTime = 0.45,
			damage = 32,
			text = "{boss} laat steenblokken vallen: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonMummies = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Walker",
			count = 5,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} opent de graftombes: de mummies ontwaken!",
		} :: SummonConfig,
		-- De Spookwachter (Defense location 7)
		SoulWave = {
			kind = "Stomp",
			model = "WaveGhost",
			color = rgb(120, 255, 190),
			windup = 1.4,
			radius = 52,
			travelTime = 1.2,
			ringWidth = 3.5,
			damage = 35,
			text = "{boss} luidt de doodsklok: spring over de zielengolf!",
		} :: StompConfig,
		LanternBeam = {
			kind = "Laser",
			model = "BeamSun",
			color = rgb(190, 255, 210),
			windup = 1.3,
			sweepTime = 2,
			sweepAngle = 130,
			length = 75,
			width = 4,
			damage = 36,
			text = "{boss} zwaait met zijn lantaarn: ontwijk het spooklicht!",
		} :: LaserConfig,
		TombstoneRain = {
			kind = "RocketRain",
			model = "FallTombstone",
			color = rgb(110, 115, 120),
			windup = 2,
			rocketsPerPlayer = 4,
			spread = 11,
			radius = 6,
			fallTime = 0.45,
			damage = 30,
			text = "{boss} smijt met grafstenen: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonBats = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Flyer",
			count = 4,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} fluistert: de vleermuizen komen uit het donker!",
		} :: SummonConfig,
		-- De Tempelgolem (Defense location 8)
		TempleQuake = {
			kind = "Stomp",
			model = "WaveRock",
			color = rgb(150, 210, 90),
			windup = 1.4,
			radius = 52,
			travelTime = 1.2,
			ringWidth = 3.5,
			damage = 36,
			text = "{boss} slaat op de tempelvloer: spring over de schokgolf!",
		} :: StompConfig,
		JewelBeam = {
			kind = "Laser",
			model = "BeamJewel",
			color = rgb(255, 230, 80),
			windup = 1.3,
			sweepTime = 2,
			sweepAngle = 125,
			length = 75,
			width = 4,
			damage = 36,
			text = "{boss} laat zijn edelsteen gloeien: ontwijk de straal!",
		} :: LaserConfig,
		TempleStones = {
			kind = "RocketRain",
			model = "FallTemple",
			color = rgb(120, 125, 95),
			windup = 2,
			rocketsPerPlayer = 4,
			spread = 10,
			radius = 7,
			fallTime = 0.5,
			damage = 32,
			text = "{boss} gooit tempelstenen: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonSnakes = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Spitter",
			count = 3,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} wekt de gifslangen: ze kruipen uit de struiken!",
		} :: SummonConfig,
		-- De Stormfeniks (Defense location 9)
		ThunderClap = {
			kind = "Stomp",
			model = "WaveSpark",
			color = rgb(255, 240, 140),
			windup = 1.2,
			radius = 54,
			travelTime = 1.1,
			ringWidth = 3.5,
			damage = 36,
			text = "{boss} klapt met zijn vleugels: spring over de donderklap!",
		} :: StompConfig,
		LightningBeam = {
			kind = "Laser",
			model = "BeamBolt",
			color = rgb(190, 220, 255),
			windup = 1.2,
			sweepTime = 1.8,
			sweepAngle = 130,
			length = 80,
			width = 4,
			damage = 38,
			text = "{boss} spuwt bliksem: ontwijk de rode lijn!",
		} :: LaserConfig,
		LightningStrikes = {
			kind = "RocketRain",
			model = "FallBolt",
			color = rgb(255, 245, 170),
			windup = 2,
			rocketsPerPlayer = 5,
			spread = 12,
			radius = 5,
			fallTime = 0.25,
			damage = 32,
			text = "{boss} roept bliksem op: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonThunderbirds = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Flyer",
			count = 4,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} krijst: de bliksemvogels duiken naar beneden!",
		} :: SummonConfig,
		-- De Schaduwkoning (Defense location 10)
		ShadowWave = {
			kind = "Stomp",
			model = "WaveVoid",
			color = rgb(150, 70, 235),
			windup = 1.2,
			radius = 56,
			travelTime = 1.1,
			ringWidth = 3.5,
			damage = 38,
			text = "{boss} laat de duisternis golven: spring eroverheen!",
		} :: StompConfig,
		DarkScythe = {
			kind = "Laser",
			model = "SwingScythe",
			style = "Swing",
			color = rgb(255, 60, 110),
			windup = 1.2,
			sweepTime = 1.8,
			sweepAngle = 140,
			length = 80,
			width = 4.5,
			damage = 40,
			text = "{boss} haalt uit met zijn zeis: ontwijk de rode lijn!",
		} :: LaserConfig,
		VoidRain = {
			kind = "RocketRain",
			model = "FallVoid",
			color = rgb(90, 40, 150),
			windup = 2,
			rocketsPerPlayer = 5,
			spread = 11,
			radius = 6,
			fallTime = 0.4,
			damage = 34,
			text = "{boss} scheurt de hemel open: weg uit de rode cirkels!",
		} :: RocketRainConfig,
		SummonShadows = {
			kind = "Summon",
			windup = 1.4,
			roleId = "Runner",
			count = 6,
			distance = 11,
			markerRadius = 2.5,
			text = "{boss} splitst zijn schaduw: zoek ze met je zaklamp!",
		} :: SummonConfig,
	},

	list = {
		MechaKolos = {
			model = "MechaKolos",
			attacks = { "Stomp", "Laser", "RocketRain" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 5,
			weakPointColor = rgb(70, 235, 225),
			accentColor = rgb(255, 70, 220),
			healthScale = 0.5, -- about 22 thousand HP in level 7 of location 1 on Normal
		},
		Spookkapitein = {
			model = "GhostCaptain",
			attacks = { "GhostWave", "GhostSaber", "CannonVolley", "SummonCrew" },
			specialRange = 70,
			firstSpecialAfter = 3,
			specialInterval = 4.5,
			weakPointColor = rgb(120, 255, 190),
			accentColor = rgb(60, 90, 80),
			healthScale = 0.17, -- about 34 thousand HP at stage 5: the first boss of the Story
			blowScale = 0.5, -- 36 damage at stage 5
		},
		Sloper = {
			model = "Demolisher",
			attacks = { "DemolishStomp", "BallSwing", "DebrisRain", "CallNeighbours" },
			specialRange = 60,
			firstSpecialAfter = 3,
			specialInterval = 4.5,
			weakPointColor = rgb(255, 140, 40),
			accentColor = rgb(230, 170, 40),
			healthScale = 0.25, -- about 68 thousand HP in area 1, more with more players
			bodyColor = rgb(200, 150, 40),
			guardRadius = 45, -- stays at the supermarket
			guardAnger = 10,
		},
		Ploegbaas = {
			model = "Foreman",
			attacks = { "ForemanStomp", "ClawSwing", "BarrelDrop", "CallWorkers" },
			specialRange = 60,
			firstSpecialAfter = 3,
			specialInterval = 4.2,
			weakPointColor = rgb(255, 90, 40),
			accentColor = rgb(230, 120, 40),
			healthScale = 0.3, -- about 420 thousand HP in area 2, more with more players
			bodyColor = rgb(220, 115, 40),
			guardRadius = 45, -- stays at the vault
			guardAnger = 10,
		},
		Proefreus = {
			model = "TestGiant",
			attacks = { "LabStomp", "ToxicBeam", "GrenadeVolley", "CallSoldiers" },
			specialRange = 60,
			firstSpecialAfter = 3,
			specialInterval = 4,
			weakPointColor = rgb(120, 255, 60),
			accentColor = rgb(220, 180, 40),
			healthScale = 0.33, -- about 2,4 million HP in area 3, more with more players
			bodyColor = rgb(210, 175, 45),
			guardRadius = 45, -- stays at the lab entrance
			guardAnger = 10,
		},
		Rioolreus = {
			model = "SewerGiant",
			attacks = { "SewerWave", "ToxicSpray", "RubbleRain", "SummonRats" },
			specialRange = 80,
			firstSpecialAfter = 3,
			specialInterval = 4,
			weakPointColor = rgb(150, 255, 60),
			accentColor = rgb(90, 75, 55),
			healthScale = 0.19, -- about 395 thousand HP at stage 10
			blowScale = 0.5, -- 47 damage at stage 10
		},
		Leviathan = {
			model = "Leviathan",
			attacks = { "FloodWave", "WaterJet", "RockRain", "SummonSailors" },
			specialRange = 85,
			firstSpecialAfter = 3,
			specialInterval = 3.5,
			weakPointColor = rgb(60, 220, 255),
			accentColor = rgb(25, 60, 75),
			healthScale = 0.2, -- about 4,4 million HP at stage 15
			blowScale = 0.45, -- 53 damage at stage 15 (Nightmare 80)
		},
		Vulkaandraak = {
			model = "VolcanoDragon",
			attacks = { "LavaStomp", "FireBreath", "MeteorRain", "SummonFirebirds" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.5,
			weakPointColor = rgb(255, 200, 60),
			accentColor = rgb(255, 90, 30),
			healthScale = 0.55, -- about 57 thousand HP in level 7 of location 2 on Normal
			bodyColor = rgb(85, 45, 40),
		},
		Kraterwurm = {
			model = "CraterWorm",
			attacks = { "QuakeRing", "AcidSpit", "CraterRocks", "SummonMoonZombies" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.5,
			weakPointColor = rgb(170, 255, 80),
			accentColor = rgb(200, 220, 255),
			healthScale = 0.6, -- about 146 thousand HP in level 7 of location 3 on Normal
			bodyColor = rgb(120, 120, 130),
		},
		IJsmammoet = {
			model = "IceMammoth",
			attacks = { "IceStomp", "FrostBreath", "HailStorm", "SummonPenguins" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.5,
			weakPointColor = rgb(80, 200, 255),
			accentColor = rgb(230, 245, 255),
			healthScale = 0.6, -- about 343 thousand HP in level 7 of location 4 on Normal
			bodyColor = rgb(120, 95, 80),
		},
		Kraken = {
			model = "Kraken",
			attacks = { "TentacleSlam", "InkJet", "CoralRain", "SummonSharks" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.5,
			weakPointColor = rgb(255, 240, 120),
			accentColor = rgb(70, 235, 225),
			healthScale = 0.65, -- about 874 thousand HP in level 7 of location 5 on Normal
			bodyColor = rgb(95, 45, 85),
		},
		Zandfarao = {
			model = "SandPharaoh",
			attacks = { "SandWave", "SunBeam", "PyramidRain", "SummonMummies" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.5,
			weakPointColor = rgb(80, 230, 220),
			accentColor = rgb(255, 200, 60),
			healthScale = 0.65, -- about 2,1 million HP in level 7 of location 6 on Normal
			bodyColor = rgb(190, 155, 95),
		},
		Spookwachter = {
			model = "GhostKeeper",
			attacks = { "SoulWave", "LanternBeam", "TombstoneRain", "SummonBats" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.5,
			weakPointColor = rgb(120, 255, 190),
			accentColor = rgb(200, 255, 225),
			healthScale = 0.65, -- about 4,8 million HP in level 7 of location 7 on Normal
			bodyColor = rgb(50, 60, 65),
		},
		Tempelgolem = {
			model = "TempleGolem",
			attacks = { "TempleQuake", "JewelBeam", "TempleStones", "SummonSnakes" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.2,
			weakPointColor = rgb(255, 230, 80),
			accentColor = rgb(110, 190, 80),
			healthScale = 0.65, -- about 11 million HP in level 7 of location 8 on Normal
			bodyColor = rgb(105, 110, 85),
		},
		Stormfeniks = {
			model = "StormPhoenix",
			attacks = { "ThunderClap", "LightningBeam", "LightningStrikes", "SummonThunderbirds" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.2,
			weakPointColor = rgb(255, 235, 110),
			accentColor = rgb(120, 190, 255),
			healthScale = 0.65, -- about 27 million HP in level 7 of location 9 on Normal
			bodyColor = rgb(85, 95, 150),
		},
		Schaduwkoning = {
			model = "ShadowKing",
			attacks = { "ShadowWave", "DarkScythe", "VoidRain", "SummonShadows" },
			specialRange = 90,
			firstSpecialAfter = 4,
			specialInterval = 4.2,
			weakPointColor = rgb(255, 60, 110),
			accentColor = rgb(150, 70, 235),
			healthScale = 0.65, -- about 63 million HP in level 7 of location 10 on Normal
			bodyColor = rgb(28, 20, 40),
		},
	} :: { [string]: BossConfig },
	default = "MechaKolos", -- used when a location has no bossId yet
}

-- The own attack of every big boss.
for id, attack in BossSpecials.attacks do
	(Bosses.attacks :: any)[id] = attack
end
for bossId, attackId in BossSpecials.bosses do
	Bosses.list[bossId].signature = attackId
end

-- Every captain of the Defense levels is a boss too (Config/Captains).
for id, captain in Captains.byId do
	local attackIds = {}
	for index, attack in captain.config.attacks do
		local copy = table.clone(attack)
		copy.color = captain.color
		if copy.kind == "RocketRain" then
			copy.model = captain.falling
		end
		if index == 1 then
			copy.text = captain.text
		end
		local attackId = `{id}Attack{index}`;
		(Bosses.attacks :: any)[attackId] = copy
		table.insert(attackIds, attackId)
	end
	Bosses.list[id] = {
		model = id,
		attacks = attackIds,
		specialRange = Captains.specialRange,
		firstSpecialAfter = Captains.firstSpecialAfter,
		specialInterval = Captains.specialInterval,
		weakPointColor = captain.color,
		accentColor = captain.color,
		healthScale = Bosses.list[captain.bossId].healthScale,
		damageScale = Captains.damageScale,
		attackRange = Captains.attackRange,
		weakPointMargin = Captains.weakPointMargin,
		speedScale = captain.config.speedScale,
		shieldHits = captain.config.shieldHits,
		glowRange = Captains.glowRange,
	}
end

-- So is the special boss of level 5 (Config/SpecialBosses).
for id, special in SpecialBosses.byId do
	local config = special.config
	local attackIds = {}
	for index, attack in config.attacks do
		local copy = table.clone(attack)
		copy.color = config.color
		local attackId = `{id}Attack{index}`;
		(Bosses.attacks :: any)[attackId] = copy
		table.insert(attackIds, attackId)
	end
	local trick: any = nil
	if config.trick then
		trick = table.clone(config.trick)
		trick.color = config.color
	end
	Bosses.list[id] = {
		trick = trick,
		favourite = if config.favourite then attackIds[config.favourite] else nil,
		model = if EnemyMeshParts[config.model] then config.model else nil,
		attacks = attackIds,
		specialRange = SpecialBosses.specialRange,
		firstSpecialAfter = SpecialBosses.firstSpecialAfter,
		specialInterval = SpecialBosses.specialInterval,
		weakPointColor = config.color,
		accentColor = config.color,
		bodyColor = config.bodyColor,
		healthScale = Bosses.list[special.bossId].healthScale,
		damageScale = SpecialBosses.damageScale,
		speedScale = config.speedScale,
		flashlightBrightness = config.flashlightBrightness,
	}
end

return Bosses
