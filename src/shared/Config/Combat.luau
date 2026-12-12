--!strict
-- General shooting rules and shot effects (weapon stats live in Config/Weapons).

local Combat = {
	starterWeaponId = "Pistol",

	-- Anti-exploit: a shot is accepted when at least this fraction of the weapon's
	-- shot interval has passed (leaves room for network jitter).
	fireRateTolerance = 0.8,
	-- A shot starts at the shooter's camera when that is at most this many studs from where the server
	-- sees their head (a walking player is about 2-5 studs ahead of the server).
	shotOriginTolerance = 7,

	-- Player health (upgrade KeeperHouse adds a bonus on top)
	playerMaxHealth = 100,

	-- Loadout: weapons taken into a match. Upgrade `arsenalUpgradeId` adds the second slot.
	loadoutSlots = 1,
	arsenalLoadoutSlots = 2,
	arsenalUpgradeId = "Arsenal",

	-- Burning (Signaalwerper): damage is dealt in ticks of this many seconds
	burnTickInterval = 0.5,

	-- Spin-up (Minigun): the trigger counts as released when no shot came for this long
	triggerReleaseGrace = 0.25, -- seconds

	-- Sniper scope
	scopeSensitivity = 0.35, -- mouse sensitivity multiplier while looking through the scope
	scopeShowAt = 0.9, -- the scope overlay appears once aiming is this far along (0-1)
	scopeColor = Color3.fromRGB(8, 8, 10),
	scopeReticleColor = Color3.fromRGB(20, 20, 20),
	scopeSize = 0.8, -- diameter of the scope circle as a fraction of the screen height

	-- How shots look per Config/Weapons.shotVisual (visual only)
	shotVisuals = {
		Tracer = { color = Color3.fromRGB(255, 220, 140), width = 0.12, lifetime = 0.06 },
		Harpoon = { color = Color3.fromRGB(120, 95, 70), width = 0.2, lifetime = 0.25 },
		Flare = { color = Color3.fromRGB(255, 90, 50), width = 0.3, lifetime = 0.15 },
		Beam = { color = Color3.fromRGB(190, 250, 255), width = 0.45, lifetime = 0.09 },
	} :: { [string]: { color: Color3, width: number, lifetime: number } },

	-- Moving training dummy in the Defense map (to see the slow and the burn)
	movingDummy = {
		from = Vector3.new(-12, 0.2, 40),
		to = Vector3.new(12, 0.2, 40),
		walkSpeed = 8, -- studs per second; slows like an enemy
		maxHealth = 1500,
	},

	-- Training dummy in the Defense map (to test weapons)
	trainingDummy = {
		position = Vector3.new(0, 0.2, 25), -- feet on the sand, between the lighthouse and the sea
		maxHealth = 1000,
		respawnTime = 3, -- seconds after it falls
	},
	damageNumberTime = 0.8, -- seconds a damage number floats

	hitmarkerTime = 0.12, -- seconds the crosshair stays coloured after a hit
}

return Combat
