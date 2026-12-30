--!strict
-- The finds of the Story: one per stage, for whoever has cleared it, in the cabinet of the finds corner
-- on the square (lobby/client/FindsCornerController) and its menu (FindsMenuController). Beside it a chart
-- with the 15 islands. Models and measures: assets/blender/island_shapes_l*.py; where it stands:
-- LobbyModels.findsCorner. Positions are in studs from the middle of its floor, the front is -Z.

export type Find = { name: string, text: string }

local Finds = {
	restoredBy = "Boathouse", -- upgrade after which the corner is no longer worn
	texture = "rbxassetid://93685469362358", -- the palette (assets/models/lobby/IslandL_texture.png) as imported with IslandL.fbx

	promptDistance = 11, -- studs
	distance = 16, -- studs from the cabinet the server still accepts
	menuDistance = 18, -- walking further away closes the menu
	loadDistance = 75, -- studs from the camera: closer than this the finds and islands load
	revealDistance = 16, -- closer than this new finds appear in the cabinet, one by one
	revealGap = 0.45, -- seconds between two of them
	revealTime = 0.35, -- seconds one takes to grow
	previewSpin = 0.7, -- radians per second in the menu

	-- The cabinet: 5 x 3 compartments, the first one top left (seen from the front)
	cabinet = {
		columns = 5,
		first = Vector3.new(5.3, 4.6, 1.04), -- the middle of the floor of the first compartment
		step = Vector3.new(-1.2, -1.4, 0), -- to the next column (x) and row (y)
		scale = 0.48,
	},
	silhouette = Color3.fromRGB(78, 92, 122), -- a find you do not have yet

	-- The chart: your island bottom left, then the stages, to and fro
	chart = {
		columns = 4,
		first = Vector3.new(-1.34, 2.06, 1.32), -- the foot of your own island
		step = Vector3.new(-1.16, 0.88, 0),
		scale = 0.72,
		flag = Vector3.new(-0.36, 0.1, -0.15), -- from the foot of an island
		flagScale = 0.7,
		flags = { "IsleFlagNormal", "IsleFlagHard", "IsleFlagNightmare" }, -- hardest difficulty cleared (1-3)
		dotSize = 0.07,
		dotGap = 0.17,
		dotDrop = 0.06, -- the route runs a little under the islands
		turnOut = 0.52, -- and round the outside to the next row
		dotColor = Color3.fromRGB(255, 240, 200),
	},

	-- The lamp on the cabinet, once it is full
	lampOff = Color3.fromRGB(70, 66, 70),
	lamp = { color = Color3.fromRGB(255, 205, 120), range = 9, brightness = 0.6, at = Vector3.new(3, 6.8, 1) },

	list = {
		{ name = "Zeekaart met een kruis", text = "Uit het huis van de havenmeester. Bij de Meeuwenrots staat een rood kruis, met een briefje van Mara: \"Volg het licht.\"" },
		{ name = "Halve radio", text = "Hij kraakte net lang genoeg. Zo hoorde je voor het eerst dat er vijf mensen nog leefden." },
		{ name = "Natte jas van Tobias", text = "Hing nog te druipen in de paalwoning. In de zak zat zijn notitieboekje, met alles netjes opgeteld." },
		{ name = "Logboek van de kapitein", text = "\"Vijf mensen kwamen aan boord.\" De laatste bladzijden viste je zelf uit de diepe geulen." },
		{ name = "Brief in een fles", text = "Van Ilse, verstopt op het spookschip. \"We leven nog, alle vijf.\" De kapitein heeft hem nooit gevonden." },
		{ name = "Mijnlamp en mijnkaart", text = "De lamp brandt nog steeds. Op de kaart tekende Tobias een ijsschots: \"Daar zijn geen gangen.\"" },
		{ name = "Bevroren dagboek van Bram", text = "Het ijs wil niet smelten, zelfs niet naast de smederij. Bram zegt dat het zo beter leest." },
		{ name = "Piratengoud", text = "Uit de schatkamer achter de gebarsten muur. De schedel zat erbij en kijkt je de hele tijd aan." },
		{ name = "Antenne uit de lagune", text = "Zelf opgehengeld. Er kwam een kleine kwal mee, en die wil er niet meer af." },
		{ name = "Noodzender", text = "Lag diep in het riool en zendt nog steeds uit. Ruikt ook nog steeds naar het riool." },
		{ name = "Tekening van Noor", text = "Een haven met hijskranen en een bliksemschicht. Zonder deze tekening had je de Stormklif nooit gevonden." },
		{ name = "Gloeiend kompas", text = "Wijst niet naar het noorden, maar naar de Lavakust. Wie hem zo gemaakt heeft, weet niemand." },
		{ name = "Steen met coördinaten", text = "Iemand kraste de weg naar de Mistarchipel in het basalt. De steen is nog altijd warm." },
		{ name = "Verrekijker", text = "Hierdoor zag je het lichtsignaal van de laatste haven. Daar waren ze!" },
		{ name = "Tekening van alle vijf", text = "Mara, Bram, Ilse, Tobias en Noor, thuis op jouw eiland. Noor heeft de lijst zelf goud geverfd." },
	} :: { Find },
}

return Finds
