--!strict
-- Defense HUD (top of the screen): the wave number in a burning lantern in the middle, the lighthouse's health on the
-- left and the enemies left on the right, with a status line under the diamond (shoot the bell,
-- countdown to the next wave). The boss bar is match/client/BossHudController. Also the label above
-- the wave bell and the end screen (match/client/MatchEndScreen). Everything is read from
-- ReplicatedStorage attributes written by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Waves = require(ReplicatedStorage.Shared.Config.Waves)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local MatchEndScreen = require(script.Parent.Match.MatchEndScreen)

local Attr = GameState.Attributes
local States = GameState.MatchStates
local colors = Theme.colors

local LANTERN_Y = 80 -- centre of the lantern, pixels from the top
local LANTERN_SIZE = 94 -- side of the rotated square (its diagonal is 1.41 times this)
local GLASS_SIZE = 76
local PANEL_TOP = 52
local PANEL_WIDTH = 272
local PANEL_HEIGHT = 62
local PANEL_GAP = 74 -- pixels from the screen centre to the inner edge of a side panel
local BAR_HEIGHT = 10
local BEAM_WIDTH = 1000
local STATUS_TOP = 156
local END_MENU = "MatchEnd"

local DefenseHudController = {}

local waveLabel: TextLabel
local healthLabel: TextLabel
local healthFill: Frame
local enemiesLabel: TextLabel
local enemiesFill: Frame
local statusLabel: TextLabel
local bellLabel: TextLabel?
local endScreen: MatchEndScreen.EndScreen
local locationLabel: TextLabel

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

-- A side panel with a caption, a big value and a bar. Returns the value label and the bar fill.
local function newSidePanel(parent: Instance, name: string, onLeft: boolean, caption: string, barColor: Color3): (TextLabel, Frame)
	local panel = UiKit.frame(
		parent,
		name,
		colors.panel,
		UDim2.new(0.5, if onLeft then -PANEL_GAP else PANEL_GAP, 0, PANEL_TOP),
		UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
	)
	panel.AnchorPoint = Vector2.new(if onLeft then 1 else 0, 0)
	panel.BackgroundTransparency = 0.12
	UiKit.addRivets(panel)

	local captionLabel = UiKit.label(panel, "Caption", caption, Theme.fonts.body, 21, colors.text)
	captionLabel.Position = UDim2.fromOffset(14, 2)
	captionLabel.Size = UDim2.new(0.6, -14, 0, 40)
	local value = UiKit.label(panel, "Value", "", Theme.fonts.title, 32, colors.text)
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -14, 0, 2)
	value.Size = UDim2.new(0.4, 0, 0, 40)
	value.TextXAlignment = Enum.TextXAlignment.Right

	local bar = UiKit.frame(panel, "Bar", colors.row, UDim2.new(0, 14, 1, -8), UDim2.new(1, -28, 0, BAR_HEIGHT))
	bar.AnchorPoint = Vector2.new(0, 1)
	local fill = UiKit.frame(bar, "Fill", barColor, UDim2.new(), UDim2.fromScale(1, 1))
	return value, fill
end

-- A square standing on its corner, centred on the lantern.
local function newDiamond(gui: ScreenGui, name: string, size: number, color: Color3, transparency: number): Frame
	local diamond = UiKit.frame(gui, name, color, UDim2.new(0.5, 0, 0, LANTERN_Y), UDim2.fromOffset(size, size))
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Rotation = 45
	diamond.BackgroundTransparency = transparency
	return diamond
end

local function buildTop(gui: ScreenGui)
	-- The lighthouse beam behind everything, strongest at the lantern.
	local beam = UiKit.frame(gui, "Beam", colors.waveLight, UDim2.new(0.5, 0, 0, PANEL_TOP - 4), UDim2.fromOffset(BEAM_WIDTH, PANEL_HEIGHT + 8))
	beam.AnchorPoint = Vector2.new(0.5, 0)
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = beam

	healthLabel, healthFill = newSidePanel(gui, "LighthousePanel", true, "Vuurtoren", colors.healthFull)
	enemiesLabel, enemiesFill = newSidePanel(gui, "EnemiesPanel", false, "Vijanden over", colors.kill)

	newDiamond(gui, "GlowOuter", LANTERN_SIZE + 34, colors.wave, 0.88)
	newDiamond(gui, "GlowInner", LANTERN_SIZE + 16, colors.waveLight, 0.8)
	local rim = newDiamond(gui, "LanternRim", LANTERN_SIZE, colors.textStroke, 0)
	UiKit.border(rim, colors.gold, 3)
	local glass = newDiamond(gui, "WaveDiamond", GLASS_SIZE, colors.wave, 0)
	UiKit.gradient(glass, colors.waveLight, colors.wave, 45)

	local waveCaption = UiKit.label(gui, "WaveCaption", "Wave", Theme.fonts.title, 22, colors.buttonText)
	waveCaption.TextXAlignment = Enum.TextXAlignment.Center
	waveCaption.AnchorPoint = Vector2.new(0.5, 1)
	waveCaption.Position = UDim2.new(0.5, 0, 0, LANTERN_Y - 11)
	waveCaption.Size = UDim2.fromOffset(80, 24)
	waveLabel = UiKit.label(gui, "WaveNumber", "", Theme.fonts.title, 50, colors.buttonText)
	waveLabel.TextXAlignment = Enum.TextXAlignment.Center
	waveLabel.AnchorPoint = Vector2.new(0.5, 0)
	waveLabel.Position = UDim2.new(0.5, 0, 0, LANTERN_Y - 16)
	waveLabel.Size = UDim2.fromOffset(80, 50)

	statusLabel = UiKit.label(gui, "Status", "", Theme.fonts.body, 20, colors.text)
	statusLabel.AutomaticSize = Enum.AutomaticSize.X
	statusLabel.BackgroundColor3 = colors.textStroke -- no panel colour: this line has no border
	statusLabel.BackgroundTransparency = 0.25
	statusLabel.AnchorPoint = Vector2.new(0.5, 0)
	statusLabel.Position = UDim2.new(0.5, 0, 0, STATUS_TOP)
	statusLabel.Size = UDim2.fromOffset(0, 32)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = statusLabel
