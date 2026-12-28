--!strict
-- How the sweeping attacks (BossAttacks.Laser) and the crystals of a guarded boss (BossTricks) look.
-- Looks only: damage, times and lengths are in Config/Bosses. Sizes in studs, times in seconds.

local BossFx = {
	line = { -- the strip on the ground: standing in it hurts
		step = 5, -- one piece per this many studs, so it follows the ground
		look = 8, -- looks for the ground from this far above the feet of the boss
		height = 0.25,
		warningTransparency = 0.45,
		previewWidth = 1, -- the thin line that runs ahead during the warning, to show the way it goes
		trails = 5, -- fading copies behind the line
		trailTime = 0.25,
		flames = 14, -- cubes that jump up from it
		flameHeight = 2.6,
	},
	-- With the models of set DefenseM (Config/BlockFx.looks) instead of cubes. Beams are 10 studs a piece; swings
	-- are drawn as long as `swings` says and stretched to the attack.
	models = {
		beamPiece = 10,
		beamSpin = 5, -- radians per second
		flicker = { BeamBolt = 18 } :: { [string]: number }, -- jumps to another angle so many times per second instead
		beamEnd = 1.1, -- scale of the star at both ends
		charge = 1.2, -- scale of the star when it is fully charged
		drops = 32, -- of a spray
		dropSize = 0.55, -- times the size of the cubes
		swings = { SwingSabre = 30, SwingBall = 31.5, SwingClaw = 34.5, SwingScythe = 80, SwingTail = 45, SwingVine = 45 } :: { [string]: number },
		swingTrails = 3,
	},
	charge = { size = 2.6, cubes = 10, distance = 7, spin = 5 }, -- the ball that grows at the eyes, and what it pulls in
	beam = { core = 0.7, shell = 1.7, rings = 12, ringSize = 2.5, ringSpeed = 70, muzzle = 2.6, sparks = 16, sparkSpeed = 18, sparkTime = 0.5 },
	spray = { cubes = 46, speed = 1.6, from = 0.8, to = 3.4, wobble = 1.4, arc = 3 }, -- speed: times the whole way per second
	swing = { blocks = 9, start = 4, height = 2.4, from = 2.2, to = 0.9, tip = 0.45, trails = 6, trailAngle = 9 }, -- tip: times the width of the attack
	crystal = {
		-- The model per map (set DefenseK; Base stands still, Crystal* floats and turns); blocks until imported.
		models = { NeonLighthouse = "CrystalNeon", MoonBase = "CrystalMoon", JungleTemple = "CrystalJungle" } :: { [string]: string },
		-- Widths of the layers from bottom to top, one stud high each.
		layers = { 1.2, 2, 2.8, 3.2, 2.8, 2.2, 1.6, 0.8 },
		float = 1.9, -- studs above the ground
		bob = 0.35,
		spin = 35, -- degrees per second
		shards = 9, -- cubes that circle round it
		shardRadius = 3.3,
		shardSpeed = 90, -- degrees per second; faster as it breaks
		rising = 14, -- cubes that rise out of the ground round it
		feeds = 9, -- cubes that travel to the boss
		feedSpeed = 0.45, -- times the whole way per second
		flash = 0.12,
		burst = 26, -- cubes when it breaks
		burstTime = 1.1,
		burstSpeed = 24,
	},
}

return BossFx
