--!strict
-- Schrootexpeditie: a fourth place. You sail with the sailboat at the boathouse to an abandoned area,
-- search piles and crates for Schroot (scrap) and get away with the boat at the extraction point.
-- What you find goes into your backpack; it is only yours once you get away. Fall and a teammate can
-- help you up; nobody does in time and you are out, keeping deathKeep of your backpack.
-- Areas open one after another: an area opens once you got away from the one before.
-- Every area has Normal, Hard and Nightmare (Difficulty.expedition).

local DefenseLocations = require(script.Parent.DefenseLocations)
local Difficulty = require(script.Parent.Difficulty)
local Power = require(script.Parent.Power)

export type Scaling = { health: number, damage: number, coins: number, scrap: number }

export type LootKind = { min: number, max: number, displayName: string }

export type AreaBoss = {
	id: string, -- Config/Bosses.list
	name: string, -- shown on the health bar
	scrap: number, -- every player still in the run gets this much in their backpack when it falls
}

export type AreaConfig = {
	id: string,
	displayName: string,
	rule: string, -- one line for the menu
	enemies: string, -- one line about its enemies for the menu
	map: string?, -- ServerStorage.ExpeditionMaps.<map>; nil = not built yet
	theme: string, -- Config/Themes
	names: { [string]: string }, -- role id -> enemy name (also: which roles appear)
	models: { [string]: string }?, -- role id -> model id (Config/EnemyMeshes); nil = the shared models
	boss: AreaBoss?, -- guards the best loot (at Map.Boss.Spawn); nil = no boss
	roleWeights: { [string]: number }, -- how often each role comes in a group
	power: number, -- the weapon tier it asks for on Normal (Config/Power)
	damage: number,
	scrap: number, -- multiplies the scrap of every pile
	groupSize: number, -- enemies in a roaming group
	groupInterval: number, -- seconds between two roaming groups
	maxAlive: number, -- roaming enemies at the same time at most (extraction waves come on top)
}

-- As strong as the first level of this Defense location: with the weapon that wins there you can do it here.
local function likeLocation(number: number): number
	return DefenseLocations.power(DefenseLocations.list[number].id, 1)
end

