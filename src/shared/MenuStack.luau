--!strict
-- Keeps track of which full-screen menu is open (shop, workbench, location choice).
-- Only one menu is open at a time, and the mouse cursor shows while one is open.
-- Every menu needs a TextButton with Modal = true to free the mouse in first person.

local UserInputService = game:GetService("UserInputService")

local SoundPlayer = require(script.Parent.SoundPlayer)

local MenuStack = {}

local menus: { [string]: (boolean) -> () } = {}
local openName: string? = nil

-- Registers a menu by name with a function that shows or hides it.
function MenuStack.register(name: string, setVisible: (boolean) -> ())
	menus[name] = setVisible
	setVisible(false)
end

function MenuStack.open(name: string)
	if openName and openName ~= name then
		menus[openName](false)
	end
	openName = name
	menus[name](true)
	SoundPlayer.play("MenuOpen")
	UserInputService.MouseIconEnabled = true
end

function MenuStack.close(name: string)
	if openName ~= name then
		return
	end
	openName = nil
	menus[name](false)
	SoundPlayer.play("MenuClose")
	UserInputService.MouseIconEnabled = false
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

return MenuStack
