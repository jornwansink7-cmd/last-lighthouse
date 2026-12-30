--!strict
-- Enchantments from the wizard in the tower on the cliff (in place of the Klifkanon, upgrade
-- `upgradeId`). Every attachment has room for one enchantment, a Mythic for two, a Divine for three. Enchanting fills an
-- empty place with a random kind and level (I, II or III); the result stays. A full place must be
-- emptied first, which costs Schroot too.
-- Effects work in every mode (Defense, Story, Schrootexpeditie). All enchantments on the attachments of
-- one weapon count together: the levels of the same kind add up (two times Vuur I = Vuur II), up to
-- `maxLevel`. Two kinds on one weapon can make a combination (`combos`) with an extra effect.
-- Damage values are fractions of the weapon's damage, so they grow with tier and attachments.
-- Rules in shared/EnchantUtil, effects in match/server/EnchantEffects.

export type Kind = "Fire" | "Ice" | "Lightning" | "Poison" | "Light" | "Bloodlust"

export type KindConfig = {
	displayName: string,
	color: Color3,
	chance: number, -- weight when rolling a kind
	summary: string, -- one line for the menu; {v} is replaced by the value of the level
	values: { number }, -- by level (I, II, III); what the value means differs per kind (see below)
}

export type ComboConfig = {
	displayName: string,
	kinds: { Kind }, -- both must be on the weapon
	color: Color3,
	summary: string,
}

