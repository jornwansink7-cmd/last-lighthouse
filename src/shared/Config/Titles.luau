--!strict
-- Titles a player earns and can wear above their head (common/server/TitleService, menu in
-- lobby/client/TitlesController), and the Roblox badges for the big moments. Only for show, except
-- the Schroot you get once per title. What counts is worked out from the saved progress in
-- shared/TitleUtil.

-- A number from the saved progress (TitleUtil.stats).
export type Stat =
	"Always" -- 1 for everyone
	| "Story" -- highest story stage cleared
	| "Survivors" -- 1 once they are rescued
	| "Defense" -- locations with every level won (on Normal)
	| "DefenseNightmare" -- locations with every level won on Nightmare
	| "Kills"
	| "Bosses" -- different bosses defeated, in every mode
	| "HallBosses" -- the ones with a plinth in the Trofeeënhal
	| "Areas" -- scrap areas you got away from
	| "ScrapHome" -- Schroot brought home from expeditions, all together
	| "Mythic" -- 1 while you have a Mythical or Divine attachment
	| "Streak" -- days in a row at the lucky wheel
	| "Upgrades"
	| "Never" -- comes from the Robux shop

export type Title = {
	id: string, -- saved: never reuse an id for something else
	displayName: string,
	how: string,
	level: "Bronze" | "Silver" | "Gold",
	stat: Stat,
	goal: number,
	pass: string?, -- comes with this shop pass (Config/Shop) while you have it: not earned, no Schroot
	support: boolean?, -- the same for a thank-you from the shop (Config/Shop `support`)
}

export type Badge = {
	id: number, -- from the Creator Dashboard; 0 = not made yet: skipped
	displayName: string, -- name and text for the Creator Dashboard
	description: string,
	icon: string, -- picture in assets/badges
	title: string?, -- given with this title, or
	stat: Stat?, -- when this number reaches `goal`
	goal: number?,
}

