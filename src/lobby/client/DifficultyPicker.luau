--!strict
-- The row of difficulty cards at the bottom of a boat menu (LocationMenuController and
-- StoryMenuController). The chosen one is stamped in red, locked ones say what to do first.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ChartMenu = require(script.Parent.ChartMenu)

local colors = Theme.post.colors

local GAP = 6 -- pixels between two cards

type Card = { button: TextButton, border: UIStroke, label: TextLabel, note: TextLabel }

export type Refresh = (selected: string, isOpen: (difficultyId: string) -> boolean) -> ()

local DifficultyPicker = {}

-- Cards for `ids` in `paper`, from `left` and together `width` pixels wide. `onPick` runs for every
-- click, also on a locked card. Returns a function that shows the choice and the locks.
function DifficultyPicker.create(paper: Frame, left: number, width: number, ids: { string }, onPick: (string) -> ()): Refresh
	local cards: { [string]: Card } = {}
	local cardWidth = (width - GAP * (#ids - 1)) / #ids
	for index, id in ids do
		local button = Instance.new("TextButton")
		button.Name = id
		button.Text = ""
		button.BorderSizePixel = 0
		button.Position = UDim2.fromOffset(left + (index - 1) * (cardWidth + GAP), ChartMenu.BOTTOM_Y)
		button.Size = UDim2.fromOffset(cardWidth, ChartMenu.BOTTOM_HEIGHT)
		button.Parent = paper
		local border = UiKit.border(button, colors.ink, 1)
		local function line(name: string, text: string, size: number, y: number, height: number): TextLabel
			local label = PostKit.text(button, name, text, size, colors.ink)
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Position = UDim2.fromOffset(0, y)
			label.Size = UDim2.new(1, 0, 0, height)
			return label
		end
		cards[id] = {
			button = button,
			border = border,
			label = line("Label", Difficulty.list[id].displayName, 19, 16, 36),
			note = line("Note", "", 15, 52, 22),
		}
		button.Activated:Connect(function()
			onPick(id)
		end)
	end

	return function(selectedId: string, isOpen: (string) -> boolean)
		for id, card in cards do
			local open = isOpen(id)
			local selected = open and id == selectedId
			local required = Difficulty.list[id].requires
			card.note.Text = if selected
				then "gekozen"
				elseif open then "kies"
				elseif required then `eerst {Difficulty.list[required].displayName}`
				else "nog dicht"
			local color = if selected then colors.red elseif open then colors.ink else colors.inkMuted
			card.button.BackgroundColor3 = if selected then colors.note elseif open then colors.card else colors.paperDark
			card.button.AutoButtonColor = open
			card.button.Rotation = if selected then -2 else 0
			card.border.Color = color
			card.border.Thickness = if selected then 3 else 1
			card.label.TextColor3 = color
			card.note.TextColor3 = color
		end
	end
end

return DifficultyPicker
