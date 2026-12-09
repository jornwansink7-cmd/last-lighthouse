--!strict
-- Shared UI style: old nautical look (dark wood, brass edges, parchment text, lamp gold).
-- Designed in Figma ("Last Lighthouse UI"); UiKit applies the borders and hover effects.

local MERRIWEATHER = "rbxasset://fonts/families/Merriweather.json"

local Theme = {
	colors = {
		panel = Color3.fromRGB(36, 23, 15), -- dark wood
		row = Color3.fromRGB(58, 39, 24), -- medium wood
		brass = Color3.fromRGB(201, 162, 74), -- panel borders
		brassDark = Color3.fromRGB(126, 95, 39), -- row borders, dividers
		brassHover = Color3.fromRGB(255, 214, 120), -- button border on hover
		text = Color3.fromRGB(241, 228, 198), -- parchment
		textMuted = Color3.fromRGB(183, 164, 127),
		textStroke = Color3.fromRGB(20, 12, 8),
		healthFull = Color3.fromRGB(127, 169, 90),
		healthEmpty = Color3.fromRGB(184, 68, 58),
		danger = Color3.fromRGB(184, 68, 58),
		good = Color3.fromRGB(127, 169, 90),
		info = Color3.fromRGB(127, 182, 201),
		crosshair = Color3.fromRGB(241, 228, 198),
		hit = Color3.fromRGB(255, 200, 90),
		kill = Color3.fromRGB(230, 70, 60),
		oil = Color3.fromRGB(227, 162, 60),
		gold = Color3.fromRGB(255, 200, 90),
		pearl = Color3.fromRGB(230, 238, 246),
		boss = Color3.fromRGB(143, 211, 200),
		relic = Color3.fromRGB(217, 168, 236),
		button = Color3.fromRGB(78, 122, 58),
		buttonDisabled = Color3.fromRGB(86, 58, 36),
	},
	fonts = {
		body = Font.new(MERRIWEATHER, Enum.FontWeight.Regular),
		title = Font.new(MERRIWEATHER, Enum.FontWeight.Bold),
	},
	strokes = {
		panel = 2, -- brass border around panels and menus
		row = 1, -- thin border around rows and cards
		button = 2,
	},
	menuMargin = 40, -- pixels kept free around a menu before it shrinks on small screens
}

return Theme
