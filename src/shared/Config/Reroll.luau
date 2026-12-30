--!strict
-- The crow trader (Kraai-handelaar) at the Kraaienmarkt (upgrade 5): rolls an attachment again for
-- Schroot. A real gamble: the new result always stays, better or worse. The slot never changes.
--   Tier   = a new tier (tierChances), the bonus itself stays.
--   Rarity = a new rarity, a step up or down from the current one (rarityShift), with a new bonus
--            in that rarity's range (and the Mythic second bonus, or without it).
--   Both   = both at once, a bit cheaper than the two apart (bothFactor).
-- Rules in shared/AttachmentUtil (reroll), the server side in lobby/server/RerollService.

export type Mode = "Tier" | "Rarity" | "Both"

local Reroll = {
	upgradeId = "Garden", -- the Kraaienmarkt is upgrade 5 (in place of the old vegetable garden)
	modes = { "Tier", "Rarity", "Both" } :: { Mode },
	modeNames = { Tier = "Tier", Rarity = "Zeldzaamheid", Both = "Allebei" } :: { [string]: string },

	-- Schroot per reroll, by the attachment's current rarity.
	tierCost = { Common = 25, Uncommon = 40, Rare = 60, Epic = 85, Legendary = 120, Mythic = 165, Divine = 230 } :: { [string]: number },
	rarityCost = { Common = 80, Uncommon = 120, Rare = 180, Epic = 275, Legendary = 400, Mythic = 585, Divine = 850 } :: { [string]: number },
	bothFactor = 0.85, -- Both costs (tier + rarity) times this

	-- A new tier, in percent (F..SSS, together 100). A bit better than a Normal drop.
	tierChances = { F = 22, E = 20, D = 17, C = 14, B = 10, A = 7.5, S = 5, SS = 3, SSS = 1.5 } :: { [string]: number },

	-- A new rarity: steps up (+) or down (-) from the current one, in percent (together 100).
	-- It stops at Common and at topRarity; a Divine can only stay or go down.
	topRarity = "Mythic", -- Divine only comes from winning on Nightmare
	rarityShift = { [-2] = 8, [-1] = 30, [0] = 26, [1] = 28, [2] = 7, [3] = 1 } :: { [number]: number },

	promptDistance = 10, -- studs: "Handelen" at the crow
	menuSize = Vector2.new(1120, 680),
	rollTime = 1.6, -- seconds the result spins in the menu before it lands
	cooldown = 0.6, -- seconds between two rerolls of one player (no spam)
	-- "Automatisch": the menu asks for one roll after the other until your goal (shared/RerollUtil).
	auto = {
		budgets = { 500, 1000, 2500 }, -- Schroot it may spend at most; the menu adds "Alles"
		pause = 0.65, -- seconds between an outcome and the next request (more than `cooldown`)
		goalTier = "S", -- what the sheet starts with
		goalRarity = "Legendary",
		forecastCap = 10000, -- the chance to make it is worked out up to this much Schroot
	},
	distance = 14, -- studs: how close to the crow you must stand
}

return Reroll
