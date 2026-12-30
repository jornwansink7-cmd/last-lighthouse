--!strict
-- Keeps track of which full-screen menu is open (shop, workbench, location choice).
-- Only one menu is open at a time, and the mouse cursor shows while one is open.
-- Every menu needs a TextButton with Modal = true to free the mouse in first person.
-- With a controller the stick moves the cursor of Roblox over the menu (StarterGui.VirtualCursorMode,
-- set in the project files); the back button closes it.

local GamepadService = game:GetService("GamepadService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config.Controls)
local Controls = require(script.Parent.Controls)
local SoundPlayer = require(script.Parent.SoundPlayer)

-- What the controller does in a menu (all optional).
export type PadOptions = {
	back: (() -> ())?, -- instead of just closing: for a menu whose X does more
	stays: boolean?, -- the back button does nothing (the end screen)
	noCursor: boolean?, -- a game of timing: the buttons of the controller go to the menu itself
	accept: (() -> ())?, -- with noCursor: the button that clicks
}

local MenuStack = {}

local menus: { [string]: (boolean) -> () } = {}
local padOptions: { [string]: PadOptions } = {}
local openName: string? = nil
local openCount = 0
local closedAt = -math.huge

local function isShown(object: Instance): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- The Roblox cursor is not there (yet): go from button to button instead.
local function selectButtons()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, gui in if playerGui then playerGui:GetChildren() else {} do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, child in gui:GetDescendants() do
				if child:IsA("TextButton") and child.Modal and isShown(child) then
					GuiService:Select(gui)
					return
				end
			end
		end
	end
end

local function hideCursor()
	GamepadService:DisableGamepadCursor()
	GuiService.SelectedObject = nil
end

local function showCursor()
	local name = openName
	if not name or not Controls.isPad() or (padOptions[name] or {} :: PadOptions).noCursor then
		return
	end
	local count = openCount
	GamepadService:EnableGamepadCursor(nil)
	task.delay(Config.cursorCheck, function()
		if openCount == count and openName == name and Controls.isPad() and not GamepadService.GamepadCursorEnabled then
			selectButtons()
		end
	end)
end

-- Registers a menu by name with a function that shows or hides it.
function MenuStack.register(name: string, setVisible: (boolean) -> (), pad: PadOptions?)
	menus[name] = setVisible
	padOptions[name] = pad or {}
	setVisible(false)
end

-- For a menu that is not always the same kind (the search games of Story): before opening it.
function MenuStack.setPad(name: string, pad: PadOptions)
	padOptions[name] = pad
end

function MenuStack.open(name: string)
	if openName and openName ~= name then
		menus[openName](false)
	end
	hideCursor()
	openName = name
	openCount += 1
	menus[name](true)
	SoundPlayer.play("MenuOpen")
	UserInputService.MouseIconEnabled = true
	GuiService.TouchControlsEnabled = false -- the thumbstick and the jump button of a phone
	showCursor()
end

function MenuStack.close(name: string)
	if openName ~= name then
		return
	end
	openName = nil
	closedAt = os.clock()
	hideCursor()
	menus[name](false)
	SoundPlayer.play("MenuClose")
	UserInputService.MouseIconEnabled = false
	GuiService.TouchControlsEnabled = true
end

function MenuStack.toggle(name: string)
	if openName == name then
		MenuStack.close(name)
	else
		MenuStack.open(name)
	end
end

function MenuStack.isOpen(name: string): boolean
	return openName == name
end

-- True while any menu is open (the match uses it to stop shooting through menus).
function MenuStack.isAnyOpen(): boolean
	return openName ~= nil
end

-- Also just after closing one: the same press of the controller must not do something in the game.
function MenuStack.isBusy(): boolean
	return openName ~= nil or os.clock() - closedAt < Config.closeGrace
end

Controls.follow(function()
	if openName then
		showCursor()
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject)
	local name = openName
	if not name then
		return
	end
	local pad = padOptions[name]
	if input.KeyCode == Config.pad.back then
		if pad.back then
			pad.back()
		elseif pad.stays then
			showCursor()
		else
			MenuStack.close(name)
		end
	elseif input.KeyCode == Config.pad.accept and pad.noCursor and pad.accept then
		pad.accept()
	end
end)

return MenuStack
