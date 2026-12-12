--!strict
-- The menu at a boat: a sea chart on a wooden board. Used by LocationMenuController (10 lighthouses)
-- and StoryMenuController (15 islands); those fill it, this module only draws.
--   Page: name, special rule, three stat boxes and status on the left, a 3D view of the boss (or an
--   enemy) in the middle, a list with rewards on the right.
--   Sea: a route of diamonds, one per destination (cleared = gold, chosen = burning, locked = dark).
--   Wood at the bottom: party slots, room for choice buttons, and "Vertrekken".
-- Opening, closing (also by walking away) and ending the party are handled here too.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local EnemyShapes = require(ReplicatedStorage.Shared.EnemyShapes)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.colors
local INK = colors.parchmentText

-- All positions are pixels inside Lobby.locationMenuSize (the menu shrinks as a whole).
local EDGE = 14
local PAGE = Vector2.new(1152, 582)
local LAND_HEIGHT = 370 -- the parchment above the sea
local LEFT_X, LEFT_WIDTH = 32, 400
local VIEW_X, VIEW_SIZE = 462, Vector2.new(300, 316)
local PLATE_HEIGHT = 62
local RIGHT_X, RIGHT_WIDTH = 796, 324
local LIST_ROWS = 6
local GRID = 96
local ROUTE_LEFT, ROUTE_RIGHT = 70, 1086 -- x of the first and the last diamond
local ROUTE_Y = 470
local ROUTE_WAVE = { 0, 50, -15, 45, -8, 50, -14, 46, -12, 42 } -- y offset per diamond, repeating
local BIG_SIZE, SMALL_SIZE = 64, 44 -- sides of the chosen and the other diamonds
local DASH, DASH_GAP = 10, 9
local PREVIEW_SWAY = 0.45 -- radians the view turns left and right
local PREVIEW_SPEED = 0.7
local PREVIEW_FOV = 35

local player = Players.LocalPlayer

export type ListRow = { text: string, value: string, color: Color3, muted: boolean? }
export type PointState = { open: boolean, selected: boolean, cleared: boolean }

type Point = { diamond: Frame, gradient: UIGradient, border: UIStroke, glow: Frame, number: TextLabel, cleared: TextLabel }
type Segment = { solid: Frame, dashes: Frame }

export type ChartMenu = {
	board: Frame,
	header: TextLabel,
	title: TextLabel,
	rule: TextLabel,
	stats: { { value: TextLabel, caption: TextLabel } },
	enemies: TextLabel,
	status: TextLabel,
	viewName: TextLabel,
	viewNote: TextLabel,
	listTitle: TextLabel,
	listNote: TextLabel,
	start: TextButton,
	startNote: TextLabel,
	bottomY: number,
	bottomHeight: number,
	setPoint: (index: number, state: PointState) -> (),
	setList: (rows: { ListRow }) -> (),
	setStartEnabled: (enabled: boolean) -> (),
	setPreview: (roleId: string, bossId: string?) -> (),
	open: () -> (),
}

local ChartMenu = {}

