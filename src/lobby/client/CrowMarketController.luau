--!strict
-- The crow trader's menu at the Kraaienmarkt. Opens when the server sends "OpenCrowMarket" (prompt
-- "Handelen" at the crow).
-- His stall: on the left the seven kinds of attachment and your attachments (also those on a weapon), in
-- the middle the chosen one on his table, on the right three ways to roll it again (Config/Reroll) with
-- their price in Schroot, and the last outcome: it spins for a moment (Reroll.rollTime) and lands.
-- "Automatisch" (AutoRerollPanel) rolls on until a goal, the budget, your Schroot or "Stop"; only the
-- outcome that reaches the goal spins.
-- Only asks the server ("RerollAttachment"); the result comes back with "RerollResult" and in the
-- AttachmentData attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Reroll = require(ReplicatedStorage.Shared.Config.Reroll)
local RerollUtil = require(ReplicatedStorage.Shared.RerollUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local OddsUtil = require(ReplicatedStorage.Shared.OddsUtil)
local ModelThumb = require(ReplicatedStorage.Shared.ModelThumb)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local AttachmentPicker = require(script.Parent.AttachmentPicker)
local AutoRerollPanel = require(script.Parent.AutoRerollPanel)
local OddsPanel = require(script.Parent.OddsPanel)
local CrowTrader = require(script.Parent.CrowTrader)

type Attachment = AttachmentUtil.Attachment
-- Rolling on by itself: the plan and what happened so far.
type Auto = { plan: AutoRerollPanel.Plan, start: Attachment, rolls: number, spent: number, stopping: boolean }

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "CrowMarket"
local KIND = Vector2.new(72, 72)
local TILE = Vector2.new(92, 88)
local MODE_TEXT = {
	Tier = "De bonus blijft",
	Rarity = "Stap hoger of lager",
	Both = "Tegelijk, iets goedkoper",
}
local IDLE = "De uitkomst blijft altijd, ook als hij slechter is."
local WAIT_SECONDS = 3 -- give up waiting for the server after this

local player = Players.LocalPlayer

local CrowMarketController = {}

local gui: ScreenGui
local list: AttachmentPicker.List
local scrapLabel: TextLabel
local photo: AttachmentPicker.Photo
local says: TextLabel
local nameLabel: TextLabel
local infoLabel: TextLabel
local badge: TextLabel
local namePaper: Frame
type ModeButton = { button: TextButton, setPrice: (text: string, coins: number?, scrap: number?) -> () }
local modeButtons: { [string]: ModeButton } = {}
-- The sheet with the last outcome
local outcomeSheet: Frame
local outcomeTitle: TextLabel
local outcomeText: TextLabel
local thumbs: Frame
local selectedId: string? = nil
local busyUntil = 0 -- os.clock(): waiting for the server or the spin
local rolling = false
local autoButton: TextButton
local auto: Auto? = nil
local frozen = false -- from the request until the outcome has landed: the menu keeps showing the old one

local function pickLine(lines: { string }): string
	return lines[math.random(1, #lines)]
end

-- The sheet with the last outcome; `old` and `new`: what it was and what it is now.
local function showOutcome(title: string, text: string, color: Color3, old: Attachment?, new: Attachment?)
	outcomeTitle.Text, outcomeTitle.TextColor3 = title, color
	outcomeText.Text = text
	PostKit.clear(thumbs)
	for index, attachment in { old or false, new or false } :: { any } do
		if attachment then
			local x = if index == 1 then 0 else 186
			ModelThumb.attachment(thumbs, attachment, UDim2.fromOffset(x + 20, 0), Vector2.new(96, 72))
			local word = if index == 1 then "Was" else "Nu"
			local label = AttachmentPicker.line(thumbs, word, `{word} {AttachmentUtil.tierOf(attachment)}`, 16, colors.ink, UDim2.fromOffset(x, 72), UDim2.fromOffset(136, 20))
			label.TextXAlignment = Enum.TextXAlignment.Center
			local rarity = AttachmentPicker.line(thumbs, "Rarity", Attachments.rarities[attachment.rarity].displayName, 14, AttachmentUtil.color(attachment):Lerp(colors.ink, 0.35), UDim2.fromOffset(x, 90), UDim2.fromOffset(136, 18))
			rarity.TextXAlignment = Enum.TextXAlignment.Center
		end
	end
	if old and new then
		local arrow = PostKit.text(thumbs, "Arrow", "→", 34, colors.brassDark)
		arrow.TextXAlignment = Enum.TextXAlignment.Center
		arrow.Position, arrow.Size = UDim2.fromOffset(136, 20), UDim2.fromOffset(50, 36)
	end
	UiKit.reveal(outcomeSheet)
end

local function hideOutcome()
	showOutcome("De kraai lot", IDLE, colors.red)
end

local function showName(attachment: Attachment, text: string)
	nameLabel.Text = AttachmentUtil.title(attachment)
	infoLabel.Text = text
	badge.Visible = true
	badge.Text = AttachmentUtil.tierOf(attachment)
	badge.BackgroundColor3 = AttachmentUtil.tierColor(attachment)
end

local function pick(id: string)
	if not rolling and not auto and id ~= selectedId then
		selectedId = id
		says.Text = pickLine(LobbyModels.crow.menuLines)
		hideOutcome()
		CrowMarketController.refresh()
		UiKit.reveal(namePaper)
	end
end

local function renderChosen(collection: AttachmentUtil.Collection)
	local attachment = if selectedId then AttachmentUtil.find(collection, selectedId) else nil
	local scrap = AttachmentPicker.scrap()
	scrapLabel.Text = UiKit.formatNumber(scrap)
	photo.show(attachment)
	if attachment then
		showName(attachment, `{AttachmentUtil.describe(attachment)}\n{Attachments.rarities[attachment.rarity].displayName}, {(AttachmentPicker.where(collection, attachment))}`)
		if attachment.bound then
			says.Text = "Kraa! Die hoort bij je pakket. Daar blijf ik van af."
		end
	else
		badge.Visible = false
		nameLabel.Text = "Kies een attachment"
		infoLabel.Text = "Ze liggen hier links."
		says.Text = "Kies maar iets uit. Ik lot het opnieuw, voor Schroot."
	end
	local busy = rolling or auto ~= nil or os.clock() < busyUntil
	for _, mode in Reroll.modes do
		local entry = modeButtons[mode]
		local cost = if attachment then AttachmentUtil.rerollCost(attachment, mode) else 0
		entry.setPrice(if attachment then "" else "-", 0, cost)
		PostKit.setEnabled(entry.button, attachment ~= nil and not attachment.bound and scrap >= cost and not busy, colors.green)
	end
	if auto then
		autoButton.Text = if auto.stopping then "Stopt..." else "Stop"
		PostKit.setEnabled(autoButton, not auto.stopping and not rolling, colors.red)
	else
		autoButton.Text = "Automatisch"
		PostKit.setEnabled(autoButton, attachment ~= nil and not attachment.bound and not busy, colors.enamel)
	end
end

function CrowMarketController.refresh(force: boolean?)
	if not gui or (frozen and not force) then
		return
	end
	local collection = AttachmentUtil.forPlayer(player)
	if selectedId and not AttachmentUtil.find(collection, selectedId) then
		selectedId = nil
	end
	if gui.Enabled then
		list.update(collection, selectedId)
	end
	renderChosen(collection)
end

local function request(mode: string)
	if rolling or auto or os.clock() < busyUntil or not selectedId then
		return
	end
	local attachment = AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId)
	if not attachment or attachment.bound or AttachmentPicker.scrap() < AttachmentUtil.rerollCost(attachment, mode) then
		return
	end
	busyUntil = os.clock() + WAIT_SECONDS
	CrowMarketController.refresh()
	frozen = true
	Remotes.get("RerollAttachment"):FireServer(selectedId, mode)
end

-- The outcome spins through random tiers and rarities and slows down.
local function spin(old: Attachment, new: Attachment, mode: string)
	local start = os.clock()
	local step = 0.05
	local best = math.max(AttachmentUtil.rarityRank(Reroll.topRarity), AttachmentUtil.rarityRank(old.rarity))
	while os.clock() - start < Reroll.rollTime do
		local fake = table.clone(new)
		if mode ~= "Rarity" then
			fake.tier = WeaponTiers.order[math.random(1, #WeaponTiers.order)]
		end
		if mode ~= "Tier" then
			fake.rarity = Attachments.rarityOrder[math.random(1, best)]
		end
		showName(fake, "De kraai schudt...")
		photo.show(fake)
		SoundPlayer.play("RerollTick")
		task.wait(step)
		step *= 1.18 -- slows down
	end
end

-- `rolls` and `spent` of automatic rolling, e.g. "7 keer geloot, 420 Schroot."
local function tally(state: Auto): string
	return `{state.rolls} keer geloot, {UiKit.formatNumber(state.spent)} Schroot.`
end

-- Automatic rolling ends without the goal: says why, and what you have now.
local function stopAuto(reason: string)
	local state = auto
	if not state then
		return
	end
	auto = nil
	frozen = false
	busyUntil = 0
	local now = if selectedId then AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId) else nil
	if now then
		showOutcome("Gestopt", `{reason} {tally(state)}`, colors.red, state.start, now)
	end
	CrowMarketController.refresh()
end

-- Asks for the next roll, or stops when that is not possible.
local function rollAgain()
	local state = auto
	if not state then
		return
	end
	local attachment = if selectedId then AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId) else nil
	local cost = if attachment then AttachmentUtil.rerollCost(attachment, state.plan.mode) else 0
	if state.stopping or not attachment then
		stopAuto("Gestopt.")
	elseif AttachmentPicker.scrap() < cost then
		stopAuto("Je Schroot is op.")
	elseif state.spent + cost > state.plan.budget then
		stopAuto("Je maximum is bereikt.")
	else
		busyUntil = os.clock() + WAIT_SECONDS
		frozen = true
		Remotes.get("RerollAttachment"):FireServer(attachment.id, state.plan.mode)
	end
end

local function startAuto(plan: AutoRerollPanel.Plan)
	local attachment = if selectedId then AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId) else nil
	if rolling or auto or os.clock() < busyUntil or not attachment or attachment.bound then
		return
	end
	auto = { plan = plan, start = attachment, rolls = 0, spent = 0, stopping = false }
	CrowMarketController.refresh()
	rollAgain()
end

-- One outcome of automatic rolling.
local function onAutoResult(state: Auto, old: Attachment, new: Attachment)
	state.rolls += 1
	state.spent += AttachmentUtil.rerollCost(old, state.plan.mode)
	busyUntil = 0
	if RerollUtil.meets(new, state.plan.mode, state.plan.goal) then
		rolling = true
		CrowMarketController.refresh()
		spin(old, new, state.plan.mode)
		rolling = false
		auto = nil
		frozen = false
		showOutcome("Gehaald!", tally(state), colors.green, state.start, new)
		says.Text = pickLine(LobbyModels.crow.winLines)
		UiKit.flash(outcomeSheet, colors.green)
		SoundPlayer.play("RerollBetter")
		CrowTrader.react(true)
		CrowMarketController.refresh()
		return
	end
	frozen = false
	CrowMarketController.refresh()
	showOutcome("Loten...", tally(state), colors.ink, state.start, new)
	SoundPlayer.play("RerollTick")
	task.delay(Reroll.auto.pause, function()
		if auto == state then
			rollAgain()
		end
	end)
end

-- The outcome spins and lands on `new`.
local function showResult(old: Attachment, new: Attachment, mode: string)
	rolling = true
	spin(old, new, mode)
	local oldValue, newValue = AttachmentUtil.bonusOf(old), AttachmentUtil.bonusOf(new)
	local better = newValue > oldValue + 1e-6
	local same = math.abs(newValue - oldValue) <= 1e-6
	showOutcome(
		if better then "Beter!" elseif same then "Gelijk" else "Slechter...",
		`{AttachmentUtil.describe(new)}`,
		if better then colors.green elseif same then colors.ink else colors.red,
		old,
		new
	)
	says.Text = if same then "Kraa? Precies hetzelfde. Nog eens?" else pickLine(if better then LobbyModels.crow.winLines else LobbyModels.crow.loseLines)
	UiKit.flash(outcomeSheet, if better then colors.green elseif same then colors.paperDark else colors.red)
	SoundPlayer.play(if better then "RerollBetter" else "RerollWorse")
	CrowTrader.react(better)
	rolling = false
	frozen = false
	busyUntil = 0
	CrowMarketController.refresh()
end

-- Every outcome of the three ways, for the rarity of the chosen attachment (or another one).
local function openOdds(panel: OddsPanel.Panel)
	local attachment = if selectedId then AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId) else nil
	local tabs, choices = {}, {}
	for _, mode in Reroll.modes do
		table.insert(tabs, Reroll.modeNames[mode])
	end
	for _, rarityId in Attachments.rarityOrder do
		table.insert(choices, Attachments.rarities[rarityId].displayName)
	end
	panel.open({
		title = "Kraaienmarkt: alle kansen",
		tabs = tabs,
		tab = 1,
		choices = choices,
		choice = if attachment then AttachmentUtil.rarityRank(attachment.rarity) else 1,
		sheet = function(tab: number, choice: number): OddsUtil.Sheet
			return OddsUtil.reroll(Attachments.rarityOrder[choice], Reroll.modes[tab])
		end,
	})
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CrowMarket"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local menu = SceneKit.board(gui, UiImages.scenes.Market)
	SceneKit.sign(menu, "Kraaienmarkt", 590, 22, 340)
	scrapLabel = PostKit.money(menu, "Purse", UDim2.fromOffset(36, 14), UDim2.fromOffset(160, 40), "Scrap")
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	-- Left: the seven kinds and the tiles
	local title = PostKit.text(menu, "ListTitle", "Jouw attachments", 20, colors.goldText, true)
	title.Position, title.Size = UDim2.fromOffset(44, 108), UDim2.fromOffset(200, 30)
	local kinds = {}
	for index = 1, #Attachments.slotOrder + 1 do
		table.insert(kinds, { position = UDim2.fromOffset(42 + (index - 1) % 4 * (KIND.X + 6), 146 + (index - 1) // 4 * (KIND.Y + 7)), size = KIND })
	end
	list = AttachmentPicker.newList(menu, {
		list = PostKit.list(menu, "Attachments", UDim2.fromOffset(38, 306), UDim2.fromOffset(318, 370), TILE),
		tile = TILE,
		sort = { position = UDim2.fromOffset(246, 106), size = UDim2.fromOffset(106, 32) },
		kinds = kinds,
		wide = false,
		pick = pick,
	})

	-- The middle: the crow behind his table
	SceneKit.picture(menu, "CrowTrader", UDim2.fromOffset(356, 184), UDim2.fromOffset(330, 330))
	says = SceneKit.bubble(menu, UDim2.fromOffset(574, 122), UDim2.fromOffset(222, 88), 30)
	photo = AttachmentPicker.newPhoto(menu, UDim2.fromOffset(566, 236), Vector2.new(220, 184))
	namePaper = PostKit.paper(menu, "Chosen", UDim2.fromOffset(388, 490), UDim2.fromOffset(404, 96))
	nameLabel = AttachmentPicker.line(namePaper, "Title", "", 25, colors.red, UDim2.fromOffset(60, 8), UDim2.new(1, -120, 0, 32))
	nameLabel.FontFace = Theme.post.fonts.typed
	nameLabel.TextXAlignment = Enum.TextXAlignment.Center
	badge = PostKit.tierBadge(namePaper, "F", colors.inkMuted, UDim2.fromOffset(12, 12), UDim2.fromOffset(48, 25))
	infoLabel = PostKit.paragraph(namePaper, "Info", 17, colors.ink, UDim2.fromOffset(12, 42), UDim2.new(1, -24, 0, 48))
	infoLabel.TextXAlignment = Enum.TextXAlignment.Center
	autoButton = PostKit.button(menu, "Auto", "", UDim2.fromOffset(390, 606), UDim2.fromOffset(192, 46))
	local autoPanel = AutoRerollPanel.new(menu, startAuto)
	autoButton.Activated:Connect(function()
		local attachment = if selectedId then AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId) else nil
		if not autoButton.Active then
			return
		elseif auto then
			auto.stopping = true
			CrowMarketController.refresh(true)
		elseif attachment then
			autoPanel.open(attachment)
		end
	end)
	local panel = OddsPanel.new(menu)
	local details = OddsPanel.button(menu, UDim2.fromOffset(598, 606), function()
		if not rolling and not auto then
			openOdds(panel)
		end
	end)
	details.Size = UDim2.fromOffset(192, 46)
	details.TextSize = 20

	-- Right: three ways to roll
	for index, mode in Reroll.modes do
		local card = PostKit.paper(menu, `{mode}Card`, UDim2.fromOffset(830, 108 + (index - 1) * 108), UDim2.fromOffset(366, 96))
		local nook = UiKit.frame(card, "Nook", colors.enamel, UDim2.fromOffset(11, 11), UDim2.fromOffset(78, 74))
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = nook
		if mode ~= "Tier" then
			local size = if mode == "Both" then 40 else 62
			local gem = SceneKit.picture(nook, "Gem", UDim2.fromScale(if mode == "Both" then 0.72 else 0.5, if mode == "Both" then 0.68 else 0.5), UDim2.fromOffset(size, size))
			gem.AnchorPoint = Vector2.new(0.5, 0.5)
			gem.ZIndex = 3
		end
		if mode ~= "Rarity" then
			local tier = PostKit.tierBadge(nook, "SSS", WeaponTiers.list.SSS.color, UDim2.fromOffset(12, if mode == "Both" then 12 else 24), UDim2.fromOffset(54, 26))
			tier.Rotation = -8
		end
		local name = PostKit.text(card, "ModeName", Reroll.modeNames[mode], 21, colors.ink)
		name.Position, name.Size = UDim2.fromOffset(102, 16), UDim2.fromOffset(150, 28)
		local hint = PostKit.paragraph(card, "Hint", 15, colors.inkMuted, UDim2.fromOffset(102, 44), UDim2.fromOffset(150, 40))
		hint.Text = MODE_TEXT[mode]
		local button = PostKit.button(card, mode, "", UDim2.new(1, -110, 0.5, -26), UDim2.fromOffset(98, 52), colors.green)
		button.TextSize = 21
		button.Activated:Connect(function()
			if button.Active then
				request(mode)
			end
		end)
		modeButtons[mode] = { button = button, setPrice = SceneKit.price(button) }
	end
	outcomeSheet = PostKit.paper(menu, "Outcome", UDim2.fromOffset(830, 436), UDim2.fromOffset(366, 236))
	outcomeTitle = PostKit.text(outcomeSheet, "Title", "", 27, colors.green, true)
	outcomeTitle.Position, outcomeTitle.Size = UDim2.fromOffset(20, 12), UDim2.new(1, -40, 0, 34)
	outcomeText = PostKit.paragraph(outcomeSheet, "Text", 16, colors.ink, UDim2.fromOffset(20, 48), UDim2.new(1, -40, 0, 56))
	thumbs = UiKit.frame(outcomeSheet, "Thumbs", colors.paper, UDim2.fromOffset(20, 110), UDim2.fromOffset(326, 112))
	thumbs.BackgroundTransparency = 1
	hideOutcome()

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			CrowMarketController.refresh()
			UiKit.popIn(menu)
		else
			stopAuto("Gestopt.") -- walked away or closed it
			hideOutcome()
		end
	end)
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function CrowMarketController:Start()
	build()
	CrowMarketController.refresh()
	Remotes.get("OpenCrowMarket").OnClientEvent:Connect(function()
		hideOutcome()
		CrowMarketController.refresh()
		MenuStack.open(MENU_NAME)
	end)
	Remotes.get("RerollResult").OnClientEvent:Connect(function(old: Attachment, new: Attachment, mode: string)
		if auto then
			task.spawn(onAutoResult, auto, old, new)
		else
			task.spawn(showResult, old, new, mode)
		end
	end)
	player:GetAttributeChangedSignal(PlayerAttr.AttachmentData):Connect(function()
		CrowMarketController.refresh()
	end)
	player:GetAttributeChangedSignal(PlayerAttr.Scrap):Connect(function()
		CrowMarketController.refresh()
	end)
	-- Walking away from the crow closes the menu.
	RunService.Heartbeat:Connect(function()
		if busyUntil > 0 and os.clock() > busyUntil and not rolling then
			busyUntil = 0
			stopAuto("De kraai geeft geen antwoord.")
			frozen = false -- no answer (too far away, too little Schroot): the server sent a toast
			CrowMarketController.refresh()
		end
		local position = rootPosition()
		if MenuStack.isOpen(MENU_NAME) and position and (position - CrowTrader.position()).Magnitude > LobbyModels.crow.menuDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return CrowMarketController
