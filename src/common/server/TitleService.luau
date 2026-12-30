--!strict
-- Titles (Config/Titles), in every place: notices when a player has earned one, gives the Schroot and
-- the Roblox badges that belong to it, and shows the chosen title above the player's head. Other
-- players see it; the player themself does not (it would float in front of the first-person camera).

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local TitleUtil = require(ReplicatedStorage.Shared.TitleUtil)
local DataService = require(script.Parent.DataService)

local TAG_NAME = "TitleTag"
local VIP_PASS = "Vip" -- Config/Shop: a golden name

local TitleService = {}

local loadedAt: { [Player]: number } = {}
local lastChoice: { [Player]: number } = {}
local badgeTried: { [Player]: { [number]: number } } = {} -- badge id -> when it may be tried again

-- Above the head -------------------------------------------------------------------------------------

local function newTag(player: Player, head: BasePart): BillboardGui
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
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.FontFace = Theme.post.fonts.typed
	label.TextSize = 22
	label.TextStrokeTransparency = 0.3
	label.Position = UDim2.fromScale(0, 0.45)
	label.Size = UDim2.new(1, 0, 0.55, 0)
	label.Parent = tag
	tag.Parent = head
	return tag
end

local function apply(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not character or not head or not head:IsA("BasePart") then
		return
	end
	local title: Titles.Title? = Titles.byId[DataService.getTitle(player)]
	if title and ShopUtil.isShopTitle(title) and not DataService.hasShopTitle(player, title.id) then
		title = nil -- the pass is gone, or Roblox has not told yet
	end
	local isVip = DataService.hasPass(player, VIP_PASS)
	local showTag = title ~= nil or isVip
	local existing = head:FindFirstChild(TAG_NAME)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then -- the tag shows the name as well
		humanoid.DisplayDistanceType = if showTag then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
	end
	if not showTag then
		if existing then
			existing:Destroy()
		end
		return
	end
	local tag = existing or newTag(player, head)
	local label = tag:FindFirstChild("Title") :: TextLabel
	label.Text = if title then title.displayName else ""
	label.TextColor3 = Titles.levels[if title then title.level else "Gold"].tag
	local name = tag:FindFirstChild("PlayerName") :: TextLabel
	name.TextColor3 = if isVip then Shop.nameColor else Theme.post.colors.cream
end

-- Badges ---------------------------------------------------------------------------------------------

local function awardBadge(player: Player, badge: Titles.Badge)
	local tried = badgeTried[player]
	if not tried or os.clock() < (tried[badge.id] or 0) then
		return
	end
	tried[badge.id] = math.huge
	task.spawn(function()
		local ok, result = pcall(function(): boolean
			return BadgeService:UserHasBadgeAsync(player.UserId, badge.id) or BadgeService:AwardBadgeAsync(player.UserId, badge.id)
		end)
		if not ok or not result then
			warn(`[TitleService] badge "{badge.displayName}" was not given: {result}`)
			if badgeTried[player] then
				badgeTried[player][badge.id] = os.clock() + Titles.badgeRetry
			end
		end
	end)
end

-- Earning --------------------------------------------------------------------------------------------

local function tell(player: Player, ids: { string })
	local scrap = `+{#ids * Titles.rewardScrap} Schroot`
	if #ids > Titles.maxMessages then
		Remotes.get("TitleEarned"):FireClient(player, `{#ids} nieuwe titels verdiend! {scrap}`)
		return
	end
	for _, id in ids do
		Remotes.get("TitleEarned"):FireClient(player, `Nieuwe titel: {Titles.byId[id].displayName}! +{Titles.rewardScrap} Schroot`)
	end
end

local function check(player: Player)
	if not DataService.isLoaded(player) then
		return
	end
	loadedAt[player] = loadedAt[player] or os.clock()
	badgeTried[player] = badgeTried[player] or {}
	local new = DataService.earnTitles(player) -- fires Changed again when there are any
	if #new > 0 then
		local wait = loadedAt[player] + Titles.joinDelay - os.clock()
		task.delay(math.max(0, wait), function()
			if player.Parent == Players then
				tell(player, new)
			end
		end)
	end
	if not RunService:IsStudio() then -- badges do not work in Studio
		local stats, earned = DataService.getTitleProgress(player)
		for _, badge in Titles.badges do
			if badge.id ~= 0 and TitleUtil.hasBadge(badge, stats, earned) then
				awardBadge(player, badge)
			end
		end
	end
	apply(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("Head", 10)
		apply(player)
	end)
	apply(player)
end

function TitleService:Init()
	-- "" = no title
	Remotes.get("SetTitle").OnServerEvent:Connect(function(player: Player, id: any)
		local now = os.clock()
		if typeof(id) ~= "string" or now - (lastChoice[player] or -math.huge) < Titles.cooldown then
			return
		end
		lastChoice[player] = now
		DataService.setTitle(player, id)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		loadedAt[player] = nil
		lastChoice[player] = nil
		badgeTried[player] = nil
	end)
end

function TitleService:Start()
	DataService.Changed.Event:Connect(check)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
		check(player)
	end
end

return TitleService
