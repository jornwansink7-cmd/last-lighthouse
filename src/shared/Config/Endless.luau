--!strict
-- Endless mode of Defense (difficulty Difficulty.endless): rounds of waves (DefenseLevels.endless)
-- with the boss at the end of every round, after the first round stronger every wave. It ends when the lighthouse falls,
-- or when everyone chooses to stop during a pause. The rules are in shared/EndlessUtil.

local Endless = {
	-- From the second round on, for every wave (compound: 0.25 = 25% more than the wave before)
	healthPerWave = 0.25, -- five waves: x3
	damagePerWave = 0.04,
	coinsPerWave = 0.18,
	extraEnemies = 0.25, -- every round has this part more enemies than the first one
	maxEnemies = 24, -- in one wave
	bossRepair = 0.15, -- part of the lighthouse's health that comes back when the boss falls

	-- An attachment for everyone after every `attachmentEvery` waves, with the chances of these
	-- difficulties: the first time, the second time, and from then on the last one.
	attachmentEvery = 10,
	topRarity = "Mythic", -- the best rarity endless gives (Divine only from winning on Nightmare)
	attachmentChances = { "Normal", "Hard", "Nightmare" },

	stopKey = Enum.KeyCode.X, -- during a pause; press twice
	stopConfirmTime = 4, -- seconds in which the second press counts

	-- Ranking: the highest wave of every player, one OrderedDataStore per location
	storeName = "EndlessBest_v5_", -- + location id (a new name = an empty board)
	rankingSize = 10,
	rankingStep = 20, -- seconds between reading two locations (DataStore limits)
	boardTime = 8, -- seconds a location stays on the board in the Trofeeënhal
}

return Endless
