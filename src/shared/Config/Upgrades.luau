--!strict
-- The 14 lobby upgrades that restore the island. Bought in this order with coins.
-- Each one swaps a Broken model for a Restored model on the island (per player, client-side).

export type UpgradeConfig = {
	id: string,
	displayName: string,
	price: number, -- coins
	change: string, -- what changes on the island
	effect: string, -- what it does in the game
	says: string, -- what the ghost fisherman says about it in his menu
	also: { string }?, -- other spots (Config/LobbyModels.spots) restored together with it
}

local Upgrades = {
	-- Effects that other code reads (keep in sync with the list below).
	effects = {
		lobbyWalkSpeedBonus = 0.2, -- Boathouse (Lobby.pathsUpgradeId): +20% walk speed in the lobby
		maxHealthBonus = 0.2, -- KeeperHouse: +20% max HP in every mode
		healBetweenWaves = 0.15, -- Campfire: 15% of max HP back between waves
	},
	list = {
		{ id = "Harbor", displayName = "Haven herstellen", price = 250, change = "Nieuwe steiger en een motorboot", effect = "Ontgrendelt de modus Verdedigen", says = "Zonder steiger komt hier niemand aan land, maat." },
		{ id = "Smithy", displayName = "Smederij", price = 1_100, change = "Ingestorte smederij brandt weer, met een spooksmid", effect = "De smid smeedt wapens uit je kisten", says = "De smid slaapt al honderd jaar. Maak hem wakker." },
		{ id = "Workbench", displayName = "Werkbank", price = 4_400, change = "Werkplaats naast de smederij", effect = "Attachments op wapens zetten en wisselen", says = "Een wapen zonder knutselwerk is maar half werk." },
		{ id = "Boathouse", displayName = "Botenhuis", price = 15_000, change = "Zeilboot, en het plein en de paden opgeknapt", effect = "Schrootexpeditie, opdrachten, Story stage 6–10 en 20% sneller lopen op het eiland", says = "Ach, die zeilboot. Daar voer ik vroeger zelf mee.", also = { "PathsAndStairs" } },
		{ id = "Garden", displayName = "Kraaienmarkt", price = 40_000, change = "Marktkraam vol glimmende onderdelen, met een kraai-handelaar", effect = "Attachments opnieuw loten voor Schroot", says = "Pas op voor die kraai. Hij is dol op Schroot." },
		{ id = "CliffCannon", displayName = "Tovenaarstoren", price = 140_000, change = "Toren met een tovenaar op de klif", effect = "De tovenaar betovert je attachments voor Schroot", says = "Op de klif woont een tovenaar. Beetje vreemd, wel aardig." },
		{ id = "LighthouseLamp", displayName = "Vuurtorenlamp", price = 470_000, change = "Nieuwe lamp op de kapotte toren, sterker licht", effect = "Lichtbundel +25% bereik", says = "Zonder licht vindt niemand ons eiland, maat." },
		{ id = "PotionHut", displayName = "Drankenhut", price = 1_200_000, change = "Scheef hutje met een borrelende ketel en een kikker", effect = "Dranken voor meer geluk, coins, Schroot, schade of HP", says = "Die kikker brouwt van alles. Ik drink alleen zeewater." },
		{ id = "RadioTower", displayName = "Radiotoren", price = 3_400_000, change = "Radiomast op de heuvel", effect = "Story stages 11–15 bereikbaar", says = "Hoor je dat gekraak? Er roept nog iemand om hulp." },
		{ id = "Arsenal", displayName = "Arsenaal", price = 8_800_000, change = "Wapenkamer naast de vuurtoren", effect = "Tweede wapenslot", says = "Eén wapen is geen wapen. Neem er twee mee." },
		{ id = "KeeperHouse", displayName = "Wachtershuisje", price = 20_000_000, change = "Huisje van de wachter opgeknapt", effect = "+20% max HP in alle modes", says = "Een goed bed maakt een sterke wachter." },
		{ id = "Campfire", displayName = "Kampvuurplein", price = 40_000_000, change = "Plein met kampvuur en bankjes", effect = "Tussen waves 15% HP terug", says = "Bij het vuur wordt zelfs een geest weer warm." },
		{ id = "TrophyHall", displayName = "Trofeeënhal", price = 80_000_000, change = "Hal met beelden van verslagen bosses", effect = "Toont bosses en een ranglijst", says = "Zet ze daar maar neer, de monsters die je versloeg." },
		{ id = "Lighthouse", displayName = "De vuurtoren", price = 210_000_000, change = "Vuurtoren volledig hersteld met gouden dak, eiland bloeit", effect = "Lichtbundel maximaal en titel \"Laatste Wachter\"", says = "Mijn mooie toren... nog één keer laten stralen." },
	} :: { UpgradeConfig },
	byId = {} :: { [string]: UpgradeConfig },
}

for _, upgrade in Upgrades.list do
	Upgrades.byId[upgrade.id] = upgrade
end

return Upgrades
