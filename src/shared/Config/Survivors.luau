--!strict
-- The five survivors found in story stage 15. There they follow the players to the boat
-- (story/server/SurvivorService); once rescued (DataService SurvivorsRescued) they sit round the campfire on the
-- player's own island (lobby/client/SurvivorController) and say their line when you press E.
-- Their voxel bodies: assets/blender/story_map_shapes_i.py (set StoryMapI), moved by shared/SurvivorFigure;
-- without the model there are two blocks in the colour of the shirt.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- A place at the campfire: `bench` = which log (degrees round the fire), `side` = studs from the middle of
-- that log; `ground` = where they sit round the cold fire pit while the campfire is not restored yet.
export type Seat = { bench: number, side: number, ground: number }

export type Survivor = {
	id: string,
	name: string,
	model: string, -- in Config/StoryMeshParts
	shirt: Color3, -- placeholder body colour
	seat: Seat, -- lobby: their place at the campfire
	islandLine: string, -- what they say on the island
	freeLine: string, -- what they say when you free them (story stage 15)
}

local Survivors = {
	height = 5, -- studs, placeholder figure
	maxDrop = 4, -- studs: they do not step off anything higher (a pier)
	followDistance = 6, -- studs behind the player they follow (story)
	followSpeed = 18, -- studs/s (a bit faster than a player, so they keep up)
	spread = 3, -- studs between survivors walking behind the same player
	promptDistance = 8, -- studs (lobby "Praten")
	talkTime = 5, -- seconds the line stays above their head
	-- In the story enemies can hurt a freed survivor; at 0 health they fall and wait for help.
	health = 200,
	regenDelay = 5, -- seconds without being hit before they recover
	regen = 10, -- health per second
	reviveTime = 2.5, -- seconds to hold "Overeind helpen"
	reviveHealth = 0.6, -- share of the health they stand up with
	enemyDistanceFactor = 1.5, -- to enemies a survivor seems this much further away than a player
	boatRadius = 32, -- studs from the boat: everyone has to be this close before you can leave
	downText = "{name} is gevallen! Help {name} overeind.",
	upText = "{name} staat weer.",
	missingText = "Nog niet iedereen is bij de boot: {names}",

	-- Round the campfire on the island (LobbyModels.spots[spot], restored by the upgrade with that id).
	-- `radius` = studs from the fire, `height` = of the seat above the foot of the spot, `legs` = degrees
	-- the legs point forwards.
	campfire = {
		spot = "Campfire",
		bench = { radius = 5.6, height = 2, legs = 62 },
		ground = { radius = 4.8, height = 0.4, legs = 84 },
		moveDelay = 3, -- seconds after buying the campfire before they take their place on the logs
	},

	-- How their voxel bodies move (degrees and studs).
	motion = {
		follow = 14, -- how quickly the body catches up with the place the server gives it
		snapDistance = 20, -- further away than this it jumps there
		stride = 6, -- studs per left and right step together
		fullSpeed = 10, -- studs/s from where they swing arms and legs all the way
		legSwing = 38,
		armSwing = 34,
		lean = 6, -- forwards while walking
		bob = 0.14,
		breathSpeed = 1.8,
		lookAngle = 60, -- the head turns this far
		lookRange = 25, -- studs: they look at you
		fallenArms = 55, -- arms fall open when they lie down
		talkArm = 70, -- a raised hand while they talk
		sitLift = 0.35, -- hips above the seat
		sitArms = 38, -- arms on the lap
		sitSpread = 7, -- legs apart
		sitLookBack = 110, -- they do not look at you when you stand further behind them than this
	},

	list = {
		{
			id = "Mara",
			name = "Mara",
			model = "SurvivorMara",
			shirt = rgb(200, 60, 60),
			seat = { bench = 315, side = 1.05, ground = 300 },
			islandLine = "Ik ben dokter. Dankzij jou kan ik weer mensen helpen. Kom erbij zitten!",
			freeLine = "Je hebt mijn oproep gehoord! Is er iemand gewond?",
		},
		{
			id = "Bram",
			name = "Bram",
			model = "SurvivorBram",
			shirt = rgb(60, 110, 200),
			seat = { bench = 45, side = -1.15, ground = 20 },
			islandLine = "Ik vis elke ochtend bij de haven. Pas op voor de meeuwen, die stelen alles.",
			freeLine = "Eindelijk! Ik heb al dagen niets anders gegeten dan zeewier.",
		},
		{
			id = "Ilse",
			name = "Ilse",
			model = "SurvivorIlse",
			shirt = rgb(220, 170, 50),
			seat = { bench = 225, side = 0, ground = 160 },
			islandLine = "Een Grip op je geweer helpt echt tegen de terugslag. Probeer maar.",
			freeLine = "Dat slot had ik zelf ook open gekregen. Bijna.",
		},
		{
			id = "Tobias",
			name = "Tobias",
			model = "SurvivorTobias",
			shirt = rgb(70, 160, 90),
			seat = { bench = 135, side = 0, ground = 90 },
			islandLine = "Die kraai op de markt is een sluwe handelaar. Tel je Schroot na!",
			freeLine = "Is dat beest weg? Echt weg?",
		},
		{
			id = "Noor",
			name = "Noor",
			model = "SurvivorNoor",
			shirt = rgb(170, 90, 200),
			seat = { bench = 315, side = -1.05, ground = 340 },
			islandLine = "Toen ik het licht van de vuurtoren zag, wist ik dat iemand ons zou komen halen.",
			freeLine = "Ik zag je licht op zee. Ik wist het!",
		},
	} :: { Survivor },
}

return Survivors
