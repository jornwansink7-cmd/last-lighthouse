--!strict
-- Which weapon tier a place asks for (Config/Power), and how the best weapon you take along compares.
-- Used by the menus.

local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local AttachmentUtil = require(script.Parent.AttachmentUtil)
local GameState = require(script.Parent.GameState)
local WeaponUtil = require(script.Parent.WeaponUtil)

local PowerUtil = {}

-- The tier that fits a power level best.
function PowerUtil.tierFor(level: number): string
	return WeaponTiers.order[math.clamp(math.floor(level + 0.5) + 1, 1, #WeaponTiers.order)]
end

-- The best tier among the weapons this player takes along.
function PowerUtil.bestTier(player: Player): string
	local tiers = AttachmentUtil.forPlayer(player).tiers
	local best = 1
	for _, weaponId in WeaponUtil.splitList(player:GetAttribute(GameState.PlayerAttributes.Loadout)) do
		best = math.max(best, WeaponUtil.tierRank(tiers[weaponId]))
	end
	return WeaponTiers.order[best]
end

function PowerUtil.isTooWeak(player: Player, level: number): boolean
	return WeaponUtil.tierRank(PowerUtil.bestTier(player)) < WeaponUtil.tierRank(PowerUtil.tierFor(level))
end

return PowerUtil
