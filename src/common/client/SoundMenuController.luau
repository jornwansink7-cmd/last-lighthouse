--!strict
-- The options button (bottom-left, or key Sounds.menuKey) and its menu: how much the game draws
-- (Config/Graphics) and three sliders for effects, ambience and music. You hear a change at once; the server saves it when you let go.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Graphics = require(ReplicatedStorage.Shared.Graphics)
local GraphicsConfig = require(ReplicatedStorage.Shared.Config.Graphics)
local GraphicsController = require(script.Parent.GraphicsController)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local MENU_NAME = "Sound"
local MENU_SIZE = Vector2.new(540, 530)
local GRAPHICS_TOP = 72 -- first: on a phone the rest is below the edge of the screen
local ROW_HEIGHT = 80
local ROWS_TOP = 226
local ACTION_HEIGHT = 56
local KNOB_SIZE = Vector2.new(18, 34)
local MARGIN = 24
local NUDGE = 0.1 -- one press of - or +
local MATCH_LEFT = 160 -- in a match the HP gauge stands in the corner

local colors = Theme.post.colors
local player = Players.LocalPlayer

type Slider = { group: string, track: TextButton, fill: Frame, knob: Frame, value: TextLabel }

local SoundMenuController = {}

local gui: ScreenGui
local menu: Frame
local paper: Frame
local sliders: { Slider } = {}
local dragged: Slider? = nil
local volumes: { [string]: number } = {}
local actions: { { text: string, run: () -> () } } = {}

local function show(slider: Slider)
	local volume = volumes[slider.group]
	slider.fill.Size = UDim2.fromScale(volume, 1)
	slider.knob.Position = UDim2.fromScale(volume, 0.5)
	slider.value.Text = `{math.floor(volume * 100 + 0.5)}%`
end

-- The saved volumes (also when another place saved them, or the server rounded one).
local function refresh()
	for _, slider in sliders do
		if slider ~= dragged then
			local saved = player:GetAttribute(GameState.VolumeAttributes[slider.group])
			volumes[slider.group] = if typeof(saved) == "number" then saved else Sounds.defaultVolumes[slider.group]
			show(slider)
		end
	end
end

local function dragTo(slider: Slider, x: number)
	local track = slider.track
	if track.AbsoluteSize.X <= 0 then
		return
	end
	local fraction = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
	local volume = math.floor(fraction / Sounds.volumeStep + 0.5) * Sounds.volumeStep
	if volume ~= volumes[slider.group] then
		volumes[slider.group] = volume
		SoundPlayer.setVolume(slider.group, volume)
		show(slider)
	end
end

local function stopDragging()
	local slider = dragged
	if not slider then
		return
	end
	dragged = nil
	Remotes.get("SetVolume"):FireServer(slider.group, volumes[slider.group])
	SoundPlayer.play("Click") -- lets you hear how loud effects are now
end

-- One step softer or louder: easier than dragging with a controller.
local function nudge(slider: Slider, direction: number)
	local volume = math.clamp(volumes[slider.group] + direction * NUDGE, 0, 1)
	volumes[slider.group] = volume
	SoundPlayer.setVolume(slider.group, volume)
	show(slider)
	Remotes.get("SetVolume"):FireServer(slider.group, volume)
end

local function buildSlider(index: number, group: string)
	local top = ROWS_TOP + (index - 1) * ROW_HEIGHT
	local name = PostKit.text(paper, group, Sounds.groupNames[group], 22, colors.ink)
	name.Position = UDim2.fromOffset(32, top)
	name.Size = UDim2.fromOffset(200, 30)
	local value = PostKit.text(paper, `{group}Value`, "", 22, colors.red, true)
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -32, 0, top)
	value.Size = UDim2.fromOffset(100, 30)

	local track = Instance.new("TextButton")
	track.Name = `{group}Slider`
	track.AutoButtonColor = false
	track.Text = ""
	track.BorderSizePixel = 0
	track.BackgroundColor3 = colors.paperDark
	track.Position = UDim2.fromOffset(32, top + 40)
	track.Size = UDim2.new(1, -64, 0, 18)
	track.Parent = paper
	local fill = UiKit.frame(track, "Fill", colors.red, UDim2.new(), UDim2.fromScale(0, 1))
	local knob = UiKit.frame(track, "Knob", colors.brass, UDim2.new(), UDim2.fromOffset(KNOB_SIZE.X, KNOB_SIZE.Y))
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.ZIndex = 3
	for _, part in { track, fill, knob } :: { GuiObject } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = if part == knob then UDim.new(0, Theme.post.corner) else UDim.new(1, 0)
		corner.Parent = part
	end
	Relief.over(track, "Glass", UiImages.sprites.tube, 2)
	Relief.raise(knob)

	local slider: Slider = { group = group, track = track, fill = fill, knob = knob, value = value }
	track.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragged = slider
			dragTo(slider, input.Position.X)
		end
	end)
	table.insert(sliders, slider)
	for direction, text in { [-1] = "-", [1] = "+" } do
		local button = PostKit.button(paper, `{group}{text}`, text, UDim2.fromOffset(if direction < 0 then 262 else 312, top - 2), UDim2.fromOffset(42, 32))
		button.Activated:Connect(function()
			nudge(slider, direction)
		end)
		Controls.follow(function()
			button.Visible = Controls.isPad()
		end)
	end
end

