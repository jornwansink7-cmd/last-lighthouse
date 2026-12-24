--!strict
-- The assignments menu at the notice board (opens when the server sends "OpenQuests"): today's three
-- assignments with their progress and reward, a button to fetch the Schroot, one to swap (once a day)
-- and the time until there are new ones. Only asks the server; the result comes back in the Quests and
-- Scrap attributes. Walking away closes it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local QuestUtil = require(ReplicatedStorage.Shared.QuestUtil)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "Quests"
local PADDING = 20
local HEADER_HEIGHT = 92
local FOOTER_HEIGHT = 44
local CARD_GAP = 10
local BUTTON_WIDTH = 170

local player = Players.LocalPlayer

type Card = {
	frame: Frame,
	stripe: Frame,
	tier: TextLabel,
	title: TextLabel,
	fill: Frame,
	count: TextLabel,
	reward: TextLabel,
	claim: TextButton,
	swap: TextButton,
}

local QuestMenuController = {}

local gui: ScreenGui
local menu: Frame
local scrapLabel: TextLabel
local footer: TextLabel
local cards: { Card } = {}
local shownList: { QuestUtil.Quest } = {}

local function state(): QuestUtil.State
	return QuestUtil.decode(player:GetAttribute(PlayerAttr.Quests))
end

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = UiKit.label(parent, "Label", text, font, size, color)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	return label
end

local function newButton(parent: Instance, name: string, text: string, y: number, height: number, textSize: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -14, 0, y)
	button.Size = UDim2.fromOffset(BUTTON_WIDTH, height)
	button.BackgroundColor3 = colors.button
	button.FontFace = Theme.fonts.title
	button.TextSize = textSize
	button.TextColor3 = colors.buttonText
	button.Text = text
	button.Parent = parent
	return button
end

local function buildCard(index: number, height: number): Card
	local frame = UiKit.frame(menu, `Quest{index}`, colors.row, UDim2.fromOffset(PADDING, HEADER_HEIGHT + (index - 1) * (height + CARD_GAP)), UDim2.new(1, -2 * PADDING, 0, height))
	local stripe = UiKit.frame(frame, "Stripe", colors.gold, UDim2.new(), UDim2.new(0, 6, 1, 0))
	local textWidth = -(24 + BUTTON_WIDTH + 34)
	local tier = newLabel(frame, "", Theme.fonts.title, 18, colors.gold)
	tier.Position = UDim2.fromOffset(24, 10)
	tier.Size = UDim2.new(0.4, 0, 0, 20)
	local title = newLabel(frame, "", Theme.fonts.title, 26, colors.text)
	title.Position = UDim2.fromOffset(24, 32)
	title.Size = UDim2.new(1, textWidth, 0, 30)
	local track = UiKit.frame(frame, "Track", colors.woodDark, UDim2.fromOffset(24, 74), UDim2.new(1, textWidth - 90, 0, 16))
	UiKit.border(track, colors.goldDark, 1)
	local fill = UiKit.frame(track, "Fill", colors.gold, UDim2.new(), UDim2.fromScale(0, 1))
	local count = newLabel(frame, "", Theme.fonts.title, 20, colors.text)
	count.AnchorPoint = Vector2.new(1, 0)
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.Position = UDim2.new(1, -(BUTTON_WIDTH + 34), 0, 70)
	count.Size = UDim2.fromOffset(84, 24)
	local reward = newLabel(frame, "", Theme.fonts.title, 22, colors.scrap)
	reward.AnchorPoint = Vector2.new(1, 0)
	reward.TextXAlignment = Enum.TextXAlignment.Center
	reward.Position = UDim2.new(1, -14, 0, 8)
	reward.Size = UDim2.fromOffset(BUTTON_WIDTH, 24)

	local claim = newButton(frame, "Claim", "Ophalen", 36, 38, 22)
	local swap = newButton(frame, "Swap", "Wisselen", 84, 26, 17)
	swap.BackgroundColor3 = colors.panel
	swap.TextColor3 = colors.gold
	claim.Activated:Connect(function()
		local quest = state().list[index]
		if quest and QuestUtil.isReady(quest) then
			Remotes.get("ClaimQuest"):FireServer(index)
		end
	end)
	swap.Activated:Connect(function()
		Remotes.get("SwapQuest"):FireServer(index)
	end)
	return { frame = frame, stripe = stripe, tier = tier, title = title, fill = fill, count = count, reward = reward, claim = claim, swap = swap }
end