ChartMenu.EDGE = EDGE

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function routePoint(index: number, count: number): Vector2
	local alpha = if count > 1 then (index - 1) / (count - 1) else 0.5
	local wave = ROUTE_WAVE[(index - 1) % #ROUTE_WAVE + 1]
	return Vector2.new(ROUTE_LEFT + (ROUTE_RIGHT - ROUTE_LEFT) * alpha, ROUTE_Y + wave)
end

-- A line between two diamonds: solid where you can sail, dashes where it is still closed.
local function newSegment(page: Frame, from: Vector2, to: Vector2): Segment
	local delta = to - from
	local length = delta.Magnitude
	local middle = (from + to) / 2
	local function line(name: string, thickness: number): Frame
		local frame = UiKit.frame(page, name, INK, UDim2.fromOffset(middle.X, middle.Y), UDim2.fromOffset(length, thickness))
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		return frame
	end
	local solid = line("Route", 5)
	local dashes = line("ClosedRoute", 3)
	dashes.BackgroundTransparency = 1
	for x = 0, length - DASH, DASH + DASH_GAP do
		UiKit.frame(dashes, "Dash", INK, UDim2.fromOffset(x, 0), UDim2.new(0, DASH, 1, 0)).BackgroundTransparency = 0.45
	end
	return { solid = solid, dashes = dashes }
end

local function newPoint(page: Frame, index: number, position: Vector2, onClick: () -> ()): Point
	-- An invisible button over the diamond so the rotated frame keeps a square click area.
	local hitBox = Instance.new("TextButton")
	hitBox.Name = `Point{index}`
	hitBox.Text = ""
	hitBox.BackgroundTransparency = 1
	hitBox.AnchorPoint = Vector2.new(0.5, 0.5)
	hitBox.Position = UDim2.fromOffset(position.X, position.Y)
	hitBox.Size = UDim2.fromOffset(BIG_SIZE, BIG_SIZE)
	hitBox.ZIndex = 4
	hitBox.Parent = page

	local function diamond(name: string, size: number, zIndex: number): Frame
		local frame = UiKit.frame(hitBox, name, colors.gold, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size))
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Rotation = 45
		frame.ZIndex = zIndex
		return frame
	end
	local glow = diamond("Glow", BIG_SIZE + 18, 1)
	glow.BackgroundColor3 = colors.waveLight
	glow.BackgroundTransparency = 0.55
	local body = diamond("Diamond", SMALL_SIZE, 2)
	local border = UiKit.border(body, INK, 3)
	local gradient = UiKit.gradient(body, colors.gold, colors.gold, 45)

	local number = UiKit.label(hitBox, "Number", tostring(index), Theme.fonts.title, 22, colors.buttonText)
	number.TextXAlignment = Enum.TextXAlignment.Center
	number.Size = UDim2.fromScale(1, 1)
	number.ZIndex = 3
	local cleared = UiKit.label(hitBox, "Cleared", "Gehaald", Theme.fonts.body, 16, INK)
	cleared.TextXAlignment = Enum.TextXAlignment.Center
	cleared.AnchorPoint = Vector2.new(0.5, 0)
	cleared.Position = UDim2.new(0.5, 0, 0.5, SMALL_SIZE * 0.72)
	cleared.Size = UDim2.fromOffset(80, 20)

	hitBox.Activated:Connect(onClick)
	return { diamond = body, gradient = gradient, border = border, glow = glow, number = number, cleared = cleared }
end

-- The dark window with the 3D model. Returns the window and the function that swaps the model.
local function newPreview(page: Frame, gui: ScreenGui): (Frame, (string, string?) -> ())
	local window = UiKit.frame(page, "View", colors.panel, UDim2.fromOffset(VIEW_X, 24), UDim2.fromOffset(VIEW_SIZE.X, VIEW_SIZE.Y))
	UiKit.gradient(window, colors.panel, colors.sea)
	UiKit.border(window, colors.gold, 3)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Model"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.new(1, 0, 1, -PLATE_HEIGHT)
	viewport.Ambient = Color3.fromRGB(150, 150, 165)
	viewport.LightColor = Color3.fromRGB(255, 236, 200)
	viewport.LightDirection = Vector3.new(-0.6, -0.8, 1)
	viewport.Parent = window
	local camera = Instance.new("Camera")
	camera.FieldOfView = PREVIEW_FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local shown = ""
	local centre, distance = Vector3.zero, 10
	RunService.RenderStepped:Connect(function()
		if gui.Enabled then
			local angle = math.sin(os.clock() * PREVIEW_SPEED) * PREVIEW_SWAY
			-- Bodies face -Z, so the camera stands there.
			local direction = Vector3.new(math.sin(angle), 0.12, -math.cos(angle)).Unit
			camera.CFrame = CFrame.lookAt(centre + direction * distance, centre)
		end
	end)

	local function setPreview(roleId: string, bossId: string?)
		local key = `{roleId}/{bossId or ""}`
		if key == shown then
			return
		end
		shown = key
		local old = viewport:FindFirstChildOfClass("Model")
		if old then
			old:Destroy()
		end
		local model = EnemyShapes.build(roleId, bossId)
		local boxCFrame, boxSize = model:GetBoundingBox()
		centre = boxCFrame.Position
		-- Far enough for the whole body, also while the view turns.
		local aspect = VIEW_SIZE.X / (VIEW_SIZE.Y - PLATE_HEIGHT)
		local needed = math.max(boxSize.Y, math.max(boxSize.X, boxSize.Z) * 1.1 / aspect)
		distance = needed / 2 / math.tan(math.rad(PREVIEW_FOV / 2)) * 1.12 + boxSize.Z / 2
		model.Parent = viewport
	end
	return window, setPreview
end

