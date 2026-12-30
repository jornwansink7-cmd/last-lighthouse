--!strict
-- The own attack of every big boss (match/server/BossSpecials), one that no other boss has. Added to
-- Bosses.attacks; Bosses.list[...].signature names the one of a boss, which it uses every
-- `signatureEvery` specials. Each asks something else of the players (see `text`).
--   windup = seconds of warning, hold = seconds the attack lasts after it; damage before the
--   difficulty. pose = which movement of the boss (`special` in Config/EnemyBossModels) goes with it.
-- models = what the clients load for it beforehand (set DefenseO; drawn in match/client/BossSpecialFx).
-- Studs and seconds.

local rgb = Color3.fromRGB

local attacks = {
	-- Pulls everyone towards the boss, then a shock round it. Run away from it.
	Magnet = {
		models = { "MagnetHorseshoe", "MagnetGear", "MagnetBolt", "MagnetPlate" },
		kind = "Magnet", pose = "RocketRain", color = rgb(255, 70, 220),
		windup = 1.2, hold = 3,
		pull = 9, -- studs per second (a player walks 16)
		range = 90, -- players within this many studs are pulled
		radius = 17, -- of the shock
		damage = 45,
		text = "{boss} zet zijn magneet aan: ren van hem weg!",
	},
	-- Flies over the field and back; the ground under it burns for a while.
	FireFlight = {
		models = { "GroundFire", "GroundFireB" },
		kind = "FireFlight", pose = "FireFlight", color = rgb(255, 130, 40),
		windup = 1.8, hold = 3.4, -- the flight out and back
		height = 18,
		length = 95,
		width = 6, -- studs to both sides
		damage = 35, -- when the fire comes down
		burnTime = 4, -- seconds the strip burns
		burnDamage = 9, -- every tick in it
		tick = 0.5,
		text = "{boss} vliegt op: ga uit de rode baan en blijf uit het vuur!",
	},
	-- Everyone outside a blue circle floats up and falls down hard.
	ZeroGravity = {
		models = { "SafeRing", "SafeArrow" },
		kind = "ZeroGravity", pose = "Summon", color = rgb(90, 170, 255),
		windup = 3.2, hold = 2.2,
		circles = 2, -- per player
		near = 8, -- studs from the player ...
		far = 13, -- ... to this
		radius = 5,
		riseSpeed = 8, -- studs per second
		damage = 40,
		text = "De zwaartekracht valt weg: ga in een blauwe cirkel staan!",
	},
	-- Who stands still gets cold and freezes.
	Freeze = {
		models = { "SnowFlake", "IcePrison" },
		kind = "Freeze", pose = "Laser", color = rgb(150, 220, 255),
		windup = 1.6, hold = 4.5,
		minSpeed = 6, -- studs per second: slower counts as standing still
		coldTime = 1, -- seconds of standing still until you are frozen
		frozen = 2, -- seconds
		damage = 25,
		text = "{boss} brengt vrieskou: blijf bewegen!",
	},
	-- A tentacle under the nearest player; who is caught must be shot free (also by yourself).
	Grab = {
		models = { "TentacleSegment", "TentacleTip", "TentacleHole" },
		kind = "Grab", pose = "Summon", color = rgb(150, 70, 140),
		windup = 1.7, hold = 5, -- at most this long
		radius = 6,
		lift = 4,
		distance = 8, -- studs in front of the player: what you shoot at
		hits = 6,
		damage = 15,
		squeeze = 5, -- every tick
		tick = 0.5,
		text = "{boss} grijpt met een tentakel: schiet hem kapot!",
	},
	-- Who looks at the mask when it lights up is blinded. Behind a wall is safe too.
	Gaze = {
		models = { "GazeEye", "GazeRay" },
		kind = "Gaze", pose = "Laser", color = rgb(255, 215, 90),
		windup = 2.4, hold = 1.2,
		angle = 55, -- degrees: looking this close to the boss counts
		grace = 0.25, -- seconds you may look
		blind = 2.5, -- seconds
		damage = 30,
		text = "Het masker van {boss} licht op: kijk weg!",
	},
	-- A circle of light at every player wanders off; outside it you lose health.
	SoulLight = {
		models = { "SoulRing", "SoulWisp" },
		kind = "SoulLight", pose = "Summon", color = rgb(120, 255, 190),
		windup = 1.8, hold = 6,
		radius = 9,
		speed = 7,
		share = 12, -- studs: players this close share one circle
		damage = 8, -- every tick outside
		tick = 0.5,
		text = "{boss} dooft al het leven: blijf in het bewegende licht!",
	},
	-- A row of stones rolls over the field with one wide gap.
	Boulders = {
		models = { "TempleBoulder" },
		kind = "Boulders", pose = "RocketRain", color = rgb(125, 130, 105),
		windup = 2.2, hold = 2.6, -- how long they roll
		lanes = 7,
		spacing = 10,
		radius = 4,
		length = 100,
		damage = 45,
		text = "{boss} laat stenen rollen: ga in het gat ertussen staan!",
	},
	-- Every bullet that hits it gives the shooter a shock.
	StormShield = {
		models = { "StormBolt", "StormCloud" },
		kind = "StormShield", pose = "RocketRain", color = rgb(255, 235, 110),
		windup = 1.4, hold = 4,
		radius = 13,
		damage = 9,
		gap = 0.3, -- seconds between two shocks of a player
		text = "{boss} laadt een bliksemschild: niet schieten!",
	},
	-- A shadow walks exactly where you walked, a moment later.
	ShadowHunt = {
		models = { "ShadowBody", "ShadowLeg", "ShadowArm" },
		kind = "ShadowHunt", pose = "Summon", color = rgb(150, 70, 235),
		windup = 1.4, hold = 7,
		delay = 1.3, -- seconds it is behind you
		radius = 3,
		gap = 1.5, -- seconds between two hits
		damage = 28,
		text = "Je eigen schaduw komt achter je aan: blijf lopen!",
	},

	-- The Story ------------------------------------------------------------------------------------
	-- It gets pitch dark and he turns up somewhere else; only his eyes show. Light on him stops his blow.
	LightsOut = {
		models = { "DarkEyes" },
		kind = "LightsOut", pose = "RocketRain", color = rgb(120, 255, 200),
		windup = 1.4, hold = 5,
		near = 15, -- studs from the player where he turns up ...
		far = 22, -- ... to this
		angle = 24, -- degrees between where you look and him that counts as light on him
		faceHeight = 6, -- studs above the ground: low enough to see without looking up
		light = 1.3, -- seconds of light he can take (of all players together)
		stunned = 2, -- seconds he stands still after that
		radius = 26, -- of his blow
		damage = 40,
		text = "Alles wordt donker: zoek zijn ogen en schijn erop!",
	},
	-- Slime rises everywhere; rafts come up near the players.
	SlimeFlood = {
		models = { "SlimeTile", "SewerSlimeTile", "SlimeRaft" },
		kind = "SlimeFlood", pose = "Summon", color = rgb(150, 230, 70),
		windup = 3.2, hold = 4.5,
		rafts = 2, -- per player
		near = 9,
		far = 15,
		raft = 9, -- studs wide
		raftHeight = 4, -- of its deck (a player jumps 7.2)
		slimeHeight = 2.4,
		damage = 8, -- every tick in it
		tick = 0.5,
		text = "Het riool loopt vol slijm: spring op een vlot of ren de trap op!",
	},
	-- The tail sweeps low over the ground, there and back.
	TailSweep = {
		models = { "TailSegment", "TailFin" },
		kind = "TailSweep", pose = "Laser", color = rgb(70, 160, 220),
		windup = 1.8, hold = 5.6, -- sweep, pause, sweep
		sweep = 2.4, -- seconds
		arc = 200, -- degrees, half to both sides of the nearest player
		length = 60,
		height = 1.6, -- feet this high above the ground are safe
		grace = 0.3, -- seconds around the touch in which a jump still counts
		radius = 1.6,
		damage = 35,
		text = "{boss} veegt met zijn staart: spring eroverheen!",
	},

	-- The Schrootexpeditie -----------------------------------------------------------------------
	-- Bundles that count down; shoot them to pieces or get away.
	Dynamite = {
		models = { "DynamiteBundle" },
		kind = "Dynamite", pose = "RocketRain", color = rgb(255, 120, 40),
		windup = 0.8, hold = 6,
		count = 3,
		near = 9,
		far = 18,
		hits = 3,
		radius = 15,
		damage = 45,
		text = "{boss} gooit dynamiet: schiet het kapot voor het afgaat!",
	},
	-- Red light: who moves is hurt.
	StopWhistle = {
		models = { "StopLightRed", "StopLightGreen", "Whistle" },
		kind = "StopWhistle", pose = "Summon", color = rgb(255, 60, 50), goColor = rgb(80, 230, 110),
		windup = 1.6, hold = 8.4, -- rounds * (go + stop)
		rounds = 3,
		go = 1.3,
		stop = 1.5,
		grace = 0.4, -- seconds after red in which you may still move
		maxSpeed = 5, -- studs per second that counts as standing still
		damage = 25,
		text = "{boss} fluit: sta stil bij rood!",
	},
	-- Everyone is sick until they pick up an antidote.
	Infection = {
		models = { "Syringe", "Microbe" },
		kind = "Infection", pose = "Summon", color = rgb(120, 230, 60), cureColor = rgb(90, 240, 150),
		windup = 1.4, hold = 6.5,
		count = 2, -- antidotes per player
		near = 14,
		far = 24,
		reach = 4,
		damage = 5, -- every tick
		tick = 0.5,
		text = "Je bent besmet: pak een spuit met tegengif!",
	},
}

return {
	signatureEvery = 3, -- the second special, and then every third
	attacks = attacks,
	bosses = {
		MechaKolos = "Magnet",
		Vulkaandraak = "FireFlight",
		Kraterwurm = "ZeroGravity",
		IJsmammoet = "Freeze",
		Kraken = "Grab",
		Zandfarao = "Gaze",
		Spookwachter = "SoulLight",
		Tempelgolem = "Boulders",
		Stormfeniks = "StormShield",
		Schaduwkoning = "ShadowHunt",
		Spookkapitein = "LightsOut",
		Rioolreus = "SlimeFlood",
		Leviathan = "TailSweep",
		Sloper = "Dynamite",
		Ploegbaas = "StopWhistle",
		Proefreus = "Infection",
	} :: { [string]: string },
}
