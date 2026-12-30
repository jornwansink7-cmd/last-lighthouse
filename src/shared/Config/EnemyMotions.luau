--!strict
-- How the voxel enemies move: the types, and one `Kind` per body type (two legs, four legs, six
-- legs, wings, ...) that the themed models in EnemyThemeModels share. Played by
-- match/client/EnemyAnimationController.

local EnemyMeshParts = require(script.Parent.EnemyMeshParts)

-- How a part of a boss moves during one kind of special attack (Config/Bosses.attacks `kind`).
export type Special = {
	angles: Vector3?, -- held while it charges (Stomp) or as long as the attack lasts
	move: Vector3?, -- the same, in studs
	shake: Vector3?, -- trembles with these angles meanwhile
	turn: number?, -- Laser: turns along with the beam (1 = all the way)
	hit: Vector3?, -- a short blow at the moment it strikes
	hitMove: Vector3?, -- the same, in studs
}

-- How one part moves around its joint. Angles are degrees around X, Y and Z (+X swings an arm or
-- leg forwards and leans a body backwards). Everything adds up.
export type Motion = {
	walk: Vector3?, -- swings back and forth with the steps
	walkPhase: number?, -- 0..1: how far this part is ahead in the walk cycle
	walkLift: Vector3?, -- angle while the part moves forwards (crab legs leave the ground)
	lean: Vector3?, -- held as long as it walks
	idle: Vector3?, -- slow swing that never stops
	idleMove: Vector3?, -- the same, in studs
	idleSpeed: number?, -- radians per second (default animation.idleSpeed)
	spin: Vector3?, -- keeps turning: degrees per second (rotors)
	attack: Vector3?, -- at the top of a hit
	attackMove: Vector3?, -- the same, in studs
	fall: number?, -- falls this many studs over and over (drops)
	special: { [string]: Special }?, -- bosses: kind of special attack -> movement
}

export type ModelConfig = {
	texture: string,
	rootSize: Vector3, -- invisible HumanoidRootPart (bullets hit it too)
	rootHeight: number, -- its centre above the feet
	parts: { [string]: EnemyMeshParts.Part },
	-- The part it hangs on. Not listed = the HumanoidRootPart; "<Part>Glow" always hangs on <Part>.
	parents: { [string]: string },
	strideLength: number, -- studs walked per full swing (left + right step)
	attackTime: number, -- seconds of one hit
	motions: { [string]: Motion },
	precise: boolean?, -- bullets hit the real shape instead of a box per part (bosses: their weak points must be free)
}

-- A body type: everything of a model except its parts and texture.
export type Kind = {
	rootSize: Vector3,
	rootHeight: number,
	parents: { [string]: string },
	strideLength: number,
	attackTime: number,
	motions: { [string]: Motion },
	precise: boolean?,
}

local v = Vector3.new

local HUMAN_PARENTS = { Head = "Torso", Eyes = "Head", LeftArm = "Torso", RightArm = "Torso", Cross = "Torso" }
local BEAST_PARENTS = { Head = "Body", Eyes = "Head", Tail = "Body", LeftWing = "Body", RightWing = "Body" }
local ROUND_PARENTS = { Eyes = "Body", Fuse = "Body", LeftArm = "Body", RightArm = "Body", LeftClaw = "Body", RightClaw = "Body" }

local EnemyMotions = {}

