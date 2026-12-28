--!strict
-- The 9 enemy roles plus the boss. Every location and story island uses these same roles with
-- its own look and name (Config/DefenseLocations, Config/StoryStages); the behaviour lives in one
-- module per role (src/match/server/Roles). Health and damage are multiplied by the difficulty
-- and the story stage.

export type RoleConfig = {
	displayName: string,
	description: string,
	maxHealth: number,
	coins: number, -- per kill, for everyone in the group (before multipliers)
	walkSpeed: number, -- studs per second (also the flying speed)
	damage: number, -- per hit
	attackInterval: number, -- seconds between hits
	attackRange: number, -- studs from the target at which it starts attacking
	size: Vector3, -- placeholder body size in studs (a player is about 2 x 5 x 1)
	color: Color3, -- placeholder colour (grey tints, so roles are easy to tell apart)
}

local rgb = Color3.fromRGB

-- A location's look for the grey placeholders (Config/DefenseLocations skin): body parts are mixed
-- with `body`, the eyes glow in `eyes`, and every enemy except the boss gets one small themed
-- piece on its head (match/server/EnemyModels: "LavaCrust", "Antenna", "Icicles", ...).
-- A PointLight round every enemy (DefenseLocations.enemyGlow).
export type EnemyGlow = { color: Color3, range: number, brightness: number }

export type EnemySkin = {
	body: Color3,
	bodyMix: number, -- 0 = the role's own colour, 1 = only `body`
	eyes: Color3,
	piece: string?,
	pieceColor: Color3,
}

