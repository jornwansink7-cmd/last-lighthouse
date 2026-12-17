--!strict
-- The end screen of a match (Defense and Story): a coloured band with the result, three stat boxes,
-- what it unlocked, the attachment for winning Defense, and the buttons "Opnieuw spelen" and "Terug naar eiland".
-- The HUD of the mode fills it; the buttons only send requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local BOARD = Vector2.new(640, 446)
local EDGE = 14 -- wood around the parchment page
local PAGE_HEIGHT = 338
local STAT_COUNT = 3

export type Result = {
	won: boolean,
	title: string,
	text: string,
	stats: { { value: string, caption: string } }, -- three of them
}

export type EndScreen = {
	update: (Result) -> (), -- fills the screen and opens it
	close: () -> (),
}

local MatchEndScreen = {}

local function newButton(menu: Frame, name: string, text: string, onLeft: boolean, remoteName: string)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Modal = true -- frees the mouse in first person
	button.AnchorPoint = Vector2.new(if onLeft then 0 else 1, 1)
	button.Position = UDim2.new(if onLeft then 0 else 1, if onLeft then EDGE else -EDGE, 1, -EDGE)
	button.Size = UDim2.new(0.5, -EDGE * 1.5, 0, 66)
	button.BackgroundColor3 = if onLeft then colors.button else colors.woodDark
	button.FontFace = Theme.fonts.title
	button.TextSize = 30
	button.TextColor3 = if onLeft then colors.buttonText else colors.text
	button.Text = text
	button.Parent = menu
	button.Activated:Connect(function()
		Remotes.get(remoteName):FireServer()
	end)
end

function MatchEndScreen.create(menuName: string): EndScreen
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = menuName
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local menu = UiKit.menuBoard(gui, BOARD)
	local page = UiKit.frame(menu, "Page", colors.parchment, UDim2.fromOffset(EDGE, EDGE), UDim2.new(1, -EDGE * 2, 0, PAGE_HEIGHT))
	UiKit.gradient(page, colors.parchment, colors.parchmentDark)
	UiKit.border(page, colors.goldDark, 2)

	local band = UiKit.frame(page, "Band", colors.wave, UDim2.new(), UDim2.new(1, 0, 0, 76))
	local bandGradient = UiKit.gradient(band, colors.waveLight, colors.wave)
	local title = UiKit.label(band, "Title", "", Theme.fonts.title, 52, colors.buttonText)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Size = UDim2.fromScale(1, 1)

	local text = UiKit.label(page, "Text", "", Theme.fonts.body, 22, colors.parchmentText)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.Position = UDim2.fromOffset(20, 84)
	text.Size = UDim2.new(1, -40, 0, 28)

	local values: { TextLabel } = {}
	local captions: { TextLabel } = {}
	for index = 1, STAT_COUNT do
		local scale = 1 / STAT_COUNT
		local value, caption = UiKit.statBox(
			page,
			`Stat{index}`,
			"",
			UDim2.new(scale * (index - 1), 20 - (index - 1) * 8, 0, 122),
			UDim2.new(scale, -24, 0, 74)
		)
		values[index] = value
		captions[index] = caption
	end

	local unlocks = UiKit.label(page, "Unlocks", "", Theme.fonts.title, 22, colors.parchmentText)
	unlocks.TextXAlignment = Enum.TextXAlignment.Center
	unlocks.TextWrapped = true
	unlocks.Position = UDim2.fromOffset(20, 204)
	unlocks.Size = UDim2.new(1, -40, 0, 56)

	local rewardRow = UiKit.frame(page, "Reward", colors.panel, UDim2.fromOffset(20, 270), UDim2.new(1, -40, 0, 52))
	local rewardStripe = UiKit.frame(rewardRow, "Rarity", colors.gold, UDim2.new(), UDim2.new(0, 6, 1, 0))
	local rewardText = UiKit.label(rewardRow, "Text", "", Theme.fonts.title, 20, colors.text)
	rewardText.TextWrapped = true
	rewardText.Position = UDim2.fromOffset(20, 0)
	rewardText.Size = UDim2.new(1, -80, 1, 0)
	local rewardTier = UiKit.tierBadge(rewardRow, "F", colors.gold, UDim2.new(1, -54, 0.5, -13), UDim2.fromOffset(44, 26))

	newButton(menu, "PlayAgain", "Opnieuw spelen", true, "RestartMatch")
	newButton(menu, "ReturnToLobby", "Terug naar eiland", false, "ReturnToLobby")

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(menuName, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		end
	end)

	return {
		update = function(result: Result)
			title.Text = result.title
			title.TextColor3 = if result.won then colors.buttonText else colors.text
			bandGradient.Color = if result.won
				then ColorSequence.new(colors.waveLight, colors.wave)
				else ColorSequence.new(colors.danger, colors.danger:Lerp(colors.panel, 0.5))
			text.Text = result.text
			for index, stat in result.stats do
				values[index].Text = stat.value
				captions[index].Text = stat.caption
			end
			local unlockText = player:GetAttribute(PlayerAttr.MatchUnlocks)
			unlocks.Text = if result.won and typeof(unlockText) == "string" then unlockText else ""
			local reward = AttachmentUtil.decodeReward(player:GetAttribute(PlayerAttr.MatchAttachment))
			rewardRow.Visible = reward ~= nil
			if reward then
				rewardText.Text = AttachmentUtil.rewardText(reward)
				rewardStripe.BackgroundColor3 = AttachmentUtil.color(reward.attachment)
				rewardTier.Text = AttachmentUtil.tierOf(reward.attachment)
				rewardTier.BackgroundColor3 = AttachmentUtil.tierColor(reward.attachment)
				local stroke = rewardTier:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Color = rewardTier.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.45)
				end
			end
			if not MenuStack.isOpen(menuName) then
				MenuStack.open(menuName)
				if reward then
					SoundPlayer.play("Loot")
					UiKit.flash(rewardRow, AttachmentUtil.color(reward.attachment))
				end
			end
		end,
		close = function()
			MenuStack.close(menuName)
		end,
	}
end

return MatchEndScreen
