--!strict
-- Names of the round-state attributes the server sets on ReplicatedStorage.
-- Only WaveService writes them; clients read them to show the HUD.

local GameState = {
	Attributes = {
		Phase = "Phase", -- one of GameState.Phases
		Night = "Night", -- current night number (1-based)
		NightCount = "NightCount", -- nights on this coast
		Wave = "Wave", -- current wave within the night (0 before the first wave)
		WavesPerNight = "WavesPerNight",
		PhaseEndsAt = "PhaseEndsAt", -- workspace:GetServerTimeNow() when the day ends (Day only)
		EnemiesLeft = "EnemiesLeft", -- enemies still to spawn + alive in this wave
	},
	Phases = {
		Day = "Day",
		Night = "Night",
		Result = "Result", -- short pause after a night was survived or lost
	},
	AnnouncementKinds = {
		Info = "Info",
		Good = "Good",
		Bad = "Bad",
	},
}

return GameState
