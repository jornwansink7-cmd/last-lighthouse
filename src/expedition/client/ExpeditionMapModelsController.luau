--!strict
-- Lays the voxel models of Config/ExpeditionMapModels over the blocks of the expedition map (this client
-- only), swaps scrap for its emptied model once someone searched it, and lets old street lamps flicker.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ExpeditionMapModels = require(ReplicatedStorage.Shared.Config.ExpeditionMapModels)
local ExpeditionMeshParts = require(ReplicatedStorage.Shared.Config.ExpeditionMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local ExpeditionMapModelsController = {}

local random = Random.new()

local function hide(marker: BasePart)
	marker.Transparency = 1
	for _, part in marker:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = 1
		end
	end
end

local function canShow(modelId: string): boolean
	return ExpeditionMapModels.textureOf(modelId) ~= "" and MapModelBuilder.has(ExpeditionMeshParts, modelId)
end

-- Yields the first time a model is needed. nil when it cannot load (the blocks stay).
local function place(modelId: string, origin: CFrame): Model?
	if not canShow(modelId) then
		return nil
	end
	local ok, result = pcall(MapModelBuilder.place, ExpeditionMeshParts, modelId, origin, ExpeditionMapModels.textureOf(modelId))
	if not ok then
		warn(`[ExpeditionMapModels] {modelId}: {result}`)
		return nil
	end
	return result
end

local function dressMarker(marker: BasePart, parent: Instance)
	local model = place(marker.Name, marker.CFrame)
	if model then
		model.Parent = parent
		hide(marker)
	end
end

-- Scrap and the flare post: the part itself is the block, a StringValue names the model.
local function dressPart(part: BasePart, modelId: string)
	local fit, sink = part:FindFirstChild("Fit"), part:FindFirstChild("Sink")
	local origin = part.CFrame * CFrame.new(0, -part.Size.Y / 2 - (if sink and sink:IsA("NumberValue") then sink.Value else 0), 0)
	local shown: Model? = nil
	local shownId = ""
	local function update()
		local wanted = modelId
		if part:GetAttribute("Searched") == true and canShow(modelId .. ExpeditionMapModels.searched) then
			wanted = modelId .. ExpeditionMapModels.searched
		end
		if wanted == shownId then
			return
		end
		shownId = wanted
		local model = place(wanted, origin)
		if shownId ~= wanted then -- searched while the first model was still loading
			if model then
				model:Destroy()
			end
			return
		end
		if model then
			if shown then
				shown:Destroy()
			end
			shown = model
			if fit and fit:IsA("Vector3Value") then
				local scale = part.Size / fit.Value
				for _, piece in model:GetChildren() do
					if piece:IsA("BasePart") then
						piece.CFrame = origin * CFrame.new(origin:PointToObjectSpace(piece.Position) * scale)
						piece.Size *= scale
					end
				end
			end
			model.Parent = part -- goes away together with the map
			part.Transparency = 1
		end
	end
	part:GetAttributeChangedSignal("Searched"):Connect(update)
	update()
end

local function flicker(lamp: BasePart)
	local light = lamp:FindFirstChildOfClass("PointLight")
	local config = ExpeditionMapModels.flicker
	while lamp.Parent do
		task.wait(random:NextNumber(config.on[1], config.on[2]))
		local color = lamp.Color -- the theme coloured it
		for _ = 1, random:NextInteger(config.blinks[1], config.blinks[2]) do
			for _, lit in { false, true } do
				lamp.Color = if lit then color else config.dark
				lamp.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
				if light then
					light.Enabled = lit
				end
				task.wait(random:NextNumber(config.off[1], config.off[2]))
			end
		end
	end
end

local function onMap(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "VoxelModels"
	folder.Parent = map
	local done: { [Instance]: boolean } = {}
	local function visit(instance: Instance)
		if done[instance] or instance:IsDescendantOf(folder) then
			return
		end
		done[instance] = true
		local parent = instance.Parent
		if not parent then
			return
		end
		if instance:IsA("BasePart") and parent.Name == "Props" and parent.Parent == map then
			task.spawn(dressMarker, instance, folder)
		elseif instance:IsA("BasePart") and parent.Name == "Boat" and canShow(instance.Name) then
			task.spawn(dressMarker, instance, parent) -- comes and goes with the boat
		elseif instance:IsA("StringValue") and instance.Name == "Model" and parent:IsA("BasePart") then
			task.defer(dressPart, parent, instance.Value) -- its other values may still be arriving
		elseif instance:IsA("BoolValue") and instance.Name == "Flicker" and parent:IsA("BasePart") then
			task.spawn(flicker, parent)
		end
	end
	for _, instance in map:GetDescendants() do
		visit(instance)
	end
	map.DescendantAdded:Connect(visit)
end

function ExpeditionMapModelsController:Start()
	-- The map is replaced on every restart: dress each new one.
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			task.spawn(onMap, child)
		end
	end)
	local current = workspace:FindFirstChild("Map")
	if current then
		task.spawn(onMap, current)
	end
end

return ExpeditionMapModelsController
