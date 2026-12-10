--!strict
-- Story progress rules, shared by the lobby menu and the servers:
--   * stage N opens once stage N-1 is cleared (stage 1 is always open);
--   * stages 6-10 need upgrade Boathouse, 11-15 upgrade RadioTower (Config/StoryStages);
--   * a stage without a map is not built yet.
-- `cleared` is the highest stage cleared (DataService StoryStageCleared), `upgradesBought`
-- how many lobby upgrades are bought (they go in order).

local StoryStages = require(script.Parent.Config.StoryStages)
local Upgrades = require(script.Parent.Config.Upgrades)
local Weapons = require(script.Parent.Config.Weapons)

local StoryProgress = {}

function StoryProgress.hasUpgrade(upgradesBought: number, upgradeId: string): boolean
	local upgrade = Upgrades.byId[upgradeId]
	local index = if upgrade then table.find(Upgrades.list, upgrade) else nil
	return index ~= nil and upgradesBought >= index
end

-- Why a stage cannot be played, or nil when it can.
function StoryProgress.lockReason(stage: number, cleared: number, upgradesBought: number): string?
	local config = StoryStages.list[stage]
	if not config then
		return "Deze stage bestaat niet"
	end
	if stage > cleared + 1 then
		return `Haal eerst stage {stage - 1}: {StoryStages.list[stage - 1].displayName}`
	end
	local upgradeId = StoryStages.requiredUpgrade(stage)
	if upgradeId and not StoryProgress.hasUpgrade(upgradesBought, upgradeId) then
		return `Herstel eerst: {Upgrades.byId[upgradeId].displayName}`
	end
	if not StoryStages.isBuilt(stage) then
		return "Nog niet gebouwd"
	end
	return nil
end

-- What clearing `stage` newly opens (texts for the end screen). Empty when it was cleared before.
function StoryProgress.unlocksAfterWin(cleared: number, stage: number): { string }
	local texts: { string } = {}
	if stage <= cleared then
		return texts
	end
	local weaponIds: { string } = {}
	for weaponId, weapon in Weapons do
		if weapon.unlockStage == stage then
			table.insert(weaponIds, weaponId)
		end
	end
	table.sort(weaponIds, function(a: string, b: string)
		return Weapons[a].order < Weapons[b].order
	end)
	for _, weaponId in weaponIds do
		table.insert(texts, `{Weapons[weaponId].displayName} is nu te koop in de wapenwinkel!`)
	end
	local nextStage = StoryStages.list[stage + 1]
	if nextStage then
		table.insert(texts, `Stage {stage + 1}: {nextStage.displayName} ontgrendeld!`)
	end
	return texts
end

return StoryProgress