local Expeditions = {
	upgradeId = "Boathouse", -- the sailboat at the boathouse is where you leave
	boatPartName = "SailboatDeck", -- in Lobby.Upgrades.Boathouse.Restored: gets the prompt

	-- Piles in Map.Loot are named after their kind.
	loot = {
		-- Balance (block 5): a full backpack in area 1 takes about 8 minutes with fighting (~30 searches),
		-- areas 2 and 3 about 10-12. The safes stay worth the fight with the boss.
		Pile = { min = 2, max = 4, displayName = "Schroothoop" },
		Crate = { min = 5, max = 8, displayName = "Krat" },
		Wreck = { min = 9, max = 14, displayName = "Wrak" },
		Safe = { min = 45, max = 65, displayName = "Kluis" }, -- the boss guards these
	} :: { [string]: LootKind },
	searchTime = 1.5, -- seconds holding the prompt
	promptDistance = 9, -- studs
	noiseChance = 0.25, -- chance a search brings a group to that spot
	noiseGroupSize = 3,

	bossModelWait = 15, -- seconds the boss waits at the start of a run for its voxel model to load
	spawnMinDistance = 60, -- roaming groups appear at Map.Spawns points at least this far from every player
	huntRange = 400, -- studs: enemies see players this far

	-- Extraction: call the boat at Map.Extraction.Beacon, hold out, then step into Map.Extraction.Zone.
	extractionTime = 60, -- seconds until the boat arrives
	extractionGroupInterval = 12, -- seconds between groups while you wait
	extractionGroupSize = 3,
	boatWait = 20, -- seconds the boat waits; whoever is not in the zone stays behind (and can call again)

	-- Falling down
	downedTime = 30, -- seconds a fallen player can be helped up
	reviveTime = 3, -- seconds holding the prompt
	reviveDistance = 8, -- studs
	reviveHealth = 0.4, -- part of max health after being helped up
	downedWalkSpeed = 3, -- crawling
	deathKeep = 0.5, -- part of the backpack you keep when you are out
	backpackSize = 250, -- most scrap you can carry in area 1; other areas multiply it by their `scrap` (full = time to call the boat)

	order = { "Outskirts", "Factory", "Military" },
	list = {
		{
			id = "Outskirts",
			displayName = "Verlaten buitenwijk",
			rule = "Lege straten en oude huizen: een goede plek om te beginnen.",
			enemies = "Rondzwervende groepjes; lawaai trekt ze aan.",
			map = "Outskirts",
			theme = "Outskirts",
			names = { Walker = "Buurtbewoner", Runner = "Straathond", Spitter = "Tuinman", Exploder = "Vuilniszakman", ShieldBearer = "Agent", Giant = "Vuilnisman" },
			models = { Walker = "Resident", Runner = "StrayDog", Spitter = "Gardener", Exploder = "BagMan", ShieldBearer = "RiotCop", Giant = "BinGiant" },
			boss = { id = "Sloper", name = "De Sloper", scrap = 100 },
			roleWeights = { Walker = 6, Runner = 3, Spitter = 2, Exploder = 1, ShieldBearer = 0.8, Giant = 0.3 },
			power = 2.3, -- a little above weapon tier D
			damage = 1.1,
			scrap = 1,
			groupSize = 3,
			groupInterval = 32,
			maxAlive = 10,
		},
		{
			id = "Factory",
			displayName = "Industriële fabriek",
			rule = "Hallen vol machines en giftige plassen. Meer schroot, sterkere vijanden.",
			enemies = "Grotere groepen, ook in de hallen.",
			map = "Factory",
			theme = "Factory",
			names = { Walker = "Fabrieksarbeider", Runner = "Schroothond", Spitter = "Lasser", Exploder = "Gasvatzombie", ShieldBearer = "Bewaker", Giant = "Heftruckreus" },
			models = { Walker = "FactoryWorker", Runner = "ScrapHound", Spitter = "Welder", Exploder = "BarrelZombie", ShieldBearer = "FactoryGuard", Giant = "ForkliftGiant" },
			boss = { id = "Ploegbaas", name = "De Ploegbaas", scrap = 160 },
			roleWeights = { Walker = 5, Runner = 3, Spitter = 2, Exploder = 1, ShieldBearer = 1, Giant = 0.5 },
			power = likeLocation(6), -- between weapon tier B and A
			damage = 1.35,
			scrap = 1.6,
			groupSize = 3,
			groupInterval = 38,
			maxAlive = 9,
		},
		{
			id = "Military",
			displayName = "Militair onderzoekscomplex",
			rule = "Het gevaarlijkste gebied, met het meeste schroot.",
			enemies = "Snel en in grote groepen.",
			map = "Military",
			theme = "Military",
			names = { Walker = "Soldaat", Runner = "Waakhond", Flyer = "Drone", Spitter = "Vlammenwerper", Exploder = "Mijnzombie", ShieldBearer = "Oproeragent", Healer = "Legerarts", Giant = "Pantserreus" },
			models = { Walker = "Soldier", Runner = "GuardDog", Flyer = "ArmyDrone", Spitter = "Flamethrower", Exploder = "MineZombie", ShieldBearer = "RiotSoldier", Healer = "ArmyMedic", Giant = "ArmourGiant" },
			boss = { id = "Proefreus", name = "De Proefreus", scrap = 240 },
			roleWeights = { Walker = 5, Runner = 3, Flyer = 1.4, Spitter = 0.8, Exploder = 1, ShieldBearer = 1, Healer = 0.7, Giant = 0.5 },
			power = likeLocation(8), -- just above S
			damage = 1.5,
			scrap = 2.4,
			groupSize = 3,
			groupInterval = 38,
			maxAlive = 9,
		},
	} :: { AreaConfig },
}

function Expeditions.index(areaId: string): number?
	return table.find(Expeditions.order, areaId)
end

-- The power an area asks for on a difficulty (0 = weapon tier F, 8 = SSS).
function Expeditions.power(areaId: string, difficultyId: string): number
	local area = Expeditions.list[Expeditions.index(areaId) or 1]
	local mode = Difficulty.expedition[difficultyId] or Difficulty.expedition[Difficulty.default]
	return area.power + mode.power
end

-- The numbers of an area on a difficulty: enemy health and damage, and scrap.
function Expeditions.scaling(areaId: string, difficultyId: string): Scaling
	local area = Expeditions.list[Expeditions.index(areaId) or 1]
	local mode = Difficulty.expedition[difficultyId] or Difficulty.expedition[Difficulty.default]
	return {
		health = Power.factor(Expeditions.power(areaId, difficultyId)),
		damage = area.damage * mode.damage,
		coins = Power.coins(area.power) * mode.coins,
		scrap = area.scrap * mode.scrap,
	}
end

-- Most scrap a backpack holds in this area: as many searches on every difficulty.
function Expeditions.capacity(areaId: string, difficultyId: string): number
	return math.floor(Expeditions.backpackSize * Expeditions.scaling(areaId, difficultyId).scrap + 0.5)
end

-- What the boss of an area puts in everyone's backpack.
function Expeditions.bossScrap(boss: AreaBoss, difficultyId: string): number
	local mode = Difficulty.expedition[difficultyId] or Difficulty.expedition[Difficulty.default]
	return math.floor(boss.scrap * mode.scrap + 0.5)
end

return Expeditions
