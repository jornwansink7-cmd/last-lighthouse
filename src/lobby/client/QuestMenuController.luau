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
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local QuestUtil = require(ReplicatedStorage.Shared.QuestUtil)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Quests"
local EDGE = 24 -- pixels kept free on the paper
local HEADER_HEIGHT = 96
local FOOTER_HEIGHT = 40
local CARD_GAP = 14
local BUTTON_WIDTH = 170

local player = Players.LocalPlayer

type Card = {
	frame: Frame,
	tier: TextLabel,
	title: TextLabel,
	fill: Frame,
	count: TextLabel,
	reward: TextLabel,
	claim: TextButton,
	swap: TextButton,
	stamp: TextLabel?, -- once the reward is fetched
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

local function buildCard(paper: Frame, index: number, height: number): Card
	local frame = PostKit.tile(paper, `Quest{index}`, UDim2.fromOffset(EDGE, HEADER_HEIGHT + (index - 1) * (height + CARD_GAP)), UDim2.new(1, -EDGE * 2, 0, height))
	PostKit.pin(frame)
	local textWidth = -(20 + BUTTON_WIDTH + 40)
	local tier = PostKit.tierBadge(frame, "", colors.green, UDim2.fromOffset(20, 14), UDim2.fromOffset(96, 24))
	local title = PostKit.text(frame, "Title", "", 23, colors.ink)
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Position = UDim2.fromOffset(20, 44)
	title.Size = UDim2.new(1, textWidth, 0, 28)
	local fill = PostKit.bar(frame, UDim2.fromOffset(20, 85), UDim2.new(1, textWidth - 90, 0, 19), colors.blue, colors.paperDark)
	local count = PostKit.text(frame, "Count", "", 21, colors.ink, true)
	count.AnchorPoint = Vector2.new(1, 0)
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.Position = UDim2.new(1, -(BUTTON_WIDTH + 40), 0, 82)
	count.Size = UDim2.fromOffset(84, 24)
	local left = UDim2.new(1, -(BUTTON_WIDTH + 16), 0, 0)
	local reward = PostKit.text(frame, "Reward", "", 22, colors.red, true)
	reward.TextXAlignment = Enum.TextXAlignment.Center
	reward.Position = left + UDim2.fromOffset(0, 10)
	reward.Size = UDim2.fromOffset(BUTTON_WIDTH, 26)
	local mark = Relief.icon(reward, "Icon", UiImages.sprites.scrap, UDim2.new(0, 40, 0.5, -1), UDim2.fromOffset(28, 30))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)

	local claim = PostKit.button(frame, "Claim", "Ophalen", left + UDim2.fromOffset(0, 40), UDim2.fromOffset(BUTTON_WIDTH, 40), colors.red)
	local swap = PostKit.button(frame, "Swap", "Wisselen", left + UDim2.fromOffset(0, 85), UDim2.fromOffset(BUTTON_WIDTH, 32))
	swap.TextSize = 16
	claim.Activated:Connect(function()
		local quest = state().list[index]
		if quest and QuestUtil.isReady(quest) then
			Remotes.get("ClaimQuest"):FireServer(index)
		end
	end)
	swap.Activated:Connect(function()
		Remotes.get("SwapQuest"):FireServer(index)
	end)
	return { frame = frame, tier = tier, title = title, fill = fill, count = count, reward = reward, claim = claim, swap = swap, stamp = nil }
end

local function refresh()
	if not gui then
		return
	end
	local current = state()
	local scrap = player:GetAttribute(PlayerAttr.Scrap)
	scrapLabel.Text = UiKit.formatNumber(if typeof(scrap) == "number" then scrap else 0)
	for index, card in cards do
		local quest = current.list[index]
		local config = if quest then Quests.byId[quest.id] else nil
		card.frame.Visible = config ~= nil
		if not quest or not config then
			continue
		end
		local tier = Quests.tiers[config.tier]
		local done, ready = QuestUtil.isDone(quest), QuestUtil.isReady(quest)
		card.tier.Text = tier.displayName
		card.tier.BackgroundColor3 = tier.color
		card.title.Text = config.text
		card.title.TextColor3 = if quest.claimed then colors.inkMuted else colors.ink
		card.count.Text = `{quest.progress}/{config.goal}`
		card.fill.BackgroundColor3 = if done then colors.green else colors.blue
		UiKit.setBar(card.fill, quest.progress / config.goal)
		card.reward.Text = `+{tier.scrap}`
		card.claim.Text = if ready then "Ophalen" else "Nog bezig"
		card.claim.Visible = not quest.claimed
		PostKit.setEnabled(card.claim, ready, colors.red)
		card.swap.Visible = not done and current.swaps < Quests.swapsPerDay
		-- What changed while the menu is open.
		local before = shownList[index]
		if quest.claimed and not card.stamp then
			local fresh = before ~= nil and not before.claimed
			card.stamp = PostKit.stamp(card.frame, "OPGEHAALD", UDim2.new(1, -(BUTTON_WIDTH / 2 + 16), 0, 74), UDim2.fromOffset(150, 40), fresh)
		elseif not quest.claimed and card.stamp then
			card.stamp:Destroy()
			card.stamp = nil
		end
		if MenuStack.isOpen(MENU_NAME) and before then
			if before.id ~= quest.id then
				UiKit.flash(card.frame, colors.blue)
			elseif quest.claimed and not before.claimed then
				UiKit.flash(card.frame, colors.green)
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local size = Lobby.questMenuSize
	local board, paper = PostKit.clipboard(gui, size, "Opdrachten")
	menu = board
	local hint = PostKit.text(paper, "Hint", "Elke dag drie nieuwe. Eén keer per dag mag je er een wisselen.", 17, colors.inkMuted)
	hint.Position = UDim2.fromOffset(EDGE, 56)
	hint.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	scrapLabel = PostKit.purse(board, "Scrap")
	footer = PostKit.text(paper, "Footer", "", 16, colors.inkMuted)
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, EDGE, 1, -8)
	footer.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)

	local count = #Quests.tierOrder
	local height = math.floor((size.Y - 44 - HEADER_HEIGHT - FOOTER_HEIGHT - (count - 1) * CARD_GAP) / count)
	for index = 1, count do
		table.insert(cards, buildCard(paper, index, height))
	end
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
