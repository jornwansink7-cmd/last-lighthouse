--!strict
-- Small helpers around Config/Weapons, shared by the client and the server.

local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local Weapons = require(script.Parent.Config.Weapons)

local WeaponUtil = {}

-- Shots per second while the trigger has been held for `heldSeconds`. A weapon with a spin-up
-- (Minigun) starts at spinUpStartRate × fireRate and reaches the full fireRate after spinUpTime.
function WeaponUtil.fireRateAt(weapon: Weapons.WeaponConfig, heldSeconds: number): number
	if weapon.spinUpTime <= 0 then
		return weapon.fireRate
	end
	local progress = math.clamp(heldSeconds / weapon.spinUpTime, 0, 1)
	return weapon.fireRate * (weapon.spinUpStartRate + (1 - weapon.spinUpStartRate) * progress)
end

-- 1 (F) .. 9 (SSS); 0 for something that is no tier.
function WeaponUtil.tierRank(tierId: any): number
	return if typeof(tierId) == "string" then table.find(WeaponTiers.order, tierId) or 0 else 0
end

-- Whether a weapon exists in this tier (the best weapons start at tier S).
function WeaponUtil.hasTier(weaponId: string, tierId: any): boolean
	local weapon = Weapons[weaponId]
	return weapon ~= nil and WeaponUtil.tierRank(tierId) >= WeaponUtil.tierRank(weapon.minTier)
end

-- A weapon's stats at a tier, without attachments. An unknown tier counts as its lowest one.
function WeaponUtil.atTier(weaponId: string, tierId: any): Weapons.WeaponConfig
	local base = Weapons[weaponId]
	assert(base, `Unknown weapon id "{weaponId}": add it to Config/Weapons.luau`)
	local tier = WeaponTiers.list[if WeaponUtil.hasTier(weaponId, tierId) then tierId else base.minTier]
	local stats = table.clone(base)
	stats.damage = base.damage * tier.damage
	stats.burnDamagePerSecond = base.burnDamagePerSecond * tier.damage
	return stats
end

-- Colour and material of one block of a weapon (Config/Viewmodel): the block "TierMark" shows the tier.
function WeaponUtil.blockLook(block: { name: string, color: Color3, material: Enum.Material }, tier: WeaponTiers.TierConfig?): (Color3, Enum.Material)
	if block.name == "TierMark" and tier then
		return tier.color, Enum.Material.Neon -- glows, or you would not see it at night
	end
	return block.color, block.material
end

-- Splits "StormRifle:SSS" into the weapon id and the tier (nil without one).
function WeaponUtil.parseTiered(text: string): (string, string?)
	local parts = string.split(text, ":")
	return parts[1], parts[2]
end

-- Weapon ids sorted by their order in the menus.
function WeaponUtil.ordered(): { string }
	local ids: { string } = {}
	for id in Weapons do
		table.insert(ids, id)
	end
	table.sort(ids, function(a: string, b: string)
		return Weapons[a].order < Weapons[b].order
	end)
	return ids
end

-- Parses a comma-separated attribute value ("Pistol,SMG") into a list.
function WeaponUtil.splitList(value: any): { string }
	local list: { string } = {}
	if typeof(value) == "string" then
		for _, item in string.split(value, ",") do
			if item ~= "" then
				table.insert(list, item)
			end
		end
	end
	return list
end

return WeaponUtil