end

-- Top left, under the Roblox buttons: the location and difficulty being played.
local function buildLocationLabel(gui: ScreenGui)
	locationLabel = UiKit.label(gui, "Location", "", Theme.fonts.title, 22, colors.text)
	locationLabel.TextStrokeTransparency = 0.4
	locationLabel.Position = UDim2.fromOffset(24, 66)
	locationLabel.Size = UDim2.fromOffset(260, 56)
	locationLabel.TextYAlignment = Enum.TextYAlignment.Top
	locationLabel.TextWrapped = true
end

-- Text above the wave bell.
local function buildBellLabel()
	local bellModel = workspace:WaitForChild("Map"):WaitForChild("WaveBell")
	local bell = bellModel:WaitForChild("Bell") :: BasePart
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BellHint"
	billboard.Size = UDim2.fromOffset(240, 34)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, bell.Size.Y / 2 + 3, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 250
	billboard.Adornee = bell
	billboard.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local label = UiKit.label(billboard, "Text", "", Theme.fonts.title, 22, colors.gold)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextStrokeColor3 = colors.textStroke
	label.TextStrokeTransparency = 0.4
	label.Size = UDim2.fromScale(1, 1)
	bellLabel = label
end

local function refresh()
	local state = attr(Attr.MatchState, States.Waiting)
	local wave = attr(Attr.Wave, 0)
	local waveCount = attr(Attr.WaveCount, 0)
	local active = attr(Attr.ActiveWaves, 0)
	local bellReady = attr(Attr.BellReady, false)

	waveLabel.Text = tostring(math.max(wave, 1))

	local health = attr(Attr.LighthouseHealth, 0)
	local maxHealth = math.max(attr(Attr.LighthouseMaxHealth, 1), 1)
	local healthFraction = math.clamp(health / maxHealth, 0, 1)
	healthLabel.Text = `{math.ceil(healthFraction * 100)}%`
	UiKit.setBar(healthFill, healthFraction)
	healthFill.BackgroundColor3 = UiKit.healthColor(healthFraction)

	local left = attr(Attr.EnemiesLeft, 0)
	local total = attr(Attr.EnemiesTotal, 0)
	enemiesLabel.Text = tostring(left)
	UiKit.setBar(enemiesFill, if total > 0 then left / total else 0)

	local status = ""
	if state == States.Waiting then
		status = "Schiet op de bel om te beginnen"
	elseif state == States.Playing then
		local pauseEndsAt = attr(Attr.PauseEndsAt, 0)
		if pauseEndsAt > 0 then
			local seconds = math.max(0, math.ceil(pauseEndsAt - workspace:GetServerTimeNow()))
			status = `Wave {wave + 1} over {seconds} s · of schiet op de bel`
		elseif active > 1 then
			status = `{active} waves tegelijk`
		end
	end
	statusLabel.Text = status
	-- The boss bar takes this place while a boss lives.
	statusLabel.Visible = status ~= "" and attr(Attr.BossName, "") == ""

	local label = bellLabel
	if label then
		local wavesLeft = wave < waveCount and (state == States.Waiting or state == States.Playing)
		label.Visible = wavesLeft
		if bellReady then
			label.Text = if state == States.Waiting then "Schiet op de bel" else "Bel: volgende wave"
			label.TextColor3 = colors.gold
		else
			label.Text = `Max. {Waves.maxActiveWaves} waves tegelijk`
			label.TextColor3 = colors.textMuted
		end
	end

	locationLabel.Text = `{attr(Attr.LocationName, "")}  ·  {attr(Attr.DifficultyName, "")}`

	if state == States.Won or state == States.Lost then
		local won = state == States.Won
		endScreen.update({
			won = won,
			title = if won then "Gewonnen!" else "Verloren",
			text = if won then "De vuurtoren houdt stand." else "De vuurtoren is gevallen.",
			stats = {
				{ value = `{wave} / {waveCount}`, caption = "wave" },
				{ value = tostring(attr(Attr.MatchKills, 0)), caption = "verslagen" },
				{ value = `+{UiKit.formatNumber(attr(Attr.MatchCoins, 0))}`, caption = "coins" },
			},
		})
	else
		endScreen.close()
	end
end

function DefenseHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DefenseHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	buildTop(gui)
	buildLocationLabel(gui)
	endScreen = MatchEndScreen.create(END_MENU)
	UiKit.scaleHud(gui)
	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(buildBellLabel)

	ReplicatedStorage.AttributeChanged:Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchUnlocks):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchAttachment):Connect(refresh)
	-- The pause countdown ticks every second without an attribute change.
	local lastSecond = -1
	RunService.Heartbeat:Connect(function()
		local second = math.floor(workspace:GetServerTimeNow())
		if second ~= lastSecond then
			lastSecond = second
			refresh()
		end
	end)
	refresh()
end

return DefenseHudController
