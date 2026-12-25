--!strict
-- The menu at a boat: a clipboard with a sea chart. Used by LocationMenuController (10 lighthouses),
-- StoryMenuController (15 islands) and ExpeditionMenuController (3 areas); those fill it, this module
-- only draws.
--   Left: the chart, a dashed route along islands (cleared = green, chosen = red, locked = grey).
--   Right: name and special rule, a photo with the enemies in 3D (EnemyPreview), three stat cards,
--   the status and a list with rewards.
--   Bottom: party slots, room for choice buttons, and "Vertrekken".
-- Opening, closing (also by walking away) and ending the party are handled here too.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local EnemyPreview = require(script.Parent.EnemyPreview)

local colors = Theme.post.colors

-- All positions are pixels on the paper of the clipboard (the menu shrinks as a whole).
local EDGE = 24
local MAP_POSITION, MAP_SIZE = Vector2.new(EDGE, 66), Vector2.new(412, 480)
local MAP_MARGIN = Vector2.new(52, 76) -- between the edge of the chart and the route
local GRID = 60
local RIGHT_X, RIGHT_WIDTH = 456, 664
local PHOTO_SIZE = Vector2.new(280, 330)
local INFO_X, INFO_WIDTH = 752, 368
local TOP = 146 -- of the photo and the stat cards
local LIST_TOP = 302
local LIST_ROWS, ROW_STEP, ROW_HEIGHT = 6, 41, 36
local BOTTOM_Y, BOTTOM_HEIGHT = 562, 92
local START_WIDTH = 264
local SHORT_ROUTE = { Vector2.new(0.12, 0.92), Vector2.new(0.85, 0.5), Vector2.new(0.25, 0.06) } -- at most three places
local BIG_SIZE, SMALL_SIZE = 46, 34 -- the chosen and the other places on the route
local DASH, DASH_GAP = 9, 7

local player = Players.LocalPlayer

export type ListRow = { text: string, value: string, color: Color3, muted: boolean? }
export type PointState = { open: boolean, selected: boolean, cleared: boolean }

type Point = { mark: Frame, island: Frame, border: UIStroke, number: TextLabel, position: Vector2 }

export type ChartMenu = {
	paper: Frame,
	header: TextLabel,
	title: TextLabel,
	rule: TextLabel,
	stats: { { value: TextLabel, caption: TextLabel } },
	enemies: TextLabel,
	status: TextLabel,
	listTitle: TextLabel,
	listNote: TextLabel,
	note: TextLabel, -- text under a short list (at most 4 rows); empty by default
	start: TextButton,
	startNote: TextLabel,
	setPoint: (index: number, state: PointState) -> (),
	setList: (rows: { ListRow }) -> (),
	setStartEnabled: (enabled: boolean) -> (),
	setPreview: (key: string, items: { EnemyPreview.Item }) -> (), -- see EnemyPreview
	open: () -> (),
}

local ChartMenu = {}

ChartMenu.EDGE = EDGE
ChartMenu.RULE_POSITION = Vector2.new(RIGHT_X, 86) -- of `rule`, across the whole right side
ChartMenu.RULE_SIZE = Vector2.new(RIGHT_WIDTH, 50)
ChartMenu.BOTTOM_Y = BOTTOM_Y
ChartMenu.BOTTOM_HEIGHT = BOTTOM_HEIGHT

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- The route winds up over the chart in rows, a bit crooked.
local function routePoint(index: number, count: number): Vector2
	local room = MAP_SIZE - MAP_MARGIN * 2
	if count <= #SHORT_ROUTE then
		return MAP_MARGIN + SHORT_ROUTE[index] * room
	end
	local columns = math.ceil(math.sqrt(count))
	local rows = math.ceil(count / columns)
	local row = (index - 1) // columns
	local column = (index - 1) % columns
	if row % 2 == 1 then
		column = columns - 1 - column
	end
	local crooked = Vector2.new(math.cos(index * 1.7) * 12, math.sin(index * 2.4) * 20)
	return MAP_MARGIN + Vector2.new(column / (columns - 1) * room.X, (1 - row / (rows - 1)) * room.Y) + crooked
end

local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = target
end

