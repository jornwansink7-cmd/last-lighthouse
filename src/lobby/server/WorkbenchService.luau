--!strict
-- The workbench in the lobby (after upgrade Workbench): put attachments on weapons, take them
-- off and dismantle them for coins. Every request is checked here (DataService does the change);
-- the client (WorkbenchController) only asks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local PROMPT_NAME = "WorkbenchPrompt"

local WorkbenchService = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function canUseWorkbench(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Lobby.workbenchUpgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Lobby.workbenchUpgradeId].displayName}`, Kinds.Bad)
		return false
	end
	return true
end

local function onEquip(player: Player, weaponId: any, attachmentId: any)
	if typeof(weaponId) ~= "string" or typeof(attachmentId) ~= "string" or not Weapons[weaponId] then
		return
	end
	if not canUseWorkbench(player) then
		return
	end
	local attachment = AttachmentUtil.find(DataService.getAttachments(player), attachmentId)
	local problem = DataService.equipAttachment(player, weaponId, attachmentId)
	if problem then
		toast(player, problem, Kinds.Bad)
	elseif attachment then
		toast(player, `{AttachmentUtil.title(attachment)} zit op {Weapons[weaponId].displayName}`, Kinds.Good)
	end
end

local function onUnequip(player: Player, weaponId: any, slotId: any)
	if typeof(weaponId) ~= "string" or typeof(slotId) ~= "string" or not Attachments.slots[slotId] then
		return
	end
	if not canUseWorkbench(player) then
		return
	end
	local problem = DataService.unequipAttachment(player, weaponId, slotId)
	if problem then
		toast(player, problem, Kinds.Bad)
	end
end

local function onScrap(player: Player, attachmentId: any)
	if typeof(attachmentId) ~= "string" or not canUseWorkbench(player) then
		return
	end
	local attachment = AttachmentUtil.find(DataService.getAttachments(player), attachmentId)
	local coins = DataService.scrapAttachment(player, attachmentId)
	if attachment and coins > 0 then
		toast(player, `{AttachmentUtil.title(attachment)} ontmanteld: +{NumberFormat.short(coins)} coins`, Kinds.Good)
	end
end

local function addPrompt()
	local bench = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Lobby.workbenchUpgradeId)
		:WaitForChild("Restored")
		:WaitForChild(Lobby.benchPartName)
	if not bench:IsA("BasePart") then
		warn(`[WorkbenchService] Lobby.Upgrades.{Lobby.workbenchUpgradeId}.Restored.{Lobby.benchPartName} is not a part`)
		return
	end
	-- Only visible for players who restored the workbench (IslandController); checked again here.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT_NAME
	prompt.ActionText = "Gebruiken"
	prompt.ObjectText = "Werkbank"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = bench
	prompt.Triggered:Connect(function(player: Player)
		if canUseWorkbench(player) then
			Remotes.get("OpenWorkbench"):FireClient(player)
		end
	end)
end

function WorkbenchService:Init()
	Remotes.get("EquipAttachment").OnServerEvent:Connect(onEquip)
	Remotes.get("UnequipAttachment").OnServerEvent:Connect(onUnequip)
	Remotes.get("ScrapAttachment").OnServerEvent:Connect(onScrap)
end

function WorkbenchService:Start()
	addPrompt()
end

return WorkbenchService
