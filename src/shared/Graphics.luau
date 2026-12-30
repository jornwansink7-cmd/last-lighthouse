--!strict
-- Client: whether the light graphics are on now (Config/Graphics). common/client/GraphicsController
-- decides; everything that draws a lot asks here.

local Graphics = {}

local light = false
local changed = Instance.new("BindableEvent")

function Graphics.isLight(): boolean
	return light
end

function Graphics.set(value: boolean)
	if value ~= light then
		light = value
		changed:Fire()
	end
end

-- Runs `update` now and at every change.
function Graphics.follow(update: () -> ())
	changed.Event:Connect(update)
	update()
end

return Graphics
