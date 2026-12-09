--!strict
-- Place ids and party settings.
-- Fill in the ids from the Creator Dashboard (Creations -> your game -> Places).
-- While an id is 0, teleporting is skipped and players get a message instead.

local Places = {
	lobbyPlaceId = 0, -- the start place (your island)
	defensePlaceId = 0, -- Defense mode
	storyPlaceId = 0, -- Story mode

	maxPartySize = 4,
}

return Places
