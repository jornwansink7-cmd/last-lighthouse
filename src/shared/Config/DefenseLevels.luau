--!strict
-- Defense: every location has these seven levels, on every difficulty. A level is some ordinary waves
-- and then a boss wave. Which enemies come is worked out by Config/Waves from the location's own list.
-- They open one after another; the rules are in shared/DefenseProgress.

export type LevelConfig = {
	displayName: string,
	-- One number per ordinary wave: the place in the location's wave list (Waves.byLocation, 1 = light,
	-- 6 = heavy). 2.5 = halfway between wave 2 and wave 3.
	waves: { number },
	-- Captain: a small boss; Special: the extra boss of level 5; Main: the boss of the location
	boss: "Captain" | "Special" | "Main",
	bossScale: number, -- on the health and the coins of the location's boss (Config/Bosses.healthScale)
	waveSize: number, -- enemies in an ordinary wave (never more than Enemies.maxAlive at the same time)
	bossEscort: number, -- enemies that come with the boss
	speed: number, -- how fast everyone walks, on top of DefenseLocations.enemySpeed
	winBonus: number, -- extra coins for winning: this part of everything the match gave
	attachmentsAhead: number, -- the attachment for winning has the chances of this many levels further (7 = one location)
}

local DefenseLevels = {
	-- The health of an enemy hardly rises within a location (DefenseLocations.powerInLocation: Hard has to
	-- stay below the next location), so the levels differ in how many come and how fast they are.
	list = {
		{ displayName = "De eerste nacht", waves = { 1, 1.3, 1.6, 2 }, boss = "Captain", bossScale = 0.35, waveSize = 9, bossEscort = 8, speed = 0.9, winBonus = 0.1, attachmentsAhead = 0 },
		{ displayName = "Het wordt drukker", waves = { 1.3, 1.8, 2.2, 2.6 }, boss = "Captain", bossScale = 0.4, waveSize = 10, bossEscort = 9, speed = 0.95, winBonus = 0.25, attachmentsAhead = 2 },
		{ displayName = "Van alle kanten", waves = { 1.8, 2.3, 2.7, 3.2 }, boss = "Captain", bossScale = 0.45, waveSize = 11, bossEscort = 10, speed = 1, winBonus = 0.4, attachmentsAhead = 4 },
		{ displayName = "Zwaar geschut", waves = { 2.2, 2.7, 3.2, 3.7 }, boss = "Captain", bossScale = 0.5, waveSize = 13, bossEscort = 11, speed = 1.03, winBonus = 0.55, attachmentsAhead = 6 },
		{ displayName = "De bijzondere baas", waves = { 2.4, 3, 3.6, 4.2 }, boss = "Special", bossScale = 0.8, waveSize = 14, bossEscort = 12, speed = 1.06, winBonus = 0.7, attachmentsAhead = 9 },
		{ displayName = "Stilte voor de storm", waves = { 2.8, 3.4, 4, 4.6 }, boss = "Captain", bossScale = 0.65, waveSize = 16, bossEscort = 13, speed = 1.08, winBonus = 0.85, attachmentsAhead = 11 },
		{ displayName = "De grote baas", waves = { 3, 3.7, 4.3, 5 }, boss = "Main", bossScale = 1, waveSize = 18, bossEscort = 14, speed = 1.1, winBonus = 1, attachmentsAhead = 14 },
	} :: { LevelConfig },
	-- One round of endless mode (Config/Endless): the same numbers as `waves`, then the boss.
	endless = { waves = { 1, 2.5, 4, 5.5 }, waveSize = 12, bossEscort = 11 },
}

return DefenseLevels
