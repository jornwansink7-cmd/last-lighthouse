--!strict
-- Match places: the player's health and the weapon other players see in their hand.
-- Max health comes from Config/Combat, +10% with lobby upgrade KeeperHouse.
-- The held weapon is a simple copy of the viewmodel shape (Config/Viewmodel), welded to the right hand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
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

local function attachHeldWeapon(player: Player)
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

	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local shape = (if typeof(weaponId) == "string" then Viewmodel.shapes[weaponId] else nil) or Viewmodel.shapes.Pistol

	local model = Instance.new("Model")
	model.Name = HELD_NAME
	-- Grip point: in the palm, pointing forward along the hand.
	local gripCFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -0.2) * CFrame.Angles(math.rad(-90), 0, 0)
	local tierId = heldTier(player)
	model:SetAttribute(TIER_ATTRIBUTE, tierId)
	local tier = WeaponTiers.list[tierId]
	for _, block in shape.blocks do
		local color, material = WeaponUtil.blockLook(block, tier)
		local part = Instance.new("Part")
		part.Name = block.name
		part.Size = block.size
		part.Color = color
		part.Material = material
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = gripCFrame * CFrame.new(block.offset)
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
		if held and held:GetAttribute(TIER_ATTRIBUTE) ~= heldTier(player) then
			attachHeldWeapon(player)
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return PlayerService
