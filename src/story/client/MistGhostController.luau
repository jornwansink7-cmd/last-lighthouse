--!strict
-- Mist ghosts (Config/StoryStages `ghosts = true`, stage 14): enemies are invisible on this client
-- unless they are inside the flashlight beam (its angle, StoryStages.ghostRange). Only the look
-- changes locally (LocalTransparencyModifier, health bar); they can still be hit anywhere.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.Attributes

local ENEMY_TAG = "Enemy"

local MistGhostController = {}

local connection: RBXScriptConnection? = nil
local shownDisplay: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}

local function setVisible(model: Model, visible: boolean)
	local modifier = if visible then 0 else 1
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.LocalTransparencyModifier ~= modifier then
			item.LocalTransparencyModifier = modifier
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		if not shownDisplay[humanoid] then
			shownDisplay[humanoid] = humanoid.DisplayDistanceType
		end
		humanoid.DisplayDistanceType = if visible then shownDisplay[humanoid] else Enum.HumanoidDisplayDistanceType.None
	end
end

local function step()
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector
	local origin = camera.CFrame.Position
	local halfAngle = math.rad(StoryStages.flashlight.angle / 2)
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		if model:IsA("Model") then
			local center = model:GetPivot().Position
			local offset = center - origin
			local distance = offset.Magnitude
			local visible = distance <= StoryStages.ghostRange
				and (distance < 1 or math.acos(math.clamp(look:Dot(offset.Unit), -1, 1)) <= halfAngle)
			setVisible(model, visible)
		end
	end
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		if model:IsA("Model") then
			setVisible(model, true)
		end
	end
	table.clear(shownDisplay)
end

local function refresh()
	local stage = ReplicatedStorage:GetAttribute(Attr.StoryStage)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	if config and config.ghosts then
		if not connection then
			connection = RunService.RenderStepped:Connect(step)
		end
	else
		stop()
	end
end

function MistGhostController:Start()
	ReplicatedStorage:GetAttributeChangedSignal(Attr.StoryStage):Connect(refresh)
	refresh()
end

return MistGhostController
