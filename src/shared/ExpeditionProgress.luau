--!strict
-- Schrootexpeditie progress rules, shared by the lobby menu and the expedition server:
--   * you need upgrade Boathouse (Config/Expeditions.upgradeId): you leave with its sailboat;
--   * area N opens once you got away from area N-1 (the first is always open);
--   * an area without a map is not built yet.
-- `cleared` = how many areas the player got away from (DataService ExpeditionCleared).

local Expeditions = require(script.Parent.Config.Expeditions)
local Upgrades = require(script.Parent.Config.Upgrades)
local StoryProgress = require(script.Parent.StoryProgress)

local ExpeditionProgress = {}

-- Why an area cannot be played, or nil when it can.
function ExpeditionProgress.lockReason(areaId: string, cleared: number, upgradesBought: number): string?
	local index = Expeditions.index(areaId)
	if not index then
		return "Dit gebied bestaat niet"
	end
	if not StoryProgress.hasUpgrade(upgradesBought, Expeditions.upgradeId) then
		return `Herstel eerst: {Upgrades.byId[Expeditions.upgradeId].displayName}`
	end
	if index > cleared + 1 then
		return `Ontsnap eerst uit {Expeditions.list[index - 1].displayName}`
	end
	if not Expeditions.list[index].map then
		return "Nog niet gebouwd"
	end
	return nil
end

-- What getting away from an area newly opens (texts for the end screen).
function ExpeditionProgress.unlocksAfterEscape(cleared: number, areaId: string): { string }
	local index = Expeditions.index(areaId)
	local texts: { string } = {}
	if not index or index <= cleared then
		return texts
	end
	local nextArea = Expeditions.list[index + 1]
	if nextArea then
		table.insert(texts, `{nextArea.displayName} is open!`)
	end
	return texts
end

return ExpeditionProgress
