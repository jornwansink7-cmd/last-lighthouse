--!strict
-- General shooting rules and shot effects (weapon stats live in Config/Weapons).

local Combat = {
	starterWeaponId = "Pistol",

	-- Anti-exploit: a shot is accepted when at least this fraction of the weapon's
	-- shot interval has passed (leaves room for network jitter).
	fireRateTolerance = 0.8,

	-- Player health (upgrade KeeperHouse adds a bonus on top)
	playerMaxHealth = 100,

	-- Training dummy in the Defense map (to test weapons)
	trainingDummy = {
		position = Vector3.new(0, 0.2, 25), -- feet on the sand, between the lighthouse and the sea
		maxHealth = 1000,
		respawnTime = 3, -- seconds after it falls
	},
	damageNumberTime = 0.8, -- seconds a damage number floats

	-- Tracer (visual only)
	tracerColor = Color3.fromRGB(255, 220, 140),
	tracerWidth = 0.12,
	tracerLifetime = 0.06, -- seconds

	hitmarkerTime = 0.12, -- seconds the crosshair stays coloured after a hit
}

return Combat
