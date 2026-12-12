--!strict
-- Mist ghosts (Config/StoryStages `ghosts = true`, stage 14) and the shadow creatures of De Afgrond
-- (Config/DefenseLocations `ghosts = true`): enemies are invisible on this client
-- unless they are inside the flashlight beam (its angle, StoryStages.ghostRange). Only the look
-- changes locally (LocalTransparencyModifier, health bar); they can still be hit anywhere.
-- Enemies in the lighthouse beam (attribute InLight) and the boss are always visible.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.Attributes
local EnemyAttr = GameState.EnemyAttributes

local ENEMY_TAG = "Enemy"
local BOSS_ROLE = "Boss"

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
			local inBeam = distance <= StoryStages.ghostRange
				and (distance < 1 or math.acos(math.clamp(look:Dot(offset.Unit), -1, 1)) <= halfAngle)
			local alwaysShown = model:GetAttribute(EnemyAttr.InLight) == true or model:GetAttribute(EnemyAttr.Role) == BOSS_ROLE
			setVisible(model, inBeam or alwaysShown)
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
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	local location = if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
	if (config and config.ghosts) or (location and location.ghosts) then
		if not connection then
			connection = RunService.RenderStepped:Connect(step)
		end
	else
		stop()
	end
end

function MistGhostController:Start()
	ReplicatedStorage:GetAttributeChangedSignal(Attr.StoryStage):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.LocationId):Connect(refresh)
	refresh()
end

return MistGhostController
