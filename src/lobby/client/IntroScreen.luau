--!strict
-- What lies over the picture of the opening film: black bars, the sentence at the bottom, the title,
-- fading to black, eyelids and the skip button. IntroController tells it what to show.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Intro = require(ReplicatedStorage.Shared.Config.Intro)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local BAR = 0.11 -- share of the screen each black bar takes
local FADE = 0.35 -- seconds a sentence takes to come and go
local BLACK = Color3.new(0, 0, 0)

local colors = Theme.post.colors

export type Screen = {
	gui: ScreenGui,
	black: (amount: number) -> (), -- 0..1
	eyes: (open: number) -> (), -- 0 = closed, 1 = open
	title: (shown: number) -> (), -- 0..1
	line: (lines: { Intro.Line }, t: number) -> (),
	sure: (asking: boolean) -> (),
	destroy: () -> (),
}

local IntroScreen = {}

function IntroScreen.build(name: string, onClick: () -> ()): Screen
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 50

	local lids: { Frame } = {}
	for index, anchor in { 0, 1 } do
		local lid = UiKit.frame(gui, `Lid{index}`, BLACK, UDim2.fromScale(0, anchor), UDim2.fromScale(1, 0))
		lid.AnchorPoint = Vector2.new(0, anchor)
		lids[index] = lid
	end
	local cover = UiKit.frame(gui, "Black", BLACK, UDim2.new(), UDim2.fromScale(1, 1))
	cover.ZIndex = 2
	for index, anchor in { 0, 1 } do
		local bar = UiKit.frame(gui, `Bar{index}`, BLACK, UDim2.fromScale(0, anchor), UDim2.fromScale(1, BAR))
		bar.AnchorPoint = Vector2.new(0, anchor)
		bar.ZIndex = 3
	end

	local function text(labelName: string, y: number, height: number, typed: boolean?): TextLabel
		local label = PostKit.text(gui, labelName, "", 26, colors.cream, typed)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, y)
		label.Size = UDim2.fromScale(0.9, height)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextWrapped = true
		label.ZIndex = 4
		return label
	end
	local caption = text("Line", 1 - BAR / 2, BAR)
	local title = text("Title", 0.48, 0.2, true)
	title.Text = Intro.title

	local catcher = Instance.new("TextButton")
	catcher.Name = "Skip"
	catcher.Modal = true -- frees the mouse in first person
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.ZIndex = 5
	catcher.Parent = gui
	catcher.Activated:Connect(onClick)
	local hint = PostKit.text(gui, "Hint", "", 16, colors.creamMuted)
	hint.AnchorPoint = Vector2.new(1, 0.5)
	hint.Position = UDim2.new(1, -28, BAR / 2, 0)
	hint.Size = UDim2.fromScale(0.5, BAR)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.ZIndex = 4

	local function sure(asking: boolean)
		hint.Text = if asking then Intro.skipSureText else Intro.skipText
		hint.TextColor3 = if asking then colors.note else colors.creamMuted
	end
	sure(false)

	-- Readable on a phone, not huge on a tv
	local function resize()
		local height = workspace.CurrentCamera.ViewportSize.Y
		caption.TextSize = math.clamp(math.floor(height * 0.042), 17, 38)
		title.TextSize = math.clamp(math.floor(height * 0.1), 36, 96)
		hint.TextSize = math.clamp(math.floor(height * 0.026), 14, 24)
	end
	resize()
	local resized = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return {
		gui = gui,
		black = function(amount: number)
			cover.BackgroundTransparency = 1 - math.clamp(amount, 0, 1)
		end,
		eyes = function(open: number)
			for _, lid in lids do
				lid.Size = UDim2.fromScale(1, 0.5 * (1 - math.clamp(open, 0, 1)))
			end
		end,
		title = function(shown: number)
			title.TextTransparency = 1 - math.clamp(shown, 0, 1)
		end,
		line = function(lines: { Intro.Line }, t: number)
			local shown = 0
			for _, line in lines do
				if t >= line.at and t < line.till then
					caption.Text = line.text
					shown = math.min((t - line.at) / FADE, (line.till - t) / FADE, 1)
				end
			end
			caption.TextTransparency = 1 - shown
		end,
		sure = sure,
		destroy = function()
			resized:Disconnect()
			gui:Destroy()
		end,
	}
end

return IntroScreen
