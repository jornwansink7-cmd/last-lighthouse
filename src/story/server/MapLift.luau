--!strict
-- A mine lift on a Story map (stage 6). Map.Lift holds:
--   Platform              the floor you stand on
--   Cage                  model with everything that rides along (rails, lamp, the part Button)
--   CallTop, CallBottom   buttons beside the shaft on both levels
--   Drop (NumberValue)    studs between the two levels
--   Needs (StringValue)   the search step that switches the power on (Map attribute Done_<step>)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local WorldSound = require(script.Parent.Match.WorldSound)

local MapLift = {}

local function addPrompt(part: BasePart, action: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LiftPrompt"
	prompt.ActionText = action
	prompt.ObjectText = "Lift"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = StoryStages.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	return prompt
end

function MapLift.attach(map: Model)
	local lift = map:FindFirstChild("Lift")
	if not lift then
		return
	end
	local settings = StoryStages.lift
	local platform = lift:FindFirstChild("Platform") :: BasePart
	local cage = lift:FindFirstChild("Cage") :: Instance
	local button = cage:FindFirstChild("Button") :: BasePart
	local callTop = lift:FindFirstChild("CallTop") :: BasePart
	local callBottom = lift:FindFirstChild("CallBottom") :: BasePart
	local drop = (lift:FindFirstChild("Drop") :: NumberValue).Value
	local doneAttribute = "Done_" .. (lift:FindFirstChild("Needs") :: StringValue).Value

	local start: { [BasePart]: CFrame } = { [platform] = platform.CFrame }
	for _, part in cage:GetDescendants() do
		if part:IsA("BasePart") then
			start[part] = part.CFrame
		end
	end
	local ride = addPrompt(button, "Naar beneden")
	local top, bottom = addPrompt(callTop, "Lift roepen"), addPrompt(callBottom, "Lift roepen")
	local isDown, moving = false, false

	local function refresh()
		local power = map:GetAttribute(doneAttribute) == true
		ride.Enabled = power and not moving
		ride.ActionText = if isDown then "Naar boven" else "Naar beneden"
		top.Enabled = power and not moving and isDown
		bottom.Enabled = power and not moving and not isDown
		for _, part in { button, callTop, callBottom } do
			part.Color = if power then settings.onColor else settings.offColor
		end
	end
	local function move()
		if moving then
			return
		end
		moving = true
		isDown = not isDown
		refresh()
		WorldSound.play("Lever", platform.Position)
		local offset = Vector3.new(0, if isDown then -drop else 0, 0)
		local info = TweenInfo.new(settings.seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		for part, at in start do
			TweenService:Create(part, info, { CFrame = at + offset }):Play()
		end
		task.delay(settings.seconds, function()
			if map.Parent then
				moving = false
				WorldSound.play("Switch", platform.Position)
				refresh()
			end
		end)
	end
	for _, prompt in { ride, top, bottom } do
		prompt.Triggered:Connect(move)
	end
	map:GetAttributeChangedSignal(doneAttribute):Connect(refresh)
	refresh()
end

return MapLift
