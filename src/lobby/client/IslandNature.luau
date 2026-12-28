--!strict
-- The island itself: trees, bushes, flowers, rocks, wreckage, lanterns and the colour of the grass.
-- Everything starts withered and comes to life bit by bit with every upgrade (this client only).
-- What stands where: Config/LobbyModels (nature, scatter, lanterns, ground).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local TINY = 0.05 -- part of its size at which something starts to grow

type Item = {
	stage: number, -- upgrades needed before it comes to life (0 = never changes)
	before: Model?,
	after: Model?,
	setLit: ((lit: boolean) -> ())?,
	litFrom: number, -- lanterns: upgrades needed before it burns
}

local IslandNature = {}

local folder = Instance.new("Folder")
folder.Name = "IslandNature"

local items: { Item } = {}
local ground: { BasePart } = {}
local bought: number? = nil
local rayParams = RaycastParams.new()

local function groundAt(x: number, z: number): number
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -200, 0), rayParams)
	return if hit then hit.Position.Y else 0
end

-- Grass and flowers grow on the grass only, not on the beach.
local function onGrass(x: number, z: number): boolean
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -200, 0), rayParams)
	return hit ~= nil and table.find(LobbyModels.ground.parts, hit.Instance.Name) ~= nil
end

-- Grows out of the ground or shrinks away.
local function grow(model: Model, up: boolean, delay: number)
	local time = LobbyModels.nature.growTime
	local info = if up
		then TweenInfo.new(time, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local origin = model.WorldPivot
	for _, part in model:GetChildren() do
		if part:IsA("MeshPart") then
			local size, cframe = part.Size, part.CFrame
			local small = CFrame.new(origin.Position:Lerp(cframe.Position, TINY)) * cframe.Rotation
			local goal = if up then { Size = size, CFrame = cframe } else { Size = size * TINY, CFrame = small }
			if up then
				part.Size = size * TINY
				part.CFrame = small
			end
			task.delay(delay, function()
				TweenService:Create(part, info, goal):Play()
			end)
		end
	end
	if not up then
		task.delay(delay + time, model.Destroy, model)
	end
end

local function show(item: Item, count: number, animated: boolean)
	local alive = item.stage > 0 and count >= item.stage
	local before, after = item.before, item.after
	local delay = math.random() * LobbyModels.nature.growSpread
	if alive and before then
		item.before = nil
		if animated then
			grow(before, false, delay)
		else
			before:Destroy()
		end
	end
	if alive and after and after.Parent == nil then
		after.Parent = folder
		if animated then
			grow(after, true, delay + (if before then LobbyModels.nature.growTime else 0))
		end
	end
	if item.setLit then
		item.setLit(count >= item.litFrom)
	end
end

local function colourGround(count: number, animated: boolean)
	local config = LobbyModels.ground
	local color = config.withered:Lerp(config.lush, math.clamp(count / #Upgrades.list, 0, 1))
	for _, part in ground do
		if animated then
			TweenService:Create(part, TweenInfo.new(config.fadeTime), { Color = color }):Play()
		else
			part.Color = color
		end
	end
end

local function add(item: Item)
	table.insert(items, item)
	if item.before then
		item.before.Parent = folder
	end
	show(item, bought or 0, false)
end

local function place(modelId: string?, origin: CFrame, scale: number, texture: string?): Model?
	return if modelId then LobbyModelBuilder.place(modelId, origin, texture or LobbyModels.islandTexture, scale) else nil
end

-- An invisible block, so you cannot walk through a tree or a rock.
local function addSolid(modelId: string, origin: CFrame, scale: number)
	local size = LobbyModels.nature.solid[modelId]
	if not size then
		return
	end
	local block = Instance.new("Part")
	block.Name = "Solid"
	block.Anchored = true
	block.Transparency = 1
	block.CanQuery = false
	block.Size = size * scale
	block.CFrame = origin * CFrame.new(0, size.Y * scale / 2, 0)
	block.Parent = folder
end

local function hide(block: Instance?)
	if block and block:IsA("BasePart") then
		block.LocalTransparencyModifier = 1
		block.CastShadow = false
	end
end

-- `island` is only needed for items that replace blocks.
local function buildItem(config: LobbyModels.NatureItem, island: Instance?)
	local scale = config.scale or 1
	-- Plants stand a little in the ground; what has a height of its own stays there.
	local y = config.y or groundAt(config.x, config.z) - LobbyModels.nature.sink * scale
	local origin = CFrame.new(config.x, y, config.z) * CFrame.Angles(0, math.rad(config.turn or 0), 0)
	local before = place(config.before, origin, scale, config.texture)
	local after = place(config.after, origin, scale, config.texture)
	if config.blocks and island then
		for _, name in config.blocks do
			hide(island:FindFirstChild(name)) -- the block stays for collisions
		end
	else
		local modelId = config.after or config.before
		if modelId then
			addSolid(modelId, origin, scale)
		end
	end
	add({ stage = config.stage or 0, before = before, after = after, litFrom = 0 })
end

local function isClear(x: number, z: number): boolean
	for _, area in LobbyModels.scatter.keepClear do
		if x > area.Min.X and x < area.Max.X and z > area.Min.Y and z < area.Max.Y then
			return false
		end
	end
	for _, area in LobbyModels.scatter.keepClearRound do
		if (x - area.x) ^ 2 + (z - area.z) ^ 2 < area.radius ^ 2 then
			return false
		end
	end
	return true
end

-- Grass and flowers all over the island, at the same places for everyone.
local function scatter()
	local config = LobbyModels.scatter
	local random = Random.new(config.seed)
	for _, kind in config.kinds do
		for n = 1, kind.count do
			local x, z = 0, 0
			repeat
				x, z = random:NextNumber(-config.reach, config.reach), random:NextNumber(-config.reach, config.reach)
			until isClear(x, z) and onGrass(x, z)
			buildItem({
				before = kind.before,
				after = kind.after[(n - 1) % #kind.after + 1],
				x = x,
				z = z,
				turn = random:NextInteger(0, 3) * 90 + random:NextNumber(-20, 20),
				scale = random:NextNumber(0.85, 1.25),
				stage = math.max(1, math.ceil(n / kind.count * #Upgrades.list)), -- some with every upgrade
			})
		end
	end
end

local function buildLantern(index: number, lantern: Instance)
	local config = LobbyModels.lanterns
	local post = lantern:WaitForChild("Post") :: BasePart
	local glow = lantern:WaitForChild("LanternGlow") :: BasePart
	local light = glow:FindFirstChildOfClass("PointLight")
	local stage = config.stages[index]
	local base = CFrame.new(glow.Position.X, groundAt(glow.Position.X, glow.Position.Z), glow.Position.Z)
	local random = Random.new(index)
	local lean = CFrame.Angles(math.rad(random:NextNumber(-config.lean, config.lean)), 0, math.rad(random:NextNumber(-config.lean, config.lean)))
	local before = place("LanternOld", base * CFrame.new(0, -0.2, 0) * lean, 1) :: Model
	local after = place("LanternNew", base, 1) :: Model
	hide(post)
	hide(glow)
	local function setLit(lit: boolean)
		if light then
			light.Enabled = lit
			light.Brightness = config.brightness
		end
		for _, model in { before, after } do
			local glass = model:FindFirstChild("BodyGlow")
			if glass and glass:IsA("BasePart") then
				glass.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
				glass.Color = if lit then glow.Color:Lerp(Color3.new(), config.dim) else config.offColor
			end
		end
	end
	local burning = table.find(config.burning, index) ~= nil
	add({ stage = stage, before = before, after = after, setLit = setLit, litFrom = if burning then 0 else stage })
end

-- `count` upgrades are bought; what comes to life since the last call grows when `animated`.
function IslandNature.setBought(count: number, animated: boolean)
	bought = count
	for _, item in items do
		show(item, count, animated)
	end
	colourGround(count, animated)
end

function IslandNature.start()
	local lobby = workspace:WaitForChild("Lobby")
	local island = lobby:WaitForChild("Island")
	local lanterns = lobby:WaitForChild("Lanterns")
	island:WaitForChild("Ground")
	for _, part in island:GetDescendants() do
		if part:IsA("BasePart") and table.find(LobbyModels.ground.parts, part.Name) then
			table.insert(ground, part)
		end
	end
	colourGround(bought or 0, false)
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { island }
	folder.Parent = workspace

	local function try(what: string, build: () -> ())
		task.spawn(function()
			local ok, err = (pcall :: any)(build)
			if not ok then
				warn(`[IslandNature] {what}: {err}`)
			end
		end)
	end
	for _, config in LobbyModels.nature.items do
		try(config.before or config.after or "?", function()
			buildItem(config, island)
		end)
	end
	try("scatter", scatter)
	for index = 1, #LobbyModels.lanterns.stages do
		try(`lantern {index}`, function()
			buildLantern(index, lanterns:WaitForChild(`Lantern{index}`))
		end)
	end
end

return IslandNature
