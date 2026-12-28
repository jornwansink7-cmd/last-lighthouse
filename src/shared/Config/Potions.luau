--!strict
-- The potion hut (upgrade 8): a frog brews potions that help you for a number of matches. One potion at
-- a time: more of the same adds up, another kind takes its place. It counts down when a match starts
-- (match/server/PotionService) and only works for the player who drank it.
-- Prices: shared/PotionUtil. Coins grow with the player: they count in won matches (CoinUtil.win), like
-- the prizes of the lucky wheel. Bigger bottles cost more coins and Schroot too.

export type Kind = "Luck" | "Coins" | "Scrap" | "Strength" | "Health"
export type SizeId = "Small" | "Medium" | "Large"

export type KindConfig = {
	displayName: string,
	color: Color3,
	summary: string, -- what it does, for the menu
	coins: number, -- price of a small bottle, in won matches (0 = Schroot only)
	scrap: { [SizeId]: number }?, -- its own price in Schroot; default: the Schroot of the bottle (`sizes`)
}

export type SizeConfig = {
	displayName: string,
	matches: number, -- it works this many matches
	coins: number, -- times the coins of a small bottle
	scrap: number,
}

local Potions = {
	upgradeId = "PotionHut",
	maxMatches = 12, -- of the same potion, all bottles together

	order = { "Luck", "Coins", "Scrap", "Strength", "Health" } :: { Kind },
	kinds = {
		Luck = {
			displayName = "Geluksdrank",
			color = Color3.fromRGB(86, 176, 84),
			summary = "Meer kans op zeldzame attachments in Verdedigen. In Story win je de kist van een moeilijkheid hoger (op Nightmare: 50% kans op een extra kist).",
			coins = 0.2,
		},
		Coins = {
			displayName = "Muntendrank",
			color = Color3.fromRGB(226, 172, 58),
			summary = "50% meer coins voor elke vijand en voor winnen.",
			coins = 0,
			scrap = { Small = 40, Medium = 105, Large = 190 },
		},
		Scrap = {
			displayName = "Schrootdrank",
			color = Color3.fromRGB(72, 132, 190),
			summary = "50% meer Schroot van alles wat je meebrengt van een expeditie.",
			coins = 0.15,
		},
		Strength = {
			displayName = "Krachtdrank",
			color = Color3.fromRGB(196, 62, 52),
			summary = "20% meer schade met elk wapen.",
			coins = 0.15,
		},
		Health = {
			displayName = "Levensdrank",
			color = Color3.fromRGB(214, 104, 156),
			summary = "25% meer HP.",
			coins = 0.12,
		},
	} :: { [string]: KindConfig },

	sizeOrder = { "Small", "Medium", "Large" } :: { SizeId },
	sizes = {
		Small = { displayName = "Klein", matches = 1, coins = 1, scrap = 0 },
		Medium = { displayName = "Middel", matches = 3, coins = 2.7, scrap = 25 },
		Large = { displayName = "Groot", matches = 6, coins = 5, scrap = 60 },
	} :: { [string]: SizeConfig },

	-- What they do
	luck = 1.5, -- Defense: times DefenseLevels.attachmentLuck
	extraChest = 0.5, -- Story on the highest difficulty: chance of a second chest
	coinBonus = 0.5,
	scrapBonus = 0.5,
	damageBonus = 0.2,
	healthBonus = 0.25,

	cooldown = 0.6, -- seconds between two purchases
	distance = 18, -- studs from the frog the server accepts
	menuSize = Vector2.new(1040, 670), -- pixels
}

return Potions
