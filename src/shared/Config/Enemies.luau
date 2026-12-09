--!strict
-- The 9 enemy roles plus the boss. Every location and story island uses these same roles with
-- its own look and name (Config/DefenseLocations, Config/StoryStages); the behaviour lives in one
-- module per role. Health and damage are multiplied by the difficulty and the story stage.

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
}

local Enemies = {
	-- Behaviour details per role (only the roles that need them).
	flyHeight = 12, -- Flyer: studs above the ground
	spitterProjectileSpeed = 45, -- Spitter: studs per second
	climberLightOutTime = 6, -- Climber: seconds the lamp stays dark after it reaches the top
	exploderRadius = 10, -- Exploder: studs
	exploderDamage = 35,
	shieldFrontAngle = 100, -- ShieldBearer: degrees of its front that the shield blocks
	healerRadius = 18, -- Healer: studs
	healerHealPerSecond = 12,

	maxAlive = 30, -- never more enemies at the same time

	order = { "Walker", "Runner", "Flyer", "Climber", "Spitter", "Exploder", "ShieldBearer", "Healer", "Giant", "Boss" },
	roles = {
		Walker = { displayName = "Loper", description = "Loopt naar het doel en slaat", maxHealth = 100, coins = 5, walkSpeed = 9, damage = 10, attackInterval = 1.2, attackRange = 5, size = Vector3.new(2, 5, 1.2) },
		Runner = { displayName = "Renner", description = "Snel, weinig HP", maxHealth = 60, coins = 6, walkSpeed = 18, damage = 6, attackInterval = 0.8, attackRange = 5, size = Vector3.new(1.6, 4, 1) },
		Flyer = { displayName = "Vlieger", description = "Vliegt over obstakels", maxHealth = 80, coins = 8, walkSpeed = 12, damage = 8, attackInterval = 1, attackRange = 6, size = Vector3.new(4, 2, 2) },
		Climber = { displayName = "Kruiper", description = "Klimt de vuurtoren op en valt de lamp aan", maxHealth = 90, coins = 8, walkSpeed = 10, damage = 0, attackInterval = 1, attackRange = 4, size = Vector3.new(2.5, 2, 2.5) },
		Spitter = { displayName = "Spuger", description = "Valt van afstand aan", maxHealth = 110, coins = 10, walkSpeed = 8, damage = 9, attackInterval = 2, attackRange = 32, size = Vector3.new(2.2, 5, 1.4) },
		Exploder = { displayName = "Ontploffer", description = "Rent naar je toe en ontploft", maxHealth = 70, coins = 10, walkSpeed = 16, damage = 0, attackInterval = 0, attackRange = 6, size = Vector3.new(2.4, 3.5, 2.4) },
		ShieldBearer = { displayName = "Schildrager", description = "Schild aan de voorkant: raak hem van opzij", maxHealth = 250, coins = 15, walkSpeed = 7, damage = 14, attackInterval = 1.4, attackRange = 5, size = Vector3.new(2.6, 5.5, 1.4) },
		Healer = { displayName = "Genezer", description = "Geneest vijanden in de buurt", maxHealth = 150, coins = 15, walkSpeed = 8, damage = 6, attackInterval = 1.5, attackRange = 5, size = Vector3.new(2, 5.5, 1.2) },
		Giant = { displayName = "Reus", description = "Traag, veel HP, grote schade", maxHealth = 800, coins = 40, walkSpeed = 5, damage = 45, attackInterval = 2, attackRange = 9, size = Vector3.new(7, 17, 4) },
		Boss = { displayName = "Boss", description = "Eigen aanvallen per thema, levensbalk bovenin", maxHealth = 15000, coins = 500, walkSpeed = 4, damage = 60, attackInterval = 3, attackRange = 14, size = Vector3.new(14, 35, 8) },
	} :: { [string]: RoleConfig },
}

return Enemies
