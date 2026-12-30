--!strict
-- The five survivors found in story stage 15. There they follow the players to the boat
-- (story/server/SurvivorService); once rescued (DataService SurvivorsRescued) they stand on the
-- player's own island (lobby/client/SurvivorController) and say their line when you press E.
-- Their voxel bodies: assets/blender/story_map_shapes_i.py (set StoryMapI), moved by shared/SurvivorFigure;
-- without the model there are two blocks in the colour of the shirt.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

export type Survivor = {
	id: string,
	name: string,
	model: string, -- in Config/StoryMeshParts
	shirt: Color3, -- placeholder body colour
	islandPosition: Vector3, -- lobby: where they stand (Y is found by looking for the ground)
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
		turnRange = 14, -- island: they turn towards you
		turnSpeed = 3,
	},

	list = {
		{
			id = "Mara",
			name = "Mara",
			model = "SurvivorMara",
			shirt = rgb(200, 60, 60),
			islandPosition = Vector3.new(37.5, 0, -8.5), -- by the keeper's house (the finds corner is on the other side)
			islandLine = "Ik ben dokter. Dankzij jou kan ik hier weer mensen helpen.",
			freeLine = "Je hebt mijn oproep gehoord! Is er iemand gewond?",
		},
		{
			id = "Bram",
			name = "Bram",
			model = "SurvivorBram",
			shirt = rgb(60, 110, 200),
			islandPosition = Vector3.new(-4, 0, -94), -- at the harbour (away from its upgrade sign)
			islandLine = "Ik vis hier elke ochtend. Pas op voor de meeuwen, die stelen alles.",
			freeLine = "Eindelijk! Ik heb al dagen niets anders gegeten dan zeewier.",
		},
		{
			id = "Ilse",
			name = "Ilse",
			model = "SurvivorIlse",
			shirt = rgb(220, 170, 50),
			islandPosition = Vector3.new(-14, 0, -32), -- by the workbench (away from its sign)
			islandLine = "Een Grip op je geweer helpt echt tegen de terugslag. Probeer maar.",
			freeLine = "Dat slot had ik zelf ook open gekregen. Bijna.",
		},
		{
			id = "Tobias",
			name = "Tobias",
			model = "SurvivorTobias",
			shirt = rgb(70, 160, 90),
			islandPosition = Vector3.new(-38, 0, 27), -- beside the Kraaienmarkt (not in front of the crow: his prompt would take E)
			islandLine = "Die kraai op de markt is een sluwe handelaar. Tel je Schroot na!",
			freeLine = "Is dat beest weg? Echt weg?",
		},
		{
			id = "Noor",
			name = "Noor",
			model = "SurvivorNoor",
			shirt = rgb(170, 90, 200),
			islandPosition = Vector3.new(8.5, 0, -50), -- at the campfire
			islandLine = "Toen ik het licht van de vuurtoren zag, wist ik dat iemand ons zou komen halen.",
			freeLine = "Ik zag je licht op zee. Ik wist het!",
		},
	} :: { Survivor },
}

return Survivors