-- Builds the whole menu. `onSelect` is called with the number of the clicked diamond.
function ChartMenu.create(menuName: string, count: number, onSelect: (number) -> ()): ChartMenu
	local gui = Instance.new("ScreenGui")
	gui.Name = menuName
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local board = UiKit.menuBoard(gui, Lobby.locationMenuSize)
	UiKit.closeButton(board, function()
		MenuStack.close(menuName)
	end)

	local page = UiKit.frame(board, "Chart", colors.parchment, UDim2.fromOffset(EDGE, EDGE), UDim2.fromOffset(PAGE.X, PAGE.Y))
	UiKit.gradient(page, colors.parchment, colors.parchmentDark)
	UiKit.border(page, colors.goldDark, 2)

	-- The sea with the thin lines of a chart.
	local seaHeight = PAGE.Y - LAND_HEIGHT
	UiKit.frame(page, "Sea", colors.sea, UDim2.fromOffset(0, LAND_HEIGHT), UDim2.fromOffset(PAGE.X, seaHeight)).BackgroundTransparency = 0.7
	UiKit.frame(page, "Coast", INK, UDim2.fromOffset(0, LAND_HEIGHT), UDim2.fromOffset(PAGE.X, 2)).BackgroundTransparency = 0.6
	for x = GRID, PAGE.X - 1, GRID do
		UiKit.frame(page, "Grid", INK, UDim2.fromOffset(x, LAND_HEIGHT), UDim2.fromOffset(1, seaHeight)).BackgroundTransparency = 0.88
	end
	for y = LAND_HEIGHT + GRID / 2, PAGE.Y - 1, GRID / 2 do
		UiKit.frame(page, "Grid", INK, UDim2.fromOffset(0, y), UDim2.fromOffset(PAGE.X, 1)).BackgroundTransparency = 0.88
	end

	local function text(name: string, font: Font, size: number, x: number, y: number, width: number, height: number): TextLabel
		local label = UiKit.label(page, name, "", font, size, INK)
		label.TextWrapped = true
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(width, height)
		return label
	end

	-- Left: the destination.
	local header = text("Header", Theme.fonts.body, 18, LEFT_X, 22, LEFT_WIDTH, 22)
	local title = text("Title", Theme.fonts.title, 44, LEFT_X, 44, LEFT_WIDTH, 52)
	UiKit.frame(page, "Divider", colors.goldDark, UDim2.fromOffset(LEFT_X, 102), UDim2.fromOffset(LEFT_WIDTH, 2))
	local rule = text("Rule", Theme.fonts.body, 21, LEFT_X, 112, LEFT_WIDTH, 78)
	local stats = {}
	for index = 1, 3 do
		local width = (LEFT_WIDTH - 24) / 3
		local value, caption = UiKit.statBox(
			page,
			`Stat{index}`,
			"",
			UDim2.fromOffset(LEFT_X + (index - 1) * (width + 12), 196),
			UDim2.fromOffset(width, 76)
		)
		stats[index] = { value = value, caption = caption }
	end
	local enemies = text("Enemies", Theme.fonts.body, 18, LEFT_X, 282, LEFT_WIDTH, 42)
	local status = text("Status", Theme.fonts.title, 22, LEFT_X, 330, LEFT_WIDTH, 28)

	-- Middle: the 3D view with its name plate.
	local window, setPreview = newPreview(page, gui)
	local plate = UiKit.frame(window, "Plate", colors.textStroke, UDim2.new(0, 0, 1, -PLATE_HEIGHT), UDim2.new(1, 0, 0, PLATE_HEIGHT))
	local viewName = UiKit.label(plate, "Name", "", Theme.fonts.title, 30, colors.text)
	viewName.TextXAlignment = Enum.TextXAlignment.Center
	viewName.Position = UDim2.fromOffset(0, 2)
	viewName.Size = UDim2.new(1, 0, 0, 34)
	local viewNote = UiKit.label(plate, "Note", "", Theme.fonts.body, 18, colors.textMuted)
	viewNote.TextXAlignment = Enum.TextXAlignment.Center
	viewNote.Position = UDim2.fromOffset(0, 34)
	viewNote.Size = UDim2.new(1, 0, 0, 22)

	-- Right: the list.
	local listTitle = text("ListTitle", Theme.fonts.title, 30, RIGHT_X, 22, RIGHT_WIDTH, 36)
	local listNote = text("ListNote", Theme.fonts.body, 18, RIGHT_X, 62, RIGHT_WIDTH, 24)
	local rows = {}
	for index = 1, LIST_ROWS do
		local row = UiKit.frame(page, `Row{index}`, colors.panel, UDim2.fromOffset(RIGHT_X, 96 + (index - 1) * 40), UDim2.fromOffset(RIGHT_WIDTH, 34))
		UiKit.border(row, colors.goldDark, 1)
		local stripe = UiKit.frame(row, "Stripe", colors.gold, UDim2.new(), UDim2.new(0, 6, 1, 0))
		local name = UiKit.label(row, "Name", "", Theme.fonts.body, 21, colors.text)
		name.Position = UDim2.fromOffset(18, 0)
		name.Size = UDim2.new(1, -30, 1, 0)
		local value = UiKit.label(row, "Value", "", Theme.fonts.title, 22, colors.text)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.Position = UDim2.fromOffset(18, 0)
		value.Size = UDim2.new(1, -30, 1, 0)
		rows[index] = { row = row, stripe = stripe, name = name, value = value }
	end

	-- The route.
	local segments: { Segment } = {}
	for index = 1, count - 1 do
		segments[index] = newSegment(page, routePoint(index, count), routePoint(index + 1, count))
	end
	local points: { Point } = {}
	for index = 1, count do
		points[index] = newPoint(page, index, routePoint(index, count), function()
			onSelect(index)
		end)
	end

	-- Bottom right: "Vertrekken".
	local bottomY = EDGE + PAGE.Y + 16
	local bottomHeight = Lobby.locationMenuSize.Y - bottomY - EDGE - 2
	local start = Instance.new("TextButton")
	start.Name = "Start"
	start.Text = ""
	start.BackgroundColor3 = colors.button
	start.AnchorPoint = Vector2.new(1, 0)
	start.Position = UDim2.new(1, -EDGE, 0, bottomY)
	start.Size = UDim2.fromOffset(264, bottomHeight)
	start.Parent = board
	local startLabel = UiKit.label(start, "Label", "Vertrekken", Theme.fonts.title, 38, colors.buttonText)
	startLabel.TextXAlignment = Enum.TextXAlignment.Center
	startLabel.Position = UDim2.fromOffset(0, 10)
	startLabel.Size = UDim2.new(1, 0, 0, 46)
	local startNote = UiKit.label(start, "Note", "", Theme.fonts.body, 17, colors.buttonText)
	startNote.TextXAlignment = Enum.TextXAlignment.Center
	startNote.Position = UDim2.fromOffset(0, 56)
	startNote.Size = UDim2.new(1, 0, 0, 22)

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local openedAt: Vector3? = nil
	MenuStack.register(menuName, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(board)
		elseif openedAt then
			openedAt = nil
			Remotes.get("CloseBoatMenu"):FireServer() -- ends the party at the boat
		end
	end)
	-- Walking away closes the menu.
	RunService.Heartbeat:Connect(function()
		local from = openedAt
		local position = rootPosition()
		if from and position and (position - from).Magnitude > Lobby.locationMenuCloseDistance then
			MenuStack.close(menuName)
		end
	end)

	return {
		board = board,
		header = header,
		title = title,
		rule = rule,
		stats = stats,
		enemies = enemies,
		status = status,
		viewName = viewName,
		viewNote = viewNote,
		listTitle = listTitle,
		listNote = listNote,
		start = start,
		startNote = startNote,
		bottomY = bottomY,
		bottomHeight = bottomHeight,
		setPoint = function(index: number, state: PointState)
			local point = points[index]
			local size = if state.selected then BIG_SIZE else SMALL_SIZE
			point.diamond.Size = UDim2.fromOffset(size, size)
			point.glow.Visible = state.selected
			point.gradient.Color = if state.selected
				then ColorSequence.new(colors.waveLight, colors.wave)
				else ColorSequence.new(if state.open then colors.gold else colors.row)
			point.border.Color = if state.open or state.selected then INK else colors.goldDark
			point.number.TextSize = if state.selected then 32 else 22
			point.number.TextColor3 = if state.open or state.selected then colors.buttonText else colors.textMuted
			point.cleared.Visible = state.cleared and not state.selected
			local segment = segments[index - 1]
			if segment then
				segment.solid.Visible = state.open
				segment.dashes.Visible = not state.open
			end
		end,
		setList = function(list: { ListRow })
			for index, row in rows do
				local item = list[index]
				row.row.Visible = item ~= nil
				if item then
					row.stripe.BackgroundColor3 = item.color
					row.name.Text = item.text
					row.name.TextColor3 = if item.muted then colors.textMuted else colors.text
					row.value.Text = item.value
					row.value.FontFace = if item.muted then Theme.fonts.body else Theme.fonts.title
					row.value.TextSize = if item.muted then 17 else 22
					row.value.TextColor3 = if item.muted then colors.textMuted else colors.text
				end
			end
		end,
		setStartEnabled = function(enabled: boolean)
			start.Active = enabled
			start.AutoButtonColor = enabled
			start.BackgroundColor3 = if enabled then colors.button else colors.buttonDisabled
			startLabel.TextColor3 = if enabled then colors.buttonText else colors.textMuted
			startNote.TextColor3 = if enabled then colors.buttonText else colors.textMuted
		end,
		setPreview = setPreview,
		open = function()
			openedAt = rootPosition()
			MenuStack.open(menuName)
		end,
	}
end

-- 1.57 -> "×1,6"
function ChartMenu.times(value: number): string
	local text = string.gsub(tostring(math.floor(value * 10 + 0.5) / 10), "%.", ",")
	return `×{text}`
end

return ChartMenu
