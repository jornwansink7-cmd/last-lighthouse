--!strict
-- The guide for new players on the island: a note at the top with the next assignment and a trail
-- of lights to it (GuideTrail). shared/GuideUtil works out the step from the player's progress.
-- Skipping: press the key (or tap the button) twice.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Guide = require(ReplicatedStorage.Shared.Config.Guide)
local GuideUtil = require(ReplicatedStorage.Shared.GuideUtil)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local GuideTrail = require(script.Parent.GuideTrail)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local player = Players.LocalPlayer

local GuideController = {}

local gui: ScreenGui
local paper: Frame
local header: TextLabel
local label: TextLabel
local skipButton: TextButton
local arrow: TextLabel -- points to the target, also when it is behind you
local stepId: string? = nil
local doneLeft = 0 -- seconds the goodbye note still shows; only counts while it can be seen
local skipUntil = 0

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function readState(): GuideUtil.State
	return {
		flags = GuideUtil.decode(player:GetAttribute(PlayerAttr.Guide)),
		coins = number(PlayerAttr.Coins),
		upgradesBought = number(PlayerAttr.UpgradesBought),
		storyCleared = number(PlayerAttr.StoryStageCleared),
		chests = ChestUtil.forPlayer(player),
	}
end

local function targetPosition(name: string): Vector3?
	local path = Guide.targets[name]
	if not path then
		return LobbyModels.fisher.position
	end
	local found: Instance? = workspace:FindFirstChild("Lobby")
	for _, child in path do
		found = found and found:FindFirstChild(child)
	end
	return if found and found:IsA("BasePart") then found.Position else nil
end

local function setSkipText()
	if os.clock() < skipUntil then
		Controls.caption(skipButton, "Zeker?", "skipGuide")
	else
		Controls.caption(skipButton, "Overslaan", "skipGuide", Guide.skipKey)
	end
end

local function refresh()
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true then
		return
	end
	local state = readState()
	local newStep = GuideUtil.current(state)
	if newStep then
		header.Text = `EERSTE STAPPEN  ·  {Guide.steps[newStep].number} van {Guide.stepCount}`
		label.Text = GuideUtil.text(newStep, state)
		if stepId and newStep ~= stepId then
			SoundPlayer.play("QuestDone")
		end
	elseif stepId and not state.flags[Guide.flags.Skipped] then
		header.Text = "EERSTE STAPPEN  ·  klaar"
		label.Text = Guide.doneText
		doneLeft = Guide.doneTime
		SoundPlayer.play("QuestDone")
	end
	skipButton.Visible = newStep ~= nil
	arrow.Visible = newStep ~= nil
	if skipUntil == math.huge and not newStep then
		skipUntil = 0 -- the closed lucky wheel may bring the guide back
		setSkipText()
	end
	stepId = newStep
end

local function skip()
	if not stepId or not gui.Enabled then
		return
	end
	if os.clock() < skipUntil then
		skipUntil = math.huge
		Remotes.get("GuideEvent"):FireServer(Guide.flags.Skipped)
		return
	end
	skipUntil = os.clock() + Guide.skipConfirm
	setSkipText()
	task.delay(Guide.skipConfirm + 0.05, setSkipText)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Guide"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Enabled = false
	paper = PostKit.paper(gui, "Note", UDim2.new(0.5, 0, 0, 12), UDim2.fromOffset(640, 78))
	paper.AnchorPoint = Vector2.new(0.5, 0)
	paper.BackgroundColor3 = colors.note
	header = PostKit.text(paper, "Header", "", 15, colors.inkMuted)
	header.Position = UDim2.fromOffset(72, 9)
	header.Size = UDim2.new(1, -240, 0, 20)
	label = PostKit.text(paper, "Text", "", 20, colors.ink, true)
	label.Position = UDim2.fromOffset(72, 34)
	label.Size = UDim2.new(1, -92, 0, 32)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.Parent = label
	skipButton = PostKit.button(paper, "Skip", "", UDim2.new(1, -12, 0, 7), UDim2.fromOffset(134, 26))
	skipButton.AnchorPoint = Vector2.new(1, 0)
	skipButton.TextSize = 15
	skipButton.Activated:Connect(skip)
	setSkipText()
	Controls.follow(function()
		local touch = Controls.isTouch()
		paper.Position = UDim2.new(0.5, 0, 0, if touch then ControlsConfig.touch.lobbyNoteTop else 12)
		skipButton.Position = if touch then UDim2.new(1, 0, 1, 10) else UDim2.new(1, -12, 0, 7) -- large enough for a finger, under the note
		skipButton.Size = if touch then UDim2.fromOffset(170, 54) else UDim2.fromOffset(134, 26)
	end)
	arrow = PostKit.text(paper, "Arrow", "▲", 48, colors.red)
	arrow.TextXAlignment = Enum.TextXAlignment.Center
	arrow.Position = UDim2.fromOffset(16, 19)
	arrow.Size = UDim2.fromOffset(40, 40)
	UiKit.scaleHud(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- Not over a menu, the party bar, the loading screen or a flight of the camera.
local function canShow(): boolean
	local playerGui = player:FindFirstChild("PlayerGui")
	return not MenuStack.isAnyOpen()
		and number(PlayerAttr.PartyLeader) == 0
		and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable
		and not (playerGui and playerGui:FindFirstChild("LoadingScreen"))
end

function GuideController:Start()
	build()
	GuideTrail.create()
	for _, name in { "DataLoaded", "Guide", "Coins", "UpgradesBought", "StoryStageCleared", "Chests" } do
		player:GetAttributeChangedSignal(PlayerAttr[name]):Connect(refresh)
	end
	refresh()

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and Controls.is(input, "skipGuide", Guide.skipKey) then
			skip()
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local visible = canShow()
		gui.Enabled = visible and (stepId ~= nil or doneLeft > 0)
		if gui.Enabled and stepId == nil then
			doneLeft -= dt
		end

		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local target = if stepId then targetPosition(Guide.steps[stepId].target) else nil
		if visible and target and root and root:IsA("BasePart") then
			GuideTrail.update(dt, root.Position, target)
			local toTarget = workspace.CurrentCamera.CFrame:VectorToObjectSpace(target - root.Position)
			arrow.Rotation = math.deg(math.atan2(toTarget.X, -toTarget.Z))
		else
			GuideTrail.hide()
		end
	end)
end

return GuideController
