--!strict
-- The pets of the Robux shop: small animals that walk or fly behind their owner, in every place. Only
-- looks: enemies, bullets and players pay no attention to them. Bought once (Config/Shop item `pet`)
-- or part of a weapon pack (Config/ShopPacks `pet`). Drawn by common/client/PetController; models:
-- assets/blender/island_shapes_m.py.

local Finds = require(script.Parent.Finds)

export type Pet = {
	id: string, -- saved: never reuse an id for something else
	displayName: string,
	text: string,
	model: string, -- in LobbyMeshParts
	item: string?, -- for sale on its own: id in Config/Shop
	scale: number, -- times the size of the model
	flies: "Never" | "Moving" | "Always", -- "Moving": walks slowly, takes off when its owner runs
	height: number, -- studs above the ground while it flies
	colors: { Color3 }, -- body and head of the simple blocks until the model is there
}

local Pets = {
	texture = Finds.texture, -- the models use the colours of the finds corner
	list = {
		{
			id = "Crab",
			displayName = "Krab Karel",
			text = "Een vrolijke krab met een matrozenpet. Hij zwaait met zijn scharen.",
			model = "PetCrab",
			item = "PetCrab",
			scale = 0.9,
			flies = "Never",
			height = 0,
			colors = { Color3.fromRGB(239, 124, 42), Color3.fromRGB(237, 233, 220) },
		},
		{
			id = "Seagull",
			displayName = "Meeuw Mies",
			text = "Ze stapt met je mee en vliegt op zodra jij gaat rennen.",
			model = "PetSeagull",
			item = "PetSeagull",
			scale = 0.95,
			flies = "Moving",
			height = 2.4,
			colors = { Color3.fromRGB(237, 233, 220), Color3.fromRGB(247, 207, 77) },
		},
		{
			id = "Kraken",
			displayName = "Kleine kraken",
			text = "Een mini-kraken met een kapiteinspet. Hij zweeft naast je alsof hij zwemt.",
			model = "PetKraken",
			item = "PetKraken",
			scale = 0.95,
			flies = "Always",
			height = 1.5,
			colors = { Color3.fromRGB(154, 90, 202), Color3.fromRGB(47, 95, 144) },
		},
		{
			id = "Owl",
			displayName = "Nachtuil",
			text = "Een uil met een eigen lantaarn. Alleen uit Pakket Wachter.",
			model = "PetOwl",
			scale = 0.95,
			flies = "Moving",
			height = 2.6,
			colors = { Color3.fromRGB(138, 100, 64), Color3.fromRGB(240, 228, 194) },
		},
		{
			id = "Dragon",
			displayName = "Gouden draakje",
			text = "Een klein gouden draakje. Alleen uit Pakket Legende.",
			model = "PetDragon",
			scale = 0.85,
			flies = "Moving",
			height = 2.2,
			colors = { Color3.fromRGB(237, 185, 54), Color3.fromRGB(192, 67, 58) },
		},
	} :: { Pet },

	-- Walking along
	follow = {
		lobby = Vector3.new(3.2, 0, -3.5), -- studs from its owner: a little ahead, so you see it yourself
		match = Vector3.new(3, 0, 2.5), -- beside and behind: out of your line of fire
		speed = 3, -- how fast it closes the gap (per second)
		maxSpeed = 40, -- studs per second
		snapDistance = 45, -- studs: further away it appears beside its owner at once
		flySpeed = 9, -- studs per second: faster than this a "Moving" pet takes off
		wanderAfter = 5, -- seconds its owner stands still before it looks around
		wanderEvery = 4, -- seconds between two spots
		wanderRadius = 3.6, -- studs
		drawDistance = 110, -- studs from the camera: further away it is hidden
		probeUp = 3, -- studs above and below its owner where it looks for the ground
		probeDown = 14,
	},

	byId = {} :: { [string]: Pet }, -- filled in below
}

for _, pet in Pets.list do
	Pets.byId[pet.id] = pet
end

return Pets
