--!strict
-- Defense mode: the lighthouse you protect and its rotating light beam.
-- The beam always works, but is weak at first; the lobby upgrades "LighthouseLamp" and "Lighthouse"
-- make it stronger (one player in the group who has them is enough).

local Lighthouse = {
	-- Lighthouse health (0 = the match is lost)
	maxHealth = 2000, -- enough to win location 1 with only the pistol
	healthPerLocation = 1.05, -- every next location multiplies it once more (location 10: about 3100)

	-- Beam (server logic)
	beamRange = 120, -- studs, measured horizontally from the lamp
	beamAngle = 30, -- full cone width in degrees
	lampUpgradeId = "LighthouseLamp",
	lampRangeBonus = 0.25, -- upgrade LighthouseLamp: +25% range
	restoredUpgradeId = "Lighthouse",
	restoredRangeBonus = 0.5, -- upgrade Lighthouse: +50% range (replaces the lamp bonus)
	restoredAngleBonus = 15, -- upgrade Lighthouse: degrees wider
	autoRotationSpeed = 30, -- degrees per second when nobody steers it
	keeperTurnSpeed = 120, -- max degrees per second when the Light Keeper aims it
	lightSlowMultiplier = 0.6, -- enemies in the light walk at 60% speed (40% slower)
	lightDamageMultiplier = 1.25, -- enemies in the light take 25% extra damage
	updateInterval = 0.1, -- seconds between light checks on the server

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
