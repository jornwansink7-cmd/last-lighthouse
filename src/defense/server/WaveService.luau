--!strict
-- Runs a Defense match: the waves of Config/Waves, the wave bell, winning and losing.
--   * Wave 1 starts when someone shoots the bell (Map.WaveBell.Bell).
--   * When every running wave is cleared, the next one starts by itself after a pause; shooting
--     the bell starts it right away. At most Waves.maxActiveWaves waves run at the same time.
--   * Lost when the lighthouse falls; won when the last wave is cleared.
--   * A win is saved for every player (DataService.markDefenseLevel: opens the next level, Hard, the next
--     location), and
--     gives everyone a random attachment (chances in Config/Attachments).
--   * After the match a player presses "Opnieuw spelen" (RestartMatch), after a win
--     "Level N spelen" (RestartMatch "Next") or "Terug naar eiland"
--     (ReturnToLobby, takes the whole party back to one lobby server).
-- A boss wave (Config/Waves boss = true, the last one of a level) spawns the location's boss first; it counts for
-- the maximum of running waves like any other wave.
-- Endless mode (difficulty Endless, Config/Endless): the waves go on, stronger every time, until the
-- lighthouse falls or every player asks to stop during a pause (StopEndless). Records are saved after
-- every wave; every so many waves everyone gets an attachment.
-- The HUD reads everything from ReplicatedStorage attributes (GameState.Attributes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)
local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Endless = require(ReplicatedStorage.Shared.Config.Endless)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local EndlessUtil = require(ReplicatedStorage.Shared.EndlessUtil)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local WorldSound = require(script.Parent.Match.WorldSound)
local CombatService = require(script.Parent.Match.CombatService)
local EnemyService = require(script.Parent.Match.EnemyService)
local PotionService = require(script.Parent.Match.PotionService)
local DataService = require(script.Parent.Common.DataService)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local QuestProgressService = require(script.Parent.Match.QuestProgressService)
local DefenseMatchService = require(script.Parent.DefenseMatchService)

local Attr = GameState.Attributes
local States = GameState.MatchStates

local ROOM_CHECK_INTERVAL = 0.25 -- seconds between tries when 30 enemies are alive

type ActiveWave = {
	index: number,
	total: number,
	left: number, -- not yet defeated (spawned or still in the queue)
	queue: { string }, -- role ids still to spawn
}

local WaveService = {}

local state = States.Waiting
local returnedAt = -math.huge -- when the party was last sent back to the lobby (one teleport at a time)
local nextWave = 1
local active: { ActiveWave } = {}
local enemyWave: { [Model]: ActiveWave } = {}
local matchToken = 0 -- bumped on every match end/restart; stops old spawn loops and pauses
local pauseToken = 0
local CAMPFIRE_UPGRADE_ID = "Campfire"
local lastBell = -math.huge
local kills = 0
local coinsEarned = 0
local wavesBeaten = 0
local pausing = false
local wantsToStop: { [Player]: boolean } = {} -- endless: asked during this pause
local bell: BasePart
local random = Random.new()

-- The waves of this level (known once DefenseMatchService has the teleport data).
local function playable(): { Waves.WaveConfig }
	return Waves.forLevel(DefenseMatchService.getLocationId(), DefenseMatchService.getLevel())
end

local function isEndless(): boolean
	return DefenseMatchService.getDifficultyId() == Difficulty.endless
end

local function hasWave(index: number): boolean
	return isEndless() or index <= #playable()
end

local function pauseLength(): number
	if RunService:IsStudio() and Studio.wavePause then
		return Studio.wavePause
	end
	return Waves.pauseBetweenWaves
end

