--!strict
-- The guide for new players: short assignments on the island, one after another (shared/GuideUtil
-- says which one is next, lobby/client/GuideController shows it), and the tips of the first
-- Defense match (defense/client/DefenseTipsController). Skipped for players who are further.

export type StepConfig = {
	number: number, -- "2 van 5": some steps have two versions (enough coins or not)
	text: string, -- {coins} = coins still missing for the next upgrade
	target: string, -- key of `targets`: where the trail of lights goes
}

local Guide = {
	-- Saved per player (DataService.Guide); a client may only send the ones in `fromClient`.
	flags = {
		Talked = "Talked", -- opened the menu of the ghost fisherman
		Done = "Done", -- really did all the steps (set by GuideService); opens the lucky wheel
		Skipped = "Skipped", -- does not want to see the guide; using the closed wheel brings it back
		DefenseTips = "DefenseTips", -- saw the tips of the first Defense match
	},
	fromClient = { Talked = true, Skipped = true, DefenseTips = true } :: { [string]: boolean },
	skipUpgrades = 3, -- players with this many upgrades never see the guide

	stepCount = 5,
	steps = {
		Talk = { number = 1, text = "Volg de lichtjes en praat met de spookvisser", target = "Fisher" },
		Story = { number = 2, text = "Stap in de vissersboot en haal stage 1 van Story", target = "Rowboat" },
		EarnHarbor = { number = 3, text = "Verdien nog {coins} coins: vaar weer uit met de vissersboot", target = "Rowboat" },
		BuyHarbor = { number = 3, text = "Genoeg coins! Herstel de haven bij de spookvisser", target = "Fisher" },
		EarnSmithy = { number = 4, text = "Verdien nog {coins} coins: verdedig een vuurtoren met de motorboot", target = "Motorboat" },
		BuySmithy = { number = 4, text = "Genoeg coins! Herstel de smederij bij de spookvisser", target = "Fisher" },
		Chest = { number = 5, text = "Open je eerste kist bij de smederij: er zit een wapen in", target = "Smithy" },
	} :: { [string]: StepConfig },
	doneText = "Je kent de weg, wachter! Het geluksrad langs het pad is nu open",
	doneTime = 8, -- seconds the last note stays
	wheelClosedText = "Het geluksrad gaat open na je eerste stappen ({step} van {count})",

	-- Where a step leads: a part in the lobby (path from workspace.Lobby) or LobbyModels.fisher.
	targets = {
		Rowboat = { "Island", "OldRowboat" },
		Motorboat = { "Upgrades", "Harbor", "Restored", "MotorboatHull" },
		Smithy = { "Upgrades", "Smithy", "Restored", "ChestSpot" },
	} :: { [string]: { string } },

	skipKey = Enum.KeyCode.K,
	skipConfirm = 3, -- seconds in which the second press skips the guide

	trail = {
		count = 16, -- lights at most
		spacing = 4, -- studs between two lights
		speed = 5, -- studs per second they float towards the target
		startGap = 4, -- studs in front of you without lights
		height = 0.7, -- studs above the ground
		size = 0.5, -- studs
		color = Color3.fromRGB(255, 206, 110),
		transparency = 0.15,
		repath = 1, -- seconds between two looks at the route
		repathDistance = 5, -- studs you moved before the route is worked out again
		arrive = 9, -- studs from the target: closer than this the lights go out
	},
	markerHeight = 7, -- studs above the target

	defenseTips = {
		seconds = 7, -- a tip stays this long
		start = {
			"Bescherm de vuurtoren: laat geen vijand bij de deur komen",
			"Klik om te schieten, R om te herladen, rechtermuisknop om te richten",
			"Schiet op de bel als je klaar bent: dan komt de eerste wave",
		},
		fight = { "Vijanden in de lichtbundel van de vuurtoren krijgen meer schade" },
		pause = { "Even rust. Wil je niet wachten? Schiet dan weer op de bel" },
		boss = { "Schiet op de gloeiende plekken van de baas: dubbele schade" },
	},
}

return Guide
