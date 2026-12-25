--!strict
-- A keypad: type the code (number keys or the buttons) and press OK. The server checks it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = SearchPanel.colors
local KEYS_TOP, KEY_STEP = 140, 48
local NUMBER_KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Zero] = "0", [Enum.KeyCode.One] = "1", [Enum.KeyCode.Two] = "2", [Enum.KeyCode.Three] = "3",
	[Enum.KeyCode.Four] = "4", [Enum.KeyCode.Five] = "5", [Enum.KeyCode.Six] = "6", [Enum.KeyCode.Seven] = "7",
	[Enum.KeyCode.Eight] = "8", [Enum.KeyCode.Nine] = "9", [Enum.KeyCode.KeypadZero] = "0", [Enum.KeyCode.KeypadOne] = "1",
	[Enum.KeyCode.KeypadTwo] = "2", [Enum.KeyCode.KeypadThree] = "3", [Enum.KeyCode.KeypadFour] = "4",
	[Enum.KeyCode.KeypadFive] = "5", [Enum.KeyCode.KeypadSix] = "6", [Enum.KeyCode.KeypadSeven] = "7",
	[Enum.KeyCode.KeypadEight] = "8", [Enum.KeyCode.KeypadNine] = "9",
}

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local digits = tonumber(data.digits) or 4
	SearchPanel.title(panel, "Kluis")
	Relief.icon(panel, "Door", UiImages.sprites.safeDoor, UDim2.fromOffset(40, 62), UDim2.fromOffset(444, 296))
	local plate = PostKit.plate(panel, "Plate", UDim2.new(0.5, -84, 0, 80), UDim2.fromOffset(164, 50))
	local display = PostKit.text(plate, "Display", string.rep("_ ", digits), 32, colors.note, true)
	display.TextXAlignment = Enum.TextXAlignment.Center
	display.Position = UDim2.fromOffset(0, 3)
	display.Size = UDim2.fromScale(1, 1)
	local typed = ""
	local over = false
	local function show()
		local shown = {}
		for i = 1, digits do
			table.insert(shown, if i <= #typed then string.sub(typed, i, i) else "_")
		end
		display.Text = table.concat(shown, " ")
	end
	local function add(digit: string)
		if over or #typed >= digits then
			return
		end
		typed ..= digit
		SoundPlayer.play("Click")
		show()
	end
	local function submit()
		if over or #typed < digits then
			return
		end
		over = true
		finish(true, typed)
	end
	local size = 44
	for i = 0, 9 do
		local column = (if i == 0 then 1 else (i - 1) % 3)
		local row = if i == 0 then 3 else math.floor((i - 1) / 3)
		local button = SearchPanel.button(panel, `Key{i}`, tostring(i), UDim2.new(0.5, -82 + column * 58, 0, KEYS_TOP + row * KEY_STEP), UDim2.fromOffset(size, size))
		button.Activated:Connect(function()
			add(tostring(i))
		end)
	end
	local back = SearchPanel.button(panel, "Back", "<", UDim2.new(0.5, -82, 0, KEYS_TOP + 3 * KEY_STEP), UDim2.fromOffset(size, size))
	back.Activated:Connect(function()
		typed = string.sub(typed, 1, -2)
		show()
	end)
	local ok = SearchPanel.button(panel, "Ok", "OK", UDim2.new(0.5, 34, 0, KEYS_TOP + 3 * KEY_STEP), UDim2.fromOffset(size, size), colors.red)
	ok.Activated:Connect(submit)
	local input = UserInputService.InputBegan:Connect(function(object: InputObject)
		local digit = NUMBER_KEYS[object.KeyCode]
		if digit then
			add(digit)
		elseif object.KeyCode == Enum.KeyCode.Backspace then
			typed = string.sub(typed, 1, -2)
			show()
		elseif object.KeyCode == Enum.KeyCode.Return or object.KeyCode == Enum.KeyCode.KeypadEnter then
			submit()
		end
	end)
	return function()
		input:Disconnect()
	end
end

return open
