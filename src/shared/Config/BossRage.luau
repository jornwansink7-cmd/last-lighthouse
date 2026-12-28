--!strict
-- Level 7 of a Defense location: when its boss has half its health left it gets furious. It glows red,
-- walks faster, uses its special attacks more often, and the location itself turns against the players
-- until the boss is beaten (match/server/BossRage, match/client/BossRageController).
-- Kinds of danger:
--   Outage - the lanterns go out and it gets darker; everyone gets a flashlight
--   Rain   - red circles near the players, then something falls in them
--   Fog    - the air fills up, you only see what is close
--   Pools  - puddles come up near the players; they hurt, slow, or both

local rgb = Color3.fromRGB

export type Rain = {
	windup: number, -- seconds the red circles show
	rocketsPerPlayer: number, -- the first falls where the player stands
	spread: number, -- studs round the player for the others
	radius: number, -- studs of an impact
	fallTime: number, -- seconds
	damage: number, -- before the difficulty; once per player per volley
	color: Color3,
	model: string?, -- what falls, see Config/Bosses
	size: Vector3, -- of what falls when it has no model
	glowing: boolean,
}

export type Flakes = { color: Color3, size: number, rate: number, speed: Vector3 } -- blown past the camera

export type Danger = {
	kind: "Outage" | "Rain" | "Fog" | "Pools",
	text: string, -- on everyone's screen when it starts
	-- Outage: how much of the theme's light is left
	light: number?,
	-- Rain and Pools: seconds between two volleys
	interval: number?,
	rain: Rain?,
	-- Fog (Atmosphere)
	density: number?,
	haze: number?,
	color: Color3?, -- also of the pools
	flakes: Flakes?,
	-- Pools
	poolsPerPlayer: number?,
	poolRadius: number?, -- studs
	poolSpread: number?, -- studs from the player at most
	poolWarning: number?, -- seconds of red circle first
	poolLife: number?, -- seconds
	poolDamage: number?, -- per second, before the difficulty; nil = none
	poolSlows: boolean?,
}

local BossRage = {
	at = 0.5, -- part of the boss's health left
	speed = 1.3, -- on its walk speed
	interval = 0.6, -- on the seconds between two special attacks
	pause = 1.5, -- seconds it stands roaring first
	text = "{boss} wordt WOEDEND!",
	dangerDelay = 2.4, -- seconds after that text before the danger starts
	color = rgb(255, 40, 25), -- of its glow
	fillTransparency = 0.72,
	glowRange = 26,
	glowBrightness = 0.8,
	fadeTime = 2, -- seconds the light and the air take to change
	flashTime = 0.6, -- seconds of red flash on the screen

	byLocation = {
		NeonLighthouse = { kind = "Outage", light = 0.3, text = "De stroom valt uit: gebruik je zaklamp!" },
		VolcanoLighthouse = {
			kind = "Rain",
			interval = 5,
			text = "De vulkaan barst uit: pas op voor lavabrokken!",
			rain = { windup = 1.8, rocketsPerPlayer = 3, spread = 14, radius = 6, fallTime = 0.6, damage = 18, model = "FallLava", color = rgb(255, 110, 30), size = Vector3.new(3, 3, 3), glowing = true },
		},
		MoonBase = {
			kind = "Rain",
			interval = 6.5,
			text = "Een meteorietenregen: weg uit de rode cirkels!",
			rain = { windup = 2.2, rocketsPerPlayer = 2, spread = 18, radius = 9, fallTime = 0.8, damage = 24, model = "FallMoonRock", color = rgb(120, 115, 125), size = Vector3.new(5, 5, 5), glowing = false },
		},
		PolarLighthouse = {
			kind = "Fog",
			text = "Een sneeuwstorm: je ziet bijna niets meer!",
			density = 0.86,
			haze = 10,
			color = rgb(205, 215, 230),
			flakes = { color = rgb(255, 255, 255), size = 0.45, rate = 480, speed = Vector3.new(26, -12, 8) },
		},
		UnderwaterDome = {
			kind = "Pools",
			interval = 5,
			text = "De koepel lekt: het water vertraagt je!",
			color = rgb(70, 150, 210),
			poolsPerPlayer = 2,
			poolRadius = 9,
			poolSpread = 16,
			poolWarning = 1.4,
			poolLife = 16,
			poolSlows = true,
		},
		DesertLighthouse = {
			kind = "Fog",
			text = "De zandstorm gaat niet meer liggen!",
			density = 0.8,
			haze = 10,
			color = rgb(190, 140, 90),
			flakes = { color = rgb(225, 180, 120), size = 0.3, rate = 480, speed = Vector3.new(38, -3, 10) },
		},
		GhostLighthouse = { kind = "Outage", light = 0.45, text = "Alle lantaarns doven..." },
		JungleTemple = {
			kind = "Pools",
			interval = 5,
			text = "Er komt gif uit de grond: blijf in beweging!",
			color = rgb(140, 220, 60),
			poolsPerPlayer = 2,
			poolRadius = 7,
			poolSpread = 14,
			poolWarning = 1.6,
			poolLife = 12,
			poolDamage = 7,
		},
		CloudIsland = {
			kind = "Rain",
			interval = 4,
			text = "De bliksem slaat overal in: weg uit de rode cirkels!",
			rain = { windup = 1.7, rocketsPerPlayer = 3, spread = 15, radius = 5, fallTime = 0.12, damage = 20, color = rgb(190, 220, 255), size = Vector3.new(0.8, 40, 0.8), glowing = true },
		},
		TheAbyss = {
			kind = "Pools",
			interval = 5,
			text = "De grond scheurt open: stap uit de scheuren!",
			color = rgb(160, 60, 240),
			poolsPerPlayer = 2,
			poolRadius = 6,
			poolSpread = 14,
			poolWarning = 1.6,
			poolLife = 11,
			poolDamage = 9,
		},
	} :: { [string]: Danger },
}

return BossRage
