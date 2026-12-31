--!strict
-- Starting over from zero in the live game. One higher = once more from the start; the old progress is
-- not erased (it stays under its own key) and Robux purchases come along (DataService). Publish all
-- four places together, or a player has different data per place. When everyone starts over, also give
-- the rankings a new name (Lobby.leaderboardStoreName, Endless.storeName).

export type Restarts = {
	everyone: number, -- how many times everyone started over
	players: { [number]: number }, -- user id -> extra times for only this player
}

local Restarts: Restarts = {
	-- 31-12-2026: the maker of the game went first (10:39), everyone else followed the same day. The maker
	-- keeps that new start: their data was already under number 1.
	-- Later on 31-12-2026, with the new Story difficulty: everyone once more, the maker too.
	everyone = 2,
	players = {},
}

return Restarts
