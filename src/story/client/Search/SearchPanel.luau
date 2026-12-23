--!strict
-- Small UI pieces for the search minigames (story/client/Search).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.colors

local SearchPanel = {}

export type Finish = (success: boolean, value: any?) -> ()
export type Game = (panel: Frame, data: { [string]: any }, finish: Finish) -> () -> ()

function SearchPanel.text(parent: Instance, name: string, text: string, size: number, y: number, color: Color3?): TextLabel
	local label = UiKit.label(parent, name, text, Theme.fonts.body, size, color or colors.text)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Position = UDim2.new(0, 20, 0, y)
	label.Size = UDim2.new(1, -40, 0, size + 10)
	label.TextWrapped = true
	return label
end

function SearchPanel.bar(parent: Instance, name: string, y: number, height: number): Frame
	local bar = UiKit.frame(parent, name, colors.woodDark, UDim2.new(0, 40, 0, y), UDim2.new(1, -80, 0, height))
	UiKit.border(bar, colors.goldDark, 2)
	return bar
end

function SearchPanel.button(parent: Instance, name: string, text: string, position: UDim2, size: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.BackgroundColor3 = colors.button
	button.TextColor3 = colors.buttonText
	button.FontFace = Theme.fonts.title
	button.TextSize = math.floor(size.Y.Offset * 0.55)
	button.Text = text
	button.Position = position
	button.Size = size
	button.AutoButtonColor = true
	button.Parent = parent
	UiKit.border(button, colors.goldDark, 2)
	return button
end

return SearchPanel
