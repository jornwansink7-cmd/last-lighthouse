--!strict
-- Shows the round status ("Dag 2 – 0:45" / "Nacht 3 – Golf 2/5") and big announcements,
-- and lets the player start the night early during the day. Read-only otherwise.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Coasts = require(ReplicatedStorage.Shared.Config.Coasts)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local Phases = GameState.Phases
local Kinds = GameState.AnnouncementKinds

local ANNOUNCEMENT_FADE_TIME = 0.5

local WaveController = {}

local statusLabel: TextLabel
local hintLabel: TextLabel
local announcementLabel: TextLabel
local announcementToken = 0

local function makeLabel(name: string, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Theme.colors.text
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = parent
	return label
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "WaveHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false

	statusLabel = makeLabel("Status", gui)
	statusLabel.Position = UDim2.new(0.5, 0, 0, 8)
	statusLabel.Size = UDim2.fromOffset(500, 30)
	statusLabel.FontFace = Theme.fonts.title
	statusLabel.TextSize = 24

	hintLabel = makeLabel("Hint", gui)
	hintLabel.Position = UDim2.new(0.5, 0, 0, 76)
	hintLabel.Size = UDim2.fromOffset(500, 22)
	hintLabel.FontFace = Theme.fonts.body
	hintLabel.TextSize = 16
	hintLabel.TextColor3 = Theme.colors.textMuted
	hintLabel.Text = `Druk op {Waves.skipDayKey.Name} om de nacht te starten`

	announcementLabel = makeLabel("Announcement", gui)
	announcementLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	announcementLabel.Position = UDim2.fromScale(0.5, 0.32)
	announcementLabel.Size = UDim2.fromOffset(800, 80)
	announcementLabel.FontFace = Theme.fonts.title
	announcementLabel.TextSize = 56
	announcementLabel.TextTransparency = 1
	announcementLabel.TextStrokeTransparency = 1

	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function formatTime(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function getNumber(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function refreshStatus()
	local phase = ReplicatedStorage:GetAttribute(Attr.Phase)
	local night = getNumber(Attr.Night)
	hintLabel.Visible = phase == Phases.Day

	if phase == Phases.Day then
		local left = getNumber(Attr.PhaseEndsAt) - workspace:GetServerTimeNow()
		local tide = if ReplicatedStorage:GetAttribute(Attr.HighTide) == true then "  ·  Vloed!" else ""
		local difficultyId = ReplicatedStorage:GetAttribute(Attr.Difficulty)
		local difficulty = if typeof(difficultyId) == "string" then Difficulty.list[difficultyId] else nil
		local mode = if difficulty then `  ·  {difficulty.displayName}` else ""
		local coastId = ReplicatedStorage:GetAttribute(Attr.Coast)
		local coast = if typeof(coastId) == "string" then Coasts.list[coastId] else nil
		if coast then
			mode = `  ·  {coast.displayName}{mode}`
		end
		statusLabel.Text = `Dag {night} – {formatTime(left)}{mode}{tide}`
	elseif phase == Phases.Night then
		local wave = getNumber(Attr.Wave)
		local bossName = ReplicatedStorage:GetAttribute(Attr.BossName)
		if getNumber(Attr.BossMaxHealth) > 0 and typeof(bossName) == "string" then
			statusLabel.Text = `Nacht {night} – {bossName}`
		elseif wave == 0 then
			statusLabel.Text = `Nacht {night}`
		else
			local enemies = getNumber(Attr.EnemiesLeft)
			local noun = if enemies == 1 then "vijand" else "vijanden"
			statusLabel.Text =
				`Nacht {night} – Golf {wave}/{getNumber(Attr.WavesPerNight)}  ·  {enemies} {noun}`
		end
	elseif phase == Phases.Result then
		statusLabel.Text = `Nacht {night}`
	else
		statusLabel.Text = ""
	end
end

local function showAnnouncement(text: string, kind: string)
	announcementToken += 1
	local token = announcementToken

	announcementLabel.Text = text
	announcementLabel.TextColor3 = if kind == Kinds.Good
		then Theme.colors.good
		elseif kind == Kinds.Bad then Theme.colors.danger
		else Theme.colors.info
	announcementLabel.TextTransparency = 0
	announcementLabel.TextStrokeTransparency = 0.3

	task.delay(Waves.announcementTime, function()
		if announcementToken ~= token then
			return
		end
		TweenService:Create(announcementLabel, TweenInfo.new(ANNOUNCEMENT_FADE_TIME), {
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end)
end

function WaveController:Init()
	buildGui()
end

function WaveController:Start()
	Remotes.get("Announcement").OnClientEvent:Connect(showAnnouncement)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or input.KeyCode ~= Waves.skipDayKey then
			return
		end
		if ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day then
			Remotes.get("SkipDay"):FireServer()
		end
	end)

	RunService.Heartbeat:Connect(refreshStatus)
	refreshStatus()
end

return WaveController
