--!strict
-- Place ids and lobby group settings.
-- Fill in the ids from the Creator Dashboard (Creations -> your game -> Places).
-- While an id is 0, teleporting is skipped and players get a message instead.

local Places = {
	lobbyPlaceId = 0, -- the start place (lobby)
	coastPlaceId = 0, -- the place with the lighthouse

	maxGroupSize = 4,
	countdown = 15, -- seconds from the first player on a pier until the boat leaves
	studioCoast = "RockyCoast", -- coast used when a server starts without teleport data (e.g. in Studio)
}

return Places
