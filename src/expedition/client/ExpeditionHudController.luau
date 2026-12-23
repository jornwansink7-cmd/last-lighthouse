--!strict
-- Schrootexpeditie HUD: the area at the top left, the objective with your backpack and the boat
-- countdown at the top, a red message while you lie down (or someone else does), lines in the middle
-- ("StoryText"), and the end screen (match/client/MatchEndScreen) once your run is over.
-- Everything comes from attributes ExpeditionMatchService and DownedService set.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local MatchEndScreen = require(script.Parent.Match.MatchEndScreen)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local TOP = 20
local OBJECTIVE_WIDTH = 560
local END_MENU = "ExpeditionEnd"
local STORY_TEXT_SECONDS = 5
local FADE_SECONDS = 0.6

local player = Players.LocalPlayer

local ExpeditionHudController = {}

local areaLabel: TextLabel
local objectiveLabel: TextLabel
local statsLabel: TextLabel
local timerLabel: TextLabel
local downedLabel: TextLabel
local storyLabel: TextLabel
local endScreen: MatchEndScreen.EndScreen
local storyToken = 0
local lastTick = -1 -- the countdown second that last ticked
local lastBackpack = 0
local lastResult = ""
local TICK_FROM = 10 -- the countdown ticks during its last seconds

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

local function mine(name: string, default: any): any
	local value = player:GetAttribute(name)
	return if value == nil then default else value
end

local function build(gui: ScreenGui)
	areaLabel = newLabel(gui, "Area", Theme.fonts.title, 22, colors.text)
	areaLabel.Position = UDim2.fromOffset(24, 66) -- under the Roblox buttons
	areaLabel.Size = UDim2.fromOffset(340, 56)
	areaLabel.TextYAlignment = Enum.TextYAlignment.Top
	areaLabel.TextXAlignment = Enum.TextXAlignment.Left

	local panel = Instance.new("Frame")
	panel.Name = "Objective"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, TOP)
	panel.Size = UDim2.fromOffset(OBJECTIVE_WIDTH, 118)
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
	statsLabel = newLabel(panel, "Stats", Theme.fonts.body, 19, colors.text)
	statsLabel.Position = UDim2.fromOffset(0, 63)
	statsLabel.Size = UDim2.new(1, 0, 0, 22)
	timerLabel = newLabel(panel, "Timer", Theme.fonts.title, 22, colors.info)
	timerLabel.Position = UDim2.fromOffset(0, 88)
	timerLabel.Size = UDim2.new(1, 0, 0, 24)

	downedLabel = newLabel(gui, "Downed", Theme.fonts.title, 34, colors.dangerText)
	downedLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	downedLabel.Position = UDim2.fromScale(0.5, 0.62)
	downedLabel.Size = UDim2.new(0.7, 0, 0, 100)
	downedLabel.TextStrokeTransparency = 0.3

	storyLabel = newLabel(gui, "StoryText", Theme.fonts.title, 30, colors.text)
	storyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	storyLabel.Position = UDim2.fromScale(0.5, 0.3)
	storyLabel.Size = UDim2.new(0.6, 0, 0, 90)
	storyLabel.TextTransparency = 1
	storyLabel.TextStrokeTransparency = 1
end

local function seconds(at: any): number
	return if typeof(at) == "number" and at > 0 then math.max(0, math.ceil(at - workspace:GetServerTimeNow())) else -1
end

-- Countdowns and the downed message change every frame.
local function tick()
	local arrives, leaves = seconds(attr(Attr.ExtractionEndsAt, 0)), seconds(attr(Attr.BoatLeavesAt, 0))
	local countdown = if leaves >= 0 then leaves else arrives
	if countdown >= 1 and countdown <= TICK_FROM and countdown ~= lastTick then
		SoundPlayer.play("CountdownTick")
	end
	lastTick = countdown
	timerLabel.Text = if leaves >= 0 then `De boot vertrekt over {leaves} s`
		elseif arrives >= 0 then `De boot komt over {arrives} s`
		else ""

	local lines: { string } = {}
	if mine(PlayerAttr.Downed, false) then
		local left = seconds(mine(PlayerAttr.DownedEndsAt, 0))
		table.insert(lines, `Je ligt neer! Nog {math.max(left, 0)} s`)
		table.insert(lines, "Een teamgenoot kan je overeind helpen.")
	else
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute(PlayerAttr.Downed) == true then
				table.insert(lines, `{other.DisplayName} ligt neer: help {other.DisplayName} overeind!`)
			end
		end
	end
	downedLabel.Text = table.concat(lines, "\n")
end

local function refresh()
	local areaId = attr(Attr.ExpeditionArea, Expeditions.order[1])
	local index = Expeditions.index(areaId) or 1
	areaLabel.Text = `Schrootexpeditie {index}  ·  {attr(Attr.ExpeditionAreaName, "")}`
	objectiveLabel.Text = attr(Attr.Objective, "")
	statsLabel.Text = `Rugzak: {UiKit.formatNumber(mine(PlayerAttr.Backpack, 0))}/{UiKit.formatNumber(Expeditions.capacity(areaId))} schroot  ·  {attr(Attr.MatchKills, 0)} verslagen`

	local carried = mine(PlayerAttr.Backpack, 0)
	if carried > lastBackpack then
		SoundPlayer.play(if carried >= Expeditions.capacity(areaId) then "BackpackFull" else "ScrapGain")
	end
	lastBackpack = carried

	local result = mine(PlayerAttr.RunResult, "")
	if result ~= lastResult and result ~= "" then
		SoundPlayer.play(if result == "Extracted" then "Won" else "Lost")
	end
	lastResult = result
	if result ~= "" then
		local escaped = result == "Extracted"
		local saved = mine(PlayerAttr.RunScrap, 0)
		endScreen.update({
			won = escaped,
			title = if escaped then "Ontsnapt!" else "Gevallen",
			text = if escaped then `Je vaart weg met al je schroot.` else `Je houdt {math.floor(Expeditions.deathKeep * 100)}% van je rugzak.`,
			stats = {
				{ value = UiKit.formatNumber(saved), caption = "schroot bewaard" },
				{ value = tostring(attr(Attr.MatchKills, 0)), caption = "verslagen" },
				{ value = `+{UiKit.formatNumber(attr(Attr.MatchCoins, 0))}`, caption = "coins" },
			},
		})
		storyToken += 1
		storyLabel.TextTransparency = 1
		storyLabel.TextStrokeTransparency = 1
	else
		endScreen.close()
	end
end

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

function ExpeditionHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ExpeditionHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	build(gui)
	endScreen = MatchEndScreen.create(END_MENU)
	UiKit.scaleHud(gui)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	refresh()
	ReplicatedStorage.AttributeChanged:Connect(refresh)
	for _, name in { PlayerAttr.Backpack, PlayerAttr.RunResult, PlayerAttr.RunScrap, PlayerAttr.MatchUnlocks } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	RunService.Heartbeat:Connect(tick)
	Remotes.get("StoryText").OnClientEvent:Connect(showStoryText)
end

return ExpeditionHudController
