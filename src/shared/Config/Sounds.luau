--!strict
-- Every sound and music track of the game. To replace one, change its `id` (and `volume`) here.
-- All of them are free sounds licensed through Roblox: effects by Pro Sound Effects, music by APM,
-- nature recordings by DistroKid. Do not use uploads of other players (copyright).
-- shared/SoundPlayer plays them; common/client/SoundController decides when ambience and music play.

export type SoundConfig = {
	id: number,
	volume: number, -- sounds are recorded at very different levels, so this differs a lot per sound
	start: number?, -- seconds skipped at the beginning (silence, or an earlier part of the recording)
	length: number?, -- seconds played (default: to the end)
	pitch: number?, -- 1 = as recorded, lower = slower and deeper
	pitchSpread: number?, -- random change of the pitch each time, e.g. 0.1 = 10% up or down
	limit: number?, -- how many of this sound may play at the same time (default defaultLimit)
	gap: number?, -- seconds before the same sound may start again (default defaultGap)
	distance: number?, -- studs at which a sound in the world can no longer be heard (default defaultDistance)
}

export type LoopConfig = {
	id: number,
	volume: number,
	pitch: number?,
	sway: number?, -- 0..1: the volume slowly drops by up to this part and comes back (gusts of wind)
}

-- A layer of ambience: a loop, with an own volume (times the loop's) and pitch for this theme.
export type Layer = { loop: string, volume: number, pitch: number? }

local Sounds = {
	groups = { "Effects", "Ambience", "Music" } :: { string },
	groupNames = { Effects = "Effecten", Ambience = "Sfeer", Music = "Muziek" } :: { [string]: string },
	defaultVolumes = { Effects = 0.8, Ambience = 0.7, Music = 0.5 } :: { [string]: number }, -- 0..1, until the player changes it
	volumeStep = 0.05, -- the sliders move in steps of this
	menuKey = Enum.KeyCode.M, -- opens the volume menu

	maxSounds = 28, -- effects playing at the same time; when full, new ones are skipped
	defaultLimit = 4,
	defaultGap = 0.04,
	defaultDistance = 160, -- studs
	fullVolumeDistance = 12, -- studs: closer than this a sound in the world is at full volume
	otherPlayersShotVolume = 0.6, -- shots of teammates, times the weapon's volume

	musicFade = 2.5, -- seconds to fade from one track to the next
	ambienceFade = 3,
	endSoundMusicPause = 12, -- seconds without music after winning or losing, so the fanfare can be heard
	swayTime = 7, -- seconds of one gust of wind (roughly)

	effects = {
		-- Weapons: "Shot_" + the weapon id from Config/Weapons
		Shot_Pistol = { id = 9114714603, volume = 0.8, length = 0.6, pitchSpread = 0.04, limit = 6 },
		Shot_Revolver = { id = 9119297471, volume = 0.8, length = 1, pitch = 0.95, pitchSpread = 0.04, limit = 6 },
		Shot_CompactSMG = { id = 9114729252, volume = 0.33, length = 0.35, pitch = 1.22, pitchSpread = 0.05, limit = 6 },
		Shot_HeavySMG = { id = 9114729252, volume = 0.36, length = 0.4, pitch = 1, pitchSpread = 0.05, limit = 6 },
		Shot_PumpShotgun = { id = 9112912936, volume = 1.2, length = 1, pitch = 0.9, pitchSpread = 0.03, limit = 6 },
		Shot_GrenadeLauncher = { id = 9114361763, volume = 0.6, length = 1.2, pitch = 0.8, pitchSpread = 0.03, limit = 6 },
		Shot_StormRifle = { id = 9114727430, volume = 0.42, length = 0.45, pitch = 0.9, pitchSpread = 0.04, limit = 6 },
		Shot_ServiceRifle = { id = 9114727430, volume = 0.36, length = 0.4, pitch = 1.1, pitchSpread = 0.04, limit = 6 },
		Shot_BattleRifle = { id = 9114727430, volume = 0.5, length = 0.5, pitch = 0.78, pitchSpread = 0.03, limit = 6 },
		Shot_SniperRifle = { id = 9118173988, volume = 1.2, length = 2, pitch = 0.9, pitchSpread = 0.02, distance = 260, limit = 6 },
		Shot_LightMachineGun = { id = 9114727268, volume = 0.36, length = 0.4, pitch = 0.88, pitchSpread = 0.04, limit = 6 },
		Shot_Minigun = { id = 9114727268, volume = 0.28, length = 0.3, pitch = 1.15, pitchSpread = 0.05, limit = 6 },
		ReloadStart = { id = 9120408553, volume = 0.8, start = 1.05, length = 0.3 },
		ReloadDone = { id = 9120408553, volume = 0.8, start = 2.6, length = 0.3 },
		EmptyMagazine = { id = 9116345181, volume = 4, start = 1.28, length = 0.2, gap = 0.3 },
		SwitchWeapon = { id = 9118138689, volume = 1.2, length = 0.5 },

		-- What your shot did (only you hear these)
		Hit = { id = 9113520892, volume = 0.35, length = 0.3, pitch = 1.2, pitchSpread = 0.08, limit = 3, gap = 0.06 },
		WeakPoint = { id = 9113132828, volume = 0.9, length = 0.5, pitch = 1.3, limit = 2, gap = 0.08 },
		Blocked = { id = 9119072660, volume = 0.25, length = 0.5, pitchSpread = 0.06, limit = 2, gap = 0.08 },
		ShieldBreak = { id = 9119072660, volume = 0.8, length = 0.8, pitch = 0.6, limit = 2, gap = 0.1, distance = 120 },
		Kill = { id = 9113575294, volume = 1, length = 0.4, pitch = 0.9, limit = 2, gap = 0.08 },
		PlayerHurt = { id = 9113575294, volume = 1, length = 0.3, pitch = 0.65, limit = 2, gap = 0.25 },

		-- Enemies (3D, at the enemy)
		EnemyAttack = { id = 9120972321, volume = 1.4, pitchSpread = 0.15, limit = 4, gap = 0.08, distance = 70 },
		EnemyDeath = { id = 9125467848, volume = 1.6, length = 1.4, pitch = 1.2, pitchSpread = 0.15, limit = 3, gap = 0.1, distance = 120 },
		Spit = { id = 9119473155, volume = 1.4, start = 0.18, length = 0.5, pitchSpread = 0.1, limit = 3, gap = 0.1, distance = 90 },
		Fuse = { id = 9125805579, volume = 2.5, limit = 3, distance = 80 },
		Explosion = { id = 9126102254, volume = 0.35, length = 2.5, pitchSpread = 0.08, limit = 4, gap = 0.08, distance = 260 },
		GiantSlam = { id = 9125404769, volume = 0.6, length = 1.6, pitchSpread = 0.08, limit = 3, gap = 0.1, distance = 150 },

		-- Bosses
		BossRoar = { id = 9113987603, volume = 1.2, start = 0.5, limit = 1, distance = 500 },
		BossWarning = { id = 9113980319, volume = 2.2, length = 1.8, limit = 1, distance = 400 },
		BossStomp = { id = 9125404769, volume = 0.9, length = 2.5, pitch = 0.75, limit = 2, distance = 350 },
		BossLaser = { id = 9116276946, volume = 0.7, pitch = 0.8, limit = 2, distance = 300 },
		BossCharge = { id = 9125404769, volume = 0.8, length = 1.2, pitch = 1.2, limit = 1, distance = 300 }, -- the stomp, higher and shorter
		BossWhistle = { id = 9117265660, volume = 0.8, limit = 1, distance = 250 }, -- De Ploegbaas: red light
		DynamiteTick = { id = 9119734780, volume = 1.2, length = 0.15, pitch = 1.3, limit = 3, distance = 120 },
		BossSummon = { id = 9113983657, volume = 1.3, start = 0.45, length = 1.8, limit = 1, distance = 300 },
		BossDeath = { id = 9113980507, volume = 1.3, start = 3.2, pitch = 0.8, limit = 1, distance = 500 },

		-- Waves, the lighthouse and the storm
		Bell = { id = 9113804421, volume = 2, limit = 2, distance = 400 },
		WaveStart = { id = 9119077417, volume = 0.5, start = 0.85, length = 2.5, limit = 1, gap = 3 },
		WaveDone = { id = 9125492333, volume = 0.5, limit = 1 },
		LighthouseHit = { id = 9113225986, volume = 0.4, pitch = 0.8, pitchSpread = 0.1, limit = 2, gap = 0.5, distance = 250 },
		LightOut = { id = 9117873165, volume = 1.5, start = 0.65, limit = 1, distance = 400 },
		LightOn = { id = 9117297453, volume = 0.8, start = 0.3, limit = 1, distance = 250 },
		CannonShot = { id = 9120769331, volume = 0.35, start = 0.12, length = 1.8, limit = 2, distance = 250 },
		Thunder = { id = 9120016037, volume = 1.3, start = 0.35, pitchSpread = 0.1, limit = 2 },
		Won = { id = 1836473398, volume = 0.35, limit = 1 },
		Lost = { id = 1835142334, volume = 0.3, limit = 1 },
		StoryText = { id = 15675037413, volume = 1.2, pitch = 0.9, limit = 1 },

		-- What enemies arrive in (defense/client/ArrivalController)
		MetroArrive = { id = 9119665017, volume = 4, start = 9.7, length = 4, limit = 1, distance = 400 }, -- the train comes in and brakes
		MetroDoors = { id = 9117093277, volume = 4, start = 1.4, length = 1.4, limit = 1, distance = 250 },
		MetroLeave = { id = 9119665017, volume = 3, start = 16, length = 4, pitch = 1.1, limit = 1, distance = 400 },
		BoulderLand = { id = 9118588165, volume = 0.8, pitch = 0.55, pitchSpread = 0.1, limit = 3, gap = 0.1, distance = 220 },
		UfoHum = { id = 9125970724, volume = 1, start = 1, length = 5, pitch = 1.2, pitchSpread = 0.08, limit = 2, distance = 220 },
		IceSlide = { id = 9118692384, volume = 0.9, length = 1.8, pitch = 0.9, pitchSpread = 0.1, limit = 2, gap = 0.2, distance = 160 },
		IceBreak = { id = 9118762653, volume = 2, start = 1.9, length = 1.3, pitch = 1.1, pitchSpread = 0.1, limit = 3, gap = 0.1, distance = 180 },
		BubblePop = { id = 9125558046, volume = 0.5, length = 1.2, pitch = 1.5, pitchSpread = 0.12, limit = 3, gap = 0.1, distance = 140 },

		Whirlwind = { id = 9113079624, volume = 0.9, length = 2.2, pitch = 0.45, pitchSpread = 0.06, limit = 2, distance = 220 },
		HandRise = { id = 9118633682, volume = 1.4, pitch = 0.8, pitchSpread = 0.12, limit = 3, gap = 0.1, distance = 180 },
		GhostCoach = { id = 9119568685, volume = 2.6, start = 13.5, length = 6, limit = 1, distance = 280 },
		LianaSwing = { id = 9113079624, volume = 0.5, start = 0.2, length = 1.4, pitch = 0.8, pitchSpread = 0.1, limit = 3, gap = 0.15, distance = 170 },
		ArrivalBolt = { id = 9120016037, volume = 0.8, start = 0.35, length = 2, pitch = 1.15, pitchSpread = 0.12, limit = 2, gap = 0.2, distance = 260 },
		EyeCome = { id = 9125970724, volume = 1.1, start = 1, length = 4, pitch = 0.5, limit = 1, distance = 260 },
		EyeSpit = { id = 9125558046, volume = 0.7, length = 1.2, pitch = 0.55, pitchSpread = 0.1, limit = 3, gap = 0.1, distance = 220 },

		-- Menus and rewards (only you hear these)
		Click = { id = 9119734780, volume = 1.2, length = 0.15, limit = 2 },
		MenuOpen = { id = 15675037413, volume = 1.2, limit = 1 },
		MenuClose = { id = 15675037413, volume = 0.8, pitch = 0.8, limit = 1 },
		Buy = { id = 9113728049, volume = 1.8, start = 0.2, limit = 1 },
		Equip = { id = 9116524151, volume = 0.4, start = 0.38, length = 0.9, limit = 1 },
		Coins = { id = 127645268874265, volume = 0.6, length = 0.5, pitchSpread = 0.05, limit = 2, gap = 0.15 },
		Loot = { id = 9125492333, volume = 0.6, pitch = 1.25, limit = 1 },
		SmithIdle = { id = 9113445305, volume = 0.25, length = 1.2, pitchSpread = 0.06, limit = 2, distance = 60 }, -- the smith works on his own
		SmithBlow = { id = 9113445305, volume = 0.6, length = 1.4, pitchSpread = 0.04, limit = 4 },
		SmithQuench = { id = 9120591870, volume = 0.6, length = 1.3, pitch = 1.25, limit = 1 }, -- hot metal in the water
		ChestLand = { id = 9120915564, volume = 0.8, length = 0.8, limit = 1 },
		ChestOpen = { id = 9114493393, volume = 1.2, limit = 1 },
		ChestReveal = { id = 9125492333, volume = 0.6, pitch = 1.1, limit = 1 },
		ChestBest = { id = 1847564204, volume = 0.45, limit = 1 }, -- tier S and higher
		Firework = { id = 9126102254, volume = 0.14, length = 1.2, pitch = 1.7, pitchSpread = 0.2, limit = 5 },
		IslandBuild = { id = 9120829193, volume = 0.6, start = 0.15, length = 1.6, limit = 1, distance = 250 },
		IslandDone = { id = 9125492333, volume = 0.6, limit = 1, distance = 250 },

		-- Kraaienmarkt (crow trader)
		CrowCaw = { id = 9114893522, volume = 0.5, length = 1.4, pitch = 0.85, pitchSpread = 0.1, limit = 1, gap = 1.5, distance = 60 }, -- he talks
		CrowFlap = { id = 9113444620, volume = 0.6, length = 1.2, limit = 1, distance = 60 }, -- after a roll
		RerollTick = { id = 9116785204, volume = 0.5, length = 0.08, pitchSpread = 0.08, limit = 3, gap = 0.03 }, -- the outcome spins
		RerollBetter = { id = 9125492333, volume = 0.6, pitch = 1.2, limit = 1 },
		RerollWorse = { id = 1836245036, volume = 0.4, limit = 1 }, -- comic falling sting (APM)

		-- Notice board with assignments
		FindAppear = { id = 9119447936, volume = 0.45, length = 1.2, pitch = 1.3, limit = 3 }, -- finds corner: a new find appears in the cabinet
		QuestDone = { id = 9125492333, volume = 0.5, pitch = 1.35, limit = 1 }, -- during a match: finished
		QuestClaim = { id = 127645268874265, volume = 0.7, length = 0.9, pitch = 0.85, limit = 1 }, -- Schroot fetched

		TitleEarned = { id = 9125492333, volume = 0.6, pitch = 0.9, limit = 1, gap = 0.5 },

		-- Lucky wheel
		WheelTick = { id = 9116785204, volume = 0.5, length = 0.08, pitch = 0.85, pitchSpread = 0.06, limit = 3, gap = 0.03 }, -- a prize passes the pointer
		WheelPrize = { id = 9125492333, volume = 0.6, pitch = 1.2, limit = 1 },
		WheelJackpot = { id = 1847564204, volume = 0.45, limit = 1 }, -- also for a full streak

		-- Drankenhut (potion hut)
		PotionBrew = { id = 9120591870, volume = 0.5, length = 1.3, pitch = 0.8, limit = 1, distance = 60 }, -- the cauldron fizzes after a sale
		PotionDrink = { id = 9119447936, volume = 0.35, length = 2, pitch = 1.25, limit = 1 }, -- the bottle is yours

		-- Tovenaarstoren (wizard) and enchantments in fights
		EnchantCast = { id = 9119447936, volume = 0.5, length = 2.5, limit = 1 }, -- the outcome lands (menu)
		EnchantStrong = { id = 9119448154, volume = 0.6, length = 3, pitch = 1.15, limit = 1 }, -- level III
		EnchantRemove = { id = 9114374973, volume = 0.5, length = 1.2, pitch = 1.3, limit = 1 }, -- a place emptied
		EnchantZap = { id = 9114277757, volume = 0.35, length = 0.6, pitchSpread = 0.15, limit = 3, gap = 0.12, distance = 70 }, -- lightning jumps
		EnchantSteam = { id = 9118883081, volume = 0.35, length = 1.2, pitchSpread = 0.1, limit = 2, gap = 0.3, distance = 60 }, -- steam burst

		-- Story: ways of searching (story/server/Search, story/client/SearchController)
		ContainerOpen = { id = 9114135682, volume = 0.45, length = 1.2, pitchSpread = 0.1, limit = 2, distance = 50 }, -- a cupboard or chest opens
		DetectorBeep = { id = 9119734780, volume = 0.5, length = 0.12, pitch = 1.6, limit = 1, gap = 0.05 }, -- metal detector
		Dig = { id = 9117933436, volume = 0.9, length = 1.6, pitch = 0.8, pitchSpread = 0.08, limit = 2, distance = 50 }, -- a spot dug up
		DebrisBreak = { id = 9119072660, volume = 0.6, length = 0.6, pitch = 0.6, pitchSpread = 0.1, limit = 3, distance = 70 }, -- a piece of debris breaks
		LockPin = { id = 9119717523, volume = 0.6, pitchSpread = 0.1, limit = 2, gap = 0.05 }, -- a good click while picking a lock
		LockFail = { id = 9119072660, volume = 0.6, length = 0.5, pitch = 0.5, limit = 1 }, -- a miss
		Lever = { id = 9119727134, volume = 0.6, pitchSpread = 0.08, limit = 2, distance = 60 }, -- a lever or switch moves
		Switch = { id = 9120089728, volume = 0.5, pitchSpread = 0.08, limit = 2, distance = 50 },
		Splash = { id = 9117940443, volume = 0.6, length = 1.2, pitchSpread = 0.1, limit = 2, distance = 50 }, -- a fish bites, a diver goes under
		RadioVoice = { id = 9113734085, volume = 0.8, limit = 1 }, -- the voice behind the noise (louder as you get closer)
		StepDone = { id = 9125492333, volume = 0.6, pitch = 1, limit = 1 }, -- a step of the stage is done

		-- Schrootexpeditie
		Rummage = { id = 9117933436, volume = 1, length = 2.2, pitchSpread = 0.08, limit = 3, distance = 60 }, -- a pile has been searched (everyone nearby)
		ScrapGain = { id = 9116536883, volume = 0.6, length = 0.6, pitch = 1.3, pitchSpread = 0.1, limit = 2, gap = 0.1 }, -- your backpack got fuller
		BackpackFull = { id = 9114776698, volume = 0.5, length = 1.2, limit = 1, gap = 1 },
		-- The signal rocket (Config/SignalRocket): "Fuse", then it goes up and bursts
		FlareLaunch = { id = 9113079624, volume = 1.6, length = 2.6, pitch = 1.15, limit = 1, distance = 500 },
		FlareBurst = { id = 9126102254, volume = 0.6, length = 1.6, pitch = 1.5, limit = 1, distance = 600 },
		BoatHorn = { id = 9119077419, volume = 1, limit = 1, distance = 800 }, -- the boat arrives (lower: it leaves)
		CountdownTick = { id = 9119734780, volume = 1, length = 0.15, pitch = 0.7, limit = 1 }, -- the last seconds before the boat comes or goes
		Downed = { id = 9125572110, volume = 1.2, length = 2.2, pitch = 0.9, limit = 2, distance = 120 },
		Revived = { id = 9125572450, volume = 1.2, pitch = 1.1, limit = 2, distance = 120 },
	} :: { [string]: SoundConfig },

	-- The death cry sounds deeper for big enemies and higher for small ones (times EnemyDeath.pitch).
	deathPitch = {
		Runner = 1.25,
		Flyer = 1.4,
		Climber = 1.15,
		Giant = 0.6,
	} :: { [string]: number },

	loops = {
		Waves = { id = 9126201834, volume = 0.9 }, -- long waves rolling in; soft at both ends, so the loop does not click
		Rain = { id = 138707638985286, volume = 0.7 },
		Wind = { id = 138384610620827, volume = 0.3, sway = 0.75 }, -- soft noise that swells and fades
		Forest = { id = 9112808677, volume = 1.6 }, -- jungle at night: frogs and insects; a quiet recording
		Rumble = { id = 9112795463, volume = 0.7 },
		Hum = { id = 9113652952, volume = 0.3 },
		Throb = { id = 9119838743, volume = 0.35 },
		Deep = { id = 9116389698, volume = 0.25, sway = 0.4 },
		Choir = { id = 9125439894, volume = 0.9, sway = 0.5 },
		Evil = { id = 9114353535, volume = 0.5, sway = 0.4 },
		Drips = { id = 9120526984, volume = 3 },
	} :: { [string]: LoopConfig },

	-- Keys are the themes of Config/Themes (a location's or stage's `theme`), plus Lobby.
	ambience = {
		Lobby = { { loop = "Waves", volume = 1 }, { loop = "Wind", volume = 0.4 } },
		IntroStorm = { { loop = "Rain", volume = 1.1 }, { loop = "Wind", volume = 1.3 }, { loop = "Waves", volume = 1.2 } }, -- the opening film
		Neon = { { loop = "Hum", volume = 0.7 }, { loop = "Wind", volume = 0.35, pitch = 0.9 } },
		Volcano = { { loop = "Rumble", volume = 1.2, pitch = 0.8 }, { loop = "Wind", volume = 0.5, pitch = 0.7 } },
		Moon = { { loop = "Throb", volume = 0.8, pitch = 0.8 } },
		Polar = { { loop = "Wind", volume = 1.3, pitch = 1.25 } },
		Underwater = { { loop = "Deep", volume = 1, pitch = 0.6 }, { loop = "Rumble", volume = 0.5 } },
		Desert = { { loop = "Wind", volume = 1, pitch = 1.05 } },
		Ghost = { { loop = "Choir", volume = 1 }, { loop = "Wind", volume = 0.6 } },
		Jungle = { { loop = "Forest", volume = 1 }, { loop = "Wind", volume = 0.2 } },
		Cloud = { { loop = "Rain", volume = 1 }, { loop = "Wind", volume = 0.9 } },
		Abyss = { { loop = "Evil", volume = 1, pitch = 0.8 }, { loop = "Wind", volume = 0.4, pitch = 0.6 } },
		StoryCoast = { { loop = "Waves", volume = 1 }, { loop = "Wind", volume = 0.5 } },
		Outskirts = { { loop = "Wind", volume = 0.8, pitch = 0.9 }, { loop = "Evil", volume = 0.25, pitch = 0.9 }, { loop = "Waves", volume = 0.3 } },
		Factory = { { loop = "Rumble", volume = 0.7, pitch = 0.7 }, { loop = "Throb", volume = 0.35, pitch = 0.8 }, { loop = "Drips", volume = 0.4 }, { loop = "Wind", volume = 0.3 } },
		Military = { { loop = "Wind", volume = 0.9, pitch = 0.8 }, { loop = "Throb", volume = 0.4, pitch = 0.7 }, { loop = "Evil", volume = 0.3, pitch = 0.8 } },
		StorySwamp = { { loop = "Forest", volume = 0.8, pitch = 0.85 }, { loop = "Evil", volume = 0.3 } },
		StoryMine = { { loop = "Drips", volume = 1, pitch = 0.8 }, { loop = "Rumble", volume = 0.8 } },
		StoryTown = { { loop = "Rain", volume = 0.7 }, { loop = "Waves", volume = 0.5 } },
		StoryMist = { { loop = "Choir", volume = 0.8, pitch = 0.9 }, { loop = "Waves", volume = 0.7 } },
	} :: { [string]: { Layer } },

	music = {
		Lobby = { id = 1836978959, volume = 0.4 }, -- "Lighthouse"
		Battle = { id = 1837301451, volume = 0.22 }, -- "Epic Battle Simulator"
		Boss = { id = 1837768323, volume = 0.36 }, -- "Final Boss"
		Story = { id = 9048856967, volume = 0.3 }, -- "Ominous Nature"
	} :: { [string]: LoopConfig },
}

return Sounds
