--!strict
-- The lobby island: upgrade boards and the restore effect.

local Lobby = {
	theme = "Lobby", -- key in Config/Themes

	-- Upgrade boards
	promptDistance = 10, -- studs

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
	rowboatPromptDistance = 14, -- studs: from the whole width of the pier

	-- Workbench (opens after upgrade Workbench): attachments on weapons
	workbenchUpgradeId = "Workbench",
	benchPartName = "Bench", -- part in Lobby.Upgrades.Workbench.Restored with the "Werkbank" prompt
	workbenchMenuSize = Vector2.new(1160, 720), -- pixels (shrinks on small screens)
	upgradeMenuSize = Vector2.new(860, 660), -- pixels: the menu of the ghost fisherman (UpgradeMenuController)
	findsMenuSize = Vector2.new(1160, 720), -- pixels: the finds of the Story (FindsMenuController)
	questMenuSize = Vector2.new(860, 580), -- pixels: assignments at the notice board (QuestMenuController)
	workbenchCloseDistance = 16, -- studs
	catalogMenuSize = Vector2.new(1160, 720), -- list of all attachments (button in the workbench)
	catalogSpin = 0.6, -- radians per second the attachment turns in its window
	-- The weapon at the crow and the wizard on which you choose a kind of attachment (AttachmentKinds).
	attachmentKinds = {
		weapon = "ServiceRifle",
		rarity = "Epic", -- look of the attachments on it
		tier = "D",
		height = 0.25, -- how far you look down on it
		closer = 0.45, -- studs nearer than the whole weapon needs
		photoHeight = 212, -- pixels
		labelHeight = 26,
		labelWidth = { Sight = 84, Barrel = 78, Magazine = 110, Foregrip = 112, RearGrip = 134, Stock = 74, Laser = 80 } :: { [string]: number },
		-- Middle of each label, as a fraction of the photo.
		labels = {
			Stock = Vector2.new(0.11, 0.1),
			Sight = Vector2.new(0.34, 0.1),
			Laser = Vector2.new(0.77, 0.15),
			Barrel = Vector2.new(0.89, 0.72),
			Foregrip = Vector2.new(0.78, 0.9),
			Magazine = Vector2.new(0.33, 0.9),
			RearGrip = Vector2.new(0.17, 0.72),
		} :: { [string]: Vector2 },
	},
	scrapConfirmSeconds = 3, -- seconds the "Zeker?" button stays before it resets

	-- Walking in the lobby (upgrade Boathouse, with the paths, adds Upgrades.effects.lobbyWalkSpeedBonus)
	baseWalkSpeed = 16, -- studs per second
	pathsUpgradeId = "Boathouse",

	-- Trofeeënhal (upgrade TrophyHall): statues of defeated bosses and the kills ranking
	trophyHallUpgradeId = "TrophyHall",
	leaderboardStoreName = "TotalKills_v5", -- OrderedDataStore with everyone's total kills (a new name = an empty board)
	leaderboardSize = 10, -- names on the board
	leaderboardRefresh = 120, -- seconds between two updates of the board (DataStore limits)
	leaderboardJoinDelay = 10, -- seconds after someone joins before the board updates once extra
	-- Statues stand on the plinths inside the hall, the ranking hangs on its back wall. Both from
	-- LobbyModels.spots.TrophyHall.position; the plinths: plinth_spots in assets/blender/island_shapes_d.py.
	-- `at` = middle of the plinth's top, `turn` = degrees (0 = looks to -Z, the door). In the order of
	-- the bosses: Defense locations 1-10 along the side walls, then the three story bosses at the back.
	trophyPlinths = {
		{ at = Vector3.new(7.6, 2, -6.4), turn = 90 },
		{ at = Vector3.new(7.6, 2, -3.2), turn = 90 },
		{ at = Vector3.new(7.6, 2, 0), turn = 90 },
		{ at = Vector3.new(7.6, 2, 3.2), turn = 90 },
		{ at = Vector3.new(7.6, 2, 6.4), turn = 90 },
		{ at = Vector3.new(-8, 2, -6.4), turn = -90 },
		{ at = Vector3.new(-8, 2, -3.2), turn = -90 },
		{ at = Vector3.new(-8, 2, 0), turn = -90 },
		{ at = Vector3.new(-8, 2, 3.2), turn = -90 },
		{ at = Vector3.new(-8, 2, 6.4), turn = -90 },
		{ at = Vector3.new(4.8, 2, 8.8), turn = 0 },
		{ at = Vector3.new(0, 2, 8.8), turn = 0 },
		{ at = Vector3.new(-4.8, 2, 8.8), turn = 0 },
	},
	-- Two boards side by side: most kills, and the endless mode of Defense (one location after another).
	-- `at` = middle of the face (looks to -Z); studs
	rankingBoard = { at = Vector3.new(3.9, 8, 9.55), size = Vector2.new(7.2, 4) },
	endlessBoard = { at = Vector3.new(-3.9, 8, 9.55), size = Vector2.new(7.2, 4) },
	statueSize = Vector2.new(2.4, 3.2), -- studs a boss statue fits in (width, height)
	statueDistance = 70, -- studs from the hall: only then the statues load and show (they are detailed)
	statueColor = Color3.fromRGB(205, 170, 90), -- placeholder statue, while or when the real one cannot load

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
	-- After buying at the ghost fisherman the camera flies to the building (lobby/client/RestoreCamera)
	restoreCamera = {
		flyTime = 1.2, -- seconds to the building
		holdTime = 1.2, -- seconds it looks at the finished building
		backTime = 1, -- seconds back to the player
		elevation = 24, -- degrees the camera looks down
		sizeFactor = 0.8, -- distance = the biggest side of the building times this, plus padding
		padding = 8, -- studs
		minDistance = 24, -- studs
		middleRadius = 8, -- studs: a spot this close to the middle of the island is watched from the south
		towerRadius = 14, -- studs round the middle of the island: the camera never goes in there (the lighthouse)
		turns = { 0, 20, -20, 40, -40, 60, -60, 80, -80, 105, -105 }, -- degrees it tries to look past what stands in the way
		clearance = 2, -- studs free round the camera
		arcHeight = 14, -- studs a long flight goes up, over the roofs
		arcFrom = 40, -- studs: a flight at least this far
		focusRadius = 30, -- studs around the spot: further pieces (a slice of the square) do not count
	},
	dustColor = Color3.fromRGB(190, 175, 150),
	sparkColor = Color3.fromRGB(255, 210, 120),
}

return Lobby
