--!strict
-- Currency rewards.

local Economy = {
	startingDoubloons = 0,
	killReward = 5, -- doubloons for the player who kills an enemy
	nightReward = 100, -- doubloons for every player when a night is survived

	-- Testing: when playing in Roblox Studio, doubloons and pearls are SET to these values on join
	-- (also overwriting saved test data). Never used in the real (published) game. nil = leave as is.
	studioDoubloons = 0 :: number?,
	studioPearls = nil :: number?,
}

return Economy
