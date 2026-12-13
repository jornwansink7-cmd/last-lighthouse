--!strict
-- The reward card that shows right after a boss dies: the attachment you got (rarity colour,
-- slot, bonus), or what a full inventory dismantled it for. Reads the MatchAttachment attribute
-- the server (BossRewardService) sets; the end screen shows the same reward again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.colors

local CARD_WIDTH = 380
local CARD_HEIGHT = 150
local SHOW_SECONDS = 7
local FADE_SECONDS = 0.6
local MARGIN = 24

local player = Players.LocalPlayer

local BossRewardController = {}

local card: Frame
local headerLabel: TextLabel
local nameLabel: TextLabel
local bonusLabel: TextLabel
local hintLabel: TextLabel
local rarityStripe: Frame
local showToken = 0

local function newLabel(parent: Instance, name: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BossReward"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3

	-- On the right, clear of the end screen in the middle and the weapon card at the bottom.
	card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(1, 0.5)
	card.Position = UDim2.new(1, -MARGIN, 0.42, 0)
	card.Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT)
	card.BackgroundColor3 = colors.panel
	card.BorderSizePixel = 0
	card.Visible = false
	card.Parent = gui

	rarityStripe = Instance.new("Frame")
	rarityStripe.Name = "Rarity"
	rarityStripe.BorderSizePixel = 0
	rarityStripe.Size = UDim2.new(0, 8, 1, 0)
	rarityStripe.Parent = card

	headerLabel = newLabel(card, "Header", Theme.fonts.title, 24, colors.gold)
	headerLabel.Position = UDim2.fromOffset(24, 10)
	headerLabel.Size = UDim2.new(1, -36, 0, 30)
	nameLabel = newLabel(card, "Name", Theme.fonts.title, 30, colors.text)
	nameLabel.Position = UDim2.fromOffset(24, 42)
	nameLabel.Size = UDim2.new(1, -36, 0, 36)
	bonusLabel = newLabel(card, "Bonus", Theme.fonts.body, 22, colors.text)
	bonusLabel.Position = UDim2.fromOffset(24, 80)
	bonusLabel.Size = UDim2.new(1, -36, 0, 28)
	hintLabel = newLabel(card, "Hint", Theme.fonts.body, 16, colors.textMuted)
	hintLabel.Position = UDim2.fromOffset(24, 112)
	hintLabel.Size = UDim2.new(1, -36, 0, 30)

	UiKit.scaleHud(gui)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function setTransparency(value: number)
	card.BackgroundTransparency = value
	rarityStripe.BackgroundTransparency = value
	for _, label in { headerLabel, nameLabel, bonusLabel, hintLabel } do
		label.TextTransparency = value
	end
	local stroke = card:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = value
	end
end

local function show()
	local reward = AttachmentUtil.decodeReward(player:GetAttribute(GameState.PlayerAttributes.MatchAttachment))
	showToken += 1
	if not reward then
		card.Visible = false
		return
	end
	local attachment = reward.attachment
	local color = AttachmentUtil.color(attachment)
	rarityStripe.BackgroundColor3 = color
	nameLabel.Text = AttachmentUtil.title(attachment)
	nameLabel.TextColor3 = color
	bonusLabel.Text = AttachmentUtil.describe(attachment)
	if reward.scrapCoins > 0 then
		headerLabel.Text = `Inventaris vol ({Attachments.inventoryLimit})`
		hintLabel.Text = `Meteen ontmanteld: +{reward.scrapCoins} coins`
	else
		headerLabel.Text = "Attachment gevonden!"
		hintLabel.Text = "Zet hem op een wapen bij de werkbank op je eiland"
	end

	setTransparency(0)
	card.Visible = true
	UiKit.flash(card, color)
	SoundPlayer.play("Loot")
	local token = showToken
	task.delay(SHOW_SECONDS, function()
		if token ~= showToken then
			return
		end
		local fade = TweenInfo.new(FADE_SECONDS)
		local value = Instance.new("NumberValue")
		value.Value = 0
		value.Changed:Connect(setTransparency)
		local tween = TweenService:Create(value, fade, { Value = 1 })
		tween.Completed:Connect(function()
			value:Destroy()
			if token == showToken then
				card.Visible = false
			end
		end)
		tween:Play()
	end)
end

function BossRewardController:Start()
	build()
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchAttachment):Connect(show)
end

return BossRewardController
