--!strict
-- Place ids and party settings.
-- Fill in the ids from the Creator Dashboard (Creations -> your game -> Places).
-- While an id is 0, teleporting is skipped and players get a message instead.

-- What the lobby sends along when it teleports players to a Defense match. The Defense place
-- checks it against the player's saved progress (it passes through the client).
export type DefenseTeleportData = {
	locationId: string, -- Config/DefenseLocations
	difficultyId: string, -- Config/Difficulty
	party: { number }?, -- user ids of everyone who sails along (co-op health scaling)
}

-- What the lobby sends along to a Story match (checked against the saved progress there too).
export type StoryTeleportData = {
	stage: number, -- Config/StoryStages
	party: { number }?, -- user ids of everyone who sails along
}

local Places = {
	lobbyPlaceId = 0, -- the start place (your island)
	defensePlaceId = 0, -- Defense mode
	storyPlaceId = 0, -- Story mode

	maxPartySize = 4,
	-- Party = everyone standing this close to the boat while the leader has the menu open.
	partyRadius = 16, -- studs from the boat part
	partyRefresh = 0.5, -- seconds between two party updates

	-- How long to wait before trying a failed teleport again, and how often.
	teleportRetryDelay = 2, -- seconds
	teleportRetries = 2,
	-- After "Terug naar eiland", how long before the button can start another teleport.
	returnCooldown = 10, -- seconds
}

return Places