local Enemies = {
	-- Targets: every enemy walks to the goal (Defense: the lighthouse door), but turns on a
	-- player who comes closer than aggroRange.
	aggroRange = 15, -- studs (horizontal)
	aggroMaxHeight = 8, -- studs: players higher or lower than this are ignored by melee enemies
	thinkInterval = 0.25, -- seconds between target choices
	goalSpread = 6, -- studs: enemies pick a random spot this far around the goal so they don't stack
	spawnSpread = 5, -- studs around a spawn point
	-- Maps with a NumberValue Map.EnemySpawns.DropHeight (Wolkeneiland, De Afgrond): enemies appear
	-- that high above their spawn point and fall down with this gravity (studs/s²).
	dropGravity = 36,
	-- Maps with NumberValues RiseChance / BoatChance in Map.EnemySpawns (match/server/EnemyArrival):
	-- enemies from the sea in front climb out of the water (or lava, sand) or come in on a boat.
	arrival = {
		-- Climbing out of the water, sand or a hole: first head and arms come up, then it pulls itself
		-- over the edge and stands up.
		riseDepth = 6, -- studs below the surface where it starts (a boss: its own height)
		hangDepth = 2.6, -- studs below the edge where it hangs before it pulls itself up
		riseTime = 1.1, -- seconds until it hangs there
		pullTime = 1, -- seconds over the edge
		climbOut = 4.5, -- studs it ends in front of where it came up
		stepAshore = 8, -- studs from a seat in a boat onto the shore
		riseSway = 7, -- degrees it rocks from side to side
		pullLean = 40, -- degrees it bends forwards over the edge
		bubbleTime = 1.2, -- seconds bubbles (or dust) show where someone comes up
		bubbleRate = 26, -- per second
		-- Story: a group that appears on one of these comes up out of it, on a floor it simply appears.
		softGround = {
			Enum.Material.Sand,
			Enum.Material.Mud,
			Enum.Material.Ground,
			Enum.Material.Grass,
			Enum.Material.LeafyGrass,
			Enum.Material.Snow,
		},
		splashParticles = 22,
		boatModel = "ZombieBoat", -- in Config/DefenseMeshParts (set DefenseE); a plain hull until it loads
		boatSeats = { Vector3.new(0, 0.5, -2.6), Vector3.new(0, 0.5, 0.2), Vector3.new(0, 0.5, 2.8), Vector3.new(0, 0.5, -1.2) }, -- feet, from the keel
		boatDraft = 0.8, -- studs the keel lies under the water
		boatDistance = 70, -- studs further out at sea where a boat starts
		boatSpeed = 11, -- studs per second
		boatJoinTime = 3.5, -- seconds after leaving that a boat still takes riders (out in the mist)
		boatWait = 1.5, -- seconds the empty boat stays before it sinks
		boatSinkTime = 2.5,
		boatSinkDepth = 4,
		boatBob = 0.25, -- studs up and down on the waves
	},
	corpseTime = 1.2, -- seconds a defeated enemy takes to fade away
	-- Walking round buildings (match/server/EnemyPath)
	path = {
		rethink = 0.4, -- seconds between two looks ahead per enemy
		lookAhead = 34, -- studs it looks ahead for walls
		sampleStep = 2, -- studs between two checks along the way
		endMargin = 2.5, -- studs before its target that do not count (the lighthouse itself)
		bodyBottom = 1.6, bodyTop = 4.8, -- studs above the feet: what must be free
		maxDrop = 3.5, -- studs: a deeper drop is a cliff, so it looks for the way down
		radii = { 2, 3 }, -- of the body: ordinary and big enemies
		minAge = 0.8, maxAge = 3, -- seconds before a way is worked out again (target moved, or not)
		goalMoved = 6, -- studs
		arrive = 1.3, -- studs: close enough to a point of the way
		waitOutside = 13, -- studs: this close to someone in a house a giant stays outside
		avoidCost = 6, -- a stud through water counts as this many
		avoidDepth = 4, -- studs below the water that count as water
	},
	climbStep = 2.3, -- studs: a higher step up is climbed with hands and feet
	climbSpeed = 5, -- studs per second
	fallSpeed = 28, -- studs per second off a ledge
	groundProbeHeight = 4, -- studs above the feet where the ground ray starts (highest step they walk up)

	-- Flyer: flies at flyHeight, straight to its target, and dives when it gets close.
	otherLevelHeight = 10, -- maps with tunnels (Map.Nav): a height difference above this is another level
	flyHeight = 12, -- studs above the ground
	flyerDiveDistance = 16, -- horizontal studs from the target where the dive starts
	flyerAttackHeight = 3, -- studs above the target's position while attacking
	flyerClimbSpeed = 8, -- studs per second up or down

	-- Spitter: stops at range and spits slow projectiles that hit the first player they touch.
	spitterProjectileSpeed = 45, -- studs per second
	spitterKeepDistance = 0.8, -- stops walking at this fraction of its attackRange
	spitterProjectileSize = 1,
	spitterProjectileColor = rgb(140, 220, 90),
	spitterProjectileHitRadius = 2.5, -- studs
	spitterProjectileLifetime = 3, -- seconds

	-- Giant: hits everything around it (players and the goal) and shows a shockwave.
	giantShockwaveColor = rgb(200, 190, 170),
	giantShockwaveTime = 0.4,

	-- Climber: walks to the lighthouse, climbs the tower wall and sits on the edge of the top floor
	-- (it can be shot from the ground there). While it lives
	-- it puts the light out again every climberLightOutTime seconds. It ignores players.
	climberLightOutTime = 6, -- seconds the lamp stays dark per hit
	climberClimbSpeed = 6, -- studs per second up the wall

	-- Exploder: chases the nearest player, lights its fuse when close and explodes. It also explodes
	-- when it is shot down. The blast hits players, the goal and other enemies.
	exploderRadius = 10, -- studs
	exploderDamage = 35, -- to players and the goal
	exploderEnemyDamage = 70, -- to other enemies, at power 0; grows with their health
	exploderChaseRange = 60, -- studs: chases players this far away (otherwise the goal)
	exploderFuseTime = 0.5, -- seconds of blinking before it explodes
	exploderFuseColor = rgb(255, 140, 40),

	-- ShieldBearer: a shield part in front blocks bullets until it breaks; explosions are blocked within this angle.
	shieldHits = 5, -- shots on the shield before it breaks (a shotgun blast or explosion counts as one)
	shieldHitsAttribute = "HitsTotal", -- on a shield that can take another number (bosses)
	shieldDamagedColor = rgb(190, 70, 50), -- the shield turns this colour as it gets weaker
	shieldBreakTime = 1.2, -- seconds the broken shield takes to fall and fade
	shieldFrontAngle = 100, -- degrees of its front that the shield covers
	shieldPartName = "Shield",
	shieldColor = rgb(80, 85, 95),

	-- Healer: stays with the group and heals every other enemy around it (not itself).
	healerRadius = 18, -- studs
	healerHealPerSecond = 24, -- at power 0; grows with the health of the enemies
	healerTickInterval = 0.5, -- seconds between heals
	healerFollowDistance = 6, -- studs it keeps from the enemy it follows
	healerPulseColor = rgb(110, 230, 120),

	maxAlive = 30, -- never more enemies at the same time

	order = { "Walker", "Runner", "Flyer", "Climber", "Spitter", "Exploder", "ShieldBearer", "Healer", "Giant", "Boss" },
	roles = {
		Walker = { displayName = "Loper", description = "Loopt naar het doel en slaat", maxHealth = 200, coins = 5, walkSpeed = 7.5, damage = 10, attackInterval = 1.2, attackRange = 5, size = Vector3.new(2, 5, 1.2), color = rgb(130, 135, 130) },
		Runner = { displayName = "Renner", description = "Snel, weinig HP", maxHealth = 120, coins = 6, walkSpeed = 15, damage = 6, attackInterval = 0.8, attackRange = 5, size = Vector3.new(1.6, 4, 1), color = rgb(165, 160, 140) },
		Flyer = { displayName = "Vlieger", description = "Vliegt over obstakels", maxHealth = 160, coins = 8, walkSpeed = 10, damage = 8, attackInterval = 1, attackRange = 6, size = Vector3.new(4, 2, 2), color = rgb(120, 130, 150) },
		Climber = { displayName = "Kruiper", description = "Klimt de vuurtoren op en valt de lamp aan", maxHealth = 180, coins = 8, walkSpeed = 8.5, damage = 0, attackInterval = 1, attackRange = 4, size = Vector3.new(2.5, 2, 2.5), color = rgb(110, 120, 105) },
		Spitter = { displayName = "Spuger", description = "Valt van afstand aan", maxHealth = 220, coins = 10, walkSpeed = 7, damage = 9, attackInterval = 2, attackRange = 32, size = Vector3.new(2.2, 5, 1.4), color = rgb(120, 140, 115) },
		Exploder = { displayName = "Ontploffer", description = "Rent naar je toe en ontploft", maxHealth = 140, coins = 10, walkSpeed = 13.5, damage = 0, attackInterval = 0, attackRange = 6, size = Vector3.new(2.4, 3.5, 2.4), color = rgb(150, 120, 110) },
		ShieldBearer = { displayName = "Schildrager", description = "Schild aan de voorkant: schiet het kapot of raak hem van opzij", maxHealth = 500, coins = 15, walkSpeed = 6, damage = 14, attackInterval = 1.4, attackRange = 5, size = Vector3.new(2.6, 5.5, 1.4), color = rgb(115, 115, 125) },
		Healer = { displayName = "Genezer", description = "Geneest vijanden in de buurt", maxHealth = 300, coins = 15, walkSpeed = 7, damage = 6, attackInterval = 1.5, attackRange = 5, size = Vector3.new(2, 5.5, 1.2), color = rgb(140, 150, 145) },
		Giant = { displayName = "Reus", description = "Traag, veel HP, grote schade", maxHealth = 1600, coins = 40, walkSpeed = 4.5, damage = 45, attackInterval = 2, attackRange = 9, size = Vector3.new(7, 17, 4), color = rgb(105, 100, 100) },
		Boss = { displayName = "Boss", description = "Eigen aanvallen per thema, levensbalk bovenin", maxHealth = 30000, coins = 500, walkSpeed = 4, damage = 60, attackInterval = 3, attackRange = 14, size = Vector3.new(14, 35, 8), color = rgb(90, 85, 90) },
	} :: { [string]: RoleConfig },
}

-- A second body of a boss (match/server/BossTricks): not in `order`, so no wave or menu has it.
Enemies.roles.BossCopy = table.clone(Enemies.roles.Boss)
Enemies.roles.BossCopy.coins = 0

return Enemies
