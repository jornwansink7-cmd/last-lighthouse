--!strict
-- How enemies arrive on the Defense maps: by metro, in a boulder, from a ufo, in an ice block or in an
-- air bubble. match/server/EnemyArrival decides who lands where and when and moves the enemies;
-- defense/client/ArrivalController draws the vehicles. Flyers fly in by themselves; a boss arrives like
-- the others in something bigger, alone. Maps that are not here use the points in Map.EnemySpawns only.
-- Studs and seconds; the front of a map is +Z.

local rgb = Color3.fromRGB

export type Zone = { x0: number, x1: number, z0: number, z1: number }
export type Arrival = {
	kind: string, -- a table below: "Metro", "Boulder", "Ufo", "IceBlock", "Bubble", "Whirlwind", "Hand", "Liana", "Cloud" or "Eye"
	color: Color3, -- of the warning on the ground, sparks and dust
	zones: { Zone }, -- where they may land: along the edge of the field; a boss in the first one
	always: boolean?, -- nobody out of the holes of the map
}

local FRONT: Zone = { x0 = -130, x1 = 130, z0 = 100, z1 = 118 }
local LEFT: Zone = { x0 = -142, x1 = -126, z0 = -20, z1 = 80 }
local RIGHT: Zone = { x0 = 126, x1 = 142, z0 = -20, z1 = 80 }

