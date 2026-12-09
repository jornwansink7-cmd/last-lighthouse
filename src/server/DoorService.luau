--!strict
-- Owns the lighthouse door: its health, taking damage, and losing the night when it falls.
-- The door's health lives in the "Health" / "MaxHealth" attributes on the Door model,
-- so clients can read it for the HUD; only this service ever writes them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UpgradeService = require(script.Parent.UpgradeService)
local RelicService = require(script.Parent.RelicService)

local DoorService = {}

-- Fires once when the door reaches 0 health.
DoorService.Destroyed = Instance.new("BindableEvent")

local door: Model
local doorPart: BasePart
local attackPoint: BasePart
local destroyed = false
local intactTransparency = 0
local maxHealth = Lighthouse.doorMaxHealth -- base value raised by the DoorArmor upgrade

function DoorService:Init()
	local lighthouse = workspace:WaitForChild("Map"):WaitForChild("Lighthouse")
	door = lighthouse:WaitForChild("Door") :: Model
	doorPart = door:WaitForChild("DoorPart") :: BasePart
	attackPoint = door:WaitForChild("AttackPoint") :: BasePart
	intactTransparency = doorPart.Transparency

	door:SetAttribute("MaxHealth", maxHealth)
	door:SetAttribute("Health", maxHealth)

	UpgradeService.Changed.Event:Connect(function()
		local armorLevel = UpgradeService.getEffectiveLevel("DoorArmor")
		DoorService.setMaxHealth(Lighthouse.doorMaxHealth * (1 + Upgrades.doorHealthPerLevel * armorLevel))
	end)
end

-- Changes the door's max health. Extra max health is added to the current health
-- straight away; less max health only caps it.
function DoorService.setMaxHealth(newMaxHealth: number)
	local gained = math.max(0, newMaxHealth - maxHealth)
	maxHealth = newMaxHealth
	door:SetAttribute("MaxHealth", maxHealth)
	if not destroyed then
		door:SetAttribute("Health", math.min(maxHealth, DoorService.getHealth() + gained))
	end
end

-- Puts a brand-new door back (start of a new run).
function DoorService.reset()
	destroyed = false
	doorPart.CanCollide = true
	doorPart.Transparency = intactTransparency
	door:SetAttribute("MaxHealth", maxHealth)
	door:SetAttribute("Health", maxHealth)
end

-- Repairs a fraction (0-1) of the door's max health. Does nothing to a fallen door.
function DoorService.repair(fraction: number)
	if destroyed then
		return
	end
	local health = math.min(maxHealth, DoorService.getHealth() + maxHealth * fraction)
	door:SetAttribute("Health", health)
end

function DoorService.isDestroyed(): boolean
	return destroyed
end

function DoorService.getHealth(): number
	return door:GetAttribute("Health") :: number
end

-- Where enemies should walk to (just in front of the door).
function DoorService.getAttackPoint(): Vector3
	return attackPoint.Position
end

function DoorService.getDoorPosition(): Vector3
	return doorPart.Position
end

function DoorService.damage(amount: number)
	if destroyed or amount <= 0 then
		return
	end
	amount *= 1 - RelicService.getBonus("AnchorChain")

	local health = math.max(0, DoorService.getHealth() - amount)
	door:SetAttribute("Health", health)

	if health <= 0 then
		destroyed = true
		doorPart.CanCollide = false
		doorPart.Transparency = Lighthouse.brokenDoorTransparency
		print("[DoorService] The door has fallen: night lost")
		Remotes.get("NightLost"):FireAllClients()
		DoorService.Destroyed:Fire()
	end
end

return DoorService
