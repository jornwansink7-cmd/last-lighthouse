--!strict
-- The Trofeeënhal (upgrade TrophyHall), only for players who restored it (like the rest of their
-- island, built locally):
--   * Inside the hall: one plinth per boss of the game (Defense locations and story bosses; the
--     plinths are part of the hall's model, places in Lobby.trophyPlinths). A boss you helped
--     defeat (attribute BossesDefeated) gets a small statue (its own voxel model; a gold placeholder
--     while it loads) and its name; the other plinths stay empty with "???".
--   * On the hall's back wall: the kills ranking (ReplicatedStorage attribute KillsLeaderboard,
--     written by the server's LeaderboardService), and next to it the endless mode of Defense, one
--     location after another (attribute EndlessRanking).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Endless = require(ReplicatedStorage.Shared.Config.Endless)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local EndlessUtil = require(ReplicatedStorage.Shared.EndlessUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyPreview = require(script.Parent.EnemyPreview)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local player = Players.LocalPlayer

type Boss = { name: string, modelId: string? }
type Pedestal = {
	name: string,
	modelId: string?, -- nil: this boss has no voxel model
	top: CFrame, -- middle of the plinth's top, turned the way the statue looks
	statue: Model,
	isReal: boolean, -- the voxel model was loaded (or tried) already
	label: TextLabel,
}

local CHECK_INTERVAL = 1 -- seconds between two looks at how far the player is from the hall

local TrophyHallController = {}

local display: Folder
local pedestals: { Pedestal } = {}
local rankingText: TextLabel
local endlessTitle: TextLabel
local endlessText: TextLabel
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

local function buildPedestal(boss: Boss, top: CFrame): Pedestal
	-- Placeholder statue: a body and a head, until the real one is loaded.
	local statue = Instance.new("Model")
	statue.Name = "Statue"
	newPart("Body", Vector3.new(1.2, 2, 1.2), top * CFrame.new(0, 1, 0), Lobby.statueColor, statue)
	newPart("Head", Vector3.new(0.9, 0.9, 0.9), top * CFrame.new(0, 2.45, 0), Lobby.statueColor, statue)
	for _, part in statue:GetChildren() do
		(part :: Part).Material = Enum.Material.Metal
	end
	statue.Parent = display
	-- The name hangs on an invisible point above the plinth.
	local point = newPart("NamePoint", Vector3.one * 0.2, top, Lobby.statueColor, display)
	point.Transparency = 1
	point.CanCollide = false
	point.CanQuery = false
	point.CanTouch = false
	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(160, 30)
	tag.StudsOffset = Vector3.new(0, Lobby.statueSize.Y + 0.5, 0)
	tag.MaxDistance = 30
	tag.Adornee = point
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Theme.post.fonts.typed
	label.TextSize = 16
	label.TextStrokeTransparency = 0.4
	label.Parent = tag
	tag.Parent = point
	return {
		name = boss.name,
		modelId = boss.modelId,
		top = top,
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
	-- Turn it first (around its own middle), then put the bottom of its box on the plinth.
	statue:PivotTo(pedestal.top.Rotation * CFrame.new(-box.Position) * statue:GetPivot())
	box, scaled = statue:GetBoundingBox()
	statue:PivotTo(CFrame.new(pedestal.top.Position + Vector3.new(0, scaled.Y / 2, 0) - box.Position) * statue:GetPivot())
	return statue
end

-- A ranking on paper on the back wall. Returns its title and its text.
local function buildBoard(origin: CFrame, name: string, spec: { at: Vector3, size: Vector2 }): (TextLabel, TextLabel)
	local board = newPart(
		name,
		Vector3.new(spec.size.X, spec.size.Y, 0.1),
		origin * CFrame.new(spec.at + Vector3.new(0, 0, 0.05)),
		colors.paper,
		display
	)
	board.CanCollide = false
	board.CanQuery = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 50
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.Parent = board
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.FontFace = Theme.post.fonts.typed
	title.TextColor3 = colors.red
	title.TextScaled = true
	title.Size = UDim2.fromScale(1, 0.14)
	title.Position = UDim2.fromScale(0, 0.02)
	title.Parent = gui
	local list = Instance.new("TextLabel")
	list.BackgroundTransparency = 1
	list.FontFace = Theme.post.fonts.body
	list.TextColor3 = colors.ink
	list.TextScaled = true
	list.TextXAlignment = Enum.TextXAlignment.Left
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Position = UDim2.fromScale(0.06, 0.2)
	list.Size = UDim2.fromScale(0.88, 0.78)
	list.Parent = gui
	-- A short list keeps the size of a full one.
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = list
	return title, list
end

-- The endless ranking of the location whose turn it is.
local function refreshEndless()
	local locations = DefenseLocations.list
	local location = locations[math.floor(os.clock() / Endless.boardTime) % #locations + 1]
	endlessTitle.Text = `Eindeloos: {location.displayName}`
	local text = ReplicatedStorage:GetAttribute(GameState.Attributes.EndlessRanking)
	local entries = EndlessUtil.decodeRanking(text)[location.id]
	if not entries then
		endlessText.Text = "Ranglijst niet beschikbaar"
		return
	end
	local lines = {}
	for rank, entry in entries do
		table.insert(lines, `{rank}.  {entry.name}  —  wave {entry.wave}`)
	end
	endlessText.Text = if #lines > 0 then table.concat(lines, "\n") else "Nog niemand op de lijst"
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
		pedestal.label.TextColor3 = if isDone then colors.note else colors.creamMuted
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

local function build()
	local origin = LobbyModels.frame(LobbyModels.spots[Lobby.trophyHallUpgradeId])
	hallPosition = origin.Position
	display = Instance.new("Folder")
	display.Name = "TrophyDisplay"
	for index, boss in allBosses() do
		local plinth = Lobby.trophyPlinths[index]
		if not plinth then
			warn(`[TrophyHallController] no plinth for boss {boss.name}: add one to Lobby.trophyPlinths`)
			continue
		end
		local top = origin * CFrame.new(plinth.at) * CFrame.Angles(0, math.rad(plinth.turn), 0)
		table.insert(pedestals, buildPedestal(boss, top))
	end
	local title
	title, rankingText = buildBoard(origin, "RankingBoard", Lobby.rankingBoard)
	title.Text = "Meeste vijanden verslagen"
	endlessTitle, endlessText = buildBoard(origin, "EndlessBoard", Lobby.endlessBoard)
end

function TrophyHallController:Start()
	task.spawn(function()
		build()
		refresh()
		refreshRanking()
		player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refresh)
		player:GetAttributeChangedSignal(PlayerAttr.BossesDefeated):Connect(refresh)
		ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.KillsLeaderboard):Connect(refreshRanking)
		while true do
			refresh()
			refreshEndless()
			loadStatues()
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return TrophyHallController
