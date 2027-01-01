--!strict
-- The Robux shop: what is for sale, for how much, and what it does. Everything has a fixed outcome:
-- nothing here is rolled. But coins and Schroot buy chances (chests, crow, wizard) and the luck potion
-- raises them, so Roblox calls those paid random items: `chance` items are only sold to players for whom
-- PolicyService allows that, and DataService keeps bought coins and Schroot away from chances for others.
-- Paying: common/server/ShopService. Menu: lobby/client/ShopMenuController.
-- `robloxId` comes from the Creator Dashboard (docs/experience-instellen.md); 0 = not made yet: the
-- shop says "Binnenkort" and nothing can be bought. In Studio an item without an id is a free test.

export type Item = {
	id: string, -- saved: never reuse an id for something else
	kind: "Pass" | "Product", -- a pass is bought once and stays; a product is used up
	robloxId: number,
	price: number, -- Robux; only shown until Roblox tells the real price
	displayName: string,
	text: string,
	section: string, -- Shop.sections, or "Packs", "Coins", "Scrap", "Potions", "Skins", "Pets" or "Beam": those have a page of their own
	once: boolean?, -- a product that stays yours: sold once and saved (DataService), not a credit
	skin: string?, -- what it gives: a skin (Config/Skins),
	pack: string?, -- a weapon pack (Config/ShopPacks),
	pet: string?, -- a pet (Config/Pets),
	beam: boolean?, -- the colours of the light beam (Shop.beam),
	coins: number?, -- coins, counted in won matches (CoinUtil.win: they grow with the player),
	scrap: number?, -- Schroot,
	potion: string?, -- a large potion (Config/Potions), used at once
	chance: boolean?, -- counts as a paid random item: not for sale to everyone (see above)
	support: boolean?, -- or a thank-you: the title Beschermer and a name on the support board (no Schroot)
}

export type BeamColor = { id: string, displayName: string, color: Color3 }

