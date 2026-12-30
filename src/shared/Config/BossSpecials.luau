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
	} :: { [string]: string },
}
