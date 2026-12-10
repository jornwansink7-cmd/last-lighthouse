--!strict
-- The lobby island: upgrade boards and the restore effect.

local Lobby = {
	theme = "Lobby", -- key in Config/Themes

	-- Upgrade boards
	promptHoldTime = 0.6, -- seconds to hold "Herstellen"
	promptDistance = 10, -- studs
	nextBoardGlowColor = Color3.fromRGB(255, 205, 110),

	-- Weapon shop menu
	shopCloseDistance = 16, -- studs: the menu closes when you walk this far from where you opened it
	shopMenuSize = Vector2.new(840, 540), -- pixels (shrinks on small screens)

	-- Location menu at the harbour (opens after upgrade Harbor)
	harborUpgradeId = "Harbor",
	boatPartName = "MotorboatHull", -- part in Lobby.Upgrades.Harbor.Restored with the "Uitvaren" prompt
	locationMenuSize = Vector2.new(900, 640), -- pixels (shrinks on small screens)
	locationMenuCloseDistance = 20, -- studs
	sailCooldown = 5, -- seconds between two "Vertrekken" requests of a player

	-- Story menu at the old rowboat (from the start)
	rowboatPartName = "OldRowboat", -- part in Lobby.Island with the "Uitvaren" prompt

	-- Workbench (opens after upgrade Workbench): attachments on weapons
	workbenchUpgradeId = "Workbench",
	benchPartName = "Bench", -- part in Lobby.Upgrades.Workbench.Restored with the "Werkbank" prompt
	workbenchMenuSize = Vector2.new(1080, 600), -- pixels (shrinks on small screens)
	workbenchCloseDistance = 16, -- studs
	scrapConfirmSeconds = 3, -- seconds the "Zeker?" button stays before it resets

	-- Restore effect (client only)
	restoreEffectTime = 1.2, -- seconds of dust and sparks before the restored model shows
	restoreFadeTime = 0.8, -- seconds the restored model takes to fade in
	dustColor = Color3.fromRGB(190, 175, 150),
	sparkColor = Color3.fromRGB(255, 210, 120),
	restoreSoundId = "rbxasset://sounds/electronicpingshort.wav",
	dustSoundId = "rbxasset://sounds/swoosh.wav",
}

return Lobby