local Shop = {
	menuKey = Enum.KeyCode.B,
	cooldown = 0.5, -- seconds between two requests of one player
	choiceCooldown = 0.1, -- seconds between two choices of a skin or beam colour
	testDelay = 1, -- Studio: a test purchase takes this long
	receiptWait = 20, -- seconds a paid product may take to arrive before we stop waiting for it
	promptTimeout = 60, -- seconds an open Roblox window counts as "still buying"
	passRefresh = 60, -- seconds between checks of the passes (a refund or a free trial can end one)
	policyRetry = 15, -- seconds between tries to ask Roblox whether paid random items are allowed; until then they are not
	receiptsKept = 100, -- purchases remembered per player, so none is given twice

	pages = { -- buttons at the top of the menu, in this order
		{ id = "Pack", displayName = "Pakketten", picture = "PackLegend" },
		{ id = "Stock", displayName = "Voorraad", picture = "CoinsBag" },
		{ id = "Skins", displayName = "Skins", picture = "SkinIce" },
		{ id = "Pets", displayName = "Huisdieren", picture = "PetKraken" },
		{ id = "Beam", displayName = "Lichtbundel", picture = "BeamLamp" },
		{ id = "Extra", displayName = "Extra's", picture = "Thanks50" },
	},
	-- On the shelves next to the weapon pack: the first eight this player may buy
	highlights = { "PetCrab", "PetSeagull", "PetKraken", "SkinLava", "CoinsChest", "ScrapCrate", "Vip", "MoreSpace", "SkinGold", "SkinIce" },
	sections = { -- of the page "Extra's"
		{ id = "Passes", displayName = "Voor altijd" },
		{ id = "Match", displayName = "Hulp in een potje" },
		{ id = "Thanks", displayName = "Steun het spel" },
	},

	list = {
		{
			id = "MoreSpace",
			kind = "Pass",
			robloxId = 2135440906,
			price = 99,
			displayName = "Grote kist",
			text = "Bewaar 60 attachments in plaats van 30.",
			section = "Passes",
		},
		{
			id = "Vip",
			kind = "Pass",
			robloxId = 2135163618,
			price = 199,
			displayName = "VIP",
			text = "Een gouden naam boven je hoofd, de titel Erewachter en de zwart met gouden skin Erewacht.",
			section = "Passes",
		},
		{
			id = "StandUp",
			kind = "Product",
			robloxId = 3756180382,
			price = 25,
			displayName = "Opstaan",
			text = "Story: sta een keer weer op waar je viel, met al je HP. Een keer per potje.",
			section = "Match",
		},
		{
			id = "RepairLighthouse",
			kind = "Product",
			robloxId = 3756182173,
			price = 35,
			displayName = "Vuurtoren herstellen",
			text = "Verdedigen: de vuurtoren krijgt de helft van zijn HP terug. Een keer per potje, niet in Eindeloos.",
			section = "Match",
		},
		{
			id = "PackBeach",
			kind = "Product",
			robloxId = 3756182671,
			price = 79,
			displayName = "Pakket Strandjutter",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackBeach",
		},
		{
			id = "PackFisher",
			kind = "Product",
			robloxId = 3756182945,
			price = 99,
			displayName = "Pakket Visser",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackFisher",
		},
		{
			id = "PackSailor",
			kind = "Product",
			robloxId = 3756184179,
			price = 149,
			displayName = "Pakket Matroos",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackSailor",
		},
		{
			id = "PackSkipper",
			kind = "Product",
			robloxId = 3756186445,
			price = 199,
			displayName = "Pakket Schipper",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackSkipper",
		},
		{
			id = "PackHelmsman",
			kind = "Product",
			robloxId = 3756189526,
			price = 249,
			displayName = "Pakket Stuurman",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackHelmsman",
		},
		{
			id = "PackCaptain",
			kind = "Product",
			robloxId = 3756189821,
			price = 299,
			displayName = "Pakket Kapitein",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackCaptain",
		},
		{
			id = "PackKeeper",
			kind = "Product",
			robloxId = 3756190031,
			price = 399,
			displayName = "Pakket Wachter",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackKeeper",
		},
		{
			id = "PackLegend",
			kind = "Product",
			robloxId = 3756190220,
			price = 499,
			displayName = "Pakket Legende",
			text = "Een vast wapenpakket (Config/ShopPacks).",
			section = "Packs",
			once = true,
			pack = "PackLegend",
		},
		{
			id = "CoinsHandful",
			kind = "Product",
			robloxId = 3756568456,
			price = 49,
			displayName = "Handvol coins",
			text = "Coins van 3 gewonnen potjes op de verste plek die je hebt gehaald.",
			section = "Coins",
			coins = 3,
			chance = true,
		},
		{
			id = "CoinsBag",
			kind = "Product",
			robloxId = 3756568912,
			price = 99,
			displayName = "Zak coins",
			text = "Coins van 8 gewonnen potjes op de verste plek die je hebt gehaald.",
			section = "Coins",
			coins = 8,
			chance = true,
		},
		{
			id = "CoinsChest",
			kind = "Product",
			robloxId = 3756569152,
			price = 199,
			displayName = "Kist coins",
			text = "Coins van 20 gewonnen potjes op de verste plek die je hebt gehaald.",
			section = "Coins",
			coins = 20,
			chance = true,
		},
		{
			id = "ScrapTray",
			kind = "Product",
			robloxId = 3756569483,
			price = 49,
			displayName = "Bakje Schroot",
			text = "150 Schroot.",
			section = "Scrap",
			scrap = 150,
			chance = true,
		},
		{
			id = "ScrapCrate",
			kind = "Product",
			robloxId = 3756569792,
			price = 99,
			displayName = "Krat Schroot",
			text = "400 Schroot.",
			section = "Scrap",
			scrap = 400,
			chance = true,
		},
		{
			id = "ScrapLoad",
			kind = "Product",
			robloxId = 3756570049,
			price = 199,
			displayName = "Lading Schroot",
			text = "1.000 Schroot.",
			section = "Scrap",
			scrap = 1000,
			chance = true,
		},
		{
			id = "PotionStrength",
			kind = "Product",
			robloxId = 3756570934,
			price = 59,
			displayName = "Grote Krachtdrank",
			text = "20% meer schade, 6 potjes lang.",
			section = "Potions",
			potion = "Strength",
		},
		{
			id = "PotionHealth",
			kind = "Product",
			robloxId = 3756571113,
			price = 59,
			displayName = "Grote Levensdrank",
			text = "25% meer HP, 6 potjes lang.",
			section = "Potions",
			potion = "Health",
		},
		{
			id = "PotionCoins",
			kind = "Product",
			robloxId = 3756571289,
			price = 59,
			displayName = "Grote Muntendrank",
			text = "50% meer coins, 6 potjes lang.",
			section = "Potions",
			potion = "Coins",
		},
		{
			id = "PotionScrap",
			kind = "Product",
			robloxId = 3756571421,
			price = 59,
			displayName = "Grote Schrootdrank",
			text = "50% meer Schroot, 6 potjes lang.",
			section = "Potions",
			potion = "Scrap",
		},
		{
			id = "PotionLuck",
			kind = "Product",
			robloxId = 3756571554,
			price = 59,
			displayName = "Grote Geluksdrank",
			text = "Meer geluk, 6 potjes lang.",
			section = "Potions",
			potion = "Luck",
			chance = true,
		},
		{
			id = "SkinNavy",
			kind = "Product",
			robloxId = 3756190434,
			price = 99,
			displayName = "Skin Zeeman",
			text = "Voor al je wapens.",
			section = "Skins",
			once = true,
			skin = "Navy",
		},
		{
			id = "SkinForest",
			kind = "Product",
			robloxId = 3756190595,
			price = 99,
			displayName = "Skin Bos",
			text = "Voor al je wapens.",
			section = "Skins",
			once = true,
			skin = "Forest",
		},
		{
			id = "SkinIce",
			kind = "Product",
			robloxId = 3756190786,
			price = 149,
			displayName = "Skin IJs",
			text = "Voor al je wapens.",
			section = "Skins",
			once = true,
			skin = "Ice",
		},
		{
			id = "SkinGhost",
			kind = "Product",
			robloxId = 3756190943,
			price = 149,
			displayName = "Skin Spook",
			text = "Voor al je wapens.",
			section = "Skins",
			once = true,
			skin = "Ghost",
		},
		{
			id = "SkinLava",
			kind = "Product",
			robloxId = 3756191132,
			price = 199,
			displayName = "Skin Lava",
			text = "Voor al je wapens.",
			section = "Skins",
			once = true,
			skin = "Lava",
		},
		{
			id = "SkinGold",
			kind = "Product",
			robloxId = 3756191294,
			price = 199,
			displayName = "Skin Goud",
			text = "Voor al je wapens.",
			section = "Skins",
			once = true,
			skin = "Gold",
		},
		{
			id = "Beam",
			kind = "Product",
			robloxId = 3756191474,
			price = 79,
			displayName = "Eigen lichtbundel",
			text = "Kies een kleur voor de lichtbundel in Verdedigen. Alle kleuren horen erbij.",
			section = "Beam",
			once = true,
			beam = true,
		},
		{
			id = "PetCrab",
			kind = "Product",
			robloxId = 3756191630,
			price = 149,
			displayName = "Huisdier Krab Karel",
			text = "Gaat overal met je mee. Alleen voor de sier.",
			section = "Pets",
			once = true,
			pet = "Crab",
		},
		{
			id = "PetSeagull",
			kind = "Product",
			robloxId = 3756191718,
			price = 199,
			displayName = "Huisdier Meeuw Mies",
			text = "Gaat overal met je mee. Alleen voor de sier.",
			section = "Pets",
			once = true,
			pet = "Seagull",
		},
		{
			id = "PetKraken",
			kind = "Product",
			robloxId = 3756191519,
			price = 249,
			displayName = "Huisdier Kleine kraken",
			text = "Gaat overal met je mee. Alleen voor de sier.",
			section = "Pets",
			once = true,
			pet = "Kraken",
		},
		{
			id = "Thanks50",
			kind = "Product",
			robloxId = 3756191341,
			price = 50,
			displayName = "Bedankje",
			text = "De titel Beschermer en je naam op het bedankbord bij de haven.",
			section = "Thanks",
			once = true,
			support = true,
		},
		{
			id = "Thanks200",
			kind = "Product",
			robloxId = 3756191103,
			price = 200,
			displayName = "Groot bedankje",
			text = "De titel Beschermer en je naam hoger op het bedankbord.",
			section = "Thanks",
			once = true,
			support = true,
		},
		{
			id = "Thanks500",
			kind = "Product",
			robloxId = 3756190727,
			price = 500,
			displayName = "Reuzenbedankje",
			text = "De titel Beschermer en je naam bovenaan bij de grootste steun op het bedankbord.",
			section = "Thanks",
			once = true,
			support = true,
		},
	} :: { Item },

	-- Item "Beam": the colour of the light beam in Defense. With more players the colour of the Light
	-- Keeper counts, otherwise of whoever joined first (defense/server/LighthouseService).
	beam = {
		itemId = "Beam",
		list = {
			{ id = "Red", displayName = "Rood", color = Color3.fromRGB(255, 120, 95) },
			{ id = "Orange", displayName = "Oranje", color = Color3.fromRGB(255, 175, 80) },
			{ id = "Green", displayName = "Groen", color = Color3.fromRGB(125, 255, 140) },
			{ id = "Blue", displayName = "Blauw", color = Color3.fromRGB(110, 180, 255) },
			{ id = "Purple", displayName = "Paars", color = Color3.fromRGB(190, 130, 255) },
			{ id = "Pink", displayName = "Roze", color = Color3.fromRGB(255, 140, 210) },
		} :: { BeamColor },
	},

	-- Items with `support`: the names on the board (lobby/server/SupportBoardService)
	support = {
		titleId = "Beschermer", -- Config/Titles
		storeName = "Supporters_v1",
		size = 100, -- names on the board, the biggest support first (DataStore limit: 100)
		perPage = 14, -- names at a time, in two columns
		pageTime = 8, -- seconds
		refresh = 180, -- seconds between reading the list again
	},

	-- Story: standing up again (story/server/StandUpService)
	standUp = {
		offerTime = 15, -- seconds to choose when everybody is down; then the match is lost
		buyingTime = 3, -- the clock keeps at least this much while somebody is paying
		protectTime = 4, -- seconds enemies leave you alone afterwards
	},
	-- Defense: repairing the lighthouse (defense/server/RepairService)
	repair = {
		fraction = 0.5, -- of its full health
		offerBelow = 0.5, -- offered once its health is under this part
		key = Enum.KeyCode.H,
	},

	nameColor = Color3.fromRGB(255, 214, 96), -- VIP: the name above the head

	byId = {} :: { [string]: Item }, -- filled in below
	byRobloxId = {} :: { [number]: Item },
}

for _, item in Shop.list do
	Shop.byId[item.id] = item
	if item.robloxId ~= 0 then
		Shop.byRobloxId[item.robloxId] = item
	end
end

return Shop
