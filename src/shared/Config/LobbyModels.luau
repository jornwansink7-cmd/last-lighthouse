--!strict
-- The voxel 3D models of the lobby: which models stand on the spot of an upgrade, abandoned and
-- restored. Shapes: assets/blender/smithy_shapes.py; parts: LobbyMeshParts (generated).
-- The blocks in Lobby.model.json stay there invisibly: you walk against those, they carry the lights
-- and prompts, and they show when a model cannot load.

export type Placement = {
	model: string, -- in LobbyMeshParts
	offset: Vector3?, -- from the spot's position
}

export type Spot = {
	position: Vector3, -- middle of the plot, on the ground; the front faces -Z
	broken: { Placement },
	restored: { Placement },
}

local v = Vector3.new

local LobbyModels = {
	texture = "rbxassetid://89857923274804", -- the palette (assets/models/lobby/Smithy_texture.png) as imported with Smithy.fbx

	-- Upgrade id -> what stands there
	spots = {
		Smithy = {
			position = v(-40, 0, -52),
			broken = { { model = "SmithyRuin" } },
			restored = { { model = "Smithy" }, { model = "Anvil", offset = v(0, 0.4, -3.2) } },
		},
	} :: { [string]: Spot },

	-- The ghost smith (lobby/client/GhostSmith), from the middle of the smithy
	smith = {
		model = "GhostSmith",
		offset = v(0, 0.3, -0.8), -- behind the anvil: his hammer comes down on it
		transparency = 0.22,
		distance = 90, -- studs from the camera: further away he stands still
		hover = 0.1, -- studs up and down
		hoverSpeed = 1.5, -- radians per second
		raiseAngle = 105, -- degrees his hammer goes up
		leanAngle = 10, -- degrees he leans back while it is up
		lookRange = 18, -- studs: closer than this he looks at you
		lookAngle = 40, -- degrees he turns his head at most
		light = { color = Color3.fromRGB(125, 220, 255), range = 8, brightness = 0.2 },
		-- Now and then he works a little on his own
		idleGap = 5, -- seconds between two series
		idleBlows = 3,
		idleBlowTime = 0.7, -- seconds per blow
	},

	-- The fire in the smithy (around Restored.FireSpot and Restored.SmokeSpot)
	fire = {
		flicker = 0.25, -- part of the light's brightness that comes and goes
		sparksPerSecond = 5,
		smokePerSecond = 3,
	},
}

return LobbyModels
