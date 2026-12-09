--!strict
-- General shooting rules and shot effects (weapon stats live in Config/Weapons).

local Combat = {
	starterWeaponId = "Pistol",

	-- Anti-exploit: a shot is accepted when at least this fraction of the weapon's
	-- shot interval has passed (leaves room for network jitter).
	fireRateTolerance = 0.8,

	-- Player health (upgrade KeeperHouse adds a bonus on top)
	playerMaxHealth = 100,

	-- Camera
	defaultFov = 70,

	-- Tracer (visual only)
	tracerColor = Color3.fromRGB(255, 220, 140),
	tracerWidth = 0.12,
	tracerLifetime = 0.06, -- seconds
	tracerOriginOffset = Vector3.new(0.7, -0.6, -1), -- from the camera: right, down, forward

	hitmarkerTime = 0.12, -- seconds the crosshair stays coloured after a hit
}

return Combat
