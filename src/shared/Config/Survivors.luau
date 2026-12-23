--!strict
-- The five survivors found in story stage 15. There they follow the players to the boat
-- (story/server/SurvivorService); once rescued (DataService SurvivorsRescued) they stand on the
-- player's own island (lobby/client/SurvivorController) and say their line when you press E.
-- Grey placeholder figures; replace them later with models of the same name.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

export type Survivor = {
	id: string,
	name: string,
	shirt: Color3, -- placeholder body colour
	islandPosition: Vector3, -- lobby: where they stand (Y is found by looking for the ground)
	islandLine: string, -- what they say on the island
}

local Survivors = {
	height = 5, -- studs, placeholder figure
	followDistance = 6, -- studs behind the player they follow (story)
	followSpeed = 18, -- studs/s (a bit faster than a player, so they keep up)
	spread = 3, -- studs between survivors walking behind the same player
	promptDistance = 8, -- studs (lobby "Praten")
	talkTime = 5, -- seconds the line stays above their head
	rescueText = "De overlevenden lopen met je mee. Breng ze naar de boot!",

	list = {
		{
			id = "Mara",
			name = "Mara",
			shirt = rgb(200, 60, 60),
			islandPosition = Vector3.new(38, 0, 8), -- by the keeper's house
			islandLine = "Ik ben dokter. Dankzij jou kan ik hier weer mensen helpen.",
		},
		{
			id = "Bram",
			name = "Bram",
			shirt = rgb(60, 110, 200),
			islandPosition = Vector3.new(-4, 0, -94), -- at the harbour (away from its upgrade sign)
			islandLine = "Ik vis hier elke ochtend. Pas op voor de meeuwen, die stelen alles.",
		},
		{
			id = "Ilse",
			name = "Ilse",
			shirt = rgb(220, 170, 50),
			islandPosition = Vector3.new(-14, 0, -32), -- by the workbench (away from its sign)
			islandLine = "Een Grip op je geweer helpt echt tegen de terugslag. Probeer maar.",
		},
		{
			id = "Tobias",
			name = "Tobias",
			shirt = rgb(70, 160, 90),
			islandPosition = Vector3.new(-38, 0, 27), -- beside the Kraaienmarkt (not in front of the crow: his prompt would take E)
			islandLine = "Die kraai op de markt is een sluwe handelaar. Tel je Schroot na!",
		},
		{
			id = "Noor",
			name = "Noor",
			shirt = rgb(170, 90, 200),
			islandPosition = Vector3.new(8.5, 0, -50), -- at the campfire
			islandLine = "Toen ik het licht van de vuurtoren zag, wist ik dat iemand ons zou komen halen.",
		},
	} :: { Survivor },
}

return Survivors
