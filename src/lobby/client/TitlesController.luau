--!strict
-- The button "Titels" (bottom-left on the island, or key Titles.menuKey) and its menu: every title of
-- Config/Titles, how you earn it and how far you are. Click an earned one to wear it above your head.
-- Only asks the server ("SetTitle"); what is earned and worn comes back in attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)
local TitleUtil = require(ReplicatedStorage.Shared.TitleUtil)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Titles"
local EDGE = 24 -- pixels kept free on the paper
local LIST_TOP = 100
local ROW_HEIGHT = 66
local BUTTON_SIZE = Vector2.new(130, 40)
local MARGIN = 24
local OPEN_LEFT = 158 -- next to the sound button

local player = Players.LocalPlayer

type Row = { card: Frame, name: TextLabel, gem: ImageLabel, badge: TextLabel, fill: Frame, count: TextLabel, wear: TextButton }

local TitlesController = {}

local gui: ScreenGui
local menu: Frame
local summary: TextLabel
local rows: { [string]: Row } = {}

-- Earned, or from the shop.
local function hasTitle(title: Titles.Title): boolean
	if ShopUtil.isShopTitle(title) then
		return ShopUtil.hasShopTitle(title, ShopUtil.goods(player), function(passId: string)
			return ShopUtil.hasPass(player, passId)
		end)
	end
	return TitleUtil.decodeEarned(player:GetAttribute(PlayerAttr.Titles))[title.id] == true
end

local function wear(id: string)
	Remotes.get("SetTitle"):FireServer(id)
	SoundPlayer.play("Equip")
end

local function buildRow(list: ScrollingFrame, index: number, title: Titles.Title)
	local level = Titles.levels[title.level]
	local card = PostKit.tile(list, title.id, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
	card.LayoutOrder = index
	local gem = PostKit.gem(card, UDim2.new(0, 31, 0.5, 1), 36, level.tag)

	local name = PostKit.text(card, "Name", title.displayName, 22, colors.ink, true)
	name.Position = UDim2.fromOffset(60, 7)
	name.Size = UDim2.fromOffset(270, 28)
	local badge = PostKit.text(card, "LevelName", level.displayName, 16, level.ink)
	badge.TextXAlignment = Enum.TextXAlignment.Right
	badge.Position = UDim2.new(1, -(BUTTON_SIZE.X + 116), 0, 8)
	badge.Size = UDim2.fromOffset(84, 24)
	local how = PostKit.text(card, "How", title.how, 17, colors.inkMuted)
	how.Position = UDim2.fromOffset(60, 36)
	how.Size = UDim2.new(1, -(BUTTON_SIZE.X + 326), 0, 22)

	local right = BUTTON_SIZE.X + 32 -- taken by the button
	local fill = PostKit.bar(card, UDim2.new(1, -(right + 100), 0, 38), UDim2.fromOffset(100, 16), colors.blue, colors.paperDark)
	local count = PostKit.text(card, "Count", "", 17, colors.ink)
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.Position = UDim2.new(1, -(right + 222), 0, 35)
	count.Size = UDim2.fromOffset(112, 22)

	local button = PostKit.button(card, "Wear", "", UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y))
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.TextSize = 18
	button.Activated:Connect(function()
		if hasTitle(title) then
			wear(if player:GetAttribute(PlayerAttr.Title) == title.id then "" else title.id)
		end
	end)
	rows[title.id] = { card = card, name = name, gem = gem, badge = badge, fill = fill, count = count, wear = button }
end

local function refresh()
	if not gui or not gui.Enabled then
		return
	end
	local stats = TitleUtil.decodeStats(player:GetAttribute(PlayerAttr.TitleStats))
	local worn = player:GetAttribute(PlayerAttr.Title)
	local total, count = 0, 0
	for _, title in Titles.list do
		local row = rows[title.id]
		local has = hasTitle(title)
		local isWorn = has and worn == title.id
		if not ShopUtil.isShopTitle(title) then
			count += 1
			total += if has then 1 else 0
		end
		local value = if has then title.goal else math.min(stats[title.stat] or 0, title.goal)
		row.name.TextColor3 = if has then colors.ink else colors.inkMuted
		row.gem.ImageTransparency = if has then 0 else 0.6
		row.count.Text = `{UiKit.formatNumber(value)}/{UiKit.formatNumber(title.goal)}`
		row.fill.Size = UDim2.fromScale(value / title.goal, 1)
		row.fill.BackgroundColor3 = if has then colors.green else colors.blue
		row.wear.Text = if isWorn then "Afdoen" elseif has then "Dragen" else "Nog niet"
		PostKit.setEnabled(row.wear, has, if isWorn then colors.green else colors.enamel)
		row.card.BackgroundColor3 = if isWorn then colors.note else colors.card
	end
	summary.Text = `{total} van {count} verdiend. Elke nieuwe titel geeft {Titles.rewardScrap} Schroot. Anderen zien hem boven je hoofd.`
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "TitlesMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local board, paper = PostKit.clipboard(gui, Titles.menuSize, "Titels")
	menu = board
	summary = PostKit.text(paper, "Summary", "", 17, colors.inkMuted)
	summary.Position = UDim2.fromOffset(EDGE, 58)
	summary.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	local list = PostKit.list(paper, "List", UDim2.fromOffset(EDGE - 4, LIST_TOP), UDim2.new(1, -EDGE * 2 + 8, 1, -LIST_TOP - 16))
	for index, title in Titles.list do
		buildRow(list, index, title)
	end
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			refresh()
			UiKit.popIn(menu)
		end
	end)
end

-- Not on top of another menu.
local function toggle()
	if MenuStack.isOpen(MENU_NAME) or not MenuStack.isAnyOpen() then
		MenuStack.toggle(MENU_NAME)
	end
end

function TitlesController:Start()
	build()
	local buttonGui = Instance.new("ScreenGui")
	buttonGui.Name = "TitlesButton"
	buttonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	buttonGui.ResetOnSpawn = false
	local button = PostKit.button(buttonGui, "Open", "", UDim2.new(0, OPEN_LEFT, 1, -MARGIN), UDim2.fromOffset(124, 42))
	button.AnchorPoint = Vector2.new(0, 1)
	button.TextSize = 18
	Controls.caption(button, "Titels", "titles", Titles.menuKey)
	Controls.follow(function()
		local touch = Controls.isTouch()
		button.AnchorPoint = Vector2.new(0, if touch then 0 else 1)
		button.Size = if touch then ControlsConfig.touch.lobbyButton else UDim2.fromOffset(124, 42)
		button.Position = if touch then UDim2.fromOffset(ControlsConfig.touch.lobbyLeft + ControlsConfig.touch.lobbyStep * 1, ControlsConfig.touch.lobbyTop) else UDim2.new(0, OPEN_LEFT, 1, -MARGIN)
	end)
	button.Activated:Connect(toggle)
	UiKit.scaleHud(buttonGui)
	buttonGui.Parent = player:WaitForChild("PlayerGui")

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		-- The controller moves through an open menu with the same buttons, so there it only opens.
		if not gameProcessed and Controls.is(input, "titles", Titles.menuKey) and (input.KeyCode == Titles.menuKey or not MenuStack.isAnyOpen()) then
			toggle()
		end
	end)
	for _, attribute in { PlayerAttr.Passes, PlayerAttr.Titles, PlayerAttr.Title, PlayerAttr.TitleStats } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
end

return TitlesController
