--!strict
-- Runs the round loop: a preparation day, a night of waves, then the result.
--   survived  -> door partly repaired, next (harder) night
--   lost      -> everything resets to night 1
--   last night survived -> "coast cleared" (boss comes in Phase 7), back to night 1
-- The round state is published as attributes on ReplicatedStorage (see shared/GameState).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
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
local function runWave(groups: Waves.WaveConfig, healthMultiplier: number): boolean
	local token = nightToken
	local function stillRunning(): boolean
		return token == nightToken and not DoorService.isDestroyed()
	end

	local leftToSpawn = 0
	for _, group in groups do
		leftToSpawn += group.count
	end
	local groupsDone = 0

	for _, group in groups do
		task.spawn(function()
			if group.delay and group.delay > 0 then
				task.wait(group.delay)
			end
			local spawned = 0
			while spawned < group.count and stillRunning() do
				if EnemyService.spawnAtSide(group.enemy, group.side, healthMultiplier) then
					spawned += 1
					leftToSpawn -= 1
					if spawned < group.count then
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
		if not runWave(wave, nightConfig.enemyHealthMultiplier) then
			return false
		end
		if index < waveCount and waitOrDoorFalls(Waves.breakBetweenWaves) then
			return false
		end
	end
	return true
end

local function showResult(text: string, kind: string)
	setState(Attr.Phase, Phases.Result)
	setState(Attr.EnemiesLeft, 0)
	announce(text, kind)
	task.wait(Waves.resultTime)
end

local function rewardNight()
	for _, player in Players:GetPlayers() do
		DataService.addDoubloons(player, Economy.nightReward)
	end
end

local function restartRun()
	EnemyService.clearAll()
	DoorService.reset()
	LighthouseService.reset()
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
	local night = 1
	while true do
		runDay(night)
		local survived = runNight(night)
		nightToken += 1

		if not survived then
			showResult("Nacht verloren", Kinds.Bad)
			restartRun()
			night = 1
		elseif night >= #Waves.nights then
			rewardNight()
			showResult("Kust voltooid!", Kinds.Good)
			restartRun()
			night = 1
		else
			rewardNight()
			showResult(`Nacht {night} overleefd!`, Kinds.Good)
			local repairLevel = UpgradeService.getEffectiveLevel("DoorRepair")
			DoorService.repair(Lighthouse.repairPerNight + Upgrades.doorRepairPerLevel * repairLevel)
			LighthouseService.addOil(Lighthouse.oilPerDay)
			night += 1
		end
	end
end

return WaveService
