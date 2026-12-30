--!strict
-- A sheet of paper that comes over a menu (OddsPanel, AutoRerollPanel): the menu goes dark, nothing under
-- it can be clicked, "Terug" closes it and so does closing the menu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)

local colors = Theme.post.colors

export type Sheet = {
	paper: Frame,
	setTitle: (text: string) -> (),
	open: () -> (),
	close: () -> (),
}

local MenuSheet = {}

MenuSheet.EDGE = 24 -- pixels kept free left and right
MenuSheet.MARGIN = 24 -- of the menu's board above and below the paper

-- `board`: the menu's board (from PostKit.clipboard or workSurface), already in its ScreenGui.
function MenuSheet.new(board: Frame, name: string): Sheet
	local cover = Instance.new("TextButton")
	cover.Name = name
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
	local paper = PostKit.paper(cover, "Paper", UDim2.fromOffset(28, MenuSheet.MARGIN), UDim2.new(1, -56, 1, -MenuSheet.MARGIN * 2))
	local title = PostKit.text(paper, "Title", "", 30, colors.red, true)
	title.Position = UDim2.fromOffset(MenuSheet.EDGE, 14)
	title.Size = UDim2.new(1, -MenuSheet.EDGE * 2 - 150, 0, 40)
	local back = PostKit.button(paper, "Back", "Terug", UDim2.new(1, -MenuSheet.EDGE - 130, 0, 14), UDim2.fromOffset(130, 40), colors.red)
	local function close()
		cover.Visible = false
	end
	back.Activated:Connect(close)
	local gui = board:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		gui:GetPropertyChangedSignal("Enabled"):Connect(close)
	end
	return {
		paper = paper,
		setTitle = function(text: string)
			title.Text = text
		end,
		open = function()
			cover.Visible = true
		end,
		close = close,
	}
end

-- An empty row for `fillChoices`.
function MenuSheet.row(paper: Frame, name: string, y: number, height: number): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(MenuSheet.EDGE, y)
	row.Size = UDim2.new(1, -MenuSheet.EDGE * 2, 0, height)
	row.Parent = paper
	return row
end

-- Buttons next to each other, the chosen one red.
function MenuSheet.fillChoices(row: Frame, names: { string }, chosen: number, pick: (index: number) -> ())
	PostKit.clear(row)
	local share = 1 / #names
	for index, name in names do
		local button = PostKit.button(row, `Pick{index}`, name, UDim2.new(share * (index - 1), 3, 0, 0), UDim2.new(share, -6, 1, 0), if index == chosen then colors.red else nil)
		button.TextSize = 17
		button.Activated:Connect(function()
			pick(index)
		end)
	end
end

return MenuSheet
