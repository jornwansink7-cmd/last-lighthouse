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
	attachmentLuck: number, -- on the chances of the better attachments (Attachments.luckFrom and up)
}

local DefenseLevels = {
	waveSize = 12, -- enemies in an ordinary wave
	bossEscort = 11, -- enemies that come with the boss
	list = {
		{ displayName = "De eerste nacht", waves = { 1, 1.3, 1.6, 2 }, boss = "Captain", bossScale = 0.35, attachmentLuck = 0.8 },
		{ displayName = "Het wordt drukker", waves = { 1.3, 1.8, 2.2, 2.6 }, boss = "Captain", bossScale = 0.4, attachmentLuck = 0.8 },
		{ displayName = "Van alle kanten", waves = { 1.8, 2.3, 2.7, 3.2 }, boss = "Captain", bossScale = 0.45, attachmentLuck = 0.8 },
		{ displayName = "Zwaar geschut", waves = { 2.2, 2.8, 3.4, 4 }, boss = "Captain", bossScale = 0.5, attachmentLuck = 0.8 },
		{ displayName = "De bijzondere baas", waves = { 2.6, 3.2, 3.9, 4.5 }, boss = "Special", bossScale = 0.8, attachmentLuck = 0.85 },
		{ displayName = "Stilte voor de storm", waves = { 3.2, 4, 4.8, 5.5 }, boss = "Captain", bossScale = 0.65, attachmentLuck = 0.8 },
		{ displayName = "De grote baas", waves = { 3.5, 4.4, 5.2, 6 }, boss = "Main", bossScale = 1, attachmentLuck = 0.9 },
	} :: { LevelConfig },
	-- One round of endless mode (Config/Endless): the same numbers as `waves`, then the boss.
	endless = { 1, 2.5, 4, 5.5 },
}

return DefenseLevels