local function buildAction(index: number)
	local action = actions[index]
	local top = ROWS_TOP + #Sounds.groups * ROW_HEIGHT + (index - 1) * ACTION_HEIGHT
	menu.Size = UDim2.fromOffset(MENU_SIZE.X, MENU_SIZE.Y + index * ACTION_HEIGHT)
	local button = PostKit.button(paper, `Action{index}`, action.text, UDim2.fromOffset(32, top), UDim2.new(1, -64, 0, 42))
	button.TextSize = 18
	button.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
		action.run()
	end)
end

-- Three cards: automatic, full or light, and a line on what that means.
local function buildGraphics()
	local title = PostKit.text(paper, "Graphics", "Beeld", 22, colors.ink)
	title.Position = UDim2.fromOffset(32, GRAPHICS_TOP)
	title.Size = UDim2.fromOffset(200, 30)
	local note = PostKit.text(paper, "GraphicsNote", "", 16, colors.inkMuted)
	note.TextWrapped = true
	note.TextYAlignment = Enum.TextYAlignment.Top
	note.Position = UDim2.fromOffset(32, GRAPHICS_TOP + 90)
	note.Size = UDim2.new(1, -64, 0, 40)
	local cards: { [string]: TextButton } = {}
	local count = #GraphicsConfig.modes
	for index, mode in GraphicsConfig.modes do
		local card = PostKit.card(paper, mode, UDim2.new((index - 1) / count, 32 - (index - 1) * 64 / count, 0, GRAPHICS_TOP + 36), UDim2.new(1 / count, -64 / count - 8, 0, 44))
		local label = PostKit.text(card, "Label", GraphicsConfig.names[mode], 18, colors.ink)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Size = UDim2.fromScale(1, 1)
		card.Activated:Connect(function()
			Remotes.get("SetGraphics"):FireServer(GraphicsController.device(), mode)
		end)
		cards[mode] = card
	end
	local function showMode()
		local chosen = GraphicsController.mode()
		for mode, card in cards do
			PostKit.choose(card, mode == chosen)
		end
		note.Text = string.format(GraphicsConfig.notes[chosen], string.lower(GraphicsConfig.names[if Graphics.isLight() then "Light" else "Full"]))
	end
	Graphics.follow(showMode)
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.Graphics):Connect(function()
		task.defer(showMode)
	end)
end

-- An extra button at the bottom of the menu, for something of this place alone (the opening film).
-- Call it from a Start: the menu is built just once.
function SoundMenuController.addAction(text: string, run: () -> ())
	table.insert(actions, { text = text, run = run })
	if gui then
		buildAction(#actions)
	end
end

local function buildMenu()
	gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "SoundMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Enabled = false
	menu, paper = PostKit.clipboard(gui, MENU_SIZE, "Opties")
	for index, group in Sounds.groups do
		buildSlider(index, group)
	end
	buildGraphics()
	for index in actions do
		buildAction(index)
	end
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- Not on top of another menu: that one (e.g. the end screen) would close.
local function toggle()
	if MenuStack.isOpen(MENU_NAME) or not MenuStack.isAnyOpen() then
		MenuStack.toggle(MENU_NAME)
	end
end

local function buildButton()
	local buttonGui = Instance.new("ScreenGui")
	buttonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	buttonGui.Name = "SoundButton"
	buttonGui.ResetOnSpawn = false
	local button = PostKit.button(buttonGui, "Open", "", UDim2.new(0, MARGIN, 1, -MARGIN), UDim2.fromOffset(124, 42))
	button.AnchorPoint = Vector2.new(0, 1)
	button.TextSize = 18
	Controls.caption(button, "Opties", "sound", Sounds.menuKey)
	task.spawn(function()
		while ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) == nil do
			ReplicatedStorage.AttributeChanged:Wait()
		end
		if ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) ~= GameState.PlaceKinds.Lobby then
			Controls.follow(function()
				local touch = Controls.isTouch()
				button.AnchorPoint = Vector2.new(0, if touch then 0 else 1)
				button.Size = if touch then ControlsConfig.touch.soundSize else UDim2.fromOffset(124, 42)
				button.Position = if touch then ControlsConfig.touch.soundButton else UDim2.new(0, MATCH_LEFT, 1, -MARGIN)
			end)
		else
			Controls.follow(function()
				local touch = Controls.isTouch()
				button.AnchorPoint = Vector2.new(0, if touch then 0 else 1)
				button.Size = if touch then ControlsConfig.touch.lobbyButton else UDim2.fromOffset(124, 42)
				button.Position = if touch then UDim2.fromOffset(ControlsConfig.touch.lobbyLeft, ControlsConfig.touch.lobbyTop) else UDim2.new(0, MARGIN, 1, -MARGIN)
			end)
		end
	end)
	button.Activated:Connect(toggle)
	UiKit.scaleHud(buttonGui)
	buttonGui.Parent = player:WaitForChild("PlayerGui")
end

function SoundMenuController:Start()
	buildMenu()
	buildButton()
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			refresh()
			UiKit.popIn(menu)
		else
			stopDragging()
		end
	end)
	for _, attribute in GameState.VolumeAttributes do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		-- The controller moves through an open menu with the same buttons, so there it only opens.
		if not gameProcessed and Controls.is(input, "sound", Sounds.menuKey) and (input.KeyCode == Sounds.menuKey or not MenuStack.isAnyOpen()) then
			toggle()
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local slider = dragged
		if slider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			dragTo(slider, input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			stopDragging()
		end
	end)
end

return SoundMenuController
