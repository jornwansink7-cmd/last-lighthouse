--!strict
-- The 15 lobby upgrades that restore the island. Bought in this order with coins.
-- Each one swaps a Broken model for a Restored model on the island (per player, client-side).

export type UpgradeConfig = {
	id: string,
	displayName: string,
	price: number, -- coins
	change: string, -- what changes on the island
	effect: string, -- what it does in the game
}

local Upgrades = {
	-- Effects that other code reads (keep in sync with the list below).
	effects = {
		lobbyWalkSpeedBonus = 0.2, -- PathsAndStairs: +20% walk speed in the lobby
		maxHealthBonus = 0.1, -- KeeperHouse: +10% max HP in every mode
		coinBonus = 0.05, -- Garden: +5% coins per kill
		healBetweenWaves = 0.15, -- Campfire: 15% of max HP back between waves
		title = "Laatste Wachter", -- GoldenLamp
	},
	list = {
		{ id = "Lighthouse", displayName = "Vuurtoren herstellen", price = 250, change = "Gaten gedicht, begroeiing weg, lamp brandt weer zwak", effect = "Lichtbundel werkt in Verdedigen" },
		{ id = "Harbor", displayName = "Haven herstellen", price = 500, change = "Nieuwe steiger en een motorboot", effect = "Ontgrendelt de modus Verdedigen" },
		{ id = "ChestStall", displayName = "Kistenkraampje", price = 800, change = "Ingestort kraampje wordt weer een kraam vol kisten", effect = "Kisten openen en kopen, wapens kiezen" },
		{ id = "Workbench", displayName = "Werkbank", price = 1200, change = "Werkplaats naast het kraampje", effect = "Attachments op wapens zetten en wisselen" },
		{ id = "PathsAndStairs", displayName = "Paden en trappen", price = 1700, change = "Overgroeide paden vrij, nieuwe trappen", effect = "+20% loopsnelheid in de lobby, nieuwe delen bereikbaar" },
		{ id = "KeeperHouse", displayName = "Wachtershuisje", price = 2300, change = "Huisje van de wachter opgeknapt", effect = "+10% max HP in alle modes" },
		{ id = "Boathouse", displayName = "Botenhuis", price = 3000, change = "Grotere boot", effect = "Story stages 6–10 bereikbaar" },
		{ id = "PolishedLamp", displayName = "Lamp oppoetsen", price = 4000, change = "Lamp glanst, sterker licht", effect = "Lichtbundel +25% bereik" },
		{ id = "Garden", displayName = "Moestuin", price = 5200, change = "Moestuin en kas", effect = "+5% coins per kill" },
		{ id = "RadioTower", displayName = "Radiotoren", price = 6500, change = "Radiomast op de heuvel", effect = "Story stages 11–15 bereikbaar" },
		{ id = "Arsenal", displayName = "Arsenaal", price = 8000, change = "Wapenkamer in de vuurtoren", effect = "Tweede wapenslot" },
		{ id = "Campfire", displayName = "Kampvuurplein", price = 10000, change = "Plein met kampvuur en bankjes", effect = "Tussen waves 15% HP terug" },
		{ id = "TrophyHall", displayName = "Trofeeënhal", price = 12500, change = "Hal met beelden van verslagen bosses", effect = "Toont bosses en een ranglijst" },
		{ id = "CliffCannon", displayName = "Klifkanon", price = 15000, change = "Kanon op de klif", effect = "In Verdedigen schiet een kanon bij de vuurtoren zelf" },
		{ id = "GoldenLamp", displayName = "Gouden lamp", price = 20000, change = "Vuurtoren volledig glorieus, eiland bloeit", effect = "Lichtbundel maximaal en titel \"Laatste Wachter\"" },
	} :: { UpgradeConfig },
	byId = {} :: { [string]: UpgradeConfig },
}

for _, upgrade in Upgrades.list do
	Upgrades.byId[upgrade.id] = upgrade
end

return Upgrades
