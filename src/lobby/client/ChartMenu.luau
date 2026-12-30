--!strict
-- The menu at a boat: a clipboard with a sea chart. Used by LocationMenuController (10 lighthouses),
-- StoryMenuController (15 islands) and ExpeditionMenuController (3 areas); those fill it, this module
-- only draws.
--   Left: the chart, a dashed route along islands (cleared = green, chosen = red, locked = grey). With
--   setTheme it is a painted chart in the theme of the chosen place (Config/UiImages), dark with a lock
--   when that is closed.
--   Right: name and special rule, a photo with the enemies in 3D (EnemyPreview),
--   the status and a list with rewards.
--   Bottom: party slots, room for choice buttons, and "Vertrekken".
-- Opening, closing (also by walking away) and ending the party are handled here too.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local EnemyPreview = require(script.Parent.EnemyPreview)

local colors = Theme.post.colors
local sprites = UiImages.sprites

-- All positions are pixels on the paper of the clipboard (the menu shrinks as a whole).
local EDGE = 24
local MAP_POSITION, MAP_SIZE = Vector2.new(EDGE, 66), Vector2.new(412, 480)
local MAP_MARGIN = Vector2.new(52, 76) -- between the edge of the chart and the route
local GRID = 60
local RIGHT_X, RIGHT_WIDTH = 456, 664
local PHOTO_SIZE = Vector2.new(280, 330)
local INFO_X, INFO_WIDTH = 752, 368
local TOP = 146 -- of the photo and the status
local LIST_TOP = 244
local LIST_ROWS, ROW_STEP, ROW_HEIGHT = 7, 50, 43
local ROOMY_ROWS, TIGHT_STEP, TIGHT_HEIGHT = 6, 42, 35 -- a longer list has lower rows
local BOTTOM_Y, BOTTOM_HEIGHT = 562, 92
local START_WIDTH = 264
local SHORT_ROUTE = { Vector2.new(0.12, 0.92), Vector2.new(0.85, 0.5), Vector2.new(0.25, 0.06) } -- at most three places
local BIG_SIZE, SMALL_SIZE = 48, 36 -- the chosen and the other places on the route
local TAG_HEIGHT = 26
local TAG_EDGE = 16 -- the middle of the tag stays this far from the edge of the chart
local TAG_DOWN, TAG_ASIDE = { 39, -42 }, { 0, -40, 40, -80, 80 } -- places to try for the name tag, from the chosen place
local DASH, DASH_GAP = 10, 7
-- Where the lock hangs: between the points of a short route.
local LOCK_AT = UDim2.fromScale(0.72, 0.76)
-- With pictures of the places the lock is small and hangs beside the chosen one.
local LOCK_ASIDE, LOCK_SIZE = Vector2.new(27, -24), UDim2.fromOffset(34, 38)
local MAP_LOCKED = Color3.fromRGB(84, 88, 104) -- over the chart (or the picture) of a closed place

local player = Players.LocalPlayer

export type ListRow = { text: string, value: string, color: Color3, muted: boolean?, gem: boolean? } -- gem: a stone in that colour instead of a stripe
export type PointState = { open: boolean, selected: boolean, cleared: boolean }

type Point = { mark: Frame, island: Frame, stone: ImageLabel, lip: ImageLabel, number: TextLabel, position: Vector2, picture: ImageLabel? }

