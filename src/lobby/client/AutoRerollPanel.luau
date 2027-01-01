--!strict
-- The sheet behind "Automatisch" at the crow: what to roll, the goal (a tier, a rarity or both), how much
-- Schroot it may cost, and what to expect (shared/RerollUtil). "Start" hands the plan to CrowMarketController,
-- which asks the server for one roll after the other. Your last choices stay until you leave the game.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local OddsUtil = require(ReplicatedStorage.Shared.OddsUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Reroll = require(ReplicatedStorage.Shared.Config.Reroll)
local RerollUtil = require(ReplicatedStorage.Shared.RerollUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local AttachmentPicker = require(script.Parent.AttachmentPicker)
local MenuSheet = require(script.Parent.MenuSheet)

type Attachment = AttachmentUtil.Attachment

local colors = Theme.post.colors

local TOP = 66
local CAPTION, ROW, GAP = 26, 38, 12
local START = Vector2.new(260, 54)

export type Plan = {
	mode: string,
	goal: RerollUtil.Goal,
	budget: number, -- Schroot it may spend
}
export type Panel = { open: (attachment: Attachment) -> () }

local AutoRerollPanel = {}

function AutoRerollPanel.new(board: Frame, onStart: (plan: Plan) -> ()): Panel
	local sheet = MenuSheet.new(board, "AutoPanel")
	sheet.setTitle("Automatisch loten")
	local paper = sheet.paper
	local captions: { [string]: TextLabel } = {}
	local rows: { [string]: Frame } = {}
	for _, id in { "Mode", "Tier", "Rarity", "Budget" } do
		captions[id] = PostKit.text(paper, `{id}Caption`, "", 18, colors.ink)
		captions[id].Size = UDim2.new(1, -MenuSheet.EDGE * 2, 0, CAPTION)
		rows[id] = MenuSheet.row(paper, `{id}Row`, 0, ROW)
	end
	local info = PostKit.paragraph(paper, "Forecast", 19, colors.ink, UDim2.new(), UDim2.new(1, -MenuSheet.EDGE * 2, 0, 78))
	local warning = PostKit.paragraph(paper, "Warning", 16, colors.inkMuted, UDim2.new(0, MenuSheet.EDGE, 1, -START.Y - 24), UDim2.new(1, -MenuSheet.EDGE * 2 - START.X - 24, 0, START.Y))
	warning.TextYAlignment = Enum.TextYAlignment.Center
	local start = PostKit.button(paper, "Start", "Start", UDim2.new(1, -MenuSheet.EDGE - START.X, 1, -START.Y - 24), UDim2.fromOffset(START.X, START.Y), colors.red)
	start.TextSize = 22

	local current: Attachment? = nil
	local mode = 1
	local tier = table.find(WeaponTiers.order, Reroll.auto.goalTier) or 1
	local rarity = AttachmentUtil.rarityRank(Reroll.auto.goalRarity)
	local budget = 1
	local ready: Plan? = nil

	local tierNames, rarityNames, budgetNames, modeNames = {}, {}, {}, {}
	for index, tierId in WeaponTiers.order do
		tierNames[index] = if index == 1 then "Elke" else tierId
	end
	for index = 1, AttachmentUtil.rarityRank(Reroll.topRarity) do -- better ones cannot be rolled here
		rarityNames[index] = if index == 1 then "Elke" else Attachments.rarities[Attachments.rarityOrder[index]].displayName
	end
	for index, amount in Reroll.auto.budgets do
		budgetNames[index] = UiKit.formatNumber(amount)
	end
	table.insert(budgetNames, "Alles")
	for index, id in Reroll.modes do
		modeNames[index] = Reroll.modeNames[id]
	end

	local function show()
		local attachment = current
		if not attachment then
			return
		end
		local modeId = Reroll.modes[mode]
		local y = TOP
		local function block(id: string, visible: boolean, caption: string, names: { string }, chosen: number, pick: (number) -> ())
			captions[id].Visible, rows[id].Visible = visible, visible
			if not visible then
				return
			end
			captions[id].Text = caption
			captions[id].Position = UDim2.fromOffset(MenuSheet.EDGE, y)
			rows[id].Position = UDim2.fromOffset(MenuSheet.EDGE, y + CAPTION)
			MenuSheet.fillChoices(rows[id], names, chosen, function(index: number)
				pick(index)
				show()
			end)
			y += CAPTION + ROW + GAP
		end
		block("Mode", true, "Wat moet de kraai opnieuw loten?", modeNames, mode, function(index: number)
			mode = index
		end)
		block("Tier", modeId ~= "Rarity", "Stop bij deze tier of hoger", tierNames, tier, function(index: number)
			tier = index
		end)
		block("Rarity", modeId ~= "Tier", if modeId == "Both" then "En deze zeldzaamheid of hoger" else "Stop bij deze zeldzaamheid of hoger", rarityNames, rarity, function(index: number)
			rarity = index
		end)
		block("Budget", true, "Hoeveel Schroot mag het hoogstens kosten?", budgetNames, budget, function(index: number)
			budget = index
		end)

		local scrap = AttachmentPicker.scrap()
		local plan: Plan = {
			mode = modeId,
			goal = { tier = WeaponTiers.order[tier], rarity = Attachments.rarityOrder[rarity] },
			budget = math.min(Reroll.auto.budgets[budget] or scrap, scrap),
		}
		local done = RerollUtil.meets(attachment, modeId, plan.goal)
		local enough = plan.budget >= AttachmentUtil.rerollCost(attachment, modeId)
		ready = if done or not enough then nil else plan
		info.Position = UDim2.fromOffset(MenuSheet.EDGE, y + 4)
		-- Right under the forecast: at the bottom of the sheet you would not see it on a phone.
		local under = math.min(y + 92, Theme.post.sceneSize.Y - MenuSheet.MARGIN * 2 - START.Y - 24)
		warning.Position = UDim2.fromOffset(MenuSheet.EDGE, under)
		start.Position = UDim2.new(1, -MenuSheet.EDGE - START.X, 0, under)
		if done then
			info.Text = `Je {string.lower(AttachmentUtil.title(attachment))} (tier {AttachmentUtil.tierOf(attachment)}) is al zo goed. Kies een hoger doel.`
		else
			local forecast = RerollUtil.forecast(attachment, modeId, plan.goal, plan.budget)
			local within = if forecast.within > 0.99 then "meer dan 99%" elseif forecast.within > 0 and forecast.within < 0.01 then "minder dan 1%" else `{math.floor(forecast.within * 100 + 0.5)}%`
			info.Text = `Kans bij de eerste keer: {OddsUtil.percent(forecast.chance * 100)}\n`
				.. `Gemiddeld nodig: {UiKit.formatNumber(math.ceil(forecast.rolls))} keer, samen {UiKit.formatNumber(math.ceil(forecast.scrap))} Schroot\n`
				.. `Kans dat het lukt met {UiKit.formatNumber(plan.budget)} Schroot: ongeveer {within}`
		end
		warning.Text = "Elke uitkomst blijft staan. Stopt de kraai voordat je doel gehaald is, dan kan je attachment slechter zijn dan nu."
		start.Text = if done then "Heb je al" elseif not enough then "Te weinig Schroot" else "Start"
		PostKit.setEnabled(start, ready ~= nil, colors.red)
	end

	start.Activated:Connect(function()
		local plan = ready
		if plan and start.Active then
			sheet.close()
			onStart(plan)
		end
	end)
	return {
		open = function(attachment: Attachment)
			current = attachment
			show()
			sheet.open()
		end,
	}
end

return AutoRerollPanel
