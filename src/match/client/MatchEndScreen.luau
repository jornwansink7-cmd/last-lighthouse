--!strict
-- The end screen of a match (all modes): a clipboard with the result and a stamp, three stat cards,
-- what it unlocked, a photo of what you won (the attachment of Defense, the chest of Story), and the buttons "Opnieuw spelen",
-- "Terug naar eiland" and sometimes one for the next level. The HUD of the mode fills it; the buttons only send requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local ChestModels = require(ReplicatedStorage.Shared.ChestModels)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local BOARD = Vector2.new(780, 540) -- with an attachment; lower without one
local EDGE = 28 -- pixels kept free on the paper
local STAT_COUNT = 3
local BUTTON_GAP = 16
local ROW_Y = 186 -- the attachment and what was unlocked
local ROW_HEIGHT = 208
local PHOTO_WIDTH = 210
local UNLOCK_LINE, UNLOCK_SPACE = 24, 40 -- height of the green card without a photo: per line, and around them
local VIEW_ANGLE, VIEW_HEIGHT = 0.7, 0.35 -- how you look at the attachment

export type Result = {
	won: boolean,
	title: string,
	text: string,
	stamp: string?, -- instead of VOLBRACHT or MISLUKT
	stats: { { value: string, caption: string } }, -- three of them
	nextText: string?, -- shows a button with this text that plays the next level (RestartMatch "Next")
}

export type EndScreen = {
	update: (Result) -> (), -- fills the screen and opens it
	close: () -> (),
}

local STAT_COLORS = { colors.enamel, colors.red, colors.brass }

local MatchEndScreen = {}

local function newButton(paper: Frame, name: string, text: string, color: Color3, remoteName: string, argument: string?): TextButton
	local button = PostKit.button(paper, name, text, UDim2.new(), UDim2.new(), color)
	button.AnchorPoint = Vector2.new(0, 1)
	button.Modal = true -- frees the mouse in first person
	button.Activated:Connect(function()
		Remotes.get(remoteName):FireServer(argument)
	end)
	return button
end

-- Side by side at the bottom, all as wide.
local function placeButtons(buttons: { TextButton })
	local count = #buttons
	local width = (BOARD.X - 36 - EDGE * 2 - BUTTON_GAP * (count - 1)) / count
	for index, button in buttons do
		button.Position = UDim2.new(0, EDGE + (index - 1) * (width + BUTTON_GAP), 1, -20)
		button.Size = UDim2.fromOffset(width, 62)
		button.TextSize = if count > 2 then 20 else 23
	end
end

-- Puts the attachment in the window of the photo, once its model is there.
local function showAttachment(window: ViewportFrame, attachment: AttachmentUtil.Attachment)
	window:ClearAllChildren()
	task.spawn(function()
		-- The attachments load together with a weapon.
		WeaponModels.load("Pistol", Viewmodel.loadTimeout)
		local pieces = WeaponModels.buildAttachment(attachment.slot, attachment.rarity, AttachmentUtil.tierOf(attachment))
		if pieces then
			ModelWindow.show(window, ModelWindow.fromPieces(pieces), VIEW_ANGLE, VIEW_HEIGHT)
		end
	end)
end

-- The chest of the stage, once its model is there.
local function showChest(window: ViewportFrame, stage: number)
	window:ClearAllChildren()
	task.spawn(function()
		if ChestModels.load(stage, Viewmodel.loadTimeout) then
			ChestModels.show(window, stage)
		end
	end)
end

