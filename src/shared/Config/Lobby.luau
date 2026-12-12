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
	shopMenuSize = Vector2.new(980, 600), -- pixels (shrinks on small screens)

	-- Location menu at the harbour (opens after upgrade Harbor)
	harborUpgradeId = "Harbor",
	boatPartName = "MotorboatHull", -- part in Lobby.Upgrades.Harbor.Restored with the "Uitvaren" prompt
	locationMenuSize = Vector2.new(1180, 720), -- pixels (shrinks on small screens)
	locationMenuCloseDistance = 20, -- studs
	sailCooldown = 5, -- seconds between two "Vertrekken" requests of a player

	-- Story menu at the old rowboat (from the start)
	rowboatPartName = "OldRowboat", -- part in Lobby.Island with the "Uitvaren" prompt

	-- Workbench (opens after upgrade Workbench): attachments on weapons
	workbenchUpgradeId = "Workbench",
	benchPartName = "Bench", -- part in Lobby.Upgrades.Workbench.Restored with the "Werkbank" prompt
	workbenchMenuSize = Vector2.new(1120, 640), -- pixels (shrinks on small screens)
	workbenchCloseDistance = 16, -- studs
	scrapConfirmSeconds = 3, -- seconds the "Zeker?" button stays before it resets

	-- Walking in the lobby (upgrade PathsAndStairs adds Upgrades.effects.lobbyWalkSpeedBonus)
	baseWalkSpeed = 16, -- studs per second
	pathsUpgradeId = "PathsAndStairs",

	-- Trofeeënhal (upgrade TrophyHall): statues of defeated bosses and the kills ranking
	trophyHallUpgradeId = "TrophyHall",
	leaderboardStoreName = "TotalKills_v1", -- OrderedDataStore with everyone's total kills
	leaderboardSize = 10, -- names on the board
	leaderboardRefresh = 120, -- seconds between two updates of the board (DataStore limits)
	leaderboardJoinDelay = 10, -- seconds after someone joins before the board updates once extra
	-- Statues stand in rows in front of the hall (Restored.Body), the board hangs on its east wall.
	trophyRowDistances = { 5, 9 }, -- studs in front of the hall's front wall, one per row
	trophySpacing = 3, -- studs between two pedestals in a row
	rankingBoardSize = Vector2.new(10, 7), -- studs (width, height)
	pedestalSize = Vector3.new(2, 1.2, 2), -- studs
	statueColor = Color3.fromRGB(205, 170, 90),
	emptyPedestalColor = Color3.fromRGB(90, 90, 95),

	-- Restore effect (client only)
	restoreEffectTime = 1.2, -- seconds of dust and sparks before the restored model shows
	restoreFadeTime = 0.8, -- seconds the restored model takes to fade in
	dustColor = Color3.fromRGB(190, 175, 150),
	sparkColor = Color3.fromRGB(255, 210, 120),
	restoreSoundId = "rbxasset://sounds/electronicpingshort.wav",
	dustSoundId = "rbxasset://sounds/swoosh.wav",
}

return Lobby
