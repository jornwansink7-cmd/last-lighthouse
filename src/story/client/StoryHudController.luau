--!strict
-- Story HUD: the stage at the top left, the current objective at the top, story and tutorial
-- lines on a note under it ("StoryText"), and the end screen (match/client/MatchEndScreen).
-- Everything comes from attributes StoryMatchService sets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local MatchEndScreen = require(script.Parent.Match.MatchEndScreen)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local colors = Theme.post.colors

local TOP = 20
local OBJECTIVE_WIDTH = 540
local STORY_TOP = 130 -- a note with a story line, under the objective
local STORY_WIDTH = 720
local STORY_BOSS_TOP = 306 -- under the boss bar and its warning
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
local storyNote: TextLabel
local endScreen: MatchEndScreen.EndScreen
local storyQueue: { string } = {}
local storyBusy = false

local function newLabel(parent: Instance, name: string, size: number, color: Color3, typed: boolean?): TextLabel
	local label = PostKit.text(parent, name, "", size, color, typed)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextWrapped = true
	return label
end

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

local function buildTop(gui: ScreenGui)
	local place = PostKit.plate(gui, "Stage", UDim2.fromOffset(24, 66), UDim2.fromOffset(0, 42)) -- under the Roblox buttons
	place.AutomaticSize = Enum.AutomaticSize.X
	stageLabel = PostKit.text(place, "Text", "", 18, colors.cream)
	stageLabel.AutomaticSize = Enum.AutomaticSize.X
	stageLabel.Position = UDim2.fromOffset(18, 0)
	stageLabel.Size = UDim2.new(0, 0, 1, 0)
	local padding = Instance.new("UIPadding") -- the same space right of the text
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = stageLabel

	local panel = PostKit.plate(gui, "Objective", UDim2.new(0.5, 0, 0, TOP), UDim2.fromOffset(OBJECTIVE_WIDTH, 96))
	panel.AnchorPoint = Vector2.new(0.5, 0)
	local header = newLabel(panel, "Header", 15, colors.creamMuted)
	header.Text = "OPDRACHT"
	header.Position = UDim2.fromOffset(0, 9)
	header.Size = UDim2.new(1, 0, 0, 18)
	objectiveLabel = newLabel(panel, "Text", 26, colors.cream, true)
	objectiveLabel.Position = UDim2.fromOffset(18, 30)
	objectiveLabel.Size = UDim2.new(1, -36, 0, 32)
	objectiveLabel.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 26
	limit.Parent = objectiveLabel
	statsLabel = newLabel(panel, "Stats", 17, colors.cream)
	statsLabel.Position = UDim2.fromOffset(0, 64)
	statsLabel.Size = UDim2.new(1, 0, 0, 20)

	storyNote = PostKit.note(gui, "StoryText", UDim2.new(0.5, 0, 0, STORY_TOP), STORY_WIDTH, 22, colors.paper)
	storyNote.ZIndex = 5
end

local function refresh()
	local stage = attr(Attr.StoryStage, 1)
	storyNote.Position = UDim2.new(0.5, 0, 0, if attr(Attr.BossName, "") == "" then STORY_TOP else STORY_BOSS_TOP)
	stageLabel.Text = `Stage {stage}  ·  {attr(Attr.StoryStageName, "")}  ·  {attr(Attr.DifficultyName, "")}`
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
		PostKit.hideNote(storyNote)
	else
		endScreen.close()
	end
end

-- Story lines on a note under the objective, one after another; they wait for the loading screen.
local function playStoryTexts()
	storyBusy = true
	local playerGui = player:WaitForChild("PlayerGui")
	while playerGui:FindFirstChild("LoadingScreen") do
		task.wait(0.2)
	end
	while #storyQueue > 0 do
		PostKit.showNote(storyNote, table.remove(storyQueue, 1) :: string)
		local shownAt = os.clock()
		while os.clock() - shownAt < (if #storyQueue > 0 then STORY_TEXT_MIN else STORY_TEXT_SECONDS) do
			task.wait(0.1)
		end
	end
	storyBusy = false
	PostKit.hideNote(storyNote, FADE_SECONDS)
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "StoryHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	buildTop(gui)
	endScreen = MatchEndScreen.create(END_MENU)
	UiKit.scaleHud(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	refresh()
	ReplicatedStorage.AttributeChanged:Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.MatchUnlocks):Connect(refresh)
	Remotes.get("StoryText").OnClientEvent:Connect(showStoryText)
end

return StoryHudController
