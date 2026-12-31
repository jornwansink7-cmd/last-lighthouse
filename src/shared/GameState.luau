--!strict
-- Names of the attributes the server sets (on ReplicatedStorage, enemies and players).
-- Only the server writes them; clients read them to show the HUD.

local GameState = {
	-- On ReplicatedStorage
	Attributes = {
		PlaceKind = "PlaceKind", -- one of GameState.PlaceKinds, set by the place's server script at startup
		-- Written by LighthouseService (Defense)
		LightOn = "LightOn", -- the beam is shining right now
		BeamYaw = "BeamYaw", -- degrees; 0 points towards +Z (the sea)
		BeamRange = "BeamRange", -- studs, including upgrade bonuses
		BeamColor = "BeamColor", -- Color3 of the light beam (nil = normal)
		BeamAngle = "BeamAngle", -- degrees, including upgrade bonuses
		LightKeeper = "LightKeeper", -- UserId of the Light Keeper, 0 when nobody
		-- Written by DefenseMatchService (Defense)
		LighthouseHealth = "LighthouseHealth",
		LighthouseMaxHealth = "LighthouseMaxHealth",
		LocationId = "LocationId", -- Defense location being played (Config/DefenseLocations)
		LocationName = "LocationName",
		DifficultyId = "DifficultyId", -- Config/Difficulty
		DifficultyName = "DifficultyName",
		-- Written by StoryMatchService (Story); it also writes MatchState, MatchKills and MatchCoins
		StoryStage = "StoryStage", -- stage number being played
		StoryStageName = "StoryStageName",
		Objective = "Objective", -- what to do now, shown at the top of the screen
		-- Written by ExpeditionMatchService (Schrootexpeditie); it also writes MatchState, Objective, MatchKills and MatchCoins
		ExpeditionArea = "ExpeditionArea", -- area id being played (Config/Expeditions)
		ExpeditionAreaName = "ExpeditionAreaName",
		ExtractionEndsAt = "ExtractionEndsAt", -- workspace:GetServerTimeNow() when the called boat arrives (0 = not called)
		BoatLeavesAt = "BoatLeavesAt", -- workspace:GetServerTimeNow() when the waiting boat leaves (0 = no boat)
		-- Written by WaveService (Defense)
		MatchState = "MatchState", -- one of GameState.MatchStates
		Wave = "Wave", -- highest wave started so far (0 before the first)
		WaveCount = "WaveCount", -- waves to win (0 = endless)
		DefenseLevel = "DefenseLevel", -- level being played (0 = endless mode)
		BossTrophy = "BossTrophy", -- false: this boss gets no statue in the Trofeeënhal
		WavesBeaten = "WavesBeaten", -- endless: waves beaten this match
		StoppedByPlayers = "StoppedByPlayers", -- endless: ended because everyone chose to stop
		ActiveWaves = "ActiveWaves", -- waves running right now
		EnemiesLeft = "EnemiesLeft", -- enemies of the running waves not yet defeated (spawned or not)
		EnemiesTotal = "EnemiesTotal", -- enemies of the running waves in total (for the bar)
		PauseEndsAt = "PauseEndsAt", -- workspace:GetServerTimeNow() when the next wave starts by itself (0 = no pause)
		BellReady = "BellReady", -- true when shooting the bell starts a wave
		MatchKills = "MatchKills", -- enemies defeated this match
		WinBonus = "WinBonus", -- Defense: coins of MatchCoins that were the bonus for winning (DefenseLevels.winBonus)
		MatchCoins = "MatchCoins", -- coins each player earned this match
		-- Written by the Boss role while a boss is alive (BossName = "" when none)
		BossName = "BossName",
		BossHealth = "BossHealth",
		BossMaxHealth = "BossMaxHealth",
		BossId = "BossId", -- key in Config/Bosses of the boss this match uses (set by the Boss role)
		BossGuarded = "BossGuarded", -- true while the boss of level 5 cannot be hurt (match/server/BossTricks)
		BossRaging = "BossRaging", -- true while the boss of level 7 is furious (match/server/BossRage)
		StandUpEndsAt = "StandUpEndsAt", -- story: workspace:GetServerTimeNow() when the match is lost unless somebody stands up (0 = no clock)
		RepairUsed = "RepairUsed", -- Defense: true once the lighthouse was repaired with the shop this match
		SearchStep = "SearchStep", -- story: "<step id>:<kind>" of the step being played ("" = none; Config/StorySearch)
		SearchLight = "SearchLight", -- story: true while a step needs the flashlight (marks)
		BossDark = "BossDark", -- true while De Spookkapitein puts out all light (Config/BossSpecials LightsOut): everyone has a flashlight
		StormOutage = "StormOutage", -- true while the storm has knocked out the lights (story stage 12, Wolkeneiland)
		SurvivorsFollowing = "SurvivorsFollowing", -- true once the survivors walk with the players (story stage 15)
		-- Lobby: the Trofeeënhal ranking, JSON list of { name, kills } (best first); "" = not available
		KillsLeaderboard = "KillsLeaderboard",
		FilmTheme = "FilmTheme", -- lobby, set by the client itself: key of Config/Sounds.ambience while the opening film plays ("" = no film)
		Supporters = "Supporters", -- lobby: JSON list of the names on the support board
		EndlessRanking = "EndlessRanking", -- lobby: JSON, location id -> best players (EndlessUtil.Ranking)
	},
	-- On enemy models
	EnemyAttributes = {
		InLight = "InLight", -- true while the enemy stands in the beam
		InWater = "InWater", -- true while the enemy wades through SlowWater (story stage 3)
		BaseWalkSpeed = "BaseWalkSpeed", -- walk speed before the light or a weapon slows it
		Slowed = "Slowed", -- true while a weapon slows the enemy
		Burning = "Burning", -- true while the enemy burns
		Climbing = "Climbing", -- true while it climbs up a ledge or out of the water (the client moves the arms)
		Attacks = "Attacks", -- goes up by one for every attack (the client plays the motion)
		Special = "Special", -- bosses: "<id in Bosses.attacks>:<number>", changes with every special attack (the client plays the motion)
		Guarded = "Guarded", -- true while nothing hurts the enemy (match/server/BossTricks)
		BodyScale = "BodyScale", -- Model:GetScale() of a body that was made smaller during the match
		Role = "Role", -- role id (Config/Enemies.roles), set by EnemyService
		ModelId = "ModelId", -- key in Config/EnemyMeshes.models, set by EnemyModels (placeholders have none)
	},
	-- On players
	PlayerAttributes = {
		DataLoaded = "DataLoaded", -- true once the player's saved data is loaded
		Coins = "Coins",
		UpgradesBought = "UpgradesBought", -- how many lobby upgrades are bought (they go in order)
		OwnedWeapons = "OwnedWeapons", -- comma-separated weapon ids
		Chests = "Chests", -- JSON: story stage (and difficulty) -> unopened weapon chests (see shared/ChestUtil)
		Loadout = "Loadout", -- comma-separated weapon ids taken into a match (slot 1, slot 2)
		LoadoutSlots = "LoadoutSlots", -- how many loadout slots the player has (1, or 2 after Arsenal)
		ActiveSlot = "ActiveSlot", -- match: loadout slot of the weapon in the player's hands
		StoryStageCleared = "StoryStageCleared", -- highest story stage cleared (0 = none)
		StoryModes = "StoryModes", -- JSON: story stage -> difficulties cleared there, when more than Normal (see shared/StoryProgress)
		DefenseLevels = "DefenseLevels", -- JSON: location id -> levels won there, all difficulties together (see shared/DefenseProgress)
		EndlessBest = "EndlessBest", -- JSON: location id -> most waves beaten in endless mode
		MatchRecord = "MatchRecord", -- match: this player beat their own endless record
		MatchUnlocks = "MatchUnlocks", -- match: what winning unlocked or gave this player (lines of text, "" = nothing)
		IsLightKeeper = "IsLightKeeper",
		BossCold = "BossCold", -- 0..1 while a boss brings frost (Config/BossSpecials Freeze); 1 = frozen
		BossSick = "BossSick", -- true while a boss has infected this player (Config/BossSpecials Infection)
		IntroSeen = "IntroSeen", -- false: the opening film still has to be shown (lobby)
		AutoFire = "AutoFire", -- false: on a touch screen the weapon does not fire by itself
		Graphics = "Graphics", -- JSON: kind of device -> how much the game draws there (Config/Graphics)
		WeaponId = "WeaponId", -- the weapon in the player's hands
		FireRate = "FireRate", -- the weapon's fire rate including attachments (for the client cooldown)
		AttachmentData = "AttachmentData", -- JSON: the player's attachments and what sits on each weapon (see shared/AttachmentUtil)
		MatchChest = "MatchChest", -- match: JSON of the chests this player got for winning Story ("" = none; see ChestUtil.encodeReward)
		MatchAttachment = "MatchAttachment", -- match: JSON of the attachment this player got for winning Defense ("" = none; see WaveService)
		PartyMembers = "PartyMembers", -- lobby, on a party leader: comma-separated user ids of the party (leader first; "" = no party)
		PartyLeader = "PartyLeader", -- lobby, on a party member: user id of the leader who chooses (0 = not in a party)
		TotalKills = "TotalKills", -- enemies this player finished off, all matches together
		BossesDefeated = "BossesDefeated", -- JSON list of boss names this player helped defeat (Trofeeënhal statues)
		FindsSeen = "FindsSeen", -- finds of the Story already looked at in the finds corner (0-15)
		SurvivorsRescued = "SurvivorsRescued", -- true once story stage 15 is won: the survivors live on the island
		Scrap = "Scrap", -- Schroot: the second currency, from the Schrootexpeditie
		ExpeditionModes = "ExpeditionModes", -- JSON: area id -> difficulties they got away from there, when more than Normal (see shared/ExpeditionProgress)
		ExpeditionCleared = "ExpeditionCleared", -- how many expedition areas the player got away from (they open in order)
		Quests = "Quests", -- JSON: today's assignments (see shared/QuestUtil)
		Wheel = "Wheel", -- JSON: last free spin, days in a row, extra spins (see shared/WheelUtil)
		HoldMoney = "HoldMoney", -- set by the client itself: true while the wheel turns, so the counters do not give the prize away
		Titles = "Titles", -- comma-separated ids of the titles this player earned (see shared/TitleUtil)
		Title = "Title", -- id of the title above their head ("" = none)
		Passes = "Passes", -- comma-separated ids of the shop passes this player has (see shared/ShopUtil)
		ShopCredits = "ShopCredits", -- JSON: shop products bought and not used yet ("" = none)
		PaidChance = "PaidChance", -- true: Roblox allows this player paid random items, so coins and Schroot are for sale
		ShopGoods = "ShopGoods", -- JSON: what they bought for good, the beam colour and the pet that walks along (see shared/ShopUtil)
		InventoryLimit = "InventoryLimit", -- how many attachments fit in the player's chest
		StandUpOffer = "StandUpOffer", -- story: true while this fallen player may stand up again
		TitleStats = "TitleStats", -- JSON: the numbers the titles count
		Potion = "Potion", -- the potion this player has: "<kind>:<matches left>", "" = none (see shared/PotionUtil)
		MatchPotion = "MatchPotion", -- match: kind of the potion that works right now ("" = none)
		PotionCoins = "PotionCoins", -- match: coins the potion added to MatchCoins for this player
		Guide = "Guide", -- comma-separated: what the guide for new players showed (see shared/GuideUtil)
		-- Schrootexpeditie match
		Backpack = "Backpack", -- scrap carried this run, not saved until you get away
		Downed = "Downed", -- true while the player lies down and can be helped up
		DownedEndsAt = "DownedEndsAt", -- workspace:GetServerTimeNow() when a fallen player is out
		RunResult = "RunResult", -- "" while playing, "Extracted" (got away) or "Out" (fell)
		RunScrap = "RunScrap", -- scrap saved at the end of the run
		Untargetable = "Untargetable", -- true: enemies ignore and cannot hurt this player (downed, got away)
		-- Story search (Config/StorySearch)
		Carrying = "Carrying", -- name of the item this player carries ("" = nothing): no shooting, enemies come for them
		Breath = "Breath", -- air left under water, 0..1 (1 = full)
	},
	-- On players: the saved volumes (0..1), one per group of Config/Sounds
	VolumeAttributes = {
		Effects = "VolumeEffects",
		Ambience = "VolumeAmbience",
		Music = "VolumeMusic",
	} :: { [string]: string },
	MatchStates = {
		Waiting = "Waiting", -- before the first wave: shoot the bell
		Playing = "Playing",
		Won = "Won",
		Lost = "Lost",
	},
	PlaceKinds = {
		Lobby = "Lobby",
		Defense = "Defense",
		Story = "Story",
		Expedition = "Expedition",
	},
	AnnouncementKinds = {
		Info = "Info",
		Good = "Good",
		Bad = "Bad",
	},
}

return GameState
