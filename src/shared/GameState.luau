--!strict
-- Names of the round-state attributes the server sets on ReplicatedStorage.
-- Only the server writes them; clients read them to show the HUD.

local GameState = {
	Attributes = {
		Phase = "Phase", -- one of GameState.Phases
		Night = "Night", -- current night number (1-based)
		NightCount = "NightCount", -- nights on this coast
		Wave = "Wave", -- current wave within the night (0 before the first wave)
		WavesPerNight = "WavesPerNight",
		PhaseEndsAt = "PhaseEndsAt", -- workspace:GetServerTimeNow() when the day ends (Day only)
		EnemiesLeft = "EnemiesLeft", -- enemies still to spawn + alive in this wave

		-- Written by LighthouseService
		Oil = "Oil",
		MaxOil = "MaxOil",
		LightOn = "LightOn",
		BeamYaw = "BeamYaw", -- degrees; 0 points towards +Z (the sea)
		LightKeeper = "LightKeeper", -- UserId of the Light Keeper, 0 when nobody

		-- Written by LootService
		HighTide = "HighTide", -- true on high-tide days

		-- Written by LighthouseService
		LensType = "LensType", -- active lens in the beam: "" or a key in Config/Lenses

		-- Written by DifficultyService / RelicService / BossService
		Difficulty = "Difficulty", -- key in Config/Difficulty
		Relics = "Relics", -- active relic ids, comma separated
		BossName = "BossName",
		BossHealth = "BossHealth",
		BossMaxHealth = "BossMaxHealth", -- 0 when no boss fight is going on

		-- Written by CoastService / WaveService
		Coast = "Coast", -- key in Config/Coasts
		RunOver = "RunOver", -- true during the result after the coast was won or lost
	},
	Phases = {
		Day = "Day",
		Night = "Night",
		Result = "Result", -- short pause after a night was survived or lost
	},
	-- Attributes on enemy models and players
	EnemyAttributes = {
		InLight = "InLight", -- true while the enemy stands in the beam
		BaseWalkSpeed = "BaseWalkSpeed", -- walk speed before the light slows it
		Armor = "Armor", -- 0-1: damage reduction while not in the beam
		RewardMultiplier = "RewardMultiplier", -- times the normal kill reward
	},
	PlayerAttributes = {
		IsLightKeeper = "IsLightKeeper",
		Doubloons = "Doubloons",
		DataLoaded = "DataLoaded", -- true once the player's saved data is loaded
		Driftwood = "Driftwood",
		Pearls = "Pearls",
		FireRate = "FireRate", -- the player's fire rate including mods (for the client cooldown)
		WeaponId = "WeaponId", -- the weapon in the player's hands
		OwnedWeapons = "OwnedWeapons", -- comma-separated weapon ids the player owns
		LobbyCoast = "LobbyCoast", -- lobby only: coast id of the pier group the player is in, "" when none
	},
	-- Attributes on the lobby piers (Workspace.Lobby.Piers.Pier_<coastId>)
	PierAttributes = {
		Members = "Members", -- players in the group
		EndsAt = "EndsAt", -- workspace:GetServerTimeNow() when the boat leaves, 0 when no countdown
		Status = "Status", -- extra message, e.g. when teleporting failed
	},
	AnnouncementKinds = {
		Info = "Info",
		Good = "Good",
		Bad = "Bad",
	},
}

return GameState
