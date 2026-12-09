--!strict
-- Shared UI style (colors, fonts). Expanded in Phase 8.

local Theme = {
	colors = {
		panel = Color3.fromRGB(20, 26, 36),
		text = Color3.fromRGB(240, 240, 240),
		healthFull = Color3.fromRGB(88, 196, 110),
		healthEmpty = Color3.fromRGB(214, 64, 58),
		danger = Color3.fromRGB(214, 64, 58),
	},
	fonts = {
		body = Enum.Font.GothamMedium,
		title = Enum.Font.GothamBlack,
	},
}

return Theme
