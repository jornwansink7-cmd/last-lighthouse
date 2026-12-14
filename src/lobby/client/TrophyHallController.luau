--!strict
-- The Trofeeënhal (upgrade TrophyHall), only for players who restored it (like the rest of their
-- island, built locally):
--   * In front of the hall: one pedestal per boss of the game (Defense locations and story
--     bosses). A boss you helped defeat (attribute BossesDefeated) gets a small statue (its own
--     voxel model; a gold placeholder while it loads) and its name; the others stay an empty grey
--     pedestal with "???".
--   * On the hall's east wall: the kills ranking (ReplicatedStorage attribute KillsLeaderboard,
--     written by the server's LeaderboardService).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyPreview = require(script.Parent.EnemyPreview)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local player = Players.LocalPlayer

type Boss = { name: string, modelId: string? }
type Pedestal = {
	name: string,
	modelId: string?, -- nil: this boss has no voxel model
	top: Vector3, -- middle of the pedestal's top
	statue: Model,
	isReal: boolean, -- the voxel model was loaded (or tried) already
	label: TextLabel,
}

local CHECK_INTERVAL = 1 -- seconds between two looks at how far the player is from the hall

local TrophyHallController = {}

local display: Folder
local pedestals: { Pedestal } = {}
local rankingText: TextLabel
local hallPosition: Vector3
local isLoading = false

-- Every boss of the game, in order: Defense locations first, then the story bosses.
local function allBosses(): { Boss }
	local result: { Boss } = {}
	local known: { [string]: boolean } = {}
	local function add(name: string, bossId: string?)
		if not known[name] then
			known[name] = true
			table.insert(result, { name = name, modelId = if bossId then Bosses.list[bossId].model else nil })
		end
	end
	for _, location in DefenseLocations.list do
		add(location.bossName, location.bossId)
	end
	for _, stage in StoryStages.list do
		if stage.bossName then
			add(stage.bossName, stage.bossId)
		end
	end
	return result
end

local function hasHall(): boolean
	local bought = player:GetAttribute(PlayerAttr.UpgradesBought)
	local upgrade = Upgrades.byId[Lobby.trophyHallUpgradeId]
	local index = if upgrade then table.find(Upgrades.list, upgrade) else nil
	return typeof(bought) == "number" and index ~= nil and bought >= index
end

local function defeated(): { string }
	local text = player:GetAttribute(PlayerAttr.BossesDefeated)
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, text)
	return if ok and typeof(list) == "table" then list else {}
end