local Titles = {
	rewardScrap = 50, -- once per title
	cooldown = 0.3, -- seconds between two choices of one player
	joinDelay = 12, -- seconds after loading before messages come: first the loading screen must be gone
	maxMessages = 3, -- more new titles at once give one message together
	badgeRetry = 60, -- seconds before a badge that failed is tried again

	menuKey = Enum.KeyCode.T,
	menuSize = Vector2.new(880, 660), -- pixels

	levels = {
		-- ink: on paper; tag: above a head, in the dark
		Bronze = { displayName = "Brons", ink = Color3.fromRGB(158, 94, 48), tag = Color3.fromRGB(232, 160, 104) },
		Silver = { displayName = "Zilver", ink = Color3.fromRGB(112, 124, 142), tag = Color3.fromRGB(214, 224, 236) },
		Gold = { displayName = "Goud", ink = Color3.fromRGB(190, 134, 28), tag = Color3.fromRGB(255, 214, 96) },
	} :: { [string]: { displayName: string, ink: Color3, tag: Color3 } },

	-- From easy to hard: whoever earns their first ones wears the last of them.
	list = {
		{ id = "Strandjutter", displayName = "Strandjutter", how = "Haal stage 1 van Story", level = "Bronze", stat = "Story", goal = 1 },
		{ id = "Lampenist", displayName = "Lampenist", how = "Win alle 7 levels van een vuurtoren", level = "Bronze", stat = "Defense", goal = 1 },
		{ id = "Spokenjager", displayName = "Spokenjager", how = "Haal stage 5 van Story", level = "Bronze", stat = "Story", goal = 5 },
		{ id = "TrouweWachter", displayName = "Trouwe wachter", how = "Draai 7 dagen op rij aan het geluksrad", level = "Bronze", stat = "Streak", goal = 7 },
		{ id = "Rioolheld", displayName = "Rioolheld", how = "Haal stage 10 van Story", level = "Silver", stat = "Story", goal = 10 },
		{ id = "Wezenjager", displayName = "Wezenjager", how = "Versla 1.000 wezens", level = "Silver", stat = "Kills", goal = 1000 },
		{ id = "Smokkelaar", displayName = "Smokkelaar", how = "Ontsnap uit alle drie de schrootgebieden", level = "Silver", stat = "Areas", goal = 3 },
		{ id = "Redder", displayName = "Redder", how = "Red de overlevenden in stage 15 van Story", level = "Silver", stat = "Survivors", goal = 1 },
		{ id = "Schatbewaarder", displayName = "Schatbewaarder", how = "Vul de vondstenkast: alle 15 vondsten van Story", level = "Silver", stat = "Story", goal = 15 },
		{ id = "Verzamelaar", displayName = "Verzamelaar", how = "Krijg een Mythisch of Goddelijk attachment", level = "Silver", stat = "Mythic", goal = 1 },
		{ id = "Vuurtorenheld", displayName = "Vuurtorenheld", how = "Win alle levels van alle tien de vuurtorens", level = "Silver", stat = "Defense", goal = 10 },
		{ id = "Schrootkoning", displayName = "Schrootkoning", how = "Breng 5.000 Schroot thuis van expedities", level = "Gold", stat = "ScrapHome", goal = 5000 },
		{ id = "Bazenjager", displayName = "Bazenjager", how = "Versla alle 13 bazen van de Trofeeënhal", level = "Gold", stat = "HallBosses", goal = 13 },
		{ id = "Nachtmerriewachter", displayName = "Nachtmerriewachter", how = "Win alle levels van alle vuurtorens op Nightmare", level = "Gold", stat = "DefenseNightmare", goal = 10 },
		{ id = "LaatsteWachter", displayName = "Laatste Wachter", how = "Herstel het hele eiland (14 upgrades)", level = "Gold", stat = "Upgrades", goal = 14 },
		{ id = "Erewachter", displayName = "Erewachter", how = "Hoort bij VIP uit de winkel", level = "Gold", stat = "Never", goal = 1, pass = "Vip" },
		{ id = "Beschermer", displayName = "Beschermer", how = "Bedankje uit de winkel", level = "Gold", stat = "Never", goal = 1, support = true },
	} :: { Title },

	badges = {
		{ id = 0, displayName = "Welkom op het eiland", description = "Je hebt voor het eerst voet op je eiland gezet.", icon = "01_welkom", stat = "Always", goal = 1 },
		{ id = 0, displayName = "De eerste tocht", description = "Je hebt stage 1 van Story gehaald.", icon = "02_eerste_tocht", title = "Strandjutter" },
		{ id = 0, displayName = "Het licht brandt nog", description = "Je hebt je eerste vuurtoren verdedigd.", icon = "03_eerste_vuurtoren", title = "Lampenist" },
		{ id = 0, displayName = "Eerste baas", description = "Je hebt je eerste baas verslagen.", icon = "04_eerste_baas", stat = "Bosses", goal = 1 },
		{ id = 0, displayName = "Net op tijd", description = "Je bent voor het eerst ontsnapt met Schroot.", icon = "05_ontsnapt", stat = "Areas", goal = 1 },
		{ id = 0, displayName = "Zeven dagen op rij", description = "Je hebt 7 dagen op rij aan het geluksrad gedraaid.", icon = "06_zeven_dagen", title = "TrouweWachter" },
		{ id = 0, displayName = "Redder", description = "Je hebt alle vijf de overlevenden thuisgebracht.", icon = "07_redder", title = "Redder" },
		{ id = 0, displayName = "Vuurtorenheld", description = "Je hebt alle tien de vuurtorens verdedigd.", icon = "08_vuurtorenheld", title = "Vuurtorenheld" },
		{ id = 0, displayName = "Bazenjager", description = "Je hebt alle 13 bazen van de Trofeeënhal verslagen.", icon = "09_bazenjager", title = "Bazenjager" },
		{ id = 0, displayName = "Laatste Wachter", description = "Je hebt het hele eiland hersteld.", icon = "10_laatste_wachter", title = "LaatsteWachter" },
	} :: { Badge },

	byId = {} :: { [string]: Title }, -- filled in below
}

for _, title in Titles.list do
	Titles.byId[title.id] = title
end

return Titles
