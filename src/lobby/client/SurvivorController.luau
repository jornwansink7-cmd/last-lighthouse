--!strict
-- The rescued survivors on your own island: once you have won story stage 15 (player attribute
-- SurvivorsRescued) the five survivors of Config/Survivors sit round the campfire (their
-- `seat`): on the logs, or on the ground while the campfire is not restored yet. Built on
-- this client only, like the restored buildings: other players see their own island. Press E
-- ("Praten") and the survivor says their line in a speech bubble. Their voxel bodies (shared/SurvivorFigure)
-- sit over two blocks, which stay for collisions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SurvivorFigure = require(ReplicatedStorage.Shared.SurvivorFigure)

local PlayerAttr = GameState.PlayerAttributes

local FOLDER_NAME = "IslandSurvivors"
local SKIN = Color3.fromRGB(230, 200, 170)
local HEAD_SIZE = 1.6
local LEG_HEIGHT = 1.8 -- the blocks only cover what is above the seat
local SEEN = 160 -- studs: further away they keep still

local SurvivorController = {}

local folder: Folder? = nil

-- How many upgrades you need for the restored campfire.
local benchesAt = math.huge
for index, upgrade in Upgrades.list do
	if upgrade.id == Survivors.campfire.spot then
		benchesAt = index
	end
end

local function makePart(model: Model, name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- True once the campfire of the island is restored: there are logs to sit on.
local function hasBenches(): boolean
	local bought = Players.LocalPlayer:GetAttribute(PlayerAttr.UpgradesBought)
	return typeof(bought) == "number" and bought >= benchesAt
end

-- The seat of a survivor, facing the fire (+X of the model is mirrored: Config/LobbyModels).
local function seatOf(survivor: Survivors.Survivor, onBench: boolean): (CFrame, number)
	local place = if onBench then Survivors.campfire.bench else Survivors.campfire.ground
	local angle = math.rad(if onBench then survivor.seat.bench else survivor.seat.ground)
	local spot = Vector3.new(-math.cos(angle) * place.radius, place.height, math.sin(angle) * place.radius)
	local seat = CFrame.lookAt(spot, Vector3.new(0, place.height, 0))
	if onBench then
		seat *= CFrame.new(survivor.seat.side, 0, 0)
	end
	return LobbyModels.frame(LobbyModels.spots[Survivors.campfire.spot]) * seat, place.legs
end

local function build(survivor: Survivors.Survivor, parent: Folder)
	local seat, legs = seatOf(survivor, hasBenches())
	local model = Instance.new("Model")
	model.Name = survivor.id
	local bodyHeight = Survivors.height - HEAD_SIZE - LEG_HEIGHT
	local body = makePart(model, "Body", Vector3.new(1.8, bodyHeight, 1.2), survivor.shirt)
	local head = makePart(model, "Head", Vector3.one * HEAD_SIZE, SKIN)
	local function sit()
		body.CFrame = seat * CFrame.new(0, bodyHeight / 2, 0)
		head.CFrame = seat * CFrame.new(0, bodyHeight + HEAD_SIZE / 2, 0)
	end
	sit()

	local bubble, speech = PostKit.speech(head, 2.6)
	speech.Text = survivor.islandLine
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
		local gui = bubble
		gui.Enabled = true
		task.delay(Survivors.talkTime, function()
			if token == mine then
				gui.Enabled = false
			end
		end)
	end)
	model.Parent = parent

	local moved: RBXScriptConnection
	moved = Players.LocalPlayer:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(function()
		task.wait(Survivors.campfire.moveDelay) -- the logs first have to come up
		if not model:IsDescendantOf(workspace) then
			moved:Disconnect()
			return
		end
		seat, legs = seatOf(survivor, hasBenches())
		sit()
	end)

	local figure = SurvivorFigure.build(survivor.model, seat, model)
	if not figure then
		return
	end
	body.LocalTransparencyModifier = 1
	head.LocalTransparencyModifier = 1
	local moving: RBXScriptConnection
	moving = RunService.RenderStepped:Connect(function(dt: number)
		if not model:IsDescendantOf(workspace) then
			moving:Disconnect()
			return
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local offset = eye - seat.Position
		if offset.Magnitude > SEEN then
			return
		end
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local sees = offset.Magnitude < Survivors.motion.lookRange
			and flat.Magnitude > 0.1
			and math.deg(seat.LookVector:Angle(flat)) < Survivors.motion.sitLookBack
		figure.update(seat, dt, if sees then eye else nil, bubble.Enabled, legs)
	end)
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
