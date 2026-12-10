--!strict
-- Shared UI style: dark panels with gold borders, fantasy serif fonts, parchment for menus.
-- UiKit applies the borders and hover effects.

local GRENZE_GOTISCH = "rbxasset://fonts/families/GrenzeGotisch.json"
local FONDAMENTO = "rbxasset://fonts/families/Fondamento.json"

local UiTheme = {
	colors = {
		panel = Color3.fromRGB(24, 20, 28), -- dark HUD panel
		row = Color3.fromRGB(40, 33, 38), -- rows and cards inside a panel
		parchment = Color3.fromRGB(236, 216, 170), -- menu pages (location choice, shop)
		parchmentText = Color3.fromRGB(58, 38, 22),
		gold = Color3.fromRGB(214, 170, 82), -- panel borders, diamonds
		goldDark = Color3.fromRGB(128, 94, 40), -- row borders, dividers
		goldHover = Color3.fromRGB(255, 218, 120), -- button border on hover
		text = Color3.fromRGB(244, 234, 214),
		textMuted = Color3.fromRGB(170, 158, 140),
		textStroke = Color3.fromRGB(14, 10, 12),
		healthFull = Color3.fromRGB(110, 200, 90),
		healthEmpty = Color3.fromRGB(200, 60, 55),
		danger = Color3.fromRGB(200, 60, 55),
		good = Color3.fromRGB(110, 200, 90),
		info = Color3.fromRGB(110, 200, 220),
		crosshair = Color3.fromRGB(255, 255, 255),
		hit = Color3.fromRGB(255, 200, 90),
		weakPoint = Color3.fromRGB(80, 240, 230), -- damage numbers on a boss weak point
		kill = Color3.fromRGB(230, 70, 60),
		coin = Color3.fromRGB(255, 200, 70),
		wave = Color3.fromRGB(245, 140, 30), -- the wave diamond
		boss = Color3.fromRGB(220, 60, 50),
		button = Color3.fromRGB(214, 170, 82),
		buttonText = Color3.fromRGB(30, 20, 12),
		buttonDisabled = Color3.fromRGB(60, 50, 50),
	},
	fonts = {
		title = Font.new(GRENZE_GOTISCH, Enum.FontWeight.Bold), -- headings, numbers, buttons
		body = Font.new(FONDAMENTO, Enum.FontWeight.Regular), -- normal text
	},
	strokes = {
		panel = 2, -- gold border around panels and menus
		row = 1, -- thin border around rows and cards
		button = 2,
	},
	menuMargin = 40, -- pixels kept free around a menu before it shrinks on small screens
}

return UiTheme
