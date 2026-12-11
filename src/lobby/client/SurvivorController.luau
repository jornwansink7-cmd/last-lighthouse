--!strict
-- The rescued survivors on your own island: once you have won story stage 15 (player attribute
-- SurvivorsRescued) the five survivors of Config/Survivors stand at their islandPosition. Built on
-- this client only, like the restored buildings: other players see their own island. Press E
-- ("Praten") and the survivor says their line in a speech bubble.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local GameState = require(ReplicatedStorage.Shared.GameState)

local PlayerAttr = GameState.PlayerAttributes

local FOLDER_NAME = "IslandSurvivors"
local SKIN = Color3.fromRGB(230, 200, 170)
local HEAD_SIZE = 1.6
local RAY_HEIGHT = 200 -- studs above the island the ground search starts
local GROUND_RETRIES = 20 -- the island may still be streaming in
local GROUND_RETRY_DELAY = 0.5

local SurvivorController = {}

local folder: Folder? = nil

local function makePart(model: Model, name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = cframe
	part.Parent = model
	return part
end

local function groundAt(position: Vector3, ignore: { Instance }): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local origin = Vector3.new(position.X, RAY_HEIGHT, position.Z)
	local result = workspace:Raycast(origin, Vector3.new(0, -RAY_HEIGHT * 2, 0), params)
	return if result then result.Position else nil
end

local function bubble(head: BasePart, text: string): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Speech"
	gui.Size = UDim2.fromOffset(260, 70)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 50
	gui.Adornee = head
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(25, 22, 30)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextWrapped = true
	label.TextSize = 16
	label.Font = Enum.Font.GothamMedium
	label.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	label.Parent = gui
	gui.Parent = head
	return label
end

local function build(survivor: Survivors.Survivor, parent: Folder)
	local feet: Vector3? = nil
	for _ = 1, GROUND_RETRIES do
		feet = groundAt(survivor.islandPosition, { parent, Players.LocalPlayer.Character :: Instance })
		if feet then
			break
		end
		task.wait(GROUND_RETRY_DELAY)
	end
	local base = feet or survivor.islandPosition
	local model = Instance.new("Model")
	model.Name = survivor.id
	local bodyHeight = Survivors.height - HEAD_SIZE
	makePart(model, "Body", Vector3.new(2, bodyHeight, 1.2), survivor.shirt, CFrame.new(base + Vector3.new(0, bodyHeight / 2, 0)))
	local head = makePart(model, "Head", Vector3.one * HEAD_SIZE, SKIN, CFrame.new(base + Vector3.new(0, bodyHeight + HEAD_SIZE / 2, 0)))

	local speech = bubble(head, survivor.islandLine)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Praten"
	prompt.ObjectText = survivor.name
	prompt.MaxActivationDistance = Survivors.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = head
	local token = 0
	prompt.Triggered:Connect(function()
		token += 1
		local mine = token
		local gui = speech.Parent :: BillboardGui
		gui.Enabled = true
		task.delay(Survivors.talkTime, function()
			if token == mine then
				gui.Enabled = false
			end
		end)
	end)
	model.Parent = parent
end

local function refresh()
	local rescued = Players.LocalPlayer:GetAttribute(PlayerAttr.SurvivorsRescued) == true
	if rescued and not folder then
		local newFolder = Instance.new("Folder")
		newFolder.Name = FOLDER_NAME
		newFolder.Parent = workspace
		folder = newFolder
		for _, survivor in Survivors.list do
			task.spawn(build, survivor, newFolder)
		end
	elseif not rescued and folder then
		folder:Destroy()
		folder = nil
	end
end

function SurvivorController:Start()
	Players.LocalPlayer:GetAttributeChangedSignal(PlayerAttr.SurvivorsRescued):Connect(refresh)
	refresh()
end

return SurvivorController