EnemyMotions.kinds = {
	-- Zombie with its arms stretched out: lifts them and slams down
	zombie = {
		rootSize = v(1.5, 2.5, 1),
		rootHeight = 2.5,
		parents = HUMAN_PARENTS,
		strideLength = 6,
		attackTime = 0.45,
		motions = {
			LeftLeg = { walk = v(32, 0, 0) },
			RightLeg = { walk = v(-32, 0, 0) },
			LeftArm = { walk = v(-8, 0, 0), idle = v(5, 0, 0), attack = v(55, 0, 0) },
			RightArm = { walk = v(8, 0, 0), idle = v(-5, 0, 0), attack = v(55, 0, 0) },
			Torso = { walk = v(0, 0, 5), attack = v(-14, 0, 0) },
			Head = { idle = v(0, 0, 6) },
		},
	},
	-- Four legs: front and back pairs almost together, like a gallop; lunges to bite
	galloper = {
		rootSize = v(1.4, 1.8, 3),
		rootHeight = 1.7,
		parents = BEAST_PARENTS,
		strideLength = 9,
		attackTime = 0.35,
		motions = {
			Body = { walk = v(7, 0, 0), idleMove = v(0, 0.04, 0), attackMove = v(0, 0.15, -0.7) },
			Head = { walk = v(-6, 0, 0), idle = v(4, 8, 0), attack = v(-30, 0, 0) },
			Tail = { idle = v(0, 20, 0), idleSpeed = 6 },
			LeftFrontLeg = { walk = v(48, 0, 0) },
			RightFrontLeg = { walk = v(48, 0, 0), walkPhase = 0.12 },
			LeftBackLeg = { walk = v(48, 0, 0), walkPhase = 0.5 },
			RightBackLeg = { walk = v(48, 0, 0), walkPhase = 0.62 },
		},
	},
	-- Six long legs, in two alternating groups of three
	sixLeggedRunner = {
		rootSize = v(1.4, 2.2, 2.8),
		rootHeight = 2.1,
		parents = BEAST_PARENTS,
		strideLength = 7,
		attackTime = 0.35,
		motions = {
			Body = { walk = v(4, 0, 3), idleMove = v(0, 0.06, 0), attackMove = v(0, 0, -0.6) },
			Head = { idle = v(5, 12, 0), attack = v(-35, 0, 0) },
			LeftLeg1 = { walk = v(34, 0, 0) },
			LeftLeg2 = { walk = v(34, 0, 0), walkPhase = 0.5 },
			LeftLeg3 = { walk = v(34, 0, 0) },
			RightLeg1 = { walk = v(34, 0, 0), walkPhase = 0.5 },
			RightLeg2 = { walk = v(34, 0, 0) },
			RightLeg3 = { walk = v(34, 0, 0), walkPhase = 0.5 },
		},
	},
	-- Flaps its wings; the root is taller than the flat body, so it stays easy to hit
	bird = {
		rootSize = v(2, 1.6, 2.4),
		rootHeight = 0.9,
		parents = BEAST_PARENTS,
		strideLength = 12,
		attackTime = 0.5,
		motions = {
			Body = { idleMove = v(0, 0.2, 0), idleSpeed = 8, attack = v(-25, 0, 0), attackMove = v(0, 0, -0.8) },
			LeftWing = { idle = v(0, 0, 38), idleSpeed = 8 },
			RightWing = { idle = v(0, 0, -38), idleSpeed = 8 },
			Tail = { idle = v(8, 0, 0), idleSpeed = 8 },
			Head = { idle = v(4, 0, 0), attack = v(-20, 0, 0) },
		},
	},
	-- Hovers without wings (drones); leans into its flight
	hover = {
		rootSize = v(2.2, 1.7, 2.4),
		rootHeight = 0.9,
		parents = { Head = "Body", Eyes = "Body", Ring = "Body" },
		strideLength = 12,
		attackTime = 0.4,
		motions = {
			Body = { idleMove = v(0, 0.2, 0), idle = v(0, 0, 4), idleSpeed = 3, lean = v(-12, 0, 0), attack = v(-30, 0, 0), attackMove = v(0, 0, -0.8) },
		},
	},
	-- Low body on six legs that step sideways and lift
	crawler = {
		rootSize = v(1.8, 1.4, 2),
		rootHeight = 0.9,
		parents = ROUND_PARENTS,
		strideLength = 3,
		attackTime = 0.5,
		motions = {
			Body = { walk = v(0, 0, 3), idleMove = v(0, 0.05, 0), attackMove = v(0, 0, -0.4) },
			LeftClaw = { idle = v(8, 6, 0), attack = v(45, 0, 0) },
			RightClaw = { idle = v(-8, -6, 0), attack = v(45, 0, 0) },
			LeftLeg1 = { walk = v(0, -22, 0), walkLift = v(0, 0, -22) },
			LeftLeg2 = { walk = v(0, -22, 0), walkLift = v(0, 0, -22), walkPhase = 0.5 },
			LeftLeg3 = { walk = v(0, -22, 0), walkLift = v(0, 0, -22) },
			RightLeg1 = { walk = v(0, 22, 0), walkLift = v(0, 0, 22), walkPhase = 0.5 },
			RightLeg2 = { walk = v(0, 22, 0), walkLift = v(0, 0, 22) },
			RightLeg3 = { walk = v(0, 22, 0), walkLift = v(0, 0, 22), walkPhase = 0.5 },
		},
	},
	-- Throws its head forwards when it spits
	spitter = {
		rootSize = v(1.6, 3, 1.2),
		rootHeight = 2.3,
		parents = HUMAN_PARENTS,
		strideLength = 5,
		attackTime = 0.5,
		motions = {
			LeftLeg = { walk = v(28, 0, 0) },
			RightLeg = { walk = v(-28, 0, 0) },
			LeftArm = { walk = v(-18, 0, 0), idle = v(6, 0, -5) },
			RightArm = { walk = v(18, 0, 0), idle = v(-6, 0, 5) },
			Torso = { walk = v(0, 0, 6), attack = v(-10, 0, 0) },
			Head = { idle = v(3, 0, 3), attack = v(-20, 0, 0), attackMove = v(0, 0, -0.35) },
		},
	},
	-- Round body on short legs: waddles; the server makes the fuse blink (Roles/Exploder)
	waddler = {
		rootSize = v(1.9, 2.5, 1.9),
		rootHeight = 2,
		parents = ROUND_PARENTS,
		strideLength = 4,
		attackTime = 0.5,
		motions = {
			LeftLeg = { walk = v(45, 0, 0) },
			RightLeg = { walk = v(-45, 0, 0) },
			LeftArm = { walk = v(-40, 0, 0), idle = v(0, 0, -6) },
			RightArm = { walk = v(40, 0, 0), idle = v(0, 0, 6) },
			Body = { walk = v(0, 0, 10), idleMove = v(0, 0.04, 0), idleSpeed = 4 },
		},
	},
	-- Hits with its right arm, the shield stays in front
	shieldBearer = {
		rootSize = v(2, 3, 1),
		rootHeight = 2.7,
		parents = { Head = "Torso", Eyes = "Head", LeftArm = "Torso", RightArm = "Torso", Shield = "Torso", ShieldCracks = "Shield" },
		strideLength = 5.5,
		attackTime = 0.5,
		motions = {
			LeftLeg = { walk = v(26, 0, 0) },
			RightLeg = { walk = v(-26, 0, 0) },
			RightArm = { walk = v(14, 0, 0), idle = v(-3, 0, 0), attack = v(80, 0, 0) },
			Torso = { walk = v(0, 0, 3), attack = v(0, -8, 0) },
			Head = { idle = v(0, 8, 0) },
			Shield = { idleMove = v(0, 0.05, 0) },
		},
	},
	-- Floats, without legs
	healer = {
		rootSize = v(1.4, 4, 1),
		rootHeight = 2.7,
		parents = HUMAN_PARENTS,
		strideLength = 8,
		attackTime = 0.5,
		motions = {
			Torso = { idleMove = v(0, 0.18, 0), idle = v(0, 0, 2), lean = v(-8, 0, 0) },
			Head = { idle = v(4, 0, 3), lean = v(6, 0, 0) },
			LeftArm = { idle = v(6, 0, 0) },
			RightArm = { idle = v(-8, 0, 0), attack = v(60, 0, 0) },
		},
	},
	-- Big voxels, heavy steps, slams with both arms
	giant = {
		rootSize = v(5, 10, 3),
		rootHeight = 8.5,
		parents = HUMAN_PARENTS,
		strideLength = 14,
		attackTime = 0.9,
		motions = {
			LeftLeg = { walk = v(24, 0, 0) },
			RightLeg = { walk = v(-24, 0, 0) },
			LeftArm = { walk = v(-14, 0, 0), idle = v(3, 0, 0), attack = v(110, 0, 0) },
			RightArm = { walk = v(14, 0, 0), idle = v(-3, 0, 0), attack = v(110, 0, 0) },
			Torso = { walk = v(0, 4, 3), attack = v(-12, 0, 0) },
			Head = { idle = v(0, 8, 0) },
		},
	},
	-- Bosses: everything else differs per boss (EnemyBossModels)
	boss = {
		rootSize = v(8, 14, 6),
		rootHeight = 15,
		parents = { Eyes = "Head" },
		strideLength = 16,
		attackTime = 1.2,
		motions = {},
		precise = true,
	},
} :: { [string]: Kind }

