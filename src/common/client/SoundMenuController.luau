--!strict
-- The sound button (bottom-left, or key Sounds.menuKey) and its menu with three sliders: effects,
-- ambience and music. You hear a change at once; the server saves it when you let go.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local MENU_NAME = "Sound"
local MENU_SIZE = Vector2.new(520, 350)
local ROW_HEIGHT = 80
local ROWS_TOP = 80
local KNOB_SIZE = Vector2.new(18, 34)
local MARGIN = 24

local colors = Theme.colors
local player = Players.LocalPlayer

type Slider = { group: string, track: TextButton, fill: Frame, knob: Frame, value: TextLabel }

local SoundMenuController = {}

local gui: ScreenGui
local menu: Frame
local sliders: { Slider } = {}
local dragged: Slider? = nil
local volumes: { [string]: number } = {}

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

local function buildSlider(index: number, group: string)
	local top = ROWS_TOP + (index - 1) * ROW_HEIGHT
	local name = UiKit.label(menu, group, Sounds.groupNames[group], Theme.fonts.title, 26, colors.text)
	name.Position = UDim2.fromOffset(32, top)
	name.Size = UDim2.fromOffset(200, 30)
	local value = UiKit.label(menu, `{group}Value`, "", Theme.fonts.title, 24, colors.gold)
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -32, 0, top)
	value.Size = UDim2.fromOffset(100, 30)

	local track = Instance.new("TextButton")
	track.Name = `{group}Slider`
	track.AutoButtonColor = false
	track.Text = ""
	track.BorderSizePixel = 0
	track.BackgroundColor3 = colors.woodDark
	track.Position = UDim2.fromOffset(32, top + 40)
	track.Size = UDim2.new(1, -64, 0, 18)
	track.Parent = menu
	local fill = UiKit.frame(track, "Fill", colors.gold, UDim2.new(), UDim2.fromScale(0, 1))
	local knob = UiKit.frame(track, "Knob", colors.text, UDim2.new(), UDim2.fromOffset(KNOB_SIZE.X, KNOB_SIZE.Y))
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	UiKit.border(knob, colors.goldDark, 2)

	local slider: Slider = { group = group, track = track, fill = fill, knob = knob, value = value }
	track.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragged = slider
			dragTo(slider, input.Position.X)
		end
	end)
	table.insert(sliders, slider)
end

local function buildMenu()
	gui = Instance.new("ScreenGui")
	gui.Name = "SoundMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Enabled = false
	menu = UiKit.menuBoard(gui, MENU_SIZE)
	UiKit.addRivets(menu)
	local title = UiKit.label(menu, "Title", "Geluid", Theme.fonts.title, 36, colors.text)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.fromOffset(0, 18)
	title.Size = UDim2.new(1, 0, 0, 42)
	for index, group in Sounds.groups do
		buildSlider(index, group)
	end
	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	UiKit.skin(gui)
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
	buttonGui.Name = "SoundButton"
	buttonGui.ResetOnSpawn = false
	local button = Instance.new("TextButton")
	button.Name = "Open"
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(0, MARGIN, 1, -MARGIN)
	button.Size = UDim2.fromOffset(116, 40)
	button.BackgroundColor3 = colors.panel
	button.BackgroundTransparency = 0.15
	button.FontFace = Theme.fonts.title
	button.TextSize = 22
	button.TextColor3 = colors.text
	button.Text = `Geluid [{Sounds.menuKey.Name}]`
	button.Parent = buttonGui
	button.Activated:Connect(toggle)
	UiKit.scaleHud(buttonGui)
	UiKit.skin(buttonGui)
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
		if not gameProcessed and input.KeyCode == Sounds.menuKey then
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
