--!strict
-- Runs the round loop: a preparation day, a night of waves, then the result.
--   survived  -> door partly repaired, next (harder) night
--   lost      -> everything resets to night 1
--   last night survived -> boss fight; beating it clears the coast, back to night 1
-- The round state is published as attributes on ReplicatedStorage (see shared/GameState).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Relics = require(ReplicatedStorage.Shared.Config.Relics)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Spawning = require(ReplicatedStorage.Shared.Config.Spawning)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DoorService = require(script.Parent.DoorService)
local EnemyService = require(script.Parent.EnemyService)
local LighthouseService = require(script.Parent.LighthouseService)
local DataService = require(script.Parent.DataService)
local UpgradeService = require(script.Parent.UpgradeService)
local BossService = require(script.Parent.BossService)
local DifficultyService = require(script.Parent.DifficultyService)
local RelicService = require(script.Parent.RelicService)
local CoastService = require(script.Parent.CoastService)

local Attr = GameState.Attributes
local Phases = GameState.Phases
local Kinds = GameState.AnnouncementKinds

local STATE_POLL_INTERVAL = 0.1 -- seconds between checks while waiting

local WaveService = {}

local skipRequested = false
local clockTween: Tween? = nil
local lightToken = 0 -- bumped to cancel a pending lighting change
local nightToken = 0 -- bumped when a night ends, so leftover spawners stop

local function setState(name: string, value: any)
	ReplicatedStorage:SetAttribute(name, value)
end

local function announce(text: string, kind: string)
	Remotes.get("Announcement"):FireAllClients(text, kind)
end

local function tweenClock(target: number, duration: number)
	if clockTween then
		clockTween:Cancel()
	end
	local tween = TweenService:Create(Lighting, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		ClockTime = target,
	})
	clockTween = tween
	tween:Play()
end

-- Waits up to `duration` seconds. Returns true as soon as the door has fallen.
local function waitOrDoorFalls(duration: number): boolean
	local deadline = os.clock() + duration
	while os.clock() < deadline do
		if DoorService.isDestroyed() then
			return true
		end
		task.wait(STATE_POLL_INTERVAL)
	end
	return DoorService.isDestroyed()
end

local function runDay(night: number)
	local light = Waves.lighting
	skipRequested = false
	-- Set the details first: other services react to the Phase change and read them.
	setState(Attr.Night, night)
	setState(Attr.Wave, 0)
	setState(Attr.EnemiesLeft, 0)
	setState(Attr.RunOver, false)
	setState(Attr.PhaseEndsAt, workspace:GetServerTimeNow() + Waves.dayLength)
	setState(Attr.Phase, Phases.Day)
	announce(`Dag {night}`, Kinds.Info)

	-- Sunrise, then the sun travels to sunset over the rest of the day.
	lightToken += 1
	local token = lightToken
	if Lighting.ClockTime > light.dayStartClock then
		Lighting.ClockTime = 0
	end
	tweenClock(light.dayStartClock, light.transitionTime)
	task.delay(light.transitionTime, function()
		if lightToken == token then
			tweenClock(light.dayEndClock, math.max(0, Waves.dayLength - light.transitionTime))
		end
	end)

	local deadline = os.clock() + Waves.dayLength
	while os.clock() < deadline and not skipRequested do
		task.wait(STATE_POLL_INTERVAL)
	end
end

-- Spawns one wave and waits until every enemy of it is dead.
-- Returns false if the door fell during the wave.
local function runWave(groups: Waves.WaveConfig, healthMultiplier: number, damageMultiplier: number): boolean
	local token = nightToken
	local function stillRunning(): boolean
		return token == nightToken and not DoorService.isDestroyed()
	end

	-- Later coasts send more enemies per group.
	local countMultiplier = CoastService.get().enemyCount
	local counts: { number } = {}
	local leftToSpawn = 0
	for index, group in groups do
		counts[index] = math.ceil(group.count * countMultiplier)
		leftToSpawn += counts[index]
	end
	local groupsDone = 0

	for index, group in groups do
		local count = counts[index]
		task.spawn(function()
			if group.delay and group.delay > 0 then
				task.wait(group.delay)
			end
			local spawned = 0
			while spawned < count and stillRunning() do
				local ok, result = pcall(EnemyService.spawnAtSide, group.enemy, group.side, healthMultiplier, damageMultiplier)
				if not ok then
					-- Never let one broken enemy block the wave: count it as spawned and report it.
					warn(`[WaveService] Could not spawn {group.enemy}: {result}`)
					spawned += 1
					leftToSpawn -= 1
				elseif result then
					spawned += 1
					leftToSpawn -= 1
					if spawned < count then
						task.wait(group.interval)
					end
				else
					task.wait(Spawning.spawnRetryDelay) -- enemy cap reached
				end
			end
			groupsDone += 1
		end)
	end

	while true do
		setState(Attr.EnemiesLeft, leftToSpawn + EnemyService.getActiveCount())
		if DoorService.isDestroyed() then
			return false
		end
		if groupsDone == #groups and EnemyService.getActiveCount() == 0 then
			return true
		end
		task.wait(STATE_POLL_INTERVAL)
	end