-- What differs from the kind; motions and parents are added to (or replace) those of the kind.
export type Changes = {
	scale: number?, -- makes the imported meshes bigger or smaller (rootSize and rootHeight are final sizes)
	back: number?, -- shifts the meshes this many studs backwards (long heads and necks would end up in the player)
	rootSize: Vector3?,
	rootHeight: number?,
	strideLength: number?,
	attackTime: number?,
	parents: { [string]: string }?,
	motions: { [string]: Motion }?,
}

-- All bosses, captains too: this much bigger than their own `scale` says.
EnemyMotions.bossSize = 1.15

local function adjusted(parts: { [string]: EnemyMeshParts.Part }, scale: number, back: number): { [string]: EnemyMeshParts.Part }
	local shift = Vector3.new(0, 0, back)
	local result: { [string]: EnemyMeshParts.Part } = {}
	for name, part in parts do
		local copy = table.clone(part)
		copy.size *= scale
		copy.center = copy.center * scale + shift
		copy.joint = copy.joint * scale + shift
		result[name] = copy
	end
	return result
end

-- The model `id` (a key in EnemyMeshParts) with the movements of a kind.
function EnemyMotions.model(id: string, kindName: string, texture: string, changes: Changes?): ModelConfig
	local kind = EnemyMotions.kinds[kindName]
	local parts = EnemyMeshParts[id]
	assert(kind, `Unknown enemy kind "{kindName}": see Config/EnemyMotions`)
	assert(parts, `No meshes for enemy model "{id}": see Config/EnemyMeshParts`)
	local extra: Changes = changes or {}
	local grow = if kindName == "boss" then EnemyMotions.bossSize else 1
	if extra.scale or extra.back or grow ~= 1 then
		parts = adjusted(parts, (extra.scale or 1) * grow, (extra.back or 0) * grow)
	end
	local parents: { [string]: string } = {}
	local motions: { [string]: Motion } = {}
	for _, source in { kind.parents, extra.parents or {} } do
		for name, parent in source do
			if parts[name] and parts[parent] then
				parents[name] = parent
			end
		end
	end
	for _, source in { kind.motions, extra.motions or {} } do
		for name, motion in source do
			if parts[name] then -- not every body has a tail or arms
				motions[name] = motion
			end
		end
	end
	return {
		texture = texture,
		rootSize = (extra.rootSize or kind.rootSize) * grow,
		rootHeight = (extra.rootHeight or kind.rootHeight) * grow,
		parts = parts,
		parents = parents,
		strideLength = (extra.strideLength or kind.strideLength) * grow,
		attackTime = extra.attackTime or kind.attackTime,
		motions = motions,
		precise = kind.precise,
	}
end

return EnemyMotions
