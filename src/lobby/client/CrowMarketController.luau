--!strict
-- The crow trader's menu at the Kraaienmarkt. Opens when the server sends "OpenCrowMarket" (prompt
-- "Handelen" at the crow).
--   Left: all your attachments (also those on a weapon), best first; click one to choose it.
--   Right: a photo of the chosen one, three ways to roll it again (Config/Reroll) with their price in
--   Schroot, and the outcome: it spins for a moment (Reroll.rollTime), lands and gets a stamp.
--   "Automatisch" (AutoRerollPanel) rolls on until a goal, the budget, your Schroot or "Stop"; only the
--   outcome that reaches the goal spins.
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
local PostKit = require(ReplicatedStorage.Shared.PostKit)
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
local MODE_TOP = AttachmentPicker.TOP + AttachmentPicker.PHOTO.Y + 14
local MODE_ROW = 58
local MODE_BUTTON = Vector2.new(284, 44)
local AUTO_HEIGHT = 44
local MODE_TEXT = {
	Tier = "Nieuwe tier (F tot SSS). De bonus blijft.",
	Rarity = "Een stap hoger of lager, met een nieuwe bonus.",
	Both = "Allebei tegelijk, iets goedkoper.",
}
local WAIT_SECONDS = 3 -- give up waiting for the server after this

local player = Players.LocalPlayer

local CrowMarketController = {}

local gui: ScreenGui
local list: AttachmentPicker.List
local scrapLabel: TextLabel
local photo: AttachmentPicker.Photo
local fillName: (attachment: Attachment?, title: string, text: string) -> ()
local modeButtons: { [string]: TextButton } = {}
local outcome: AttachmentPicker.Outcome
local selectedId: string? = nil
local busyUntil = 0 -- os.clock(): waiting for the server or the spin
local rolling = false
local autoButton: TextButton
local auto: Auto? = nil
local frozen = false -- from the request until the outcome has landed: the menu keeps showing the old one

local function renderList(collection: AttachmentUtil.Collection)
	AttachmentPicker.fillList(list, collection, selectedId, function(attachment: Attachment)
		return `{AttachmentUtil.describe(attachment)}  ·  {(AttachmentPicker.where(collection, attachment))}`
	end, function(id: string)
		if not rolling and not auto then
			selectedId = id
			outcome.hide()
			CrowMarketController.refresh()
		end
	end)
end

local function renderChosen(collection: AttachmentUtil.Collection)
	local attachment = if selectedId then AttachmentUtil.find(collection, selectedId) else nil
	local scrap = AttachmentPicker.scrap()
	scrapLabel.Text = UiKit.formatNumber(scrap)
	photo.show(attachment)
	if attachment and attachment.bound then
		fillName(attachment, AttachmentUtil.title(attachment), `{AttachmentUtil.describe(attachment)}\nHoort bij je pakket: de kraai blijft eraf.`)
	elseif attachment then
		local place = AttachmentPicker.where(collection, attachment)
		fillName(attachment, AttachmentUtil.title(attachment), `{AttachmentUtil.describe(attachment)}\n{Attachments.rarities[attachment.rarity].displayName}, tier {AttachmentUtil.tierOf(attachment)}, {place}`)
	else
		fillName(nil, "Kies links een attachment", "De kraai lot het opnieuw voor Schroot. Het is een gok: de uitkomst blijft, ook als hij slechter is.")
	end
	local busy = rolling or auto ~= nil or os.clock() < busyUntil
	for _, mode in Reroll.modes do
		local button = modeButtons[mode]
		local cost = if attachment then AttachmentUtil.rerollCost(attachment, mode) else 0
		button.Text = if attachment then `{Reroll.modeNames[mode]}  ·  {UiKit.formatNumber(cost)} Schroot` else Reroll.modeNames[mode]
		PostKit.setEnabled(button, attachment ~= nil and not attachment.bound and scrap >= cost and not busy, colors.red)
	end
	if auto then
		autoButton.Text = if auto.stopping then "Stopt..." else "Stop"
		PostKit.setEnabled(autoButton, not auto.stopping and not rolling, colors.red)
	else
		autoButton.Text = "Automatisch: loten tot je doel gehaald is"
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
	renderList(collection)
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
		outcome.show(`{AttachmentUtil.tierOf(fake)}  {AttachmentUtil.title(fake)}`, "De kraai schudt...", AttachmentUtil.color(fake))
		photo.show(fake)
		SoundPlayer.play("RerollTick")
		task.wait(step)
		step *= 1.18 -- slows down
	end