end

-- Returns true if the door survived every wave of the night.
local function runNight(night: number): boolean
	local nightConfig = Waves.nights[night]
	local waveCount = #nightConfig.waves
	setState(Attr.Phase, Phases.Night)
	setState(Attr.Wave, 0)
	setState(Attr.WavesPerNight, waveCount)
	setState(Attr.EnemiesLeft, 0)
	announce(`Nacht {night}`, Kinds.Bad)

	lightToken += 1
	tweenClock(Waves.lighting.nightClock, Waves.lighting.transitionTime)

	if waitOrDoorFalls(Waves.nightIntroTime) then
		return false
	end

	for index, wave in nightConfig.waves do
		setState(Attr.Wave, index)
		if index > 1 then
			announce(`Golf {index}/{waveCount}`, Kinds.Info)
		end
		local difficulty = DifficultyService.get()
		local healthMultiplier = nightConfig.enemyHealthMultiplier * difficulty.enemyHealth * CoastService.get().enemyHealth
		if not runWave(wave, healthMultiplier, difficulty.enemyDamage) then
			return false
		end
		if index < waveCount and waitOrDoorFalls(Waves.breakBetweenWaves) then
			return false
		end
	end
	return true
end

local function showResult(text: string, kind: string, runOver: boolean)
	setState(Attr.RunOver, runOver)
	setState(Attr.Phase, Phases.Result)
	setState(Attr.EnemiesLeft, 0)
	announce(text, kind)
	task.wait(Waves.resultTime)
end

local function rewardNight()
	local reward = math.floor(Economy.nightReward * DifficultyService.get().reward * CoastService.get().reward + 0.5)
	for _, player in Players:GetPlayers() do
		DataService.addDoubloons(player, reward)
	end
end

local function rewardBoss()
	local doubloons = math.floor(Bosses.rewardDoubloons * DifficultyService.get().reward * CoastService.get().reward + 0.5)
	for _, player in Players:GetPlayers() do
		DataService.addDoubloons(player, doubloons)
		DataService.addPearls(player, Bosses.rewardPearls)
	end
end

-- On Orkaan, a survived night may turn up a relic.
local function maybeGrantRelic(guaranteed: boolean)
	if not DifficultyService.get().relics then
		return
	end
	if guaranteed or Random.new():NextNumber() < Relics.chancePerNight then
		RelicService.grantRandom()
	end
end

-- Returns true when the boss is beaten.
local function runBossFight(): boolean
	setState(Attr.EnemiesLeft, 0)
	announce(`{Bosses.GhostCaptain.displayName} komt eraan!`, Kinds.Bad)
	if waitOrDoorFalls(Bosses.introTime) then
		return false
	end
	return BossService.run()
end

local function restartRun()
	EnemyService.clearAll()
	DoorService.reset()
	LighthouseService.reset()
	RelicService.reset()
end

function WaveService:Init()
	local nightCount = #Waves.nights
	assert(nightCount > 0, "Config/Waves.luau has no nights")
	setState(Attr.NightCount, nightCount)
	setState(Attr.Night, 1)
	setState(Attr.Wave, 0)
	setState(Attr.WavesPerNight, #Waves.nights[1].waves)
	setState(Attr.EnemiesLeft, 0)

	Remotes.get("SkipDay").OnServerEvent:Connect(function(_player: Player)
		if ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day then
			skipRequested = true
		end
	end)
end

function WaveService:Start()
	-- Testing in Studio may start on a later night (Config/Waves.studioStartNight).
	local night = if RunService:IsStudio() then math.clamp(Waves.studioStartNight, 1, #Waves.nights) else 1
	while true do
		runDay(night)
		local survived = runNight(night)
		local isLastNight = night >= #Waves.nights
		if survived and isLastNight then
			rewardNight()
			survived = runBossFight()
		end
		nightToken += 1

		if not survived then
			showResult("Nacht verloren", Kinds.Bad, true)
			restartRun()
			night = 1
		elseif isLastNight then
			rewardBoss()
			showResult(`{Bosses.GhostCaptain.displayName} verslagen! Kust voltooid!`, Kinds.Good, true)
			restartRun()
			-- The boss relic is granted after the reset, so it carries into the next run.
			maybeGrantRelic(Relics.bossDropsRelic)
			night = 1
		else
			rewardNight()
			maybeGrantRelic(false)
			showResult(`Nacht {night} overleefd!`, Kinds.Good, false)
			local repairLevel = UpgradeService.getEffectiveLevel("DoorRepair")
			DoorService.repair(Lighthouse.repairPerNight + Upgrades.doorRepairPerLevel * repairLevel)
			LighthouseService.addOil(Lighthouse.oilPerDay)
			night += 1
		end
	end
end

return WaveService
