--!strict
-- The lobby island: upgrade boards and the restore effect.

local Lobby = {
	theme = "Lobby", -- key in Config/Themes

	-- Upgrade boards
	promptHoldTime = 0.6, -- seconds to hold "Herstellen"
	promptDistance = 10, -- studs
	nextBoardGlowColor = Color3.fromRGB(255, 205, 110),

	-- Menus of the smithy (see Config/Chests)
	smithyCloseDistance = 16, -- studs: the menu closes when you walk this far from where you opened it

	-- Location menu at the harbour (opens after upgrade Harbor)
	harborUpgradeId = "Harbor",
	boatPartName = "MotorboatHull", -- part in Lobby.Upgrades.Harbor.Restored with the "Uitvaren" prompt
	boatPromptDistance = 13, -- studs: the boat lies beside the pier, below you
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
	trophyRowDistances = { 4, 9 }, -- studs in front of the hall's front wall, one per row
	trophyRowHeights = { 3.2, 1.2 }, -- studs a pedestal is high, per row: the back row stands above the front row
	trophyLight = { color = Color3.fromRGB(255, 225, 180), brightness = 1.2, range = 26, distance = 14, height = 8 }, -- in front of the statues
	trophySpacing = 3.9, -- studs between two pedestals in a row
	trophyOffset = -3.5, -- studs the rows are moved sideways (x), away from the sign of the hall
	rankingBoardSize = Vector2.new(10, 7), -- studs (width, height)
	pedestalSize = Vector2.new(2.2, 2.2), -- studs (width, depth)
	statueSize = Vector2.new(3.2, 3.4), -- studs a boss statue fits in (width, height)
	statueDistance = 70, -- studs from the hall: only then the statues load and show (they are detailed)
	statueColor = Color3.fromRGB(205, 170, 90), -- placeholder statue, while or when the real one cannot load
	emptyPedestalColor = Color3.fromRGB(90, 90, 95),

	-- Restore effect (client only)
	restore = {
		sinkTime = 1, -- seconds the ruin takes to sink away
		sinkDepth = 14, -- studs it sinks
		buildTime = 2, -- seconds in which the pieces of the new building start, one after the other
		pieceTime = 0.5, -- seconds one piece takes to reach its place
		riseDepth = 6, -- studs a piece comes up from under the ground
		highPiece = 4, -- studs above the lowest piece: higher pieces (roofs) come down instead
		dropHeight = 7, -- studs they come down
		maxModels = 4, -- spots with more models than this (the paths) go up model by model
		sortPieces = 20, -- spots with more pieces than this keep the order of Config/LobbyModels
		dustPerPiece = 8,
		blowGap = 0.3, -- seconds between two hammer blows at least
	},
	dustColor = Color3.fromRGB(190, 175, 150),
	sparkColor = Color3.fromRGB(255, 210, 120),
}

return Lobby