function MatchEndScreen.create(menuName: string): EndScreen
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = menuName
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local menu, paper = PostKit.clipboard(gui, BOARD, "")
	menu:SetAttribute(UiKit.WHOLE, true) -- the buttons may not hide under the edge of a phone
	local title = paper:FindFirstChild("Title") :: TextLabel
	title.TextSize = 40
	title.Position = UDim2.fromOffset(EDGE, 16)
	title.Size = UDim2.new(1, -EDGE * 2, 0, 44)
	local text = PostKit.text(paper, "Text", "", 19, colors.inkMuted)
	text.Position = UDim2.fromOffset(EDGE, 62)
	text.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	local stamp: TextLabel? = nil

	local values: { TextLabel } = {}
	local captions: { TextLabel } = {}
	for index = 1, STAT_COUNT do
		local width = (BOARD.X - 36 - EDGE * 2 - 24) / STAT_COUNT
		local value, caption = PostKit.statCard(paper, `Stat{index}`, UDim2.fromOffset(EDGE + (index - 1) * (width + 12), 98), UDim2.fromOffset(width, 72), STAT_COLORS[index])
		values[index] = value
		captions[index] = caption
	end

	local photo, window = PostKit.photo(paper, "Photo", UDim2.fromOffset(EDGE, ROW_Y), UDim2.fromOffset(PHOTO_WIDTH, ROW_HEIGHT))
	local attachmentView = ModelWindow.new(window, "Attachment")
	attachmentView.Size = UDim2.fromScale(1, 1)
	local reward = Instance.new("Frame")
	reward.Name = "Reward"
	reward.BackgroundTransparency = 1
	reward.Position = UDim2.fromOffset(EDGE + PHOTO_WIDTH + 20, ROW_Y)
	reward.Size = UDim2.new(1, -EDGE * 2 - PHOTO_WIDTH - 20, 0, 90)
	reward.Parent = paper
	local rewardCaption = PostKit.text(reward, "Caption", "", 16, colors.inkMuted)
	rewardCaption.Size = UDim2.new(1, 0, 0, 20)
	local rewardName = PostKit.text(reward, "Name", "", 26, colors.red, true)
	rewardName.Position = UDim2.fromOffset(0, 22)
	rewardName.Size = UDim2.new(1, -70, 0, 34)
	local rewardText = PostKit.text(reward, "Text", "", 18, colors.ink)
	rewardText.Position = UDim2.fromOffset(0, 58)
	rewardText.Size = UDim2.new(1, 0, 0, 24)
	local rewardTier = PostKit.tierBadge(reward, "F", colors.brass, UDim2.new(1, -56, 0, 22), UDim2.fromOffset(56, 32))

	-- What winning unlocked, on a card with a green stripe.
	local unlockCard = UiKit.frame(paper, "Unlocks", colors.card, UDim2.new(), UDim2.new())
	UiKit.frame(unlockCard, "Stripe", colors.green, UDim2.fromOffset(0, 4), UDim2.new(0, 6, 1, -8))
	Relief.raise(unlockCard)
	local unlocks = PostKit.text(unlockCard, "Text", "", 18, colors.green)
	unlocks.TextWrapped = true
	unlocks.TextScaled = true
	unlocks.Position = UDim2.fromOffset(16, 8)
	unlocks.Size = UDim2.new(1, -32, 1, -16)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 18
	limit.Parent = unlocks

	local again = newButton(paper, "PlayAgain", "Opnieuw spelen", colors.enamel, "RestartMatch")
	local onwards = newButton(paper, "PlayNext", "", colors.green, "RestartMatch", "Next")
	local back = newButton(paper, "ReturnToLobby", "Terug naar eiland", colors.red, "ReturnToLobby")

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(menuName, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		end
	end, { stays = true })

	return {
		update = function(result: Result)
			title.Text = result.title
			title.TextColor3 = if result.won then colors.ink else colors.red
			text.Text = result.text
			for index, stat in result.stats do
				values[index].Text = stat.value
				captions[index].Text = stat.caption
			end
			onwards.Visible = result.nextText ~= nil
			onwards.Text = result.nextText or ""
			placeButtons(if result.nextText then { again, onwards, back } else { again, back })
			local unlockText = player:GetAttribute(PlayerAttr.MatchUnlocks)
			unlocks.Text = if result.won and typeof(unlockText) == "string" then unlockText else ""
			unlockCard.Visible = unlocks.Text ~= ""
			local item = AttachmentUtil.decodeReward(player:GetAttribute(PlayerAttr.MatchAttachment))
			local chest = ChestUtil.decodeReward(player:GetAttribute(PlayerAttr.MatchChest))
			local hasPhoto = item ~= nil or chest ~= nil
			photo.Visible = hasPhoto
			reward.Visible = hasPhoto
			-- Beside the photo, or over the whole width without one.
			local left = if hasPhoto then EDGE + PHOTO_WIDTH + 20 else EDGE
			local top = if hasPhoto then ROW_Y + 100 else ROW_Y
			unlockCard.Position = UDim2.fromOffset(left, top)
			-- The board is only as high as needed.
			local rowHeight = ROW_HEIGHT
			if not hasPhoto then
				local _, breaks = string.gsub(unlocks.Text, "\n", "")
				rowHeight = if unlockCard.Visible then UNLOCK_SPACE + (breaks + 1) * UNLOCK_LINE else 0
			end
			unlockCard.Size = UDim2.new(1, -left - EDGE, 0, ROW_Y + rowHeight - top)
			menu.Size = UDim2.fromOffset(BOARD.X, BOARD.Y - ROW_HEIGHT + rowHeight)
			if item then
				local attachment = item.attachment
				rewardCaption.Text = if item.scrapCoins > 0 then "Je inventaris is vol: ontmanteld" else "Nieuw attachment"
				rewardName.Text = AttachmentUtil.title(attachment)
				rewardText.Text = if item.scrapCoins > 0 then `+{UiKit.formatNumber(item.scrapCoins)} coins` else AttachmentUtil.describe(attachment)
				rewardTier.Text = AttachmentUtil.tierOf(attachment)
				rewardTier.BackgroundColor3 = AttachmentUtil.tierColor(attachment)
			elseif chest then
				rewardCaption.Text = "Jouw beloning"
				rewardName.Text = `{if chest.count > 1 then `{chest.count}× ` else ""}{ChestUtil.displayName(chest.stage, chest.difficultyId)}`
				rewardText.Text = `Open {if chest.count > 1 then "ze" else "hem"} bij de smid op je eiland!`
			end
			rewardTier.Visible = item ~= nil
			if not MenuStack.isOpen(menuName) then
				MenuStack.open(menuName)
				if stamp then
					stamp:Destroy()
				end
				stamp = PostKit.stamp(
					paper,
					result.stamp or (if result.won then "VOLBRACHT" else "MISLUKT"),
					UDim2.new(1, -112, 0, 50),
					UDim2.fromOffset(160, 44),
					true
				)
				if hasPhoto then
					if item then
						showAttachment(attachmentView, item.attachment)
					elseif chest then
						showChest(attachmentView, chest.stage)
					end
					SoundPlayer.play("Loot")
					PostKit.sway(photo)
				end
			end
		end,
		close = function()
			MenuStack.close(menuName)
		end,
	}
end

return MatchEndScreen