local Arrivals = {
	tag = "Arrival",
	holeChance = 0.15, -- so many still come out of the holes of the map (Map.EnemySpawns.Holes)
	hiddenDepth = 70, -- studs under the ground: where a passenger waits until it comes out
	clearRadius = 4, -- studs round a landing spot without props
	clearStep = 1.2, -- the ground may differ this much there
	spacing = 9, -- studs between two landings shortly after each other
	remember = 6, -- landings that count for `spacing`
	tries = 14,
	bodyHeight = 5.5, bodyWidth = 4, -- of an ordinary enemy: bigger ones get a bigger block or bubble
	maxScale = 3.4, -- the biggest block, boulder or bubble (for a boss)
	bossRadius = 8, -- studs without props where a boss lands, if there is such a place

	maps = {
		NeonLighthouse = { kind = "Metro", color = rgb(90, 210, 230), zones = { FRONT } },
		VolcanoLighthouse = { kind = "Boulder", color = rgb(255, 130, 50), zones = { FRONT, FRONT, LEFT, RIGHT } },
		MoonBase = { kind = "Ufo", color = rgb(124, 240, 140), zones = { FRONT, FRONT, LEFT, RIGHT } },
		PolarLighthouse = { kind = "IceBlock", color = rgb(200, 232, 248), zones = {
			{ x0 = -128, x1 = 8, z0 = 100, z1 = 118 }, { x0 = 80, x1 = 128, z0 = 100, z1 = 118 }, -- past the frozen ship
		} },
		UnderwaterDome = { kind = "Bubble", color = rgb(170, 230, 250), zones = { FRONT, FRONT, LEFT, RIGHT } },
		DesertLighthouse = { kind = "Whirlwind", color = rgb(230, 200, 140), zones = { FRONT, FRONT, LEFT, RIGHT } },
		GhostLighthouse = { kind = "Hand", color = rgb(120, 255, 190), zones = { FRONT, FRONT, LEFT, RIGHT } },
		JungleTemple = { kind = "Liana", color = rgb(120, 190, 76), zones = { -- between the giant trees in front
			{ x0 = 14, x1 = 36, z0 = 98, z1 = 112 }, { x0 = -34, x1 = -14, z0 = 98, z1 = 112 }, { x0 = 64, x1 = 84, z0 = 98, z1 = 112 },
			{ x0 = -82, x1 = -62, z0 = 98, z1 = 112 }, { x0 = 100, x1 = 112, z0 = 98, z1 = 112 }, { x0 = -112, x1 = -100, z0 = 98, z1 = 112 },
		} },
		CloudIsland = { kind = "Cloud", color = rgb(255, 232, 116), zones = { FRONT, FRONT, LEFT, RIGHT }, always = true },
		TheAbyss = { kind = "Eye", color = rgb(198, 90, 255), zones = { FRONT, FRONT, LEFT, RIGHT } },
	} :: { [string]: Arrival },

	Metro = {
		trackY = 2.7, trackZ = 140, -- the track of LAND_PROPS in tools/generate_defense_maps.py
		farX = 250, -- where the middle of the train starts and ends, inside the tunnels
		tunnelX = 202, -- a carriage past this is out of sight
		cars = { -22, 0, 22 }, -- middles of the carriages, from the middle of the train
		doors = { -5.5, 5.5 }, -- from the middle of a carriage
		floor = 2.5, -- height of its floor above the rails
		roof = 11.5, -- the big ones ride on the roof
		roofSeats = { 0, -20, 20 },
		approach = 3.6, leave = 3.4,
		doorDelay = 0.3, doorTime = 0.5, doorSlide = 1.9,
		board = 5, -- seconds the train waits for enemies of the same wave
		minStay = 2.6,
		capacity = 12,
		exitGap = 0.35, -- between two passengers
		walk = 11, -- studs per second out of the train
		jump = 0.45, -- seconds from the floor to the street
	},
	Boulder = {
		fall = 1.7,
		from = Vector3.new(0, 95, 75), -- it comes from the volcano in front
		sideways = 40,
		tumble = 300, -- degrees per second
		stand = 0.8, -- seconds the enemy takes to get up
		pieceSpeed = 16, pieceTime = 1.1,
	},
	Ufo = {
		approach = 2.6, leave = 2.2,
		from = Vector3.new(0, 55, 170),
		hover = 27, -- studs above the ground
		capacity = 4,
		board = 3.8, -- seconds it waits for more
		most = 3, -- ufos at the same time
		beamDelay = 0.35,
		gap = 0.5,
		drop = 1.5, -- seconds in the beam
		around = 4.2, -- studs from the middle of the beam
		beamWidth = 11,
		spin = 90, -- degrees per second of the rim
		bossScale = 1.9,
	},
	IceBlock = {
		slide = 2.1,
		distance = 30, -- studs in front of the field where it breaks off the glacier
		shake = 0.5, -- seconds it stands still and trembles
		stand = 0.4,
		pieceSpeed = 12, pieceTime = 1.1,
	},
	Bubble = {
		sink = 3,
		height = 34,
		sway = 2.2, -- studs
		pop = 3, -- studs above the ground
		drop = 0.35,
		lift = 1.4, -- the enemy floats this high in it
	},
	Whirlwind = {
		approach = 3, leave = 2.2,
		distance = 36, -- studs outside the field where it starts
		grow = 0.9, -- seconds it takes to come up out of the sand
		height = 24, -- studs of the model
		capacity = 4, board = 3.5, most = 3,
		orbit = 5, -- studs from the middle, plus `flare` per stud of height
		flare = 0.28,
		slots = { 4, 9, 14, 7 }, -- heights
		turn = 260, -- degrees per second of the passengers; the rings turn faster
		gap = 0.45, drop = 1.1, around = 6.5,
		bossScale = 1.7,
	},
	Hand = {
		coachChance = 0.4, -- a ghost coach comes instead, when there is none
		rise = 1.3, hold = 0.3,
		open = 0.45, -- seconds the fingers take
		hop = 0.6, jump = 3, -- seconds and studs up of the jump off the palm
		sink = 1.1,
		palm = 10, -- studs from the wrist to the palm (the model)
		height = 19.5,
		reach = 8.5, -- studs between the hand and the landing spot
		stay = 0.35, -- of the arm this part stays in the ground
		bossScale = 2,
	},
	Coach = {
		trackZ = 134,
		way = 75, -- studs it drives before and after the stop
		halfWidth = 65, -- it stops within this many studs of the middle
		approach = 3, leave = 2.6,
		capacity = 4, board = 3, most = 1,
		doorX = 2.8, floor = 4.5, -- where they get out, from the middle of the coach
		gap = 0.5, walk = 11, jump = 0.4,
		fade = 26, -- studs at both ends where it is a mist
	},
	Liana = {
		length = 40, clearance = 4, -- studs; the knot swings this high above the ground
		drop = 0.5, -- seconds the liana takes to come down
		angle = 50, -- degrees it starts outside the field
		speed = 1.32, -- radians per second of the swing
		letGo = 1.5, -- seconds after the start of the swing
		fly = 0.4, forward = 4,
		away = 1.6, -- seconds it swings on and is pulled up
		bossScale = 1.4,
	},
	Cloud = {
		gather = 1, -- seconds between the cloud and the lightning
		flash = 0.35,
		fall = 1.2,
		height = 36,
		fade = 0.9,
		bossScale = 1.7,
	},
	Eye = {
		approach = 1.8, leave = 1.8,
		from = Vector3.new(0, 55, 0),
		y = 26, z = 112, halfWidth = 85, apart = 50,
		middle = 12, -- studs from the bottom of the model to the middle of the ball
		open = 0.5, -- seconds the lids take
		lid = 52, -- degrees each lid turns
		capacity = 5, board = 3.4, most = 2,
		gap = 0.55, fly = 1.15, arc = 9,
		bossScale = 1.7,
	},
}

return Arrivals