-- A dashed line between two places. Returns the dashes, to colour them.
local function newSegment(map: Frame, from: Vector2, to: Vector2): { Frame }
	local delta = to - from
	local length = delta.Magnitude
	local dashes: { Frame } = {}
	for along = SMALL_SIZE / 2 + DASH, length - SMALL_SIZE / 2 - DASH / 2, DASH + DASH_GAP do
		local at = from + delta.Unit * along
		local dash = UiKit.frame(map, "Dash", colors.red, UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(DASH, 3))
		dash.AnchorPoint = Vector2.new(0.5, 0.5)
		dash.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		dash.ZIndex = 2
		table.insert(dashes, dash)
	end
	return dashes
end

local function newPoint(map: Frame, index: number, position: Vector2, onClick: () -> ()): Point
	local island = UiKit.frame(map, "Island", colors.sand, UDim2.fromOffset(position.X, position.Y), UDim2.fromOffset(68, 50))
	island.AnchorPoint = Vector2.new(0.5, 0.5)
	island.Rotation = index * 47 % 180
	round(island)
	local grass = UiKit.frame(island, "Grass", colors.grass, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.78, 0.72))
	grass.AnchorPoint = Vector2.new(0.5, 0.5)
	round(grass)

	local hitBox = Instance.new("TextButton")
	hitBox.Name = `Point{index}`
	hitBox.Text = ""
	hitBox.BackgroundTransparency = 1
	hitBox.AnchorPoint = Vector2.new(0.5, 0.5)
	hitBox.Position = UDim2.fromOffset(position.X, position.Y)
	hitBox.Size = UDim2.fromOffset(BIG_SIZE + 10, BIG_SIZE + 10)
	hitBox.ZIndex = 4
	hitBox.Parent = map
	local mark = UiKit.frame(hitBox, "Mark", colors.paper, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(SMALL_SIZE, SMALL_SIZE))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	round(mark)
	local border = UiKit.border(mark, colors.ink, 3)
	local number = PostKit.text(mark, "Number", tostring(index), 17, colors.ink)
	number.TextXAlignment = Enum.TextXAlignment.Center
	number.Size = UDim2.fromScale(1, 1)
	hitBox.Activated:Connect(onClick)
	return { mark = mark, island = island, border = border, number = number, position = position }
end

local function newMap(paper: Frame): Frame
	local map = UiKit.frame(paper, "Chart", colors.sea, UDim2.fromOffset(MAP_POSITION.X, MAP_POSITION.Y), UDim2.fromOffset(MAP_SIZE.X, MAP_SIZE.Y))
	UiKit.border(map, colors.ink, 2)
	for x = GRID, MAP_SIZE.X - 1, GRID do
		UiKit.frame(map, "Grid", colors.ink, UDim2.fromOffset(x, 0), UDim2.new(0, 1, 1, 0)).BackgroundTransparency = 0.88
	end
	for y = GRID, MAP_SIZE.Y - 1, GRID do
		UiKit.frame(map, "Grid", colors.ink, UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, 1)).BackgroundTransparency = 0.88
	end
	return map
end

-- A compass in the corner the route leaves free.
local function addCompass(map: Frame, count: number)
	local columns = math.ceil(math.sqrt(count))
	local rows = math.ceil(count / columns)
	local onLeft = count > #SHORT_ROUTE and rows % 2 == 0 -- then the last row runs from right to left
	local compass = UiKit.frame(map, "Compass", colors.paper, UDim2.fromOffset(if onLeft then 50 else MAP_SIZE.X - 50, 58), UDim2.fromOffset(58, 58))
	compass.AnchorPoint = Vector2.new(0.5, 0.5)
	compass.BackgroundTransparency = 0.4
	round(compass)
	UiKit.border(compass, colors.ink, 2)
	local function needle(size: Vector2, y: number, color: Color3)
		local part = UiKit.frame(compass, "Needle", color, UDim2.new(0.5, 0, 0.5, y), UDim2.fromOffset(size.X, size.Y))
		part.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	needle(Vector2.new(40, 2), 0, colors.inkMuted)
	needle(Vector2.new(5, 22), -11, colors.red)
	needle(Vector2.new(5, 22), 11, colors.ink)
	local north = PostKit.text(compass, "North", "N", 15, colors.ink, true)
	north.TextXAlignment = Enum.TextXAlignment.Center
	north.AnchorPoint = Vector2.new(0.5, 1)
	north.Position = UDim2.new(0.5, 0, 0, -2)
	north.Size = UDim2.fromOffset(20, 16)