local function newPart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- The ground height under a point (the island is uneven), ignoring the display itself. With
-- streaming the island may not be loaded yet: then `fallback` (the bottom of the hall).
local function groundAt(position: Vector3, fallback: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { display }
	local result = workspace:Raycast(position + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	return if result then result.Position.Y else fallback
end

local function buildPedestal(boss: Boss, at: Vector3, floorY: number, height: number): Pedestal
	local size = Vector3.new(Lobby.pedestalSize.X, height, Lobby.pedestalSize.Y)
	local base = groundAt(at, floorY)
	local pedestal = newPart("Pedestal", size, CFrame.new(at.X, base + size.Y / 2, at.Z), Lobby.emptyPedestalColor, display)
	pedestal.Material = Enum.Material.Slate

	-- Placeholder statue: a body and a head, until the real one is loaded.
	local statue = Instance.new("Model")
	statue.Name = "Statue"
	local top = base + size.Y
	newPart("Body", Vector3.new(1.2, 2, 1.2), CFrame.new(at.X, top + 1, at.Z), Lobby.statueColor, statue)
	newPart("Head", Vector3.new(0.9, 0.9, 0.9), CFrame.new(at.X, top + 2.45, at.Z), Lobby.statueColor, statue)
	for _, part in statue:GetChildren() do
		(part :: Part).Material = Enum.Material.Metal
	end
	statue.Parent = display

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(160, 30)
	tag.StudsOffset = Vector3.new(0, height / 2 + Lobby.statueSize.Y + 0.5, 0)
	tag.MaxDistance = 40
	tag.Adornee = pedestal
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Theme.fonts.title
	label.TextSize = 16
	label.TextStrokeTransparency = 0.4
	label.Parent = tag
	tag.Parent = pedestal
	return {
		name = boss.name,
		modelId = boss.modelId,
		top = Vector3.new(at.X, top, at.Z),
		statue = statue,
		isReal = boss.modelId == nil,
		label = label,
	}
end

-- The boss itself as a small statue on its pedestal. Yields while the model loads.
local function makeStatue(pedestal: Pedestal): Model?
	local statue = EnemyPreview.voxelBody(pedestal.modelId :: string)
	if not statue then
		return nil
	end
	statue.Name = "Statue"
	for _, item in statue:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			if item.Material == Enum.Material.Neon and item.Name ~= "Eyes" then
				item.Material = Enum.Material.SmoothPlastic -- the glow would drown such a small statue
			end
		elseif item:IsA("Motor6D") then
			item:Destroy()
		end
	end
	local _, size = statue:GetBoundingBox()
	statue:ScaleTo(math.min(Lobby.statueSize.X / math.max(size.X, size.Z), Lobby.statueSize.Y / size.Y))
	local box, scaled = statue:GetBoundingBox()
	statue:PivotTo(CFrame.new(pedestal.top + Vector3.new(0, scaled.Y / 2, 0) - box.Position) * statue:GetPivot())
	return statue
end

local function buildBoard(body: BasePart)
	local size = Lobby.rankingBoardSize
	local east = body.Position + Vector3.new(body.Size.X / 2 + 0.15, 0, 0)
	local y = body.Position.Y - body.Size.Y / 2 + size.Y / 2 + 1.5
	local board = newPart(
		"RankingBoard",
		Vector3.new(0.3, size.Y, size.X),
		CFrame.new(east.X, y, east.Z),
		colors.panel,
		display
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Right
	gui.PixelsPerStud = 40
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.Parent = board
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.FontFace = Theme.fonts.title
	title.TextColor3 = colors.gold
	title.TextScaled = true
	title.Text = "Meeste vijanden verslagen"
	title.Size = UDim2.fromScale(1, 0.14)
	title.Position = UDim2.fromScale(0, 0.02)
	title.Parent = gui
	rankingText = Instance.new("TextLabel")
	rankingText.BackgroundTransparency = 1
	rankingText.FontFace = Theme.fonts.body
	rankingText.TextColor3 = colors.text
	rankingText.TextSize = 22
	rankingText.TextXAlignment = Enum.TextXAlignment.Left
	rankingText.TextYAlignment = Enum.TextYAlignment.Top
	rankingText.Position = UDim2.fromScale(0.06, 0.2)
	rankingText.Size = UDim2.fromScale(0.88, 0.78)
	rankingText.Parent = gui
end

local function refreshRanking()
	local text = ReplicatedStorage:GetAttribute(GameState.Attributes.KillsLeaderboard)
	local ok, entries = false, nil
	if typeof(text) == "string" and text ~= "" then
		ok, entries = pcall(HttpService.JSONDecode, HttpService, text)
	end
	if not ok or typeof(entries) ~= "table" then
		rankingText.Text = "Ranglijst niet beschikbaar"
		return
	end
	if #entries == 0 then
		rankingText.Text = "Nog niemand op de lijst"
		return
	end
	local lines = {}
	for rank, entry in entries do
		table.insert(lines, `{rank}.  {entry.name}  —  {entry.kills}`)
	end
	rankingText.Text = table.concat(lines, "\n")
end

local function refresh()
	display.Parent = if hasHall() then workspace else nil
	local done = defeated()
	local character = player.Character
	local isNear = character ~= nil and (character:GetPivot().Position - hallPosition).Magnitude < Lobby.statueDistance
	for _, pedestal in pedestals do
		local isDone = table.find(done, pedestal.name) ~= nil
		pedestal.statue.Parent = if isDone and isNear then display else nil
		pedestal.label.Text = if isDone then pedestal.name else "???"
		pedestal.label.TextColor3 = if isDone then colors.gold else colors.textMuted
	end
end

-- Loads the statues the player earned one by one, as soon as the player is near the hall.
local function loadStatues()
	if isLoading or not display.Parent then
		return
	end
	isLoading = true
	for _, pedestal in pedestals do
		if pedestal.statue.Parent and not pedestal.isReal then
			pedestal.isReal = true
			local statue = makeStatue(pedestal)
			if statue then
				pedestal.statue:Destroy()
				pedestal.statue = statue
				refresh()
			end
		end
	end
	isLoading = false
end

local function build(body: BasePart)
	hallPosition = body.Position
	display = Instance.new("Folder")
	display.Name = "TrophyDisplay"
	display.Parent = workspace -- parented while building, so the ground raycasts can skip it

	local bosses = allBosses()
	local rows = Lobby.trophyRowDistances
	local perRow = math.ceil(#bosses / #rows)
	local frontZ = body.Position.Z - body.Size.Z / 2 -- the hall's door side faces -Z
	for index, boss in bosses do
		local row = math.ceil(index / perRow)
		local column = (index - 1) % perRow
		local countInRow = math.min(perRow, #bosses - (row - 1) * perRow)
		local x = body.Position.X + Lobby.trophyOffset + (column - (countInRow - 1) / 2) * Lobby.trophySpacing
		local z = frontZ - rows[row]
		table.insert(pedestals, buildPedestal(boss, Vector3.new(x, body.Position.Y, z), body.Position.Y - body.Size.Y / 2, Lobby.trophyRowHeights[row]))
	end
	local light = Lobby.trophyLight
	local at = Vector3.new(body.Position.X + Lobby.trophyOffset, body.Position.Y - body.Size.Y / 2 + light.height, frontZ - light.distance)
	local holder = newPart("Light", Vector3.one, CFrame.new(at), light.color, display)
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanQuery = false
	local lamp = Instance.new("PointLight")
	lamp.Color = light.color
	lamp.Brightness = light.brightness
	lamp.Range = light.range
	lamp.Parent = holder
	buildBoard(body)
end

function TrophyHallController:Start()
	task.spawn(function()
		local hall = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Lobby.trophyHallUpgradeId)
		local body = hall:WaitForChild("Restored"):WaitForChild("Body", 10)
		if not body or not body:IsA("BasePart") then
			warn("[TrophyHallController] Lobby.Upgrades.TrophyHall.Restored.Body is missing")
			return
		end
		build(body)
		refresh()
		refreshRanking()
		player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refresh)
		player:GetAttributeChangedSignal(PlayerAttr.BossesDefeated):Connect(refresh)
		ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.KillsLeaderboard):Connect(refreshRanking)
		while true do
			refresh()
			loadStatues()
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return TrophyHallController