local function firstWave(): number
	if RunService:IsStudio() then
		return if isEndless() then math.max(1, Studio.startWave) else math.clamp(Studio.startWave, 1, #playable())
	end
	return 1
end

local function canStartWave(): boolean
	return (state == States.Waiting or state == States.Playing)
		and hasWave(nextWave)
		and #active < Waves.maxActiveWaves
end

local function publish()
	local left, total = 0, 0
	for _, wave in active do
		left += wave.left
		total += wave.total
	end
	ReplicatedStorage:SetAttribute(Attr.MatchState, state)
	ReplicatedStorage:SetAttribute(Attr.Wave, nextWave - 1)
	ReplicatedStorage:SetAttribute(Attr.WaveCount, if isEndless() then 0 else #playable())
	ReplicatedStorage:SetAttribute(Attr.WavesBeaten, wavesBeaten)
	ReplicatedStorage:SetAttribute(Attr.ActiveWaves, #active)
	ReplicatedStorage:SetAttribute(Attr.EnemiesLeft, left)
	ReplicatedStorage:SetAttribute(Attr.EnemiesTotal, total)
	ReplicatedStorage:SetAttribute(Attr.BellReady, canStartWave())
	ReplicatedStorage:SetAttribute(Attr.MatchKills, kills)
	ReplicatedStorage:SetAttribute(Attr.MatchCoins, coinsEarned)
end

local function toastAll(text: string, kind: string)
	for _, player in Players:GetPlayers() do
		Remotes.get("Toast"):FireClient(player, text, kind)
	end
end

-- The wave's enemies in a random order (a boss first).
local function buildQueue(config: Waves.WaveConfig): { string }
	local queue = {}
	for _, roleId in Enemies.order do
		for _ = 1, config.enemies[roleId] or 0 do
			table.insert(queue, roleId)
		end
	end
	for i = #queue, 2, -1 do
		local j = random:NextInteger(1, i)
		queue[i], queue[j] = queue[j], queue[i]
	end
	if config.boss then
		table.insert(queue, 1, "Boss") -- the boss comes first, its escort after it
	end
	return queue
end

local function cancelPause()
	pauseToken += 1
	pausing = false
	table.clear(wantsToStop)
	ReplicatedStorage:SetAttribute(Attr.PauseEndsAt, 0)
end

local startWave: () -> ()

-- Upgrade Campfire: every living player who has it gets Upgrades.effects.healBetweenWaves of
-- their max health back when a pause starts.
local function campfireHeal()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and DataService.hasUpgrade(player, CAMPFIRE_UPGRADE_ID) then
			local amount = math.min(humanoid.MaxHealth * Upgrades.effects.healBetweenWaves, humanoid.MaxHealth - humanoid.Health)
			if amount >= 1 then
				humanoid.Health += amount
				Remotes.get("Toast"):FireClient(player, `Kampvuur: +{math.floor(amount + 0.5)} HP`, GameState.AnnouncementKinds.Good)
			end
		end
	end
end

local function startPause()
	pauseToken += 1
	pausing = true
	campfireHeal()
	local token, match = pauseToken, matchToken
	local length = pauseLength()
	ReplicatedStorage:SetAttribute(Attr.PauseEndsAt, workspace:GetServerTimeNow() + length)
	task.delay(length, function()
		if pauseToken == token and matchToken == match and #active == 0 then
			startWave()
		end
	end)
end

-- An attachment with the chances of a difficulty (`luck`: see AttachmentUtil.chances). With a full inventory it is dismantled for coins at once.
local function giveAttachment(player: Player, locationId: string, difficultyId: string, luck: number?, top: string?)
	if not DataService.isLoaded(player) then
		return
	end
	local rolled = AttachmentUtil.roll(DefenseProgress.locationIndex(locationId) or 1, difficultyId, random, (luck or 1) * PotionService.luck(player), top)
	local stored, scrapCoins = DataService.grantAttachment(player, rolled)
	local reward: AttachmentUtil.Reward = { attachment = stored or rolled, scrapCoins = scrapCoins }
	player:SetAttribute(GameState.PlayerAttributes.MatchAttachment, AttachmentUtil.encodeReward(reward))
end

-- Saves the won level for everyone and tells each player what opened.
local function saveWin()
	local locationId, difficultyId = DefenseMatchService.getLocationId(), DefenseMatchService.getDifficultyId()
	local level = DefenseMatchService.getLevel()
	-- Everyone gets the same coins for the enemies, so also the same bonus.
	local bonus = math.floor(coinsEarned * DefenseLevels.list[level].winBonus + 0.5)
	coinsEarned += bonus
	ReplicatedStorage:SetAttribute(Attr.WinBonus, bonus)
	for _, player in Players:GetPlayers() do
		DataService.addCoins(player, PotionService.coins(player, bonus))
		local unlocked = DataService.markDefenseLevel(player, locationId, difficultyId, level)
		player:SetAttribute(GameState.PlayerAttributes.MatchUnlocks, table.concat(unlocked, "\n"))
		giveAttachment(player, locationId, difficultyId, DefenseLevels.list[level].attachmentLuck)
	end
	QuestProgressService.countAll("DefenseWin")
	if difficultyId ~= "Normal" then
		QuestProgressService.countAll("DefenseWinHard")
	end
	if difficultyId == "Nightmare" then
		QuestProgressService.countAll("DefenseWinNightmare")
	end
end

-- Endless: a wave more for everyone, and an attachment every so many waves.
local function saveEndlessWave()
	local locationId = DefenseMatchService.getLocationId()
	local chances = EndlessUtil.attachmentChances(wavesBeaten)
	for _, player in Players:GetPlayers() do
		if DataService.markEndlessWaves(player, locationId, wavesBeaten) then
			player:SetAttribute(GameState.PlayerAttributes.MatchRecord, true)
		end
		if chances then
			giveAttachment(player, locationId, chances, nil, Endless.topRarity)
			local reward = AttachmentUtil.decodeReward(player:GetAttribute(GameState.PlayerAttributes.MatchAttachment))
			if reward then
				Remotes.get("Toast"):FireClient(player, `Wave {wavesBeaten} gehaald: {AttachmentUtil.title(reward.attachment)}`, GameState.AnnouncementKinds.Good)
			end
		end
	end
end

local function endMatch(result: string)
	if state == States.Won or state == States.Lost then
		return
	end
	state = result
	matchToken += 1
	cancelPause()
	table.clear(active)
	table.clear(enemyWave)
	EnemyService.clear()
	if result == States.Won and not isEndless() then
		saveWin()
	end
	PotionService.finish()
	publish()
end

local function finishWave(wave: ActiveWave)
	local index = table.find(active, wave)
	if not index then
		return
	end
	table.remove(active, index)
	QuestProgressService.countAll("Wave")
	wavesBeaten += 1
	if isEndless() then
		saveEndlessWave()
	end
	if #active == 0 then
		if not hasWave(nextWave) then
			endMatch(States.Won)
			return
		end
		startPause()
	end
	publish()
end

startWave = function()
	if not canStartWave() then
		return
	end
	cancelPause()
	state = States.Playing
	PotionService.start() -- the first wave: from now on the potions work
	local index = nextWave
	nextWave += 1
	local config = playable()[index]
	if isEndless() then
		config = EndlessUtil.wave(DefenseMatchService.getLocationId(), index)
		EnemyService.setWaveScaling(EndlessUtil.scaling(DefenseMatchService.getLocationId(), index))
	end
	local queue = buildQueue(config)
	if config.boss then
		Remotes.get("BossAlert"):FireAllClients(`{EnemyService.getName("Boss")} komt eraan!`)
	end
	local wave: ActiveWave = { index = index, total = #queue, left = #queue, queue = queue }
	table.insert(active, wave)
	publish()

	local match = matchToken
	task.spawn(function()
		while #wave.queue > 0 and matchToken == match do
			local model = EnemyService.spawn(wave.queue[1])
			if model then
				table.remove(wave.queue, 1)
				enemyWave[model] = wave
				task.wait(Waves.spawnInterval)
			else
				task.wait(ROOM_CHECK_INTERVAL) -- the enemy limit is reached: wait for room
			end
		end
	end)
end

local function onEnemyKilled(model: Model, roleId: string, _killer: Player?, coins: number)
	kills += 1
	coinsEarned += coins
	if roleId == "Boss" and isEndless() then
		DefenseMatchService.repairLighthouse(Endless.bossRepair)
		toastAll(`De vuurtoren is hersteld: +{math.floor(Endless.bossRepair * 100 + 0.5)}%`, GameState.AnnouncementKinds.Good)
	end
	local wave = enemyWave[model]
	if wave then
		enemyWave[model] = nil
		wave.left -= 1
		if wave.left <= 0 then
			finishWave(wave)
			return
		end
	end
	publish()
end

-- The bell swings around its top when it is hit.
local function swingBell()
	local hinge = bell.CFrame * CFrame.new(0, bell.Size.Y / 2, 0)
	local rest = bell.CFrame
	local swung = hinge * CFrame.Angles(math.rad(Waves.bellSwingAngle), 0, 0) * hinge:Inverse() * rest
	local tween = TweenService:Create(bell, TweenInfo.new(Waves.bellSwingTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true), { CFrame = swung })
	tween.Completed:Connect(function()
		bell.CFrame = rest
	end)
	tween:Play()
end

local function onTargetShot(part: BasePart, shooter: Player)
	if part ~= bell then
		return
	end
	local now = os.clock()
	if now - lastBell < Waves.bellCooldown then
		return
	end
	lastBell = now
	swingBell()
	WorldSound.play("Bell", bell.Position)
	if canStartWave() then
		startWave()
		toastAll(`{shooter.DisplayName} luidt de bel: wave {nextWave - 1}!`, GameState.AnnouncementKinds.Info)
	end
end

-- Whether the next level can follow: this one was won and everyone here may play the next.
local function canPlayNext(): boolean
	local nextLevel = DefenseMatchService.getLevel() + 1
	if state ~= States.Won or isEndless() or not DefenseLevels.list[nextLevel] then
		return false
	end
	for _, player in Players:GetPlayers() do
		local levels = DataService.getDefenseLevels(player)
		if not DefenseProgress.isLevelUnlocked(levels, DefenseMatchService.getLocationId(), DefenseMatchService.getDifficultyId(), nextLevel) then
			return false
		end
	end
	return true
end

local function restart(player: Player, choice: any)
	if state ~= States.Won and state ~= States.Lost then
		return
	end
	if choice == "Next" then
		if not canPlayNext() then
			Remotes.get("Toast"):FireClient(player, "Het volgende level is nog niet voor iedereen open", GameState.AnnouncementKinds.Bad)
			return
		end
		DefenseMatchService.setLevel(DefenseMatchService.getLevel() + 1)
	end
	matchToken += 1
	cancelPause()
	EnemyService.clear()
	table.clear(active)
	table.clear(enemyWave)
	state = States.Waiting
	nextWave = firstWave()
	kills, coinsEarned, wavesBeaten = 0, 0, 0
	ReplicatedStorage:SetAttribute(Attr.StoppedByPlayers, false)
	DefenseMatchService.resetLighthouse()
	for _, other in Players:GetPlayers() do
		other:SetAttribute(GameState.PlayerAttributes.MatchUnlocks, "")
		other:SetAttribute(GameState.PlayerAttributes.MatchAttachment, "")
		other:SetAttribute(GameState.PlayerAttributes.MatchRecord, false)
		other:LoadCharacter()
	end
	publish()
end

-- Endless: a player asks to stop. Only during a pause, and only when everyone wants it.
local function stopIfEveryoneWants()
	if not pausing or not next(wantsToStop) then
		return
	end
	local count, total = 0, 0
	for _, player in Players:GetPlayers() do
		total += 1
		count += if wantsToStop[player] then 1 else 0
	end
	if count >= total then
		ReplicatedStorage:SetAttribute(Attr.StoppedByPlayers, true)
		endMatch(States.Won)
	end
end

local function onStopEndless(player: Player)
	if not isEndless() or not pausing or state ~= States.Playing or wantsToStop[player] then
		return
	end
	wantsToStop[player] = true
	if #Players:GetPlayers() > 1 then
		toastAll(`{player.DisplayName} wil stoppen. Iedereen moet dat kiezen.`, GameState.AnnouncementKinds.Info)
	end
	stopIfEveryoneWants()
end

-- Studio test panel: "Wave klaar" defeats the running waves at once.
local function finishWavesForTest()
	for _, wave in table.clone(active) do
		wave.left -= #wave.queue
		table.clear(wave.queue)
		if wave.left <= 0 then
			finishWave(wave)
		end
	end
	for model in enemyWave do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0 -- EnemyService handles the death and fires Killed
		end
	end
end

function WaveService:Init()
	nextWave = firstWave()
end

function WaveService:Start()
	local bellModel = workspace:WaitForChild("Map"):WaitForChild("WaveBell")
	bell = bellModel:WaitForChild("Bell") :: BasePart
	bell:SetAttribute(CombatService.SHOOT_TARGET_ATTRIBUTE, true)

	CombatService.TargetShot.Event:Connect(onTargetShot)
	EnemyService.Killed.Event:Connect(onEnemyKilled)
	DefenseMatchService.LighthouseDestroyed.Event:Connect(function()
		endMatch(States.Lost)
	end)
	Remotes.get("RestartMatch").OnServerEvent:Connect(restart)
	Remotes.get("StopEndless").OnServerEvent:Connect(onStopEndless)
	Players.PlayerRemoving:Connect(function(player: Player)
		wantsToStop[player] = nil
		task.defer(stopIfEveryoneWants) -- the others may all have asked already
	end)
	Remotes.get("ReturnToLobby").OnServerEvent:Connect(function(_player: Player)
		-- The whole party goes back together, into the same lobby server.
		if (state == States.Won or state == States.Lost) and os.clock() - returnedAt > Places.returnCooldown then
			if TeleportUtil.teleport(Players:GetPlayers(), Places.lobbyPlaceId, Places.islandName) then
				returnedAt = os.clock()
			end
		end
	end)
	if RunService:IsStudio() and Studio.enemyTestPanel then
		Remotes.get("DevSpawnEnemy").OnServerEvent:Connect(function(_player: Player, request: any)
			if request == "FinishWaves" then
				finishWavesForTest()
			end
		end)
	end
	publish()
end

return WaveService
