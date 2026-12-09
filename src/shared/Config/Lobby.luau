--!strict
-- The lobby island: upgrade boards and the restore effect.

local Lobby = {
	theme = "Lobby", -- key in Config/Themes

	-- Upgrade boards
	promptHoldTime = 0.6, -- seconds to hold "Herstellen"
	promptDistance = 10, -- studs
	nextBoardGlowColor = Color3.fromRGB(255, 205, 110),

	-- Restore effect (client only)
	restoreEffectTime = 1.2, -- seconds of dust and sparks before the restored model shows
	restoreFadeTime = 0.8, -- seconds the restored model takes to fade in
	dustColor = Color3.fromRGB(190, 175, 150),
	sparkColor = Color3.fromRGB(255, 210, 120),
	restoreSoundId = "rbxasset://sounds/electronicpingshort.wav",
	dustSoundId = "rbxasset://sounds/swoosh.wav",
}

return Lobby