end

local function short(attachment: Attachment): string
	return `{AttachmentUtil.tierOf(attachment)} {AttachmentUtil.title(attachment)}`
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
		outcome.show(short(now), `{reason} {tally(state)}\nWas: {short(state.start)}`, AttachmentUtil.color(now), "GESTOPT")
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
		outcome.show(short(new), `{AttachmentUtil.describe(new)}\n{tally(state)}\nWas: {short(state.start)}`, AttachmentUtil.color(new), "GEHAALD", colors.green)
		UiKit.flash(outcome.sheet, colors.green)
		SoundPlayer.play("RerollBetter")
		CrowTrader.react(true)
		CrowMarketController.refresh()
		return
	end
	frozen = false
	CrowMarketController.refresh()
	outcome.show(short(new), `{AttachmentUtil.describe(new)}\n{tally(state)}`, AttachmentUtil.color(new))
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
	outcome.show(
		`{AttachmentUtil.tierOf(new)}  {AttachmentUtil.title(new)}`,
		`{AttachmentUtil.describe(new)}\nWas: {AttachmentUtil.tierOf(old)} {AttachmentUtil.title(old)}`,
		AttachmentUtil.color(new),
		if better then "BETER" elseif same then "GELIJK" else "SLECHTER",
		if better then colors.green else nil
	)
	UiKit.flash(outcome.sheet, if better then colors.green elseif same then colors.paperDark else colors.red)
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
	local menu, surface = PostKit.workSurface(gui, Reroll.menuSize, "Kraaienmarkt", 270)
	scrapLabel = PostKit.purse(menu, "Scrap")
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	list = AttachmentPicker.newList(surface, function()
		CrowMarketController.refresh()
	end)
	photo = AttachmentPicker.newPhoto(surface)
	fillName = AttachmentPicker.newNameSheet(surface)

	-- Three ways to roll, each on its own strip of paper with the price in Schroot on the button.
	local y = MODE_TOP
	for _, mode in Reroll.modes do
		local strip = PostKit.paper(surface, `{mode}Strip`, UDim2.fromOffset(AttachmentPicker.RIGHT, y), UDim2.new(1, -AttachmentPicker.RIGHT - AttachmentPicker.EDGE, 0, MODE_ROW))
		local button = PostKit.button(strip, mode, "", UDim2.fromOffset(8, 7), UDim2.fromOffset(MODE_BUTTON.X, MODE_BUTTON.Y), colors.red)
		button.Activated:Connect(function()
			request(mode)
		end)
		modeButtons[mode] = button
		local hint = PostKit.paragraph(strip, "Hint", 17, colors.ink, UDim2.fromOffset(MODE_BUTTON.X + 22, 4), UDim2.new(1, -MODE_BUTTON.X - 30, 1, -8))
		hint.TextYAlignment = Enum.TextYAlignment.Center
		hint.Text = MODE_TEXT[mode]
		y += MODE_ROW + 8
	end
	autoButton = PostKit.button(surface, "Auto", "", UDim2.fromOffset(AttachmentPicker.RIGHT, y), UDim2.new(1, -AttachmentPicker.RIGHT - AttachmentPicker.EDGE, 0, AUTO_HEIGHT))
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
	outcome = AttachmentPicker.newOutcome(surface, y + AUTO_HEIGHT + 12)
	local panel = OddsPanel.new(menu)
	OddsPanel.button(surface, UDim2.fromOffset(AttachmentPicker.RIGHT, 22), function()
		if not rolling and not auto then
			openOdds(panel)
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		else
			stopAuto("Gestopt.") -- walked away or closed it
			outcome.hide()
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
		outcome.hide()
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
