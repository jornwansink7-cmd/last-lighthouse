--!strict
-- Runner (Renner): fast with little health. Behaves like the Walker; its speed and health come
-- from Config/Enemies.

local Walker = require(script.Parent.Walker)

local Runner = {}

Runner.step = Walker.step

return Runner
