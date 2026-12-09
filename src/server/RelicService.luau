--!strict
-- Relics found during the current run (Orkaan only). They count for the whole group
-- and are lost when the run restarts. Other services ask getBonus(id).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Relics = require(ReplicatedStorage.Shared.Config.Relics)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local Kinds = GameState.AnnouncementKinds

local RelicService = {}

local active: { string } = {}
local random = Random.new()

local function publish()
	ReplicatedStorage:SetAttribute(Attr.Relics, table.concat(active, ","))
end

-- The relic's value if it is active, otherwise 0 (e.g. 0.1 for +10%).
function RelicService.getBonus(id: string): number
	if table.find(active, id) then
		local relic = Relics.list[id]
		return if relic then relic.value else 0
	end
	return 0
end

-- Adds a random relic the group doesn't have yet. Returns its id, or nil when full.
function RelicService.grantRandom(): string?
	if #active >= Relics.maxActive then
		return nil
	end
	local options: { string } = {}
	for _, id in Relics.order do
		if not table.find(active, id) then
			table.insert(options, id)
		end
	end
	if #options == 0 then
		return nil
	end
	local id = options[random:NextInteger(1, #options)]
	table.insert(active, id)
	publish()
	local relic = Relics.list[id]
	Remotes.get("Announcement"):FireAllClients(`Relikwie: {relic.displayName} ({relic.description})`, Kinds.Good)
	return id
end

function RelicService.reset()
	table.clear(active)
	publish()
end

function RelicService:Init()
	publish()
end

return RelicService
