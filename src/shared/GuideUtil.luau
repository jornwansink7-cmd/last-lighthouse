--!strict
-- Which step of the guide for new players (Config/Guide) comes next. Everything follows from the
-- player's saved progress, so it is always right, also after leaving halfway.

local ChestUtil = require(script.Parent.ChestUtil)
local Guide = require(script.Parent.Config.Guide)
local NumberFormat = require(script.Parent.NumberFormat)
local Upgrades = require(script.Parent.Config.Upgrades)

export type State = {
	flags: { [string]: boolean },
	coins: number,
	upgradesBought: number,
	storyCleared: number,
	chests: ChestUtil.Counts,
}

local GuideUtil = {}

-- The next step the player has not done (key of Guide.steps), also after skipping the guide.
function GuideUtil.unfinished(state: State): string?
	if state.flags[Guide.flags.Done] or state.upgradesBought >= Guide.skipUpgrades then
		return nil
	end
	if state.storyCleared == 0 then
		local talked = state.flags[Guide.flags.Talked] or state.upgradesBought > 0
		return if talked then "Story" else "Talk"
	end
	if state.upgradesBought == 0 then
		return if state.coins >= Upgrades.list[1].price then "BuyHarbor" else "EarnHarbor"
	elseif state.upgradesBought == 1 then
		return if state.coins >= Upgrades.list[2].price then "BuySmithy" else "EarnSmithy"
	end
	if ChestUtil.total(state.chests) > 0 then
		return "Chest"
	end
	return nil
end

-- The step to show, or nil when there is nothing left to explain or the player skipped the guide.
function GuideUtil.current(state: State): string?
	return if state.flags[Guide.flags.Skipped] then nil else GuideUtil.unfinished(state)
end

-- Did all the steps: the lucky wheel is open.
function GuideUtil.isDone(flags: { [string]: boolean }, upgradesBought: number): boolean
	return flags[Guide.flags.Done] == true or upgradesBought >= Guide.skipUpgrades
end

function GuideUtil.text(stepId: string, state: State): string
	local upgrade = Upgrades.list[state.upgradesBought + 1]
	local missing = if upgrade then math.max(0, upgrade.price - state.coins) else 0
	return (string.gsub(Guide.steps[stepId].text, "{coins}", NumberFormat.short(missing)))
end

-- The flags as an attribute: comma-separated.
function GuideUtil.encode(flags: { [string]: boolean }): string
	local names: { string } = {}
	for name in flags do
		table.insert(names, name)
	end
	table.sort(names)
	return table.concat(names, ",")
end

function GuideUtil.decode(text: any): { [string]: boolean }
	local flags: { [string]: boolean } = {}
	if typeof(text) == "string" then
		for _, name in string.split(text, ",") do
			if Guide.flags[name] then
				flags[name] = true
			end
		end
	end
	return flags
end

return GuideUtil
