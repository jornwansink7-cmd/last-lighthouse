--!strict
-- Small helpers around Config/Weapons, shared by the client and the server.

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

-- Weapon ids sorted by their shop order.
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
