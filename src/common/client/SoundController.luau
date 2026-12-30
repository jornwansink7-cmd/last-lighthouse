--!strict
-- Decides what you hear besides your own actions: ambience of the theme, music (lobby, battle,
-- boss, story), sounds of the match state (waves, lighthouse, storm, won or lost), explosions,
-- button clicks and the sounds the server places in the world (remote WorldSound).
-- Also applies the saved volumes. Which sound belongs to what: Config/Sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local QuestUtil = require(ReplicatedStorage.Shared.QuestUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local Attr = GameState.Attributes
local States = GameState.MatchStates

local SWAY_START = 1 -- seconds after the fade-in before the gusts start

type AmbienceLoop = { loop: SoundPlayer.Loop, phase: number, swaysFrom: number }

local player = Players.LocalPlayer

local SoundController = {}

local ambience: { AmbienceLoop } = {}
local ambienceTheme: string? = nil
local music: SoundPlayer.Loop? = nil
local musicName: string? = nil
local musicPausedUntil = 0

local function state(name: string): any
	return ReplicatedStorage:GetAttribute(name)
end

local function stateNumber(name: string): number
	local value = state(name)
	return if typeof(value) == "number" then value else 0
end

-- Calls `callback(new, old)` every time an attribute on ReplicatedStorage changes from now on.
local function onState(name: string, callback: (new: any, old: any) -> ())
	local old = state(name)
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(function()
		local new = state(name)
		local before = old
		old = new
		callback(new, before)
	end)
end

local function applyVolumes()
	for _, group in Sounds.groups do
		local volume = player:GetAttribute(GameState.VolumeAttributes[group])
		SoundPlayer.setVolume(group, if typeof(volume) == "number" then volume else Sounds.defaultVolumes[group])
	end
end

-- Ambience

local function currentTheme(): string?
	local place = state(Attr.PlaceKind)
	local film = state(Attr.FilmTheme)
	if typeof(film) == "string" and film ~= "" then
		return film
	elseif place == GameState.PlaceKinds.Lobby then
		return "Lobby"
	elseif place == GameState.PlaceKinds.Defense then
		local location = DefenseLocations.byId[state(Attr.LocationId) or ""]
		return if location then location.theme else nil
	elseif place == GameState.PlaceKinds.Story then
		local stage = StoryStages.list[stateNumber(Attr.StoryStage)]
		return if stage then stage.theme else nil
	elseif place == GameState.PlaceKinds.Expedition then
		local index = Expeditions.index(state(Attr.ExpeditionArea) or "")
		return if index then Expeditions.list[index].theme else nil
	end
	return nil
end

local function refreshAmbience()
	local theme = currentTheme()
	if theme == ambienceTheme or not theme then
		return
	end
	ambienceTheme = theme
	for _, entry in ambience do
		SoundPlayer.fade(entry.loop, 0, Sounds.ambienceFade)
	end
	ambience = {}
	for index, layer in Sounds.ambience[theme] or Sounds.ambience.Lobby do
		local loop = SoundPlayer.loop(Sounds.loops[layer.loop], "Ambience", layer.volume, layer.pitch)
		SoundPlayer.fade(loop, 1, Sounds.ambienceFade)
		table.insert(ambience, {
			loop = loop,
			phase = index * 1.7,
			swaysFrom = os.clock() + Sounds.ambienceFade + SWAY_START,
		})
	end
end

-- Gusts: the volume moves on two slow waves of different length, so you do not hear it repeat.
local function swayAmbience()
	local now = os.clock()
	for _, entry in ambience do
		local loop = entry.loop
		if loop.sway > 0 and now > entry.swaysFrom then
			local t = (now - entry.swaysFrom) / Sounds.swayTime * math.pi * 2
			-- Starts at 1, the level the fade-in ended on.
			local wave = 0.5 + 0.3 * math.cos(t) + 0.2 * math.cos(t * 0.37)
			loop.sound.Volume = loop.volume * (1 - loop.sway * (1 - wave))
		end
	end
end

-- Music

local function wantedMusic(): string?
	if os.clock() < musicPausedUntil then
		return nil
	end
	local place = state(Attr.PlaceKind)
	local bossName = state(Attr.BossName)
	if typeof(bossName) == "string" and bossName ~= "" then
		return "Boss"
	elseif place == GameState.PlaceKinds.Defense then
		return if state(Attr.MatchState) == States.Playing then "Battle" else "Lobby"
	elseif place == GameState.PlaceKinds.Story or place == GameState.PlaceKinds.Expedition then
		return "Story"
	elseif place == GameState.PlaceKinds.Lobby then
		local film = state(Attr.FilmTheme)
		return if typeof(film) == "string" and film ~= "" then "Boss" else "Lobby"
	end
	return nil
end

local function refreshMusic()
	local wanted = wantedMusic()
	if wanted == musicName then
		return
	end
	musicName = wanted
	if music then
		SoundPlayer.fade(music, 0, Sounds.musicFade)
		music = nil
	end
	if wanted then
		local loop = SoundPlayer.loop(Sounds.music[wanted], "Music")
		SoundPlayer.fade(loop, 1, Sounds.musicFade)
		music = loop
	end
end

-- Match state

local function lighthousePosition(partName: string): Vector3?
	local map = workspace:FindFirstChild("Map")
	local lighthouse = map and map:FindFirstChild("Lighthouse")
	local part = lighthouse and lighthouse:FindFirstChild(partName)
	if part and part:IsA("BasePart") then
		return part.Position
	elseif part and part:IsA("Model") then
		return part:GetPivot().Position
	end
	return nil
end

local function watchMatch()
	onState(Attr.Wave, function(new, old)
		if typeof(new) == "number" and typeof(old) == "number" and new > old then
			SoundPlayer.play("WaveStart")
		end
	end)
	onState(Attr.ActiveWaves, function(new, old)
		if typeof(new) == "number" and typeof(old) == "number" and new < old and state(Attr.MatchState) == States.Playing then
			SoundPlayer.play("WaveDone")
		end
	end)
	onState(Attr.LighthouseHealth, function(new, old)
		if typeof(new) == "number" and typeof(old) == "number" and new < old then
			SoundPlayer.play("LighthouseHit", { position = lighthousePosition("Door") })
		end
	end)
	onState(Attr.LightOn, function(new, old)
		if new ~= old and typeof(old) == "boolean" then
			SoundPlayer.play(if new then "LightOn" else "LightOut", { position = lighthousePosition("Lamp") })
		end
	end)
	onState(Attr.StormOutage, function(new)
		if new == true then
			SoundPlayer.play("Thunder")
		end
	end)
	onState(Attr.MatchState, function(new)
		if new == States.Won or new == States.Lost then
			SoundPlayer.play(if new == States.Won then "Won" else "Lost")
			musicPausedUntil = os.clock() + Sounds.endSoundMusicPause
			task.delay(Sounds.endSoundMusicPause + 0.1, refreshMusic)
		else
			musicPausedUntil = 0 -- playing again
		end
		refreshMusic()
	end)
	Remotes.get("StoryText").OnClientEvent:Connect(function()
		SoundPlayer.play("StoryText")
	end)
	Remotes.get("WorldSound").OnClientEvent:Connect(function(name: string, position: Vector3, pitch: number?)
		SoundPlayer.play(name, { position = position, pitch = pitch })
	end)
	-- Every blast (Ontploffer, rockets, weapons, cannon, the treasure wall) is an Explosion.
	workspace.ChildAdded:Connect(function(child: Instance)
		if child:IsA("Explosion") then
			SoundPlayer.play("Explosion", { position = child.Position })
		end
	end)
end

-- Every button in the game clicks.
local function watchButtons()
	local function watch(object: Instance)
		if object:IsA("GuiButton") then
			object.Activated:Connect(function()
				SoundPlayer.play("Click")
			end)
		end
	end
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.DescendantAdded:Connect(watch)
	for _, object in playerGui:GetDescendants() do
		watch(object)
	end
end

function SoundController:Start()
	applyVolumes()
	-- An assignment finished during a match (in the lobby the notice board's menu has its own sound).
	local readyBefore: number? = nil
	local function questsChanged()
		local ready = 0
		for _, quest in QuestUtil.decode(player:GetAttribute(GameState.PlayerAttributes.Quests)).list do
			if QuestUtil.isReady(quest) then
				ready += 1
			end
		end
		if readyBefore and ready > readyBefore and player:GetAttribute(GameState.PlayerAttributes.DataLoaded) == true then
			SoundPlayer.play("QuestDone")
		end
		readyBefore = ready
	end
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.Quests):Connect(questsChanged)
	for _, group in Sounds.groups do
		player:GetAttributeChangedSignal(GameState.VolumeAttributes[group]):Connect(applyVolumes)
	end
	task.spawn(SoundPlayer.preload)
	task.spawn(watchButtons)

	watchMatch()
	for _, name in { Attr.PlaceKind, Attr.LocationId, Attr.StoryStage, Attr.ExpeditionArea, Attr.FilmTheme } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refreshAmbience)
	end
	for _, name in { Attr.PlaceKind, Attr.BossName, Attr.FilmTheme } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refreshMusic)
	end
	refreshAmbience()
	refreshMusic()
	RunService.Heartbeat:Connect(swayAmbience)
end

return SoundController
