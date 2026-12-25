--!strict
-- The row with the seven levels of a location (Config/DefenseLevels) in the location menu: won ones are
-- green, the chosen one is stamped in red, the rest is grey until the level before it is won.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.post.colors

local GAP = 8 -- pixels between two cards
local CAPTIONS = { Captain = "level", Special = "speciaal", Main = "grote baas" }

type Card = { button: TextButton, border: UIStroke, number: TextLabel, caption: TextLabel }

-- `won` = how many are won. `selected` = nil hides the row (endless mode has no levels).
export type Refresh = (selected: number?, won: number, unlocked: boolean) -> ()

local LevelPicker = {}

function LevelPicker.create(paper: Frame, position: Vector2, size: Vector2, onPick: (number) -> ()): Refresh
	local cards: { Card } = {}
	local count = #DefenseLevels.list
	local width = (size.X - GAP * (count - 1)) / count
	for index, level in DefenseLevels.list do
		local button = Instance.new("TextButton")
		button.Name = `Level{index}`
		button.Text = ""
		button.BorderSizePixel = 0
		button.Position = UDim2.fromOffset(position.X + (index - 1) * (width + GAP), position.Y)
		button.Size = UDim2.fromOffset(width, size.Y)
		button.Parent = paper
		local border = UiKit.border(button, colors.ink, 1)
		local number = PostKit.text(button, "Number", tostring(index), 24, colors.ink, true)
		number.TextXAlignment = Enum.TextXAlignment.Center
		number.Position = UDim2.fromOffset(0, 3)
		number.Size = UDim2.new(1, 0, 0, 28)
		local caption = PostKit.text(button, "Caption", CAPTIONS[level.boss], 14, colors.ink)
		caption.TextXAlignment = Enum.TextXAlignment.Center
		caption.Position = UDim2.fromOffset(0, 30)
		caption.Size = UDim2.new(1, 0, 0, 18)
		cards[index] = { button = button, border = border, number = number, caption = caption }
		button.Activated:Connect(function()
			onPick(index)
		end)
	end

	return function(selected: number?, won: number, unlocked: boolean)
		for index, card in cards do
			local open = unlocked and index <= won + 1
			local isWon = index <= won
			local isSelected = open and index == selected
			local color = if isSelected then colors.red elseif isWon then colors.cream elseif open then colors.ink else colors.inkMuted
			card.button.Visible = selected ~= nil
			card.button.AutoButtonColor = open
			card.button.BackgroundColor3 = if isSelected then colors.note elseif isWon then colors.green elseif open then colors.card else colors.paperDark
			card.button.Rotation = if isSelected then -2 else 0
			card.border.Color = if isWon and not isSelected then colors.ink else color
			card.border.Thickness = if isSelected then 3 else 1
			card.number.TextColor3 = color
			card.caption.TextColor3 = color
		end
	end
end

return LevelPicker
