--!strict
-- Tuning a radio: turn the dial with A/D or the arrow keys (or the buttons) until the noise becomes
-- a voice, and keep it there for `holdTime` seconds.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = SearchPanel.colors
local sprites = UiImages.sprites
local KNOB_TURN = 2.7 -- degrees per step of the dial
local NEEDLE_EDGE = 6 -- pixels the needle stays away from both ends of the scale
local ACTION = "SearchRadioDial"

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local target = tonumber(data.target) or 50
	local tolerance = tonumber(data.tolerance) or 4
	local holdTime = tonumber(data.holdTime) or 2.5
	local speed = tonumber(data.speed) or 30
	SearchPanel.title(panel, "Radio afstemmen")
	local info = SearchPanel.text(panel, "Info", "Draai met A en D tot je een stem hoort", 20, 70)
	-- A wooden radio: a red needle runs over the lit scale and the knob turns along.
	Relief.icon(panel, "Radio", sprites.radio, UDim2.fromOffset(40, 106), UDim2.fromOffset(444, 178))
	local bar = UiKit.frame(panel, "Dial", colors.note, UDim2.fromOffset(60, 122), UDim2.fromOffset(404, 62))
	bar.BackgroundTransparency = 1
	Relief.setSunken(bar, true)
	local needle = UiKit.frame(bar, "Needle", colors.red, UDim2.fromScale(0, 0), UDim2.new(0, 4, 1, 0))
	UiKit.border(needle, colors.shadow, 1).Transparency = 0.6
	local knob = Relief.icon(panel, "Knob", sprites.knob, UDim2.fromOffset(414, 234), UDim2.fromOffset(56, 56))
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.AnchorPoint = Vector2.new(0.5, 0)
	local caption = SearchPanel.text(panel, "SignalCaption", "Ontvangst", 17, 196)
	caption.TextColor3 = colors.cream
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.Position = UDim2.fromOffset(214, 196)
	caption.Size = UDim2.fromOffset(140, 28)
	local signal = PostKit.bar(panel, UDim2.fromOffset(214, 230), UDim2.fromOffset(140, 20), colors.green)
	signal.Size = UDim2.fromScale(0, 1)
	local left = SearchPanel.button(panel, "Left", "<", UDim2.new(0.5, -140, 0, 296), UDim2.fromOffset(130, 50))
	local right = SearchPanel.button(panel, "Right", ">", UDim2.new(0.5, 10, 0, 296), UDim2.fromOffset(130, 50))
	local value = if target > 50 then 5 else 95
	local direction = 0
	local held = 0
	local over = false
	local voice = SoundPlayer.play("RadioVoice")
	if voice then
		voice.Looped = true
		voice.Volume = 0
	end
	local fullVolume = Sounds.effects.RadioVoice.volume
	local buttonHeld = 0
	left.MouseButton1Down:Connect(function()
		buttonHeld = -1
	end)
	right.MouseButton1Down:Connect(function()
		buttonHeld = 1
	end)
	-- Also when the finger or the mouse slid off the button.
	local released = UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			buttonHeld = 0
		end
	end)
	ContextActionService:BindActionAtPriority(ACTION, function(_name: string, state: Enum.UserInputState, object: InputObject)
		local isLeft = object.KeyCode == Enum.KeyCode.A or Controls.is(object, "left", Enum.KeyCode.Left)
		local sign = if isLeft then -1 else 1
		if state == Enum.UserInputState.Begin then
			direction = sign
		elseif state == Enum.UserInputState.End and direction == sign then
			direction = 0
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right, ControlsConfig.pad.left, ControlsConfig.pad.right)
	local step = RunService.RenderStepped:Connect(function(dt: number)
		if over then
			return
		end
		local move = if direction ~= 0 then direction else buttonHeld
		value = math.clamp(value + move * speed * dt, 0, 100)
		needle.Position = UDim2.new(value / 100, (50 - value) / 50 * NEEDLE_EDGE, 0, 0)
		knob.Rotation = (value - 50) * KNOB_TURN
		local off = math.abs(value - target)
		local strength = math.clamp(1 - off / 30, 0, 1)
		signal.Size = UDim2.fromScale(strength, 1)
		if voice then
			voice.Volume = fullVolume * strength * strength
		end
		if off <= tolerance then
			held += dt
			info.Text = "Een stem! Houd hem vast..."
			if held >= holdTime then
				over = true
				info.Text = "Verbinding!"
				finish(true)
			end
		else
			held = 0
			info.Text = if strength > 0.5 then "Bijna... er komt iets door" else "Alleen geruis"
		end
	end)
	return function()
		step:Disconnect()
		released:Disconnect()
		ContextActionService:UnbindAction(ACTION)
		if voice then
			task.delay(if over then 3 else 0, function()
				voice:Stop()
			end)
		end
	end
end

return open
