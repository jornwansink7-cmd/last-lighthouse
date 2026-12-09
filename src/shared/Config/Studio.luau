--!strict
-- Test settings. They ONLY work in Roblox Studio (RunService:IsStudio()) and never in the real game.
-- nil = off: the player's saved data is used.

local Studio = {
	coins = 1000 :: number?, -- set the player's coins to exactly this when joining
	upgradesBought = 0 :: number?, -- pretend the first N lobby upgrades are bought (0-15)
	storyStageCleared = nil :: number?, -- pretend story stages 1..N are cleared (unlocks weapons in the shop)

	-- Match places started directly in Studio (without teleport data from the lobby):
	defenseLocation = "NeonLighthouse", -- key in Config/DefenseLocations
	difficulty = "Normal", -- key in Config/Difficulty
	storyStage = 1,
	startWave = 1, -- Defense: begin at this wave
}

return Studio
