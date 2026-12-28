--!strict
-- How enemies arrive on the Defense maps: by metro, in a boulder, from a ufo, in an ice block or in an
-- air bubble. match/server/EnemyArrival decides who lands where and when and moves the enemies;
-- defense/client/ArrivalController draws the vehicles. Flyers fly in by themselves and the boss climbs
-- out of the ground. Maps that are not here use the points in Map.EnemySpawns only.
-- Studs and seconds; the front of a map is +Z.

local rgb = Color3.fromRGB

export type Zone = { x0: number, x1: number, z0: number, z1: number }
export type Arrival = {
	kind: string, -- "Metro", "Boulder", "Ufo", "IceBlock" or "Bubble"
	color: Color3, -- of the warning on the ground, sparks and dust
	zones: { Zone }, -- where they may land: along the edge of the field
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

	maps = {
		NeonLighthouse = { kind = "Metro", color = rgb(90, 210, 230), zones = { FRONT } },
		VolcanoLighthouse = { kind = "Boulder", color = rgb(255, 130, 50), zones = { FRONT, FRONT, LEFT, RIGHT } },
		MoonBase = { kind = "Ufo", color = rgb(124, 240, 140), zones = { FRONT, FRONT, LEFT, RIGHT } },
		PolarLighthouse = { kind = "IceBlock", color = rgb(200, 232, 248), zones = {
			{ x0 = -128, x1 = 8, z0 = 100, z1 = 118 }, { x0 = 80, x1 = 128, z0 = 100, z1 = 118 }, -- past the frozen ship
		} },
		UnderwaterDome = { kind = "Bubble", color = rgb(170, 230, 250), zones = { FRONT, FRONT, LEFT, RIGHT } },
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
}

return Arrivals
