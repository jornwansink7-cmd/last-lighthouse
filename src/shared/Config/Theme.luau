--!strict
-- Shared UI style (colors, fonts). Expanded in Phase 8.

local Theme = {
	colors = {
		panel = Color3.fromRGB(20, 26, 36),
		text = Color3.fromRGB(240, 240, 240),
		textMuted = Color3.fromRGB(170, 176, 186),
		healthFull = Color3.fromRGB(88, 196, 110),
		healthEmpty = Color3.fromRGB(214, 64, 58),
		danger = Color3.fromRGB(214, 64, 58),
		good = Color3.fromRGB(110, 210, 130),
		info = Color3.fromRGB(150, 190, 255),
		crosshair = Color3.fromRGB(255, 255, 255),
		hit = Color3.fromRGB(255, 214, 90),
		kill = Color3.fromRGB(230, 70, 60),
		oil = Color3.fromRGB(236, 178, 64),
		gold = Color3.fromRGB(255, 205, 80),
		pearl = Color3.fromRGB(225, 235, 255),
		boss = Color3.fromRGB(150, 215, 210),
		relic = Color3.fromRGB(240, 190, 255),
		button = Color3.fromRGB(46, 120, 84),
		buttonDisabled = Color3.fromRGB(70, 74, 82),
		row = Color3.fromRGB(32, 40, 54),
	},
	fonts = {
		body = Enum.Font.GothamMedium,
		title = Enum.Font.GothamBlack,
	},
}

return Theme
