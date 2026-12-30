--!strict
-- The finds corner on the square (this client only): the shelter (worn until the upgrade
-- Finds.restoredBy), the finds of the stages you have cleared in the cabinet (the others as dark
-- shapes) and the chart: cleared islands with a flag for the hardest difficulty, the next one without,
-- mist over the rest, and the route so far. New finds appear one by one when you come close; until you
-- open the menu there is a "!" above the corner. With all 15 the lamp on the cabinet burns.
-- The solid blocks and the prompt come from the server (FindsService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FindModels = require(script.Parent.FindModels)
local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes
local config = LobbyModels.findsCorner
local cabinet, chart = Finds.cabinet, Finds.chart

local CHECK_INTERVAL = 0.5 -- seconds between two looks at the distance

local player = Players.LocalPlayer
local home = CFrame.new(config.position) * CFrame.Angles(0, math.rad(config.turn), 0)

local FindsCornerController = {}

local folder: Folder
local findsFolder: Folder
local chartFolder: Folder
local shelter: Model? = nil
local shelterId: string? = nil
local light: PointLight
local lampLight: PointLight
local mark: BillboardGui
local inside = false -- the finds and islands are loaded (or loading)
local shownFinds: { [number]: { model: Model, found: boolean } } = {}
local revealed = 0 -- finds that are shown as found
local revealing = false
local chartKey = ""

local function getNumber(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function cleared(): number
	return math.min(getNumber(PlayerAttr.StoryStageCleared), #Finds.list)
end

local function compartment(stage: number): CFrame
	local column, row = (stage - 1) % cabinet.columns, (stage - 1) // cabinet.columns
	return home * CFrame.new(cabinet.first + Vector3.new(cabinet.step.X * column, cabinet.step.Y * row, 0))
end

-- Place 0 is your own island; odd rows run back.
local function islandPlace(stage: number): (Vector3, number)
	local row = stage // chart.columns
	local column = stage % chart.columns
	if row % 2 == 1 then
		column = chart.columns - 1 - column
	end
	return chart.first + Vector3.new(chart.step.X * column, chart.step.Y * row, 0), row
end

local function anchor(name: string, at: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = home * CFrame.new(at)
	part.Parent = folder
	return part
end

local function pointLight(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local new = Instance.new("PointLight")
	new.Color = color
	new.Range = range
	new.Brightness = brightness
	new.Parent = parent
	return new
end

local function refreshLamp()
	local full = revealed >= #Finds.list
	lampLight.Enabled = full
	local lamp = shelter and shelter:FindFirstChild("LampGlow")
	if lamp and lamp:IsA("BasePart") then
		lamp.Material = if full then Enum.Material.Neon else Enum.Material.SmoothPlastic
		lamp.Color = if full then Finds.lamp.color else Finds.lampOff
	end
end

local function refreshShelter()
	local neededUpgrade = table.find(Upgrades.list, Upgrades.byId[Finds.restoredBy]) or math.huge
	local restored = getNumber(PlayerAttr.UpgradesBought) >= neededUpgrade
	light.Brightness = if restored then config.light.brightness else config.light.oldBrightness
	local id = if restored then config.model else config.old
	if shelterId == id then
		return
	end
	shelterId = id
	local new = FindModels.place(id, home)
	if shelterId ~= id or not new then
		return -- changed while loading, or no model: then only the finds and the islands show
	end
	if shelter then
		shelter:Destroy()
	end
	new.Name = id
	new.Parent = folder
	shelter = new
	refreshLamp()
end

local function showFind(stage: number, found: boolean): Model?
	local before = shownFinds[stage]
	if before and before.found == found then
		return before.model
	end
	local model = FindModels.find(stage, compartment(stage), cabinet.scale, found)
	if not model then
		return nil
	end
	if before then
		before.model:Destroy()
	end
	model.Parent = findsFolder
	shownFinds[stage] = { model = model, found = found }
	return model
end

-- One new find grows in its compartment.
local function appear(stage: number)
	local model = showFind(stage, true)
	if not model then
		return
	end
	SoundPlayer.play("FindAppear", { position = compartment(stage).Position })
	local start = os.clock()
	while true do
		local t = math.min(1, (os.clock() - start) / Finds.revealTime)
		model:ScaleTo(math.max(0.05, 1 + 0.25 * math.sin(t * math.pi) - (1 - t) ^ 2))
		model:PivotTo(compartment(stage))
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

local function reveal()
	if revealing then
		return
	end
	revealing = true
	while revealed < cleared() do
		appear(revealed + 1)
		revealed += 1
		refreshLamp()
		task.wait(Finds.revealGap)
	end
	revealing = false
end

local function dot(at: Vector3)
	local part = Instance.new("Part")
	part.Name = "Route"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = chart.dotColor
	part.Size = Vector3.one * chart.dotSize
	part.CFrame = home * CFrame.new(at)
	part.Parent = chartFolder
end

-- Dots from your island to `last`, under the islands and round the outside to the next row.
local function drawRoute(last: number)
	local points: { Vector3 } = {}
	for stage = 0, last do
		local at, row = islandPlace(stage)
		at -= Vector3.new(0, chart.dotDrop, 0)
		if stage > 0 and stage % chart.columns == 0 then
			local side = if row % 2 == 1 then -chart.turnOut else chart.turnOut
			table.insert(points, points[#points] + Vector3.new(side, 0, 0))
			table.insert(points, at + Vector3.new(side, 0, 0))
		end
		table.insert(points, at)
	end
	for n = 2, #points do
		local from, to = points[n - 1], points[n]
		local steps = math.max(1, math.round((to - from).Magnitude / chart.dotGap))
		for step = 1, steps do
			dot(from:Lerp(to, step / steps))
		end
	end
end

local function refreshChart()
	local done = cleared()
	local modes = StoryProgress.decodeModes(player:GetAttribute(PlayerAttr.StoryModes))
	local levels: { string } = {}
	for stage = 1, #Finds.list do
		table.insert(levels, tostring(StoryProgress.clearedLevel(done, modes, stage)))
	end
	local key = table.concat(levels)
	if key == chartKey then
		return
	end
	chartKey = key
	chartFolder:ClearAllChildren()
	drawRoute(math.min(done + 1, #Finds.list))
	local first = 0 -- your own island
	for stage = first, #Finds.list do
		local origin = home * CFrame.new((islandPlace(stage)))
		local id = if stage == 0 then "IsleHome" elseif stage <= done + 1 then `Isle{stage}` else "IsleMist"
		local flagId = if stage > 0 then chart.flags[StoryProgress.clearedLevel(done, modes, stage)] else nil
		local island = FindModels.place(id, origin, chart.scale)
		local flag = if flagId then FindModels.place(flagId, origin * CFrame.new(chart.flag), chart.flagScale) else nil
		if chartKey ~= key then
			return -- changed while loading
		end
		if island then
			island.Parent = chartFolder
		end
		if flag then
			flag.Parent = chartFolder
		end
	end
end

local function refreshInside()
	if not inside then
		return
	end
	task.spawn(refreshChart)
	for stage = 1, #Finds.list do
		if stage > revealed then
			showFind(stage, false)
		else
			showFind(stage, true)
		end
	end
	refreshLamp()
end

local function refreshMark()
	mark.Enabled = cleared() > getNumber(PlayerAttr.FindsSeen)
end

function FindsCornerController:Start()
	folder = Instance.new("Folder")
	folder.Name = "FindsCorner"
	folder.Parent = workspace
	findsFolder = Instance.new("Folder")
	findsFolder.Name = "Finds"
	findsFolder.Parent = folder
	chartFolder = Instance.new("Folder")
	chartFolder.Name = "Chart"
	chartFolder.Parent = folder

	light = pointLight(anchor("Light", config.light.at), config.light.color, config.light.range, config.light.oldBrightness)
	lampLight = pointLight(anchor("CabinetLight", Finds.lamp.at), Finds.lamp.color, Finds.lamp.range, Finds.lamp.brightness)
	lampLight.Enabled = false

	mark = Instance.new("BillboardGui")
	mark.Name = "NewMark"
	mark.Size = UDim2.fromScale(1.6, 2.2)
	mark.MaxDistance = 120
	mark.Enabled = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Theme.post.fonts.typed
	label.TextScaled = true
	label.TextColor3 = Theme.post.colors.note
	label.TextStrokeTransparency = 0.2
	label.Text = "!"
	label.Parent = mark
	mark.Parent = anchor("Mark", Vector3.new(0, config.markHeight, 0))

	for _, attribute in { PlayerAttr.StoryStageCleared, PlayerAttr.FindsSeen } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshMark)
	end
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refreshShelter)
	player:GetAttributeChangedSignal(PlayerAttr.StoryModes):Connect(function()
		if inside then
			refreshChart()
		end
	end)
	player:GetAttributeChangedSignal(PlayerAttr.StoryStageCleared):Connect(refreshInside)
	refreshMark()
	task.spawn(refreshShelter)

	task.spawn(function()
		while player:GetAttribute(PlayerAttr.FindsSeen) == nil do
			task.wait(CHECK_INTERVAL) -- the saved data is still loading
		end
		revealed = math.min(getNumber(PlayerAttr.FindsSeen), cleared())
		while true do
			local eye = workspace.CurrentCamera.CFrame.Position
			if not inside and (eye - home.Position).Magnitude < Finds.loadDistance then
				inside = true
				refreshInside()
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if inside and revealed < cleared() and root and root:IsA("BasePart") and (root.Position - home.Position).Magnitude < Finds.revealDistance then
				reveal()
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return FindsCornerController
