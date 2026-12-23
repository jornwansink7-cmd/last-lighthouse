--!strict
-- Tuning a radio: turn the dial with A/D or the arrow keys (or the buttons) until the noise becomes
-- a voice, and keep it there for `holdTime` seconds.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = Theme.colors
local ACTION = "SearchRadioDial"

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local target = tonumber(data.target) or 50
	local tolerance = tonumber(data.tolerance) or 4
	local holdTime = tonumber(data.holdTime) or 2.5
	local speed = tonumber(data.speed) or 30
	SearchPanel.text(panel, "Title", "Radio afstemmen", 30, 18)
	local info = SearchPanel.text(panel, "Info", "Draai met A en D tot je een stem hoort", 20, 64, colors.textMuted)
	local bar = SearchPanel.bar(panel, "Dial", 112, 34)
	local needle = UiKit.frame(bar, "Needle", colors.danger, UDim2.fromScale(0, -0.2), UDim2.new(0, 4, 1.4, 0))
	needle.AnchorPoint = Vector2.new(0.5, 0)
	local signalBar = SearchPanel.bar(panel, "Signal", 168, 16)
	local signal = UiKit.frame(signalBar, "Fill", colors.good, UDim2.new(), UDim2.fromScale(0, 1))
	local left = SearchPanel.button(panel, "Left", "<", UDim2.new(0.5, -130, 0, 200), UDim2.fromOffset(80, 50))
	local right = SearchPanel.button(panel, "Right", ">", UDim2.new(0.5, 50, 0, 200), UDim2.fromOffset(80, 50))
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
	left.MouseButton1Up:Connect(function()
		buttonHeld = 0
	end)
	right.MouseButton1Up:Connect(function()
		buttonHeld = 0
	end)
	ContextActionService:BindActionAtPriority(ACTION, function(_name: string, state: Enum.UserInputState, object: InputObject)
		local sign = if object.KeyCode == Enum.KeyCode.A or object.KeyCode == Enum.KeyCode.Left then -1 else 1
		if state == Enum.UserInputState.Begin then
			direction = sign
		elseif state == Enum.UserInputState.End and direction == sign then
			direction = 0
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right)
	local step = RunService.RenderStepped:Connect(function(dt: number)
		if over then
			return
		end
		local move = if direction ~= 0 then direction else buttonHeld
		value = math.clamp(value + move * speed * dt, 0, 100)
		needle.Position = UDim2.fromScale(value / 100, -0.2)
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
		ContextActionService:UnbindAction(ACTION)
		if voice then
			task.delay(if over then 3 else 0, function()
				voice:Stop()
			end)
		end
	end
end

return open