export type ChartMenu = {
	paper: Frame,
	header: TextLabel,
	title: TextLabel,
	rule: TextLabel,
	enemies: TextLabel,
	status: TextLabel,
	listTitle: TextLabel,
	listNote: TextLabel,
	note: TextLabel, -- text under a short list (at most 4 rows); empty by default
	start: TextButton,
	startNote: TextLabel,
	setTheme: (id: string, locked: boolean) -> (), -- a chart from Config/UiImages.maps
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
		local dash = UiKit.frame(map, "Dash", colors.red, UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(DASH, 4))
		round(dash)
		UiKit.border(dash, colors.shadow, 1).Transparency = 0.55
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
	-- The sprites are 64 x 68 around a circle of 56.
	local lip = Relief.icon(mark, "Lip", sprites.stoneLip, UDim2.fromScale(-4 / 56, -4 / 56), UDim2.fromScale(64 / 56, 68 / 56))
	local stone = Relief.icon(mark, "Stone", sprites.stone, UDim2.fromScale(-4 / 56, -4 / 56), UDim2.fromScale(64 / 56, 68 / 56))
	local number = PostKit.text(mark, "Number", tostring(index), 17, colors.ink)
	number.TextXAlignment = Enum.TextXAlignment.Center
	number.Size = UDim2.fromScale(1, 1)
	hitBox.Activated:Connect(onClick)
	return { mark = mark, island = island, stone = stone, lip = lip, number = number, position = position }
end

local function newMap(paper: Frame): Frame
	local map = UiKit.frame(paper, "Chart", colors.sea, UDim2.fromOffset(MAP_POSITION.X, MAP_POSITION.Y), UDim2.fromOffset(MAP_SIZE.X, MAP_SIZE.Y))
	map.ClipsDescendants = true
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
	local compass = Relief.icon(map, "Compass", sprites.compass, UDim2.fromOffset(if onLeft then 52 else MAP_SIZE.X - 52, 56), UDim2.fromOffset(76, 80))
	compass.AnchorPoint = Vector2.new(0.5, 0.5)
	compass.ZIndex = 3
end

-- Two pictures of a chart over each other, so the next one can fade in, and the lock.
local function addTheme(map: Frame, places: UiImages.Places?): ((id: string, locked: boolean) -> Color3?, ImageLabel)
	local function layer(name: string): ImageLabel
		local image = Instance.new("ImageLabel")
		image.Name = name
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ImageTransparency = 1
		image.Parent = map
		return image
	end
	local below, above = layer("ChartBelow"), layer("ChartAbove")
	local lock = Relief.icon(map, "Lock", sprites.lock, LOCK_AT, if places then LOCK_SIZE else UDim2.fromOffset(84, 95))
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.ZIndex = if places then 5 else 3
	lock.Visible = false
	local shown: string? = nil
	local function setPicture(id: string, locked: boolean): Color3?
		local picture = UiImages.maps[id]
		if not picture then
			return nil
		end
		lock.Visible = locked
		local tint = if locked and not places then MAP_LOCKED else Color3.new(1, 1, 1)
		if shown ~= id then
			-- What you saw until now stays below the new one.
			below.Image, below.ImageColor3 = above.Image, above.ImageColor3
			below.ImageTransparency = if shown then 0 else 1
			above.Image = picture.image
			above.ImageTransparency = 1
			TweenService:Create(above, TweenInfo.new(Theme.post.chartFade), { ImageTransparency = 0 }):Play()
			shown = id
		end
		above.ImageColor3 = tint
		return picture.route
	end
	return setPicture, lock
end

-- The picture of one place, under its number.
local function addPicture(map: Frame, places: UiImages.Places, index: number, position: Vector2): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.Image = places.image
	image.ImageRectSize = Vector2.new(places.cell, places.cell)
	image.ImageRectOffset = Vector2.new((index - 1) % places.columns, (index - 1) // places.columns) * places.cell
	image.AnchorPoint = places.middle
	image.Position = UDim2.fromOffset(position.X, position.Y)
	image.ZIndex = 3
	image.Parent = map
	return image
end

-- Where the name tag of a place covers the fewest other places: under or over it, or a bit aside.
local function tagPosition(points: { Point }, index: number, width: number): Vector2
	local place = points[index].position
	local best, bestCost = place, math.huge
	for _, down in TAG_DOWN do
		for _, aside in TAG_ASIDE do
			local at = Vector2.new(math.clamp(place.X + aside, width / 2 + 10, MAP_SIZE.X - width / 2 - 10), place.Y + down)
			local cost = math.abs(aside) / 1000 + (if at.Y < TAG_EDGE or at.Y > MAP_SIZE.Y - TAG_EDGE then 10 else 0)
			for other, point in points do
				local away = point.position - at
				local reach = SMALL_SIZE / 2
				if other ~= index and math.abs(away.X) < width / 2 + reach and math.abs(away.Y) < TAG_HEIGHT / 2 + reach then
					cost += 1
				end
			end
			if cost < bestCost then
				best, bestCost = at, cost
			end
		end
	end
	return best
end

-- Builds the whole menu. `onSelect` is called with the number of the clicked place. `places`: every
-- place has its own picture on the chart.
function ChartMenu.create(menuName: string, count: number, onSelect: (number) -> (), places: UiImages.Places?): ChartMenu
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

	-- Beside it: the status and the list.
	local status = text("Status", 18, INFO_X, TOP + 2, INFO_WIDTH, 24)
	local listTitle = text("ListTitle", 23, INFO_X, TOP + 36, INFO_WIDTH, 28, true)
	local listNote = text("ListNote", 15, INFO_X, TOP + 66, INFO_WIDTH, 20)
	listNote.TextColor3 = colors.inkMuted
	local note = text("Note", 17, INFO_X, LIST_TOP + ROW_STEP * 4 + 4, INFO_WIDTH, 74)
	shrink(note)
	local rows = {}
	for index = 1, LIST_ROWS do
		local row = UiKit.frame(paper, `Row{index}`, colors.card, UDim2.fromOffset(INFO_X, LIST_TOP + (index - 1) * ROW_STEP), UDim2.fromOffset(INFO_WIDTH, ROW_HEIGHT))
		Relief.raise(row)
		local gem = Relief.icon(row, "Gem", sprites.gem, UDim2.new(0, 22, 0.5, 1), UDim2.fromOffset(25, 27))
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		local stripe = UiKit.frame(row, "Stripe", colors.brass, UDim2.new(), UDim2.new(0, 7, 1, 0))
		local name = PostKit.text(row, "Name", "", 17, colors.ink)
		name.Position = UDim2.fromOffset(18, 0)
		name.Size = UDim2.new(1, -30, 1, 0)
		local value = PostKit.text(row, "Value", "", 17, colors.ink)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.Position = UDim2.fromOffset(18, 0)
		value.Size = UDim2.new(1, -30, 1, 0)
		rows[index] = { row = row, stripe = stripe, gem = gem, name = name, value = value }
	end

	-- The route on the chart, and a tag with the name of the chosen place.
	local map = newMap(paper)
	local setPicture, lock = addTheme(map, places)
	local routeColor: Color3? = nil -- on a painted chart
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
		if places then
			points[index].picture = addPicture(map, places, index, points[index].position)
		end
	end
	Relief.over(map, "Frame", sprites.frame, 7)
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
		enemies = enemies,
		status = status,
		listTitle = listTitle,
		listNote = listNote,
		note = note,
		start = start,
		startNote = startNote,
		setTheme = function(id: string, locked: boolean)
			routeColor = setPicture(id, locked)
			-- The simple chart is only for places without a picture.
			for _, child in map:GetChildren() do
				if child.Name == "Grid" or child.Name == "Island" then
					(child :: Frame).Visible = routeColor == nil
				end
			end
		end,
		setPoint = function(index: number, state: PointState)
			local point = points[index]
			local size = if state.selected then BIG_SIZE else SMALL_SIZE
			point.mark.Size = UDim2.fromOffset(size, size)
			local picture = point.picture
			if places and picture then
				local side = if state.selected then places.chosenSize else places.size
				picture.Size = UDim2.fromOffset(side, side)
				picture.ImageColor3 = if state.open then Color3.new(1, 1, 1) else MAP_LOCKED
				if state.selected then
					lock.Position = UDim2.fromOffset(point.position.X + LOCK_ASIDE.X, point.position.Y + LOCK_ASIDE.Y)
				end
			end
			local color = if state.selected
				then colors.red
				elseif state.cleared then colors.green
				elseif state.open then colors.paper
				else colors.inkMuted
			point.mark.BackgroundColor3 = color
			point.lip.ImageColor3 = color:Lerp(colors.shadow, 0.6)
			local light = state.selected or state.cleared
			point.stone.ImageTransparency = if state.open or state.selected then 0 else 0.35
			point.number.TextSize = if state.selected then 23 else 17
			point.number.TextColor3 = if light then colors.cream elseif state.open then colors.ink else colors.creamMuted
			point.island.BackgroundTransparency = if state.open then 0 else 0.55
			for _, child in point.island:GetChildren() do
				if child:IsA("Frame") then
					child.BackgroundTransparency = if state.open then 0 else 0.55
				end
			end
			local segment: { Frame } = if index > 1 then segments[index - 1] else {}
			for _, dash in segment do
				dash.BackgroundColor3 = if state.open then routeColor or colors.red else colors.inkMuted
				dash.BackgroundTransparency = if state.open then 0 else 0.5
			end
			if state.selected then
				-- The tag hangs under or over the place.
				tag.Text = title.Text
				-- While the place is loading the screen can be tiny, and then the text measures far too wide.
				local width = math.min(math.ceil(tag.TextBounds.X / UiKit.menuScale(tag)) + 24, MAP_SIZE.X - 24)
				tag.Size = UDim2.fromOffset(width, TAG_HEIGHT)
				local at = tagPosition(points, index, width)
				tag.Position = UDim2.fromOffset(at.X, at.Y)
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
			local tight = #list > ROOMY_ROWS
			local step, height = if tight then TIGHT_STEP else ROW_STEP, if tight then TIGHT_HEIGHT else ROW_HEIGHT
			for index, row in rows do
				row.row.Position = UDim2.fromOffset(INFO_X, LIST_TOP + (index - 1) * step)
				row.row.Size = UDim2.fromOffset(INFO_WIDTH, height)
				local item = list[index]
				row.row.Visible = item ~= nil
				if item then
					row.stripe.BackgroundColor3 = item.color
					row.stripe.Visible = not item.gem
					row.gem.Visible = item.gem == true
					row.gem.ImageColor3 = item.color
					row.name.Position = UDim2.fromOffset(if item.gem then 42 else 18, 0)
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

return ChartMenu
