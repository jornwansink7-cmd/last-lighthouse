--!strict
-- The survivors of story stage 15 (Config/Survivors). StoryMatchService calls release() when the
-- shelter is searched: they appear at Map.Survivors.Spawn1..5 and walk behind the nearest living
-- player, so they come along to the boat. They cannot be hurt and are not enemies. Grey
-- placeholder figures (Workspace.Survivors.<id>, parts Body and Head), moved by the server like
-- enemies are (anchored, no physics). clear() removes them when a match (re)starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyAI = require(script.Parent.Match.EnemyAI)

local Attr = GameState.Attributes

local FOLDER_NAME = "Survivors"
local SKIN = Color3.fromRGB(230, 200, 170)
local HEAD_SIZE = 1.6

type Follower = { model: Model, feet: Vector3, index: number }

local SurvivorService = {}

local folder: Folder
local followers: { Follower } = {}

local function makePart(model: Model, name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- A placeholder figure; its pivot is at its feet.
local function build(survivor: Survivors.Survivor): Model
	local model = Instance.new("Model")
	model.Name = survivor.id
	local bodyHeight = Survivors.height - HEAD_SIZE
	local body = makePart(model, "Body", Vector3.new(2, bodyHeight, 1.2), survivor.shirt)
	local head = makePart(model, "Head", Vector3.one * HEAD_SIZE, SKIN)
	body.CFrame = CFrame.new(0, bodyHeight / 2, 0)
	head.CFrame = CFrame.new(0, bodyHeight + HEAD_SIZE / 2, 0)
	local anchor = makePart(model, "Feet", Vector3.new(0.2, 0.2, 0.2), survivor.shirt)
	anchor.Transparency = 1
	anchor.CFrame = CFrame.new()
	model.PrimaryPart = anchor

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(120, 24)
	tag.StudsOffset = Vector3.new(0, Survivors.height + 0.8, 0)
	tag.AlwaysOnTop = false
	tag.MaxDistance = 60
	tag.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = survivor.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = tag
	tag.Parent = model
	return model
end

local function nearestPlayerRoot(position: Vector3): BasePart?
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = root, distance
			end
		end
	end
	return best
end

local function step(dt: number)
	for _, follower in followers do
		local root = nearestPlayerRoot(follower.feet)
		if root then
			-- A spot behind the player, survivors side by side in a short row.
			local behind = -root.CFrame.LookVector * Survivors.followDistance
			local side = root.CFrame.RightVector * ((follower.index - (#followers + 1) / 2) * Survivors.spread)
			local target = root.Position + behind + side
			local flat = Vector3.new(target.X - follower.feet.X, 0, target.Z - follower.feet.Z)
			local distance = flat.Magnitude
			if distance > 0.5 then
				local move = flat.Unit * math.min(Survivors.followSpeed * dt, distance)
				local nextPos = follower.feet + move
				local ground = EnemyAI.groundAt(nextPos)
				follower.feet = if ground then ground else nextPos
				follower.model:PivotTo(CFrame.lookAt(follower.feet, follower.feet + flat))
			end
		end
	end
end

-- Lets the survivors appear at these points and follow the players.
function SurvivorService.release(points: { Vector3 })
	SurvivorService.clear()
	for index, survivor in Survivors.list do
		local point = points[((index - 1) % math.max(#points, 1)) + 1] or Vector3.zero
		local feet = EnemyAI.groundAt(point) or point
		local model = build(survivor)
		model:PivotTo(CFrame.new(feet))
		model.Parent = folder
		table.insert(followers, { model = model, feet = feet, index = index })
	end
	ReplicatedStorage:SetAttribute(Attr.SurvivorsFollowing, true)
end

function SurvivorService.clear()
	for _, follower in followers do
		follower.model:Destroy()
	end
	table.clear(followers)
	ReplicatedStorage:SetAttribute(Attr.SurvivorsFollowing, false)
end

function SurvivorService:Init()
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = workspace
end

function SurvivorService:Start()
	ReplicatedStorage:SetAttribute(Attr.SurvivorsFollowing, false)
	RunService.Heartbeat:Connect(step)
end

return SurvivorService
