--!strict
-- Story HUD: the stage at the top left, the current objective at the top, story and tutorial
-- lines in the middle ("StoryText"), and the end screen (won/lost, what it unlocked, a boss
-- attachment) with "Opnieuw spelen" and "Terug naar eiland".
-- Everything comes from attributes StoryMatchService sets; the buttons only send requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local colors = Theme.colors

local TOP = 14
local OBJECTIVE_WIDTH = 520
local END_MENU = "StoryEnd"
local STORY_TEXT_SECONDS = 5
local FADE_SECONDS = 0.6

local player = Players.LocalPlayer

local StoryHudController = {}

local stageLabel: TextLabel
local objectiveLabel: TextLabel
local statsLabel: TextLabel
local storyLabel: TextLabel
local endTitle: TextLabel
local endText: TextLabel
local unlockText: TextLabel
local rewardText: TextLabel
local storyToken = 0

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
	stageLabel.Position = UDim2.fromOffset(16, TOP)
	stageLabel.Size = UDim2.fromOffset(360, 28)
	stageLabel.TextXAlignment = Enum.TextXAlignment.Left

	local panel = Instance.new("Frame")
	panel.Name = "Objective"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, TOP)
	panel.Size = UDim2.fromOffset(OBJECTIVE_WIDTH, 74)
	panel.BackgroundColor3 = colors.panel
	panel.BackgroundTransparency = 0.1
	panel.Parent = gui
	local header = newLabel(panel, "Header", Theme.fonts.body, 16, colors.textMuted)
	header.Text = "Opdracht"
	header.Position = UDim2.fromOffset(0, 4)
	header.Size = UDim2.new(1, 0, 0, 20)
	objectiveLabel = newLabel(panel, "Text", Theme.fonts.title, 28, colors.gold)
	objectiveLabel.Position = UDim2.fromOffset(10, 22)
	objectiveLabel.Size = UDim2.new(1, -20, 0, 32)
	statsLabel = newLabel(panel, "Stats", Theme.fonts.body, 15, colors.text)
	statsLabel.Position = UDim2.fromOffset(0, 52)
	statsLabel.Size = UDim2.new(1, 0, 0, 18)

	storyLabel = newLabel(gui, "StoryText", Theme.fonts.title, 30, colors.text)
	storyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	storyLabel.Position = UDim2.fromScale(0.5, 0.3)
	storyLabel.Size = UDim2.new(0.6, 0, 0, 90)
	storyLabel.TextTransparency = 1
	storyLabel.TextStrokeTransparency = 1
end

local function buildEndScreen(gui: ScreenGui)
	local menu = Instance.new("Frame")
	menu.Name = "MatchEnd"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(560, 350)
	menu.BackgroundColor3 = colors.panel
	menu.BackgroundTransparency = 0.05
	menu.Visible = false
	menu.Parent = gui

	endTitle = newLabel(menu, "Title", Theme.fonts.title, 52, colors.gold)
	endTitle.Position = UDim2.fromOffset(0, 18)
	endTitle.Size = UDim2.new(1, 0, 0, 60)
	endText = newLabel(menu, "Text", Theme.fonts.body, 20, colors.text)
	endText.Position = UDim2.fromOffset(20, 84)
	endText.Size = UDim2.new(1, -40, 0, 56)
	unlockText = newLabel(menu, "Unlocks", Theme.fonts.title, 22, colors.good)
	unlockText.Position = UDim2.fromOffset(20, 146)
	unlockText.Size = UDim2.new(1, -40, 0, 60)
	rewardText = newLabel(menu, "Reward", Theme.fonts.title, 20, colors.gold)
	rewardText.Position = UDim2.fromOffset(20, 210)
	rewardText.Size = UDim2.new(1, -40, 0, 48)

	-- Modal frees the mouse in first person.
	local function newButton(name: string, text: string, xScale: number, remoteName: string)
		local button = Instance.new("TextButton")
		button.Name = name
		button.Modal = true
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(xScale, 0, 1, -20)
		button.Size = UDim2.fromOffset(220, 48)
		button.BackgroundColor3 = colors.button
		button.FontFace = Theme.fonts.title
		button.TextSize = 24
		button.TextColor3 = colors.buttonText
		button.Text = text
		button.Parent = menu
		Instance.new("UICorner").Parent = button
		button.Activated:Connect(function()
			Remotes.get(remoteName):FireServer()
		end)
	end
	newButton("PlayAgain", "Opnieuw spelen", 0.27, "RestartMatch")
	newButton("ReturnToLobby", "Terug naar eiland", 0.73, "ReturnToLobby")

	MenuStack.register(END_MENU, function(visible: boolean)
		menu.Visible = visible
	end)
end

local function refresh()
	local stage = attr(Attr.StoryStage, 1)
	stageLabel.Text = `Stage {stage}  ·  {attr(Attr.StoryStageName, "")}`
	objectiveLabel.Text = attr(Attr.Objective, "")
	statsLabel.Text = `{attr(Attr.MatchKills, 0)} verslagen  ·  +{attr(Attr.MatchCoins, 0)} coins`

	local state = attr(Attr.MatchState, States.Waiting)
	if state == States.Won or state == States.Lost then
		local won = state == States.Won
		endTitle.Text = if won then "Gehaald!" else "Verloren"
		endTitle.TextColor3 = if won then colors.gold else colors.danger
		local reason = if won then `Je vaart weg van {attr(Attr.StoryStageName, "het eiland")}.` else "Iedereen is gevallen."
		endText.Text = `{reason}\n{attr(Attr.MatchKills, 0)} verslagen · +{attr(Attr.MatchCoins, 0)} coins`
		local unlocks = player:GetAttribute(PlayerAttr.MatchUnlocks)
		unlockText.Text = if won and typeof(unlocks) == "string" then unlocks else ""
		local reward = AttachmentUtil.decodeReward(player:GetAttribute(PlayerAttr.MatchAttachment))
		rewardText.Text = if reward then AttachmentUtil.rewardText(reward) else ""
		rewardText.TextColor3 = if reward then AttachmentUtil.color(reward.attachment) else colors.gold
		if not MenuStack.isOpen(END_MENU) then
			MenuStack.open(END_MENU)
			-- The end screen replaces any story line still showing.
			storyToken += 1
			storyLabel.TextTransparency = 1
			storyLabel.TextStrokeTransparency = 1
		end
	elseif MenuStack.isOpen(END_MENU) then
		MenuStack.close(END_MENU)
	end
end

-- A story or tutorial line in the middle of the screen, fading out after a few seconds.
local function showStoryText(text: string)
	storyToken += 1
	local token = storyToken
	storyLabel.Text = text
	storyLabel.TextTransparency = 0
	storyLabel.TextStrokeTransparency = 0.4
	task.delay(STORY_TEXT_SECONDS, function()
		if token == storyToken then
			local info = TweenInfo.new(FADE_SECONDS)
			TweenService:Create(storyLabel, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

function StoryHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StoryHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	buildTop(gui)
	buildEndScreen(gui)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	refresh()
	ReplicatedStorage.AttributeChanged:Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.MatchUnlocks):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.MatchAttachment):Connect(refresh)
	Remotes.get("StoryText").OnClientEvent:Connect(showStoryText)
end

return StoryHudController
