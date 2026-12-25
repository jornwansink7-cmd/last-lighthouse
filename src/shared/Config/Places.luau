--!strict
-- Place ids and party settings.
-- Fill in the ids from the Creator Dashboard (Creations -> your game -> Places).
-- While an id is 0, teleporting is skipped and players get a message instead.

-- What the lobby sends along when it teleports players to a Defense match. The Defense place
-- checks it against the player's saved progress (it passes through the client).
export type DefenseTeleportData = {
	locationId: string, -- Config/DefenseLocations
	difficultyId: string, -- Config/Difficulty
	level: number, -- 1..7 (Config/DefenseLevels); endless mode ignores it
	party: { number }?, -- user ids of everyone who sails along (co-op health scaling)
	destination: string?, -- text for the loading screen (added by TeleportUtil)
}

-- What the lobby sends along to a Story match (checked against the saved progress there too).
export type StoryTeleportData = {
	stage: number, -- Config/StoryStages
	difficultyId: string, -- Config/Difficulty.story
	party: { number }?, -- user ids of everyone who sails along
	destination: string?, -- text for the loading screen (added by TeleportUtil)
}

-- What the lobby sends along to a Schrootexpeditie (checked against the saved progress there too).
export type ExpeditionTeleportData = {
	areaId: string, -- Config/Expeditions
	difficultyId: string, -- Difficulty.expedition
	party: { number }?,
	destination: string?,
}

local Places = {
	lobbyPlaceId = 138910589005143, -- the start place (your island)
	defensePlaceId = 121335218863833, -- Defense mode
	storyPlaceId = 126080234990352, -- Story mode
	expeditionPlaceId = 121803059000903, -- Schrootexpeditie (0 = place not made yet: sailing gives a message)

	maxPartySize = 4,
	-- Party = everyone standing this close to the boat while the leader has the menu open.
	partyRadius = 16, -- studs from the boat part
	partyRefresh = 0.5, -- seconds between two party updates

	-- How long to wait before trying a failed teleport again, and how often.
	teleportRetryDelay = 2, -- seconds
	teleportRetries = 2,
	teleportTimeout = 40, -- seconds after which a teleport that never happened counts as failed
	arrivalTimeout = 20, -- seconds the loading screen waits at most for your data and character
	screenFade = 0.5, -- seconds the loading screen takes to fade out
	islandName = "je eiland", -- "Op weg naar ..." on the way back
	-- After "Terug naar eiland", how long before the button can start another teleport.
	returnCooldown = 10, -- seconds
}

return Places
