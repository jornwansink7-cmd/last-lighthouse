--!strict
-- ShieldBearer (Schildrager): walks and hits like the Walker, but carries a shield in front.
-- The blocking itself happens in CombatService: a bullet that hits the Shield part stops there,
-- and explosions in front of it (within Enemies.shieldFrontAngle) do no damage.
-- Hit it from the side, or break the shield with Enemies.shieldHits shots.

local Walker = require(script.Parent.Walker)

local ShieldBearer = {}

ShieldBearer.step = Walker.step

return ShieldBearer
