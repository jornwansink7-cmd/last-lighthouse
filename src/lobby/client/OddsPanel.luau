--!strict
-- The window behind the button "Details": every outcome with its exact chance (shared/OddsUtil) on a
-- sheet of paper over the menu it belongs to. Buttons on top choose what you see (`tabs`, and maybe a second
-- row `choices`). It closes with "Terug" or together with the menu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local OddsUtil = require(ReplicatedStorage.Shared.OddsUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.post.colors

local EDGE = 24
local TABS_Y, TAB_HEIGHT = 64, 38
local CHOICE_HEIGHT = 34
local INTRO = 44
local NOTE = 66
local ROW_MAX = 40
local NAME_WEIGHT = 1.8 -- the first column against the others
local DETAILS = Vector2.new(112, 30)

export type Spec = {
	title: string,
	tabs: { string },
	tab: number,
	choices: { string }?,
	choice: number?,
	choiceTabs: number?, -- only the first so many tabs have the second row of buttons (default all)
	sheet: (tab: number, choice: number) -> OddsUtil.Sheet,
}
export type Panel = { open: (spec: Spec) -> (), close: () -> () }

local OddsPanel = {}

-- The button that opens it, the same everywhere (Roblox wants it to say "Details").
function OddsPanel.button(parent: Instance, position: UDim2, onClick: () -> ()): TextButton
	local button = PostKit.button(parent, "Details", "Details", position, UDim2.fromOffset(DETAILS.X, DETAILS.Y))
	button.TextSize = 17
	button.Activated:Connect(onClick)
	return button
end

local function drawTable(area: Frame, sheet: OddsUtil.Sheet, height: number)
	PostKit.clear(area)
	local total = NAME_WEIGHT
	for _, column in sheet.columns do
		total += column.weight or 1
	end
	local rowHeight = math.min(ROW_MAX, math.floor(height / (#sheet.rows + 1)))
	local function cell(row: Frame, name: string, text: string, from: number, width: number, color: Color3, left: boolean?)
		local label = PostKit.text(row, name, text, 17, color)
		label.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		label.TextWrapped = true
		label.Position = UDim2.new(from / total, if left then 20 else 2, 0, 0)
		label.Size = UDim2.new(width / total, if left then -22 else -4, 1, 0)
	end
	local function line(index: number, color: Color3): Frame
		return UiKit.frame(area, `Row{index}`, color, UDim2.fromOffset(0, index * rowHeight), UDim2.new(1, 0, 0, rowHeight - 1))
	end
	local head = line(0, colors.enamel)
	local x = NAME_WEIGHT
	for index, column in sheet.columns do
		cell(head, `Column{index}`, column.title, x, column.weight or 1, colors.cream)
		x += column.weight or 1
	end
	for index, row in sheet.rows do
		local frame = line(index, if row.total then colors.paperDark elseif index % 2 == 0 then colors.paper else colors.card)
		if row.color then
			UiKit.frame(frame, "Stripe", row.color, UDim2.new(), UDim2.new(0, 10, 1, 0))
		end
		cell(frame, "RowName", row.name, 0, NAME_WEIGHT, colors.ink, true)
		x = NAME_WEIGHT
		for n, value in row.cells do
			local weight = sheet.columns[n].weight or 1
			local none = value == 0
			cell(frame, `Cell{n}`, if typeof(value) == "number" then (if none then "0%" else OddsUtil.percent(value)) else value, x, weight, if none then colors.inkMuted else colors.ink)
			x += weight
		end
	end
end

-- `board`: the menu's board (from PostKit.clipboard or workSurface), already in its ScreenGui.
function OddsPanel.new(board: Frame): Panel
	local cover = Instance.new("TextButton") -- catches clicks, so nothing under it can be pressed
	cover.Name = "OddsPanel"
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.BackgroundColor3 = colors.ink
	cover.BackgroundTransparency = 0.4
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = 20
	cover.Visible = false
	cover.Parent = board
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = cover
	local paper = PostKit.paper(cover, "Paper", UDim2.fromOffset(28, 24), UDim2.new(1, -56, 1, -48))
	local title = PostKit.text(paper, "Title", "", 30, colors.red, true)
	title.Position = UDim2.fromOffset(EDGE, 14)
	title.Size = UDim2.new(1, -EDGE * 2 - 150, 0, 40)
	local back = PostKit.button(paper, "Back", "Terug", UDim2.new(1, -EDGE - 130, 0, 14), UDim2.fromOffset(130, 40), colors.red)
	local tabRow = UiKit.frame(paper, "Tabs", colors.paper, UDim2.fromOffset(EDGE, TABS_Y), UDim2.new(1, -EDGE * 2, 0, TAB_HEIGHT))
	tabRow.BackgroundTransparency = 1
	local choiceRow = UiKit.frame(paper, "Choices", colors.paper, UDim2.fromOffset(EDGE, TABS_Y + TAB_HEIGHT + 10), UDim2.new(1, -EDGE * 2, 0, CHOICE_HEIGHT))
	choiceRow.BackgroundTransparency = 1
	local intro = PostKit.paragraph(paper, "Intro", 17, colors.ink, UDim2.new(), UDim2.new(1, -EDGE * 2, 0, INTRO))
	intro.TextYAlignment = Enum.TextYAlignment.Center
	local area = UiKit.frame(paper, "Table", colors.paper, UDim2.new(), UDim2.new())
	area.BackgroundTransparency = 1
	local note = PostKit.paragraph(paper, "Note", 15, colors.inkMuted, UDim2.new(0, EDGE, 1, -NOTE - 8), UDim2.new(1, -EDGE * 2, 0, NOTE))
	note.TextYAlignment = Enum.TextYAlignment.Bottom

	local spec: Spec? = nil
	local tab, choice = 1, 1

	local function show()
		local current = spec
		if not current then
			return
		end
		title.Text = current.title
		local function buttons(row: Frame, names: { string }, chosen: number, pick: (number) -> ())
			PostKit.clear(row)
			local share = 1 / #names
			for index, name in names do
				local button = PostKit.button(row, `Pick{index}`, name, UDim2.new(share * (index - 1), 3, 0, 0), UDim2.new(share, -6, 1, 0), if index == chosen then colors.red else nil)
				button.TextSize = 17
				button.Activated:Connect(function()
					pick(index)
					show()
				end)
			end
		end
		tabRow.Visible = #current.tabs > 1
		if tabRow.Visible then
			buttons(tabRow, current.tabs, tab, function(index: number)
				tab = index
			end)
		end
		local y = if tabRow.Visible then TABS_Y + TAB_HEIGHT + 8 else TABS_Y
		choiceRow.Visible = current.choices ~= nil and tab <= (current.choiceTabs or #current.tabs)
		if choiceRow.Visible and current.choices then
			buttons(choiceRow, current.choices, choice, function(index: number)
				choice = index
			end)
			choiceRow.Position = UDim2.fromOffset(EDGE, y + 2)
			y += CHOICE_HEIGHT + 10
		end
		local sheet = current.sheet(tab, choice)
		intro.Text = sheet.intro
		intro.Position = UDim2.fromOffset(EDGE, y)
		note.Text = sheet.note
		y += INTRO + 4
		area.Position = UDim2.fromOffset(EDGE, y)
		area.Size = UDim2.new(1, -EDGE * 2, 1, -y - NOTE - 14)
		drawTable(area, sheet, board.Size.Y.Offset - 48 - y - NOTE - 14)
	end

	local function close()
		cover.Visible = false
		spec = nil
	end
	back.Activated:Connect(close)
	local gui = board:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		gui:GetPropertyChangedSignal("Enabled"):Connect(close)
	end
	return {
		open = function(new: Spec)
			spec = new
			tab, choice = new.tab, new.choice or 1
			show()
			cover.Visible = true
		end,
		close = close,
	}
end

-- The luck potion: every level and difficulty without and with it. Used by the shop and the potion hut.
function OddsPanel.openLuck(panel: Panel)
	local tabs, choices = {}, {}
	for _, id in Difficulty.order do
		table.insert(tabs, Difficulty.list[id].displayName)
	end
	table.insert(tabs, "Story")
	for level in DefenseLevels.list do
		table.insert(choices, `Level {level}`)
	end
	table.insert(choices, "Eindeloos")
	panel.open({
		title = "Geluksdrank: alle kansen",
		tabs = tabs,
		tab = 1,
		choices = choices,
		choice = 1,
		choiceTabs = #Difficulty.order,
		sheet = function(tab: number, choice: number): OddsUtil.Sheet
			local difficultyId = Difficulty.order[tab]
			return if difficultyId then OddsUtil.luck(difficultyId, choice) else OddsUtil.luckStory()
		end,
	})
end

return OddsPanel