local function refresh()
	if not gui then
		return
	end
	local current = state()
	local scrap = player:GetAttribute(PlayerAttr.Scrap)
	scrapLabel.Text = `Schroot: {UiKit.formatNumber(if typeof(scrap) == "number" then scrap else 0)}`
	for index, card in cards do
		local quest = current.list[index]
		local config = if quest then Quests.byId[quest.id] else nil
		card.frame.Visible = config ~= nil
		if not quest or not config then
			continue
		end
		local tier = Quests.tiers[config.tier]
		local done, ready = QuestUtil.isDone(quest), QuestUtil.isReady(quest)
		card.stripe.BackgroundColor3 = tier.color
		card.tier.Text = tier.displayName
		card.tier.TextColor3 = tier.color
		card.title.Text = config.text
		card.title.TextColor3 = if quest.claimed then colors.textMuted else colors.text
		card.count.Text = `{quest.progress}/{config.goal}`
		card.fill.BackgroundColor3 = if done then colors.good else colors.gold
		UiKit.setBar(card.fill, quest.progress / config.goal)
		card.reward.Text = `{tier.scrap} Schroot`
		card.claim.Text = if quest.claimed then "Opgehaald" elseif ready then "Ophalen" else "Nog bezig"
		card.claim.BackgroundColor3 = if ready then colors.button else colors.buttonDisabled
		card.claim.TextColor3 = if ready then colors.buttonText else colors.textMuted
		card.claim.AutoButtonColor = ready
		card.swap.Visible = not done and current.swaps < Quests.swapsPerDay
		-- What changed while the menu is open.
		local before = shownList[index]
		if MenuStack.isOpen(MENU_NAME) and before then
			if before.id ~= quest.id then
				UiKit.flash(card.frame, colors.info)
			elseif quest.claimed and not before.claimed then
				UiKit.flash(card.frame, colors.good)
				SoundPlayer.play("QuestClaim")
			end
		end
	end
	shownList = current.list
end

local function showTime()
	local left = QuestUtil.secondsLeft(workspace:GetServerTimeNow())
	local hours, minutes = math.floor(left / 3600), math.floor(left % 3600 / 60)
	local again = if hours > 0 then `{hours} uur en {minutes} min` else `{minutes + 1} min`
	footer.Text = `Nieuwe opdrachten over {again}. Klaar maar niet opgehaald? Dan krijg je je Schroot dan vanzelf.`
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "QuestMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local size = Lobby.questMenuSize
	menu = UiKit.menuBoard(gui, size)
	local title = newLabel(menu, "Opdrachten", Theme.fonts.title, 40, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 8)
	title.Size = UDim2.new(0.6, 0, 0, 46)
	local hint = newLabel(menu, "Elke dag drie nieuwe. Eén keer per dag mag je er een wisselen.", Theme.fonts.body, 18, colors.text)
	hint.Position = UDim2.fromOffset(PADDING, 54)
	hint.Size = UDim2.new(0.7, -PADDING, 0, 26)
	scrapLabel = newLabel(menu, "", Theme.fonts.title, 22, colors.scrap)
	scrapLabel.TextXAlignment = Enum.TextXAlignment.Right
	scrapLabel.AnchorPoint = Vector2.new(1, 0)
	scrapLabel.Position = UDim2.new(1, -PADDING, 0, 54)
	scrapLabel.Size = UDim2.new(0.3, -PADDING, 0, 26)
	footer = newLabel(menu, "", Theme.fonts.body, 17, colors.textMuted)
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, PADDING, 1, -10)
	footer.Size = UDim2.new(1, -2 * PADDING, 0, 24)
	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	local count = #Quests.tierOrder
	local height = math.floor((size.Y - HEADER_HEIGHT - FOOTER_HEIGHT - (count - 1) * CARD_GAP) / count)
	for index = 1, count do
		table.insert(cards, buildCard(index, height))
	end
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			shownList = {}
			refresh()
			showTime()
			UiKit.popIn(menu)
		end
	end)
end

function QuestMenuController:Start()
	build()
	player:GetAttributeChangedSignal(PlayerAttr.Quests):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Scrap):Connect(refresh)
	Remotes.get("OpenQuests").OnClientEvent:Connect(function()
		MenuStack.open(MENU_NAME)
	end)
	RunService.Heartbeat:Connect(function()
		if not MenuStack.isOpen(MENU_NAME) then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - LobbyModels.questBoard.position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude > Quests.menuDistance then
				MenuStack.close(MENU_NAME)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			if MenuStack.isOpen(MENU_NAME) then
				showTime()
			end
		end
	end)
end

return QuestMenuController
