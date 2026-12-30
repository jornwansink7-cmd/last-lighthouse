--!strict
-- Client: whether the player uses a controller now, its buttons (Config/Controls) and what to call them.
-- Everything follows when the player picks up a controller, or the mouse again.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config.Controls)
local Studio = require(script.Parent.Config.Studio)

local Controls = {}

local changed = Instance.new("BindableEvent")

function Controls.isPad(): boolean
	if RunService:IsStudio() and Studio.gamepad then
		return true
	end
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- On a phone or tablet, without a keyboard or controller.
function Controls.isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch and not Controls.isPad()
end

-- On a console: played from the couch.
function Controls.isTv(): boolean
	return GuiService:IsTenFootInterface()
end

-- Runs `update` now and every time the player changes to or from a controller.
function Controls.follow(update: () -> ())
	changed.Event:Connect(update)
	update()
end

-- Whether this input is the key of the keyboard (if any) or the controller button for `action`.
function Controls.is(input: InputObject, action: string, key: Enum.KeyCode?): boolean
	return (key ~= nil and input.KeyCode == key) or input.KeyCode == (Config.pad :: any)[action]
end

-- The controller button in words: "R2", "vierkant".
function Controls.button(action: string): string
	local code: Enum.KeyCode = (Config.pad :: any)[action]
	local name = UserInputService:GetStringForKeyCode(code)
	return Config.names[name] or Config.names[code.Name] or code.Name
end

-- How to do `action` now, in words: the key or the button.
function Controls.label(action: string, key: Enum.KeyCode): string
	return if Controls.isPad() then Controls.button(action) else key.Name
end

-- A text that may be about keys, for what the player uses now.
function Controls.text(text: string): string
	local pad, fingers = Controls.isPad(), Controls.isTouch()
	if not pad and not fingers then
		return text
	end
	for _, phrase in Config.phrases do
		local from, to = string.find(text, phrase[1], 1, true)
		if from and to then
			local new = string.gsub(if pad then phrase[2] else phrase[3], "{(%a+)}", Controls.button)
			text = string.sub(text, 1, from - 1) .. new .. string.sub(text, to + 1)
		end
	end
	return text
end

local ICON_ROOM = string.rep("\u{00A0}", 7) -- keeps the text left of the picture

type Caption = { text: string, action: string?, key: Enum.KeyCode? }
local captions: { [TextButton]: Caption } = {}

local function draw(button: TextButton, caption: Caption)
	local pad = Controls.isPad()
	local key = caption.key
	button.Text = if key and not pad and not Controls.isTouch() then `{caption.text} [{key.Name}]`
		elseif pad and caption.action then caption.text .. ICON_ROOM
		else caption.text
	local icon = button:FindFirstChild("PadIcon") :: ImageLabel?
	if not (pad and caption.action) then
		if icon then
			icon.Visible = false
		end
		return
	end
	if not icon then
		local new = Instance.new("ImageLabel")
		new.Name = "PadIcon"
		new.BackgroundTransparency = 1
		new.ScaleType = Enum.ScaleType.Fit
		new.AnchorPoint = Vector2.new(1, 0.5)
		new.Position = UDim2.new(1, -4, 0.5, 0)
		new.Size = UDim2.new(0.7, 0, 0.7, 0)
		new.SizeConstraint = Enum.SizeConstraint.RelativeYY
		new.ZIndex = button.ZIndex + 5
		new.Parent = button
		icon = new
	end
	local image = icon :: ImageLabel
	image.Image = UserInputService:GetImageForKeyCode((Config.pad :: any)[caption.action])
	image.Visible = true
end

-- A button on the HUD with its shortcut: "Winkel [B]", or with a picture of the controller button.
-- Without `action` only the text.
function Controls.caption(button: TextButton, text: string, action: string?, key: Enum.KeyCode?)
	if not captions[button] then
		button.Destroying:Connect(function()
			captions[button] = nil
		end)
	end
	local caption: Caption = { text = text, action = action, key = key }
	captions[button] = caption
	draw(button, caption)
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	for button, caption in captions do
		draw(button, caption)
	end
	changed:Fire()
end)

return Controls
