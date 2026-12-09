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
	},
	PlayerAttributes = {
		IsLightKeeper = "IsLightKeeper",
		Doubloons = "Doubloons",
		DataLoaded = "DataLoaded", -- true once the player's saved data is loaded
		Driftwood = "Driftwood",
		Pearls = "Pearls",
		FireRate = "FireRate", -- the player's fire rate including mods (for the client cooldown)
	},
	AnnouncementKinds = {
		Info = "Info",
		Good = "Good",
		Bad = "Bad",
	},
}

return GameState
