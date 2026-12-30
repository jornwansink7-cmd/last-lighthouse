--!strict
-- The Robux shop: what is for sale, for how much, and what it does. Everything has a fixed outcome:
-- nothing here is rolled, and coins or Schroot are never sold (then the chests, the lucky wheel, the
-- crow and the wizard would count as paid random items).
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
	section: string, -- Shop.sections
}

local Shop = {
	menuKey = Enum.KeyCode.B,
	menuSize = Vector2.new(880, 640), -- pixels
	cooldown = 0.5, -- seconds between two requests of one player
	testDelay = 1, -- Studio: a test purchase takes this long
	receiptWait = 20, -- seconds a paid product may take to arrive before we stop waiting for it
	promptTimeout = 60, -- seconds an open Roblox window counts as "still buying"
	passRefresh = 60, -- seconds between checks of the passes (a refund or a free trial can end one)
	receiptsKept = 100, -- purchases remembered per player, so none is given twice

	sections = {
		{ id = "Passes", displayName = "Voor altijd" },
		{ id = "Match", displayName = "Hulp in een potje" },
	},

	list = {
		{
			id = "MoreSpace",
			kind = "Pass",
			robloxId = 0,
			price = 99,
			displayName = "Grote kist",
			text = "Bewaar 60 attachments in plaats van 30.",
			section = "Passes",
		},
		{
			id = "Vip",
			kind = "Pass",
			robloxId = 0,
			price = 199,
			displayName = "VIP",
			text = "Een gouden naam boven je hoofd en de titel Erewachter.",
			section = "Passes",
		},
		{
			id = "StandUp",
			kind = "Product",
			robloxId = 0,
			price = 25,
			displayName = "Opstaan",
			text = "Story: sta een keer weer op waar je viel, met al je HP. Een keer per potje.",
			section = "Match",
		},
		{
			id = "RepairLighthouse",
			kind = "Product",
			robloxId = 0,
			price = 35,
			displayName = "Vuurtoren herstellen",
			text = "Verdedigen: de vuurtoren krijgt de helft van zijn HP terug. Een keer per potje, niet in Eindeloos.",
			section = "Match",
		},
	} :: { Item },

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
