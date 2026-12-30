--!strict
-- Draws the survivors of story stage 15 on this client: every figure in Workspace.Survivors (moved by
-- story/server/SurvivorService) gets its voxel body (shared/SurvivorFigure) instead of the two blocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local SurvivorFigure = require(ReplicatedStorage.Shared.SurvivorFigure)

local SurvivorFigureController = {}

local figures: { [Model]: { feet: BasePart, figure: SurvivorFigure.Figure } } = {}
local folder: Folder

local function modelOf(id: string): string?
	for _, survivor in Survivors.list do
		if survivor.id == id then
			return survivor.model
		end
	end
	return nil
end

local function dress(model: Instance)
	local modelId = modelOf(model.Name)
	local feet = model:WaitForChild("Feet", 20)
	if not modelId or not model:IsA("Model") or not feet or not feet:IsA("BasePart") then
		return
	end
	local figure = SurvivorFigure.build(modelId, feet.CFrame, folder)
	if not figure then
		return -- the blocks stay
	elseif not model.Parent then
		figure.model:Destroy()
		return
	end
	for _, name in { "Body", "Head" } do
		local block = model:WaitForChild(name, 5)
		if block and block:IsA("BasePart") then
			block.LocalTransparencyModifier = 1
		end
	end
	figures[model] = { feet = feet, figure = figure }
end

function SurvivorFigureController:Start()
	folder = Instance.new("Folder")
	folder.Name = "SurvivorFigures"
	folder.Parent = workspace
	task.spawn(function()
		local source = workspace:WaitForChild("Survivors")
		source.ChildAdded:Connect(dress)
		for _, model in source:GetChildren() do
			task.spawn(dress, model)
		end
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		local eye = workspace.CurrentCamera.CFrame.Position
		for model, entry in figures do
			if not model:IsDescendantOf(workspace) then
				entry.figure.model:Destroy()
				figures[model] = nil
			else
				local near = (eye - entry.feet.Position).Magnitude < Survivors.motion.lookRange
				entry.figure.update(entry.feet.CFrame, dt, if near then eye else nil)
			end
		end
	end)
end

return SurvivorFigureController
