--!strict
-- Schrootexpeditie HUD: the area at the top left, the objective with your backpack and the boat
-- countdown at the top, a yellow note while you lie down (or someone else does), lines on a note
-- ("StoryText"), and the end screen (match/client/MatchEndScreen) once your run is over.
-- Everything comes from attributes ExpeditionMatchService and DownedService set.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local Controls = require(ReplicatedStorage.Shared.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local MatchEndScreen = require(script.Parent.Match.MatchEndScreen)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local TOP = 20
local OBJECTIVE_WIDTH = 560
local STORY_TOP = 156 -- a note with a story line, under the objective
local STORY_WIDTH = 720
local STORY_BOSS_TOP = 306 -- under the boss bar and its warning
local END_MENU = "ExpeditionEnd"
local STORY_TEXT_SECONDS = 5
local FADE_SECONDS = 0.6

local player = Players.LocalPlayer

local ExpeditionHudController = {}

local areaLabel: TextLabel
local objectivePanel: Frame
local objectiveLabel: TextLabel
local statsLabel: TextLabel
local timerLabel: TextLabel
local downedNote: PostKit.Note
local storyNote: PostKit.Note
local endScreen: MatchEndScreen.EndScreen
local storyToken = 0
local lastTick = -1 -- the countdown second that last ticked
local lastBackpack = 0
local lastResult = ""
local TICK_FROM = 10 -- the countdown ticks during its last seconds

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

local function mine(name: string, default: any): any
	local value = player:GetAttribute(name)
	return if value == nil then default else value
end

local function build(gui: ScreenGui)
	areaLabel = PostKit.namePlate(gui, "Area", UDim2.fromOffset(24, 66), 42, 18) -- under the Roblox buttons

	local panel = PostKit.plate(gui, "Objective", UDim2.new(0.5, 0, 0, TOP), UDim2.fromOffset(OBJECTIVE_WIDTH, 122))
	objectivePanel = panel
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
	timerLabel = newLabel(panel, "Timer", 19, colors.note)
	timerLabel.Position = UDim2.fromOffset(0, 88)
	timerLabel.Size = UDim2.new(1, 0, 0, 22)

	downedNote = PostKit.note(gui, "Downed", UDim2.fromScale(0.5, 0.56), STORY_WIDTH, 25, colors.note)
	downedNote.label.TextColor3 = colors.red

	storyNote = PostKit.note(gui, "StoryText", UDim2.new(0.5, 0, 0, STORY_TOP), STORY_WIDTH, 22, colors.paper)
	storyNote.root.ZIndex = 5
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
	objectivePanel.Size = UDim2.fromOffset(OBJECTIVE_WIDTH, if timerLabel.Text == "" then 96 else 122)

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
	if #lines > 0 then
		PostKit.showNote(downedNote, table.concat(lines, "\n"))
	else
		PostKit.hideNote(downedNote)
	end
end

local function refresh()
	local areaId = attr(Attr.ExpeditionArea, Expeditions.order[1])
	local index = Expeditions.index(areaId) or 1
	storyNote.root.Position = UDim2.new(0.5, 0, 0, if attr(Attr.BossName, "") == "" then STORY_TOP else STORY_BOSS_TOP)
	local difficultyId = attr(Attr.DifficultyId, Difficulty.default)
	local mode = Difficulty.list[difficultyId]
	local capacity = Expeditions.capacity(areaId, difficultyId)
	-- A phone has no room for the name beside the objective.
	local areaName = if Controls.isTouch() then "" else `  ·  {attr(Attr.ExpeditionAreaName, "")}`
	areaLabel.Text = `Gebied {index}{areaName}  ·  {if mode then mode.displayName else ""}`
	objectiveLabel.Text = attr(Attr.Objective, "")
	statsLabel.Text = `Rugzak: {UiKit.formatNumber(mine(PlayerAttr.Backpack, 0))}/{UiKit.formatNumber(capacity)} schroot  ·  {attr(Attr.MatchKills, 0)} verslagen`

	local carried = mine(PlayerAttr.Backpack, 0)
	if carried > lastBackpack then
		SoundPlayer.play(if carried >= capacity then "BackpackFull" else "ScrapGain")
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
				{ value = `+{UiKit.formatNumber(PotionUtil.matchCoins(player))}`, caption = "coins" },
			},
		})
		storyToken += 1
		PostKit.hideNote(storyNote)
	else
		endScreen.close()
	end
end

local function showStoryText(text: string)
	storyToken += 1
	local token = storyToken
	PostKit.showNote(storyNote, text)
	task.delay(STORY_TEXT_SECONDS, function()
		if token == storyToken then
			PostKit.hideNote(storyNote, FADE_SECONDS)
		end
	end)
end

function ExpeditionHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "ExpeditionHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	build(gui)
	endScreen = MatchEndScreen.create(END_MENU)
	UiKit.scaleHud(gui)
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
