--!strict
-- Story HUD: the stage at the top left, the current objective at the top, story and tutorial
-- lines in the middle ("StoryText"), and the end screen (match/client/MatchEndScreen).
-- Everything comes from attributes StoryMatchService sets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local MatchEndScreen = require(script.Parent.Match.MatchEndScreen)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local colors = Theme.colors

local TOP = 20
local OBJECTIVE_WIDTH = 520
local END_MENU = "StoryEnd"
local STORY_TEXT_SECONDS = 5 -- a story line stays this long
local STORY_TEXT_MIN = 3 -- or this long when the next one is waiting
local STORY_QUEUE = 4 -- lines that can wait; then the oldest is skipped
local FADE_SECONDS = 0.6

local player = Players.LocalPlayer

local StoryHudController = {}

local stageLabel: TextLabel
local objectiveLabel: TextLabel
local statsLabel: TextLabel
local storyLabel: TextLabel
local endScreen: MatchEndScreen.EndScreen
local storyQueue: { string } = {}
local storyBusy = false

local function newLabel(parent: Instance, name: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.5
	label.TextWrapped = true
	label.Text = ""
	label.Parent = parent
	return label
end

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

local function buildTop(gui: ScreenGui)
	stageLabel = newLabel(gui, "Stage", Theme.fonts.title, 22, colors.text)
	stageLabel.Position = UDim2.fromOffset(24, 66) -- under the Roblox buttons
	stageLabel.Size = UDim2.fromOffset(320, 56)
	stageLabel.TextYAlignment = Enum.TextYAlignment.Top
	stageLabel.TextXAlignment = Enum.TextXAlignment.Left

	local panel = Instance.new("Frame")
	panel.Name = "Objective"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, TOP)
	panel.Size = UDim2.fromOffset(OBJECTIVE_WIDTH, 92)
	panel.BackgroundColor3 = colors.panel
	panel.BackgroundTransparency = 0.1
	panel.Parent = gui
	UiKit.addRivets(panel)
	local header = newLabel(panel, "Header", Theme.fonts.body, 18, colors.textMuted)
	header.Text = "Opdracht"
	header.Position = UDim2.fromOffset(0, 4)
	header.Size = UDim2.new(1, 0, 0, 22)
	objectiveLabel = newLabel(panel, "Text", Theme.fonts.title, 30, colors.gold)
	objectiveLabel.Position = UDim2.fromOffset(10, 28)
	objectiveLabel.Size = UDim2.new(1, -20, 0, 32)
	statsLabel = newLabel(panel, "Stats", Theme.fonts.body, 18, colors.text)
	statsLabel.Position = UDim2.fromOffset(0, 63)
	statsLabel.Size = UDim2.new(1, 0, 0, 22)

	storyLabel = newLabel(gui, "StoryText", Theme.fonts.title, 30, colors.text)
	storyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	storyLabel.Position = UDim2.fromScale(0.5, 0.3)
	storyLabel.Size = UDim2.new(0.6, 0, 0, 90)
	storyLabel.TextTransparency = 1
	storyLabel.TextStrokeTransparency = 1
end

local function refresh()
	local stage = attr(Attr.StoryStage, 1)
	stageLabel.Text = `Stage {stage}  ·  {attr(Attr.StoryStageName, "")}`
	objectiveLabel.Text = attr(Attr.Objective, "")
	statsLabel.Text = `{attr(Attr.MatchKills, 0)} verslagen  ·  +{UiKit.formatNumber(attr(Attr.MatchCoins, 0))} coins`

	local state = attr(Attr.MatchState, States.Waiting)
	if state == States.Won or state == States.Lost then
		local won = state == States.Won
		endScreen.update({
			won = won,
			title = if won then "Gehaald!" else "Verloren",
			text = if won then `Je vaart weg van {attr(Attr.StoryStageName, "het eiland")}.` else "Iedereen is gevallen.",
			stats = {
				{ value = tostring(stage), caption = "stage" },
				{ value = tostring(attr(Attr.MatchKills, 0)), caption = "verslagen" },
				{ value = `+{UiKit.formatNumber(attr(Attr.MatchCoins, 0))}`, caption = "coins" },
			},
		})
		-- The end screen replaces any story line still showing.
		table.clear(storyQueue)
		storyLabel.TextTransparency = 1
		storyLabel.TextStrokeTransparency = 1
	else
		endScreen.close()
	end
end

local function setStoryText(text: string)
	storyLabel.Text = text
	storyLabel.TextTransparency = 0
	storyLabel.TextStrokeTransparency = 0.4
end

-- Story lines in the middle of the screen, one after another; they wait for the loading screen.
local function playStoryTexts()
	storyBusy = true
	local playerGui = player:WaitForChild("PlayerGui")
	while playerGui:FindFirstChild("LoadingScreen") do
		task.wait(0.2)
	end
	while #storyQueue > 0 do
		setStoryText(table.remove(storyQueue, 1) :: string)
		local shownAt = os.clock()
		while os.clock() - shownAt < (if #storyQueue > 0 then STORY_TEXT_MIN else STORY_TEXT_SECONDS) do
			task.wait(0.1)
		end
	end
	storyBusy = false
	local info = TweenInfo.new(FADE_SECONDS)
	TweenService:Create(storyLabel, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function showStoryText(text: string)
	table.insert(storyQueue, text)
	if #storyQueue > STORY_QUEUE then
		table.remove(storyQueue, 1)
	end
	if not storyBusy then
		task.spawn(playStoryTexts)
	end
end

function StoryHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StoryHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	buildTop(gui)
	endScreen = MatchEndScreen.create(END_MENU)
	UiKit.scaleHud(gui)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	refresh()
	ReplicatedStorage.AttributeChanged:Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.MatchUnlocks):Connect(refresh)
	Remotes.get("StoryText").OnClientEvent:Connect(showStoryText)
end

return StoryHudController