local Enchantments = {
	upgradeId = "CliffCannon", -- the wizard tower replaces the Klifkanon (the id stays, saved data keeps it)
	maxLevel = 3,
	levelNames = { "I", "II", "III" },
	levelChances = { 62, 29, 9 }, -- percent for I, II, III when enchanting
	places = { default = 1, Mythic = 2, Divine = 3 } :: { [string]: number }, -- enchantments per attachment, by rarity

	-- Schroot, by the attachment's rarity. Emptying a place costs `removeFactor` times that.
	cost = { Common = 60, Uncommon = 90, Rare = 130, Epic = 180, Legendary = 250, Mythic = 340, Divine = 460 } :: { [string]: number },
	removeFactor = 0.4,
	cooldown = 0.6,
	distance = 14,
	promptDistance = 10, -- studs: the prompt "Betoveren" at the wizard
	menuSize = Vector2.new(1120, 740),
	rollTime = 1.8, -- seconds the result spins in the menu before it lands

	-- An enchanted weapon gives off motes in the colours of its kinds (shared/WeaponModels): `rate`
	-- per level on the weapon (all kinds together, at most `maxLevels`).
	weaponGlow = { size = 0.06, lifetime = NumberRange.new(0.5, 1), speed = NumberRange.new(0.1, 0.3), rise = 0.6, rate = 3, maxLevels = 6 },

	-- What you see on enemies (match/client/EnchantFxController): colours of the kinds above, these sizes.
	fx = {
		burnRate = 14, -- flames per second while an enemy burns
		frostRate = 6, -- snowflakes per second while it is slowed
		poisonRate = 6, -- bubbles per second while it is poisoned
		zapTime = 0.25, -- seconds a lightning flash stays
		stunTime = 1, -- seconds the stars spin above its head (Enchantments.stun.duration)
		steamPuffs = 30, -- puffs of one steam burst
		lightRange = 8, -- studs of the glow of a burning or zapped enemy
	},

	-- Chance effects (Bliksem, Stoom, Verdoven) are rolled per hit. Fast weapons hit far more often, so
	-- their chance is multiplied by procShots / (shots per second), at most 1 (Pistool 4 shots/s = full).
	procShots = 4,

	kinds = {
		-- values = burn damage per second, as a fraction of the weapon's damage per second
		Fire = {
			displayName = "Vuur",
			color = Color3.fromRGB(255, 120, 40),
			chance = 1,
			summary = "Steekt vijanden in brand: {v} van je schade per seconde, 3 s lang",
			values = { 0.12, 0.2, 0.3 },
		},
		-- values = walk speed while slowed (0.8 = 80%)
		Ice = {
			displayName = "IJs",
			color = Color3.fromRGB(140, 210, 255),
			chance = 1,
			summary = "Vijanden lopen 2 s trager ({v} snelheid)",
			values = { 0.82, 0.72, 0.62 },
		},
		-- values = chance per hit that the damage jumps to `jumps` enemies close by
		Lightning = {
			displayName = "Bliksem",
			color = Color3.fromRGB(255, 240, 110),
			chance = 1,
			summary = "{v} kans dat de schade overspringt op 2 vijanden",
			values = { 0.15, 0.22, 0.3 },
		},
		-- values = most poison stacks; every hit adds one, every stack does `poison.stackDamage`
		Poison = {
			displayName = "Gif",
			color = Color3.fromRGB(120, 220, 80),
			chance = 1,
			summary = "Elke treffer geeft een laag gif, tot {v} lagen (stapelt)",
			values = { 3, 5, 8 },
		},
		-- values = extra damage against enemies in the lighthouse beam and on dark maps
		Light = {
			displayName = "Licht",
			color = Color3.fromRGB(255, 250, 220),
			chance = 1,
			summary = "{v} meer schade in het licht van de vuurtoren en op donkere kaarten",
			values = { 0.12, 0.22, 0.35 },
		},
		-- values = health back per kill, as a fraction of your max health
		Bloodlust = {
			displayName = "Bloeddorst",
			color = Color3.fromRGB(200, 30, 50),
			chance = 1,
			summary = "Elke kill geeft {v} van je max HP terug",
			values = { 0.02, 0.035, 0.05 },
		},
	} :: { [string]: KindConfig },
	kindOrder = { "Fire", "Ice", "Lightning", "Poison", "Light", "Bloodlust" } :: { Kind },

	burnDuration = 3,
	slowDuration = 2,
	lightning = { jumps = 2, radius = 14, damage = 0.5 }, -- damage = fraction of the hit
	poison = { stackDamage = 0.04, duration = 4, interval = 0.5 }, -- stackDamage = fraction of weapon damage per second, per stack

	combos = {
		-- Vuur + IJs: a chance per hit of a burst of steam around the enemy
		Steam = {
			displayName = "Stoom",
			kinds = { "Fire", "Ice" },
			color = Color3.fromRGB(230, 235, 240),
			summary = "20% kans op een stoomwolk die vijanden in de buurt raakt",
		},
		-- Bliksem + IJs: a chance per hit that the enemy stands still for a moment (not bosses)
		Stun = {
			displayName = "Verdoven",
			kinds = { "Lightning", "Ice" },
			color = Color3.fromRGB(170, 230, 255),
			summary = "12% kans dat een vijand 1 s stilstaat (geen bazen)",
		},
		-- Vuur + Gif: a burning or poisoned enemy that dies passes it on to enemies close by
		Plague = {
			displayName = "Pestvuur",
			kinds = { "Fire", "Poison" },
			color = Color3.fromRGB(190, 200, 40),
			summary = "Vuur en gif springen over als een vijand sterft",
		},
		-- Bliksem + Licht: lightning jumps further and harder
		Storm = {
			displayName = "Onweer",
			kinds = { "Lightning", "Light" },
			color = Color3.fromRGB(255, 255, 180),
			summary = "Bliksem springt op 4 vijanden en doet meer schade",
		},
		-- Licht + Bloeddorst: what a kill heals you also heals teammates close by
		Holy = {
			displayName = "Heilig licht",
			kinds = { "Light", "Bloodlust" },
			color = Color3.fromRGB(255, 220, 150),
			summary = "Je teamgenoten dichtbij genezen mee als jij iets doodt",
		},
		-- Gif + Bloeddorst: poison damage heals you a little
		Leech = {
			displayName = "Bloedzuiger",
			kinds = { "Poison", "Bloodlust" },
			color = Color3.fromRGB(150, 40, 90),
			summary = "Gifschade geneest jou een beetje",
		},
	} :: { [string]: ComboConfig },
	comboOrder = { "Steam", "Stun", "Plague", "Storm", "Holy", "Leech" },

	steam = { chance = 0.2, radius = 9, damage = 0.6 },
	stun = { chance = 0.12, duration = 1 },
	plague = { radius = 12 },
	storm = { jumps = 4, damage = 0.75 },
	holy = { radius = 35 },
	leech = { fraction = 0.15 }, -- of poison damage, back as health
}

return Enchantments
