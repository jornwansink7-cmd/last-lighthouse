--!strict
-- Tuning a radio: turn the dial with A/D or the arrow keys (or the buttons) until the noise becomes
-- a voice, and keep it there for `holdTime` seconds.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = SearchPanel.colors
local DIAL_MARKS = 40 -- stripes on the scale
local ACTION = "SearchRadioDial"

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local target = tonumber(data.target) or 50
	local tolerance = tonumber(data.tolerance) or 4
	local holdTime = tonumber(data.holdTime) or 2.5
	local speed = tonumber(data.speed) or 30
	SearchPanel.title(panel, "Radio afstemmen")
	local info = SearchPanel.text(panel, "Info", "Draai met A en D tot je een stem hoort", 20, 70)
	-- The dial: a lit paper scale with stripes, a red needle runs over it.
	local bar = SearchPanel.plate(panel, "Dial", 114, 72)
	bar.BackgroundColor3 = colors.note
	for index = 1, DIAL_MARKS - 1 do
		local long = index % 5 == 0
		UiKit.frame(bar, "Mark", colors.ink, UDim2.new(index / DIAL_MARKS, -1, 0, 0), UDim2.new(0, 2, if long then 0.55 else 0.3, 0))
	end
	local needle = UiKit.frame(bar, "Needle", colors.red, UDim2.fromScale(0, 0), UDim2.new(0, 5, 1, 0))
	needle.AnchorPoint = Vector2.new(0.5, 0)
	local caption = SearchPanel.text(panel, "SignalCaption", "Ontvangst", 17, 194)
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.Position = UDim2.fromOffset(42, 194)
	local signal = PostKit.bar(panel, UDim2.fromOffset(142, 202), UDim2.new(1, -184, 0, 14), colors.green)
	signal.Size = UDim2.fromScale(0, 1)
	local left = SearchPanel.button(panel, "Left", "<", UDim2.new(0.5, -150, 0, 246), UDim2.fromOffset(120, 60))
	local right = SearchPanel.button(panel, "Right", ">", UDim2.new(0.5, 30, 0, 246), UDim2.fromOffset(120, 60))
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
		needle.Position = UDim2.fromScale(value / 100, 0)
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
