--!strict
-- Small UI pieces for the search minigames (story/client/Search): everything lies on a sheet of paper
-- on a clipboard, the instruments are enamel plates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.post.colors
local LAMP, LAMP_STEP = 20, 30
local INSET = 7 -- pixels between the edge of a plate and what moves on it

local SearchPanel = {}
SearchPanel.colors = colors

export type Finish = (success: boolean, value: any?) -> ()
export type Game = (panel: Frame, data: { [string]: any }, finish: Finish) -> () -> ()

local function centered(label: TextLabel, y: number, height: number): TextLabel
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextWrapped = true
	label.Position = UDim2.fromOffset(20, y)
	label.Size = UDim2.new(1, -40, 0, height)
	return label
end

-- The name of the game, in typewriter letters under the clip.
function SearchPanel.title(parent: Instance, text: string): TextLabel
	return centered(PostKit.text(parent, "Title", text, 30, colors.ink, true), 22, 40)
end

function SearchPanel.text(parent: Instance, name: string, text: string, size: number, y: number): TextLabel
	return centered(PostKit.text(parent, name, text, size, colors.ink), y, size + 12)
end

-- An enamel plate over the width of the sheet; put needles and zones in the frame this returns.
function SearchPanel.plate(parent: Instance, name: string, y: number, height: number): Frame
	local plate = PostKit.plate(parent, name, UDim2.fromOffset(40, y), UDim2.new(1, -80, 0, height))
	local inside = UiKit.frame(plate, "Inside", colors.enamel, UDim2.fromOffset(INSET, INSET), UDim2.new(1, -INSET * 2, 1, -INSET * 2))
	return inside
end

-- A row of lamps that turn green one by one. `y`: their middle. Returns how to set how many are lit.
function SearchPanel.lamps(parent: Instance, count: number, y: number): (lit: number) -> ()
	local stones: { Frame } = {}
	for index = 1, count do
		stones[index] = PostKit.stone(parent, UDim2.new(0.5, (index - (count + 1) / 2) * LAMP_STEP, 0, y), LAMP, "")
	end
	local function set(lit: number)
		for index, stone in stones do
			stone.BackgroundColor3 = if index <= lit then colors.green else colors.inkMuted
		end
	end
	set(0)
	return set
end

function SearchPanel.button(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, color: Color3?): TextButton
	local button = PostKit.button(parent, name, text, position, size, color)
	button.TextSize = math.floor(size.Y.Offset * 0.46)
	return button
end

return SearchPanel
