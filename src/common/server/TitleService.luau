--!strict
-- The title "Laatste Wachter" (Upgrades.effects.title) after the last upgrade (Lighthouse): a gold name tag
-- above the player's head, in the lobby and in matches. Other players see it; the player
-- themself does not (it would float in front of the first-person camera).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.DataService)

local TAG_NAME = "TitleTag"
local TITLE_UPGRADE_ID = "Lighthouse"

local TitleService = {}

local function apply(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local existing = head:FindFirstChild(TAG_NAME)
	local hasTitle = DataService.isLoaded(player) and DataService.hasUpgrade(player, TITLE_UPGRADE_ID)
	if not hasTitle then
		if existing then
			existing:Destroy()
		end
		return
	end
	if existing then
		return
	end
	local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- the tag shows the name
	end

	local tag = Instance.new("BillboardGui")
	tag.Name = TAG_NAME
	tag.Size = UDim2.fromOffset(220, 54)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.AlwaysOnTop = false
	tag.MaxDistance = 80
	tag.PlayerToHideFrom = player
	tag.Adornee = head

	local name = Instance.new("TextLabel")
	name.Name = "PlayerName"
	name.BackgroundTransparency = 1
	name.FontFace = Theme.post.fonts.body
	name.TextSize = 18
	name.TextColor3 = Theme.post.colors.cream
	name.TextStrokeTransparency = 0.4
	name.Text = player.DisplayName
	name.Size = UDim2.new(1, 0, 0.45, 0)
	name.Parent = tag
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.FontFace = Theme.post.fonts.typed
	title.TextSize = 22
	title.TextColor3 = Theme.post.colors.note
	title.TextStrokeTransparency = 0.3
	title.Text = Upgrades.effects.title
	title.Position = UDim2.fromScale(0, 0.45)
	title.Size = UDim2.new(1, 0, 0.55, 0)
	title.Parent = tag
	tag.Parent = head
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("Head", 10)
		apply(player)
	end)
	if player.Character then
		apply(player)
	end
end

function TitleService:Start()
	DataService.Changed.Event:Connect(apply)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return TitleService
