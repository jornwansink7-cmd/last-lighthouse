--!strict
-- The Trofeeënhal (upgrade TrophyHall), only for players who restored it (like the rest of their
-- island, built locally):
--   * In front of the hall: one pedestal per boss of the game (Defense locations and story
--     bosses). A boss you helped defeat (attribute BossesDefeated) gets a gold placeholder statue
--     and its name; the others stay an empty grey pedestal with "???".
--   * On the hall's east wall: the kills ranking (ReplicatedStorage attribute KillsLeaderboard,
--     written by the server's LeaderboardService).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local GameState = require(ReplicatedStorage.Shared.GameState)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local player = Players.LocalPlayer

type Pedestal = { name: string, statue: Model, label: TextLabel }

local TrophyHallController = {}

local display: Folder
local pedestals: { Pedestal } = {}
local rankingText: TextLabel

-- Every boss of the game, in order: Defense locations first, then the story bosses.
local function allBosses(): { string }
	local result = {}
	for _, location in DefenseLocations.list do
		if not table.find(result, location.bossName) then
			table.insert(result, location.bossName)
		end
	end
	for _, stage in StoryStages.list do
		if stage.bossName and not table.find(result, stage.bossName) then
			table.insert(result, stage.bossName)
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

local function buildPedestal(name: string, at: Vector3, floorY: number): Pedestal
	local size = Lobby.pedestalSize
	local base = groundAt(at, floorY)
	local pedestal = newPart("Pedestal", size, CFrame.new(at.X, base + size.Y / 2, at.Z), Lobby.emptyPedestalColor, display)
	pedestal.Material = Enum.Material.Slate

	-- Placeholder statue: a body and a head (replace later with a model per boss).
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
	tag.StudsOffset = Vector3.new(0, 3.6, 0)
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
	return { name = name, statue = statue, label = label }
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
	for _, pedestal in pedestals do
		local isDone = table.find(done, pedestal.name) ~= nil
		pedestal.statue.Parent = if isDone then display else nil
		pedestal.label.Text = if isDone then pedestal.name else "???"
		pedestal.label.TextColor3 = if isDone then colors.gold else colors.textMuted
	end
end

local function build(body: BasePart)
	display = Instance.new("Folder")
	display.Name = "TrophyDisplay"
	display.Parent = workspace -- parented while building, so the ground raycasts can skip it

	local names = allBosses()
	local rows = Lobby.trophyRowDistances
	local perRow = math.ceil(#names / #rows)
	local frontZ = body.Position.Z - body.Size.Z / 2 -- the hall's door side faces -Z
	for index, name in names do
		local row = math.ceil(index / perRow)
		local column = (index - 1) % perRow
		local countInRow = math.min(perRow, #names - (row - 1) * perRow)
		local x = body.Position.X + (column - (countInRow - 1) / 2) * Lobby.trophySpacing
		local z = frontZ - rows[row]
		table.insert(pedestals, buildPedestal(name, Vector3.new(x, body.Position.Y, z), body.Position.Y - body.Size.Y / 2))
	end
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
	end)
end

return TrophyHallController
