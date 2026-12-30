--!strict
-- The opening film (lobby/client/IntroController): the ghost ship takes the other five and you wash
-- ashore on the island. Everyone sees it once; it can be watched again from the options menu.
-- Places are studs in the film's own scene (`place`, far from the island): the boat lies at 0, its bow
-- to -Z. Times are seconds from the start of the film.
-- Models: set IslandN (assets/blender/island_shapes_n.py); until it is imported there is no film.

local v = Vector3.new
local rgb = Color3.fromRGB

export type Shot = {
	start: number,
	eye: { Vector3 }, -- from, to
	look: { Vector3 }, -- from, to
	fov: number,
	afloat: boolean?, -- the eye bobs on the water (its height is above the waves)
}

export type Line = { at: number, till: number, text: string }

local Intro = {
	place = v(0, 0, -5000),
	loadTimeout = 25, -- seconds: slower than this and the film waits for a next visit
	skipConfirm = 3, -- seconds in which the second click skips
	skipKeys = { Enum.KeyCode.Space, Enum.KeyCode.K },
	skipText = "Overslaan",
	skipSureText = "Nog een keer om over te slaan",
	replayText = "Openingsfilm bekijken",
	title = "Last Lighthouse",
	titleTime = 2.2, -- seconds the title stands on black at least

	models = { "StormBoat", "StormWave", "StormFoam", "GhostHand", "StormBolt", "DriftPlanks", "DriftBarrel" },

	sea = {
		tiles = { full = 25, light = 17 }, -- rows of wave blocks each way
		tile = 8, -- studs
		surface = 11.5, -- the water line of a block, above its foot
		step = 0.25, -- studs: the waves go up and down in little steps
		-- height, length (studs), direction (degrees), speed (radians per second)
		waves = {
			{ height = 1.7, length = 62, angle = 20, speed = 1.35 },
			{ height = 0.9, length = 37, angle = -35, speed = 1.9 },
			{ height = 0.45, length = 21, angle = 75, speed = 2.6 },
		},
		foamFrom = 1.7, -- studs above the middle: foam on the crests
		foams = 90,
		eyeAbove = 1.5, -- in the water: the sea stays this far under your eyes, and further away it may rise
		calmRange = 40,
		calmSlope = 0.04,
		farColor = rgb(20, 46, 66), -- the flat sea behind the blocks
	},

	boat = {
		sink = 1.3, -- studs of the boat under water
		length = 20, -- studs between the two points that follow the waves
		width = 9,
		-- where everybody stands on the deck, and which way they look (degrees, 0 = to the bow)
		deck = 2.5,
		you = { at = v(0, 0, -8.6), turn = 0 },
		crew = {
			{ at = v(2.7, 0, -5.4), turn = 15 }, -- Mara
			{ at = v(-2.8, 0, -4.4), turn = -10 }, -- Bram
			{ at = v(3, 0, 0.6), turn = 30 }, -- Ilse
			{ at = v(-3, 0, 1.6), turn = -20 }, -- Tobias
			{ at = v(0.6, 0, 5.6), turn = 0 }, -- Noor
		},
	},

	lighthouse = { at = v(-16, -2, -118), scale = 1.1, sweep = 0.9, beamLength = 90, beamWidth = 16, lightOut = 6.4 },

	ghostShip = {
		-- time, place, heading (degrees, 0 = bow to -Z, 90 = to -X); in between it glides
		path = {
			{ at = 9.4, place = v(84, -46, -8), turn = 90 },
			{ at = 12.4, place = v(80, -5, -6), turn = 90 },
			{ at = 13.2, place = v(76, -5, -5), turn = 90 },
			{ at = 15.3, place = v(44, -5, -2), turn = 90 },
			{ at = 16.0, place = v(41, -5, -2), turn = 90 },
			{ at = 16.01, place = v(40, -5, -20), turn = -78 },
			{ at = 22.4, place = v(43, -5, -21), turn = -78 },
			{ at = 28.0, place = v(150, -5, -44), turn = -78 },
		},
		mist = rgb(70, 150, 125), -- the mist turns this colour when it comes
		mistFrom = 9.2,
		mistTime = 3,
		light = { color = rgb(90, 255, 180), range = 60, brightness = 1.3 },
		captain = { model = "GhostCaptain", at = v(0, 7.5, -25), scale = 0.55, parts = { "Torso", "Head", "Eyes", "LeftArm", "RightArm", "Core" } },
	},

	crash = {
		at = 15.3,
		black = 0.45, -- seconds of black after the blow
		-- the two halves afterwards: place, how far they lean (degrees x, y, z), studs they sink per second
		bow = { place = v(-3, -0.5, -13), lean = v(24, 35, -18), sink = 0.42 },
		stern = { place = v(1, -0.8, 11), lean = v(-26, -20, 14), sink = 0.34 },
		drift = { -- wreckage on the waves: model, place, turn
			{ model = "DriftPlanks", at = v(-19, 0, 6), turn = 30 },
			{ model = "DriftBarrel", at = v(-13, 0, -1), turn = 70 },
			{ model = "DriftPlanks", at = v(-6, 0, 3), turn = -50 },
			{ model = "DriftBarrel", at = v(-9, 0, 9), turn = 10 },
			{ model = "DriftPlanks", at = v(4, 0, -6), turn = 100 },
		},
	},

	-- The hands: where each of the five floats, and when a hand comes for them
	taken = {
		{ at = v(6, 0, 3), from = 19.2 }, -- Mara goes last: she calls you
		{ at = v(2, 0, -14), from = 16.9 },
		{ at = v(12, 0, -8), from = 17.5 },
		{ at = v(10, 0, 8), from = 18.1 },
		{ at = v(17, 0, -1), from = 18.6 },
	},
	hand = { rise = 1.5, height = 12, palm = 18.1, depth = 30, gather = 0.35, away = 22.4, light = 0.15 }, -- seconds, studs

	shots = {
		{ start = 0, eye = { v(15, 11, 25), v(11, 8.5, 21) }, look = { v(-5, 7, -20), v(-6, 8, -30) }, fov = 60 }, -- the crew on their way to the light
		{ start = 7, eye = { v(-11, 6.8, -20), v(-9.5, 6.4, -17.5) }, look = { v(1.5, 5, -3), v(2, 5, -1) }, fov = 48 }, -- their faces
		{ start = 9.4, eye = { v(-20, 7, 22), v(-24, 10, 25) }, look = { v(46, 4, -6), v(52, 17, -8) }, fov = 64 }, -- it rises
		{ start = 13.2, eye = { v(-15, 4, -14), v(-13, 4.5, -16) }, look = { v(26, 13, 0), v(14, 12, 0) }, fov = 68 }, -- it rams the boat
		{ start = 15.75, eye = { v(-25, 2.2, 6), v(-26, 2.2, 7) }, look = { v(10, 4, -2), v(16, 9, -6) }, fov = 72, afloat = true }, -- in the water
		{ start = 22.4, eye = { v(-26, 2.2, 7), v(-27, 1.7, 8) }, look = { v(24, 9, -8), v(80, 9, -24) }, fov = 62, afloat = true }, -- they sail away
	} :: { Shot },

	flashes = { 2.1, 7.9, 9.9, 13.3, 17.4, 23.4 }, -- lightning
	bolts = { v(60, 0, -95), v(70, 0, 60), v(70, 0, -90), v(95, 0, 30), v(70, 0, -85), v(110, 0, -70) }, -- where each one strikes
	flashTime = 0.35,
	thunderDelay = 0.5,

	stormEnd = 27.2, -- seconds: everything is black by now
	fadeOut = 2, -- seconds the last fade to black takes

	lines = { -- spoken during the storm
		{ at = 0.8, till = 4.6, text = "Met z'n zessen op weg naar huis. De vuurtoren wijst de weg." },
		{ at = 6.8, till = 9.2, text = "Het licht! Het is uit!" },
		{ at = 10.6, till = 13, text = "Het spookschip..." },
		{ at = 17.4, till = 20.2, text = "Een voor een worden ze meegenomen." },
		{ at = 21, till = 25.4, text = "Mara: \"Zoek ons! Volg het licht!\"" },
	} :: { Line },

	mood = { -- the storm; put back afterwards
		Lighting = { Brightness = 1.6, Ambient = rgb(46, 52, 74), OutdoorAmbient = rgb(58, 70, 100) },
		Atmosphere = { Density = 0.42, Offset = 0.05, Color = rgb(74, 88, 118), Decay = rgb(28, 34, 54), Haze = 2, Glare = 0 },
		ColorCorrectionEffect = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.05, TintColor = rgb(222, 232, 255) },
	} :: { [string]: { [string]: any } },
	flashMood = { Brightness = 5, Ambient = rgb(150, 165, 200), OutdoorAmbient = rgb(170, 185, 225) },

	rain = { rate = { full = 420, light = 150 }, area = v(70, 1, 70), height = 26, speed = 85, color = rgb(170, 195, 220) },

	-- Washed ashore: on the beach of your own island (studs in the lobby)
	beach = {
		at = v(9, 0, -101), -- where you wake up
		look = v(-3, 22, 0), -- the dark lighthouse
		lieLook = v(3.5, 0.6, -94), -- what you see lying down
		wreck = {
			{ model = "DriftPlanks", at = v(2.6, 0, -95), turn = 25 },
			{ model = "DriftBarrel", at = v(14.5, 0, -94), turn = 60 },
			{ model = "DriftPlanks", at = v(-1, 0, -100), turn = -40 },
			{ model = "StormBoat", part = "Bow", at = v(24, -1.2, -93), turn = 130, lean = 16 },
		},
		black = 2.6, -- seconds: only the sea
		blinks = { { 0.6, 0.35 }, { 1.7, 0.05 }, { 2.1, 0.75 }, { 3.2, 0.1 }, { 3.6, 1 } }, -- time, how far the eyes are open
		getUpFrom = 4.6,
		getUpTime = 2.4,
		turnTime = 2, -- then you look up at the lighthouse
		length = 13.5, -- seconds from the first blink to the end
		lines = {
			{ at = -2.2, till = 0.8, text = "..." },
			{ at = 1.2, till = 4.2, text = "Een stem: \"Wakker worden, wachter.\"" },
		} :: { Line },
		newLines = {
			{ at = 6.6, till = 9.6, text = "Jouw eiland. De vuurtoren is dood en iedereen is weg." },
			{ at = 9.9, till = 13.3, text = "Herstel het licht. Vind de andere vijf." },
		} :: { Line },
		laterLines = { -- for who already restored things
			{ at = 6.6, till = 9.8, text = "Zo begon jouw wacht op dit eiland." },
		} :: { Line },
	},

	sounds = { -- once, at a time of the storm
		{ at = 6.4, name = "LightOut" },
		{ at = 9.6, name = "BossSummon" },
		{ at = 11.8, name = "BossDeath" },
		{ at = 14, name = "BossWarning" },
		{ at = 15.3, name = "BossStomp" },
		{ at = 15.35, name = "DebrisBreak" },
		{ at = 15.8, name = "Splash" },
		{ at = 16.9, name = "HandRise" },
		{ at = 17.5, name = "HandRise" },
		{ at = 18.1, name = "HandRise" },
		{ at = 18.6, name = "HandRise" },
		{ at = 19.2, name = "HandRise" },
		{ at = 22.4, name = "BossSummon" },
	},
}

return Intro
