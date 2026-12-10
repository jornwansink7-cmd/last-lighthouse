--!strict
-- One place that sets an enemy's walk speed, so the light beam and weapon slows never overwrite
-- each other:  WalkSpeed = BaseWalkSpeed × (light slow, while in the beam) × (water slow, while
-- wading through SlowWater) × (weapon slow, while slowed).
-- The strongest weapon slow wins; a new hit refreshes its duration.
-- Enemies without the BaseWalkSpeed attribute are left alone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)

local EnemyAttr = GameState.EnemyAttributes

type Slow = { multiplier: number, endsAt: number, token: number }

local EnemySpeed = {}

local slows: { [Model]: Slow } = {}

-- Recomputes the walk speed from the base speed, the light and any weapon slow.
function EnemySpeed.refresh(model: Model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local baseSpeed = model:GetAttribute(EnemyAttr.BaseWalkSpeed)
	if not humanoid or typeof(baseSpeed) ~= "number" then
		return
	end
	local multiplier = 1
	if model:GetAttribute(EnemyAttr.InLight) == true then
		multiplier *= Lighthouse.lightSlowMultiplier
	end
	if model:GetAttribute(EnemyAttr.InWater) == true then
		multiplier *= StoryStages.waterSlowMultiplier
	end
	local slow = slows[model]
	if slow and os.clock() < slow.endsAt then
		multiplier *= slow.multiplier
	end
	humanoid.WalkSpeed = baseSpeed * multiplier
end

-- Slows an enemy to `multiplier` × its speed for `duration` seconds.
function EnemySpeed.applySlow(model: Model, multiplier: number, duration: number)
	if multiplier >= 1 or duration <= 0 then
		return
	end
	local now = os.clock()
	local slow = slows[model]
	if slow and now < slow.endsAt and slow.multiplier < multiplier then
		multiplier = slow.multiplier -- keep the stronger slow
	end
	local token = (if slow then slow.token else 0) + 1
	slows[model] = { multiplier = multiplier, endsAt = now + duration, token = token }
	model:SetAttribute(EnemyAttr.Slowed, true)
	EnemySpeed.refresh(model)

	task.delay(duration, function()
		local current = slows[model]
		if current and current.token == token then
			slows[model] = nil
			if model.Parent then
				model:SetAttribute(EnemyAttr.Slowed, false)
				EnemySpeed.refresh(model)
			end
		end
	end)
end

return EnemySpeed
