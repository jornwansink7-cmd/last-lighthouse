--!strict
-- Values for the lighthouse: its door and its rotating light beam.

local Lighthouse = {
	-- Door
	doorMaxHealth = 1000,
	repairPerNight = 0.25, -- fraction of max health repaired after a survived night
	brokenDoorTransparency = 0.8, -- how the door looks once it has fallen

	-- Beam (server logic)
	beamRange = 120, -- studs, measured horizontally from the lamp
	beamAngle = 30, -- full cone width in degrees
	autoRotationSpeed = 30, -- degrees per second when nobody steers it
	keeperTurnSpeed = 120, -- max degrees per second when the Light Keeper aims it
	lightSlowMultiplier = 0.6, -- enemies in the light walk at 60% speed (40% slower)
	lightDamageMultiplier = 1.25, -- enemies in the light take 25% extra damage
	updateInterval = 0.1, -- seconds between light checks on the server

	-- Oil
	oilStart = 100, -- oil at the start of a run
	oilMax = 150,
	oilDrainPerSecond = 1, -- while the light is on
	oilPerDay = 40, -- oil gained after a survived night (until pickups exist in Phase 6)

	-- Light Keeper
	keeperMaxDistance = 20, -- studs from the light post before you automatically stop
	aimMinInterval = 0.05, -- server: ignore aim updates that come faster than this
	aimSendInterval = 0.1, -- client: how often the keeper sends where they aim
	aimMaxDistance = 500, -- studs the keeper's aim ray reaches
	toggleLightKey = Enum.KeyCode.F,
	releaseKey = Enum.KeyCode.E,

	-- Beam (client visuals only)
	beamColor = Color3.fromRGB(255, 236, 170),
	beamStartWidth = 3,
	beamTransparency = 0.6,
	beamTurnSmoothing = 10, -- higher = the visual beam follows the server angle faster
	poolLightRange = 45,
	poolLightBrightness = 2.5,
	inLightHighlightColor = Color3.fromRGB(255, 226, 120),
	inLightHighlightTransparency = 0.65,
}

return Lighthouse
