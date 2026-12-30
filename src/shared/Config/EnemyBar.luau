--!strict
-- The health bar above an enemy: a brass tube with red in it (match/client/EnemyHealthBarController).

local rgb = Color3.fromRGB

local EnemyBar = {
	nearDistance = 30, -- studs from the camera: closer than this the bar always shows
	hitDistance = 200, -- an enemy that was just hit shows it up to here...
	hitTime = 4, -- ...for this many seconds
	fadeTime = 0.2, -- seconds a bar takes to appear or disappear
	deathTime = 0.35, -- seconds the empty bar stays after a kill

	gap = 0.7, -- studs between the enemy and its bar
	fullSizeDistance = 22, -- studs: closer the bar has its full size, further away it shrinks...
	minScale = 0.65, -- ...down to this

	size = Vector2.new(150, 20), -- pixels
	bigSize = Vector2.new(210, 26),
	nameSize = 17, -- text
	bigNameSize = 21,
	bigRoles = { Giant = true } :: { [string]: boolean },
	hiddenRoles = { Boss = true } :: { [string]: boolean }, -- has the big bar at the top of the screen

	low = 0.28, -- below this fraction the bar glows red
	pulse = 7, -- speed of that glow
	fillTime = 0.12, -- seconds the red takes to move
	trailDelay = 0.25, -- seconds the lost part stays light before it runs away
	trailTime = 0.35,

	colors = {
		brass = { rgb(246, 213, 149), rgb(222, 176, 98), rgb(141, 98, 40) }, -- top, middle, bottom
		brassEdge = rgb(75, 48, 16),
		tube = rgb(27, 36, 56),
		fill = { rgb(240, 112, 92), rgb(192, 57, 46), rgb(140, 33, 24) },
		trail = rgb(255, 233, 168),
		glow = rgb(255, 74, 53),
		shield = rgb(124, 184, 240),
		shieldLost = rgb(42, 53, 80),
	},
}

return EnemyBar