end

-- Builds the whole menu. `onSelect` is called with the number of the clicked place.
function ChartMenu.create(menuName: string, count: number, onSelect: (number) -> ()): ChartMenu
	local gui = Instance.new("ScreenGui")
	gui.Name = menuName
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local board, paper = PostKit.clipboard(gui, Lobby.locationMenuSize, "Waarheen varen we?")
	PostKit.closeButton(board, function()
		MenuStack.close(menuName)
	end)

	local function text(name: string, size: number, x: number, y: number, width: number, height: number, typed: boolean?): TextLabel
		local label = PostKit.text(paper, name, "", size, colors.ink, typed)
		label.TextWrapped = true
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(width, height)
		return label
	end
	-- Long texts shrink to fit.
	local function shrink(label: TextLabel)
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = label.TextSize
		limit.Parent = label
		label.TextScaled = true
	end

	-- Right, at the top: the destination.
	local header = text("Header", 16, RIGHT_X, 14, RIGHT_WIDTH, 20)
	header.TextColor3 = colors.inkMuted
	local title = text("Title", 36, RIGHT_X, 40, RIGHT_WIDTH - 130, 42, true)
	title.TextColor3 = colors.red
	local rule = text("Rule", 18, RIGHT_X, 86, RIGHT_WIDTH, 46)
	shrink(rule)
	local stamp: TextLabel? = nil
	local stampedFor = 0

	-- The photo with the enemies in 3D, and their names under it.
	local setPreview = EnemyPreview.create(paper, gui, UDim2.fromOffset(RIGHT_X, TOP), PHOTO_SIZE)
	local enemies = text("Enemies", 15, RIGHT_X, TOP + PHOTO_SIZE.Y + 8, PHOTO_SIZE.X, 62)
	enemies.TextColor3 = colors.inkMuted
	shrink(enemies)

	-- Beside it: how strong they are, the status and the list.
	local stats = {}
	local cardWidth = (INFO_WIDTH - 20) / 3
	for index = 1, 3 do
		local value, caption = PostKit.statCard(
			paper,
			`Stat{index}`,
			UDim2.fromOffset(INFO_X + (index - 1) * (cardWidth + 10), TOP),
			UDim2.fromOffset(cardWidth, 66)
		)
		stats[index] = { value = value, caption = caption }
	end
	local status = text("Status", 18, INFO_X, 220, INFO_WIDTH, 24)
	local listTitle = text("ListTitle", 23, INFO_X, 250, INFO_WIDTH, 28, true)
	local listNote = text("ListNote", 15, INFO_X, 278, INFO_WIDTH, 20)
	listNote.TextColor3 = colors.inkMuted
	local note = text("Note", 17, INFO_X, LIST_TOP + ROW_STEP * 4 + 4, INFO_WIDTH, 74)
	shrink(note)
	local rows = {}
	for index = 1, LIST_ROWS do
		local row = UiKit.frame(paper, `Row{index}`, colors.card, UDim2.fromOffset(INFO_X, LIST_TOP + (index - 1) * ROW_STEP), UDim2.fromOffset(INFO_WIDTH, ROW_HEIGHT))
		UiKit.border(row, colors.paperDark, 1)
		local stripe = UiKit.frame(row, "Stripe", colors.brass, UDim2.new(), UDim2.new(0, 7, 1, 0))
		local name = PostKit.text(row, "Name", "", 17, colors.ink)
		name.Position = UDim2.fromOffset(18, 0)
		name.Size = UDim2.new(1, -30, 1, 0)
		local value = PostKit.text(row, "Value", "", 17, colors.ink)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.Position = UDim2.fromOffset(18, 0)
		value.Size = UDim2.new(1, -30, 1, 0)
		rows[index] = { row = row, stripe = stripe, name = name, value = value }
	end

	-- The route on the chart, and a tag with the name of the chosen place.
	local map = newMap(paper)
	addCompass(map, count)
	local segments: { { Frame } } = {}
	for index = 1, count - 1 do
		segments[index] = newSegment(map, routePoint(index, count), routePoint(index + 1, count))
	end
	local points: { Point } = {}
	for index = 1, count do
		points[index] = newPoint(map, index, routePoint(index, count), function()
			onSelect(index)
		end)
	end
	local tag = PostKit.text(map, "Tag", "", 16, colors.ink, true)
	tag.TextXAlignment = Enum.TextXAlignment.Center
	tag.BackgroundColor3 = colors.note
	tag.BackgroundTransparency = 0
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.ZIndex = 6

	-- Bottom right: "Vertrekken".
	UiKit.frame(paper, "Line", colors.paperDark, UDim2.fromOffset(EDGE, BOTTOM_Y - 9), UDim2.new(1, -EDGE * 2, 0, 2))
	local start = PostKit.button(
		paper,
		"Start",
		"",
		UDim2.new(1, -EDGE, 0, BOTTOM_Y),
		UDim2.fromOffset(START_WIDTH, BOTTOM_HEIGHT),
		colors.red
	)
	start.AnchorPoint = Vector2.new(1, 0)
	local startLabel = PostKit.text(start, "Label", "Vertrekken", 30, colors.cream)
	startLabel.TextXAlignment = Enum.TextXAlignment.Center
	startLabel.Position = UDim2.fromOffset(0, 14)
	startLabel.Size = UDim2.new(1, 0, 0, 38)
	local startNote = PostKit.text(start, "Note", "", 16, colors.cream)
	startNote.TextXAlignment = Enum.TextXAlignment.Center
	startNote.Position = UDim2.fromOffset(0, 54)
	startNote.Size = UDim2.new(1, 0, 0, 22)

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
		paper = paper,
		header = header,
		title = title,
		rule = rule,
		stats = stats,
		enemies = enemies,
		status = status,
		listTitle = listTitle,
		listNote = listNote,
		note = note,
		start = start,
		startNote = startNote,
		setPoint = function(index: number, state: PointState)
			local point = points[index]
			local size = if state.selected then BIG_SIZE else SMALL_SIZE
			point.mark.Size = UDim2.fromOffset(size, size)
			point.mark.BackgroundColor3 = if state.selected
				then colors.red
				elseif state.cleared then colors.green
				elseif state.open then colors.paper
				else colors.paperDark
			local light = state.selected or state.cleared
			point.border.Color = if state.open or state.selected then colors.ink else colors.inkMuted
			point.number.TextSize = if state.selected then 23 else 17
			point.number.TextColor3 = if light then colors.cream elseif state.open then colors.ink else colors.inkMuted
			point.island.BackgroundTransparency = if state.open then 0 else 0.55
			for _, child in point.island:GetChildren() do
				if child:IsA("Frame") then
					child.BackgroundTransparency = if state.open then 0 else 0.55
				end
			end
			local segment: { Frame } = if index > 1 then segments[index - 1] else {}
			for _, dash in segment do
				dash.BackgroundColor3 = if state.open then colors.red else colors.inkMuted
				dash.BackgroundTransparency = if state.open then 0 else 0.5
			end
			if state.selected then
				-- The tag hangs under the place.
				tag.Text = title.Text
				-- While the place is loading the screen can be tiny, and then the text measures far too wide.
				local width = math.min(math.ceil(tag.TextBounds.X / UiKit.menuScale(tag)) + 24, MAP_SIZE.X - 12)
				tag.Size = UDim2.fromOffset(width, 26)
				tag.Position = UDim2.fromOffset(
					math.clamp(point.position.X, width / 2 + 6, MAP_SIZE.X - width / 2 - 6),
					point.position.Y + 38
				)
				if (stamp ~= nil) ~= state.cleared or stampedFor ~= index then
					stampedFor = index
					if stamp then
						stamp:Destroy()
					end
					stamp = if state.cleared
						then PostKit.stamp(paper, "GEHAALD", UDim2.fromOffset(RIGHT_X + RIGHT_WIDTH - 76, 48), UDim2.fromOffset(126, 38), gui.Enabled)
						else nil
				end
			end
		end,
		setList = function(list: { ListRow })
			for index, row in rows do
				local item = list[index]
				row.row.Visible = item ~= nil
				if item then
					row.stripe.BackgroundColor3 = item.color
					row.name.Text = item.text
					local color = if item.muted then colors.inkMuted else colors.ink
					row.name.TextColor3 = color
					row.value.Text = item.value
					row.value.TextSize = if item.muted then 15 else 17
					row.value.TextColor3 = color
				end
			end
		end,
		setStartEnabled = function(enabled: boolean)
			start.Active = enabled
			start.BackgroundColor3 = if enabled then colors.red else colors.inkMuted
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
