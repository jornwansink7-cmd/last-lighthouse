--!strict
-- Currency rewards.

local Economy = {
	startingDoubloons = 0,
	killReward = 5, -- doubloons for the player who kills an enemy
	nightReward = 100, -- doubloons for every player when a night is survived

	-- Testing: when playing in Roblox Studio, players are topped up to at least this many
	-- doubloons and pearls on join. Never used in the real (published) game. Set to 0 to turn off.
	studioDoubloons = 2000,
	studioPearls = 20,
}

return Economy
