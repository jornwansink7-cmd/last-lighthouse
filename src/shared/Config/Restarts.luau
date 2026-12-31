--!strict
-- Players who start over from zero in the live game, for example to playtest from the beginning.
-- User id -> how many times they started over; one higher = once more from the start. Nobody else notices.
-- Their old progress is not erased (it stays under its own key) and Robux purchases come along
-- (DataService). Publish all four places together, or a player has different data per place.

local Restarts: { [number]: number } = {
	[9518878560] = 1, -- the maker of the game, 31-12-2026
}

return Restarts
