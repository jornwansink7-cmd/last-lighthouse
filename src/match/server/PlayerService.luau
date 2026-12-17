--!strict
-- Match places: the player's health and the weapon other players see in their hand.
-- Max health comes from Config/Combat, +10% with lobby upgrade KeeperHouse.
-- The held weapon is the same model as in first person (shared/WeaponModels), welded to the right hand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local DataService = require(script.Parent.Parent.Common.DataService)

local HELD_NAME = "HeldWeapon"
local TIER_ATTRIBUTE = "Tier" -- on the held model

local PlayerService = {}

local function getMaxHealth(player: Player): number
	local bonus = if DataService.hasUpgrade(player, "KeeperHouse") then Upgrades.effects.maxHealthBonus else 0
	return math.floor(Combat.playerMaxHealth * (1 + bonus) + 0.5)
end

local function applyHealth(player: Player, refill: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local wasFull = humanoid.Health >= humanoid.MaxHealth
	humanoid.MaxHealth = getMaxHealth(player)
	if refill or wasFull then
		humanoid.Health = humanoid.MaxHealth
	end
end

-- The tier of the weapon in the player's hands; "" while their data is not loaded.
local function heldTier(player: Player): string
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	return if typeof(weaponId) == "string" then AttachmentUtil.forPlayer(player).tiers[weaponId] or "" else ""
end

-- The attachments on the weapon in the player's hands, and a key of the whole look (tier + attachments)
-- to see when it has to be rebuilt.
local function heldAttachments(player: Player): ({ [string]: AttachmentUtil.Attachment }, string)
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local worn: { [string]: AttachmentUtil.Attachment } = {}
	if typeof(weaponId) == "string" then
		worn = AttachmentUtil.onWeapon(AttachmentUtil.forPlayer(player), weaponId)
	end
	local ids: { string } = {}
	for slotId, attachment in worn do
		table.insert(ids, `{slotId}={attachment.id}`)
	end
	table.sort(ids)
	return worn, heldTier(player) .. "|" .. table.concat(ids, ",")
end

local attachHeldWeapon: (player: Player) -> ()
function attachHeldWeapon(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local old = character:FindFirstChild(HELD_NAME)
	if old then
		old:Destroy()
	end

	local value = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local weaponId = if typeof(value) == "string" and Viewmodel.shapes[value] then value else Combat.starterWeaponId
	if not WeaponModels.isLoaded(weaponId) then
		task.spawn(function()
			if WeaponModels.load(weaponId, Viewmodel.loadTimeout) and player.Character == character then
				attachHeldWeapon(player) -- replaces the simple blocks
			end
		end)
	end

	local model = Instance.new("Model")
	model.Name = HELD_NAME
	-- Grip point: in the palm, pointing forward along the hand.
	local gripCFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -0.2) * CFrame.Angles(math.rad(-90), 0, 0)
	local tierId = heldTier(player)
	local worn, look = heldAttachments(player)
	model:SetAttribute(TIER_ATTRIBUTE, look)
	for _, piece in WeaponModels.build(weaponId, tierId, worn) do
		local part = piece.part
		part.Anchored = false
		part.Massless = true
		part.CFrame = gripCFrame * CFrame.new(piece.offset)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	model.Parent = character
end

local function onCharacterAdded(player: Player, character: Model)
	character:WaitForChild("Humanoid")
	applyHealth(player, true)
	if character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm") then
		attachHeldWeapon(player)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.WeaponId):Connect(function()
		attachHeldWeapon(player)
	end)
end

function PlayerService:Init()
	-- Data loads after the character spawns: apply the KeeperHouse bonus once it is there.
	DataService.Changed.Event:Connect(function(player: Player)
		applyHealth(player, false)
		local held = player.Character and player.Character:FindFirstChild(HELD_NAME)
		if held and held:GetAttribute(TIER_ATTRIBUTE) ~= select(2, heldAttachments(player)) then
			attachHeldWeapon(player)
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return PlayerService
