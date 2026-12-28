--!strict
-- The door of a Defense lighthouse, in the opening of the tower model: the voxel model Door<Map> (set
-- DefenseK), or while that is not imported one built from small blocks:
-- two leaves with planks (or steel panels), windows with light behind them, hinges, handles, a
-- doorstep and a lamp above it. Colours per map in Config/DefenseMapModels.doors. Looks only: the
-- invisible block Map.Lighthouse.Door stays for collisions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local LighthouseDoor = {}

local BACK = 9 -- studs from the middle of the tower to the bottom of the opening (defense_shapes_a.py)
local LEAF_WIDTH = 2.4
local LEAF_HEIGHT = 8.8
local PLANKS = 4 -- per leaf
local PANELS = 5 -- per leaf, steel doors

-- The voxel model; false when it is not imported or cannot load. Yields.
local function place(feet: Vector3, style: DefenseMapModels.Door, parent: Instance): boolean
	if DefenseMapModels.TEXTURE_K == "" or not MapModelBuilder.has(DefenseMeshParts, style.model) then
		return false
	end
	local out = style.porch or 0
	local origin = CFrame.new(feet + Vector3.new(0, 0, BACK + out))
	local ok, result = pcall(MapModelBuilder.place, DefenseMeshParts, style.model, origin * CFrame.Angles(0, math.pi, 0), DefenseMapModels.TEXTURE_K)
	if not ok then
		warn(`[LighthouseDoor] {style.model}: {result}`)
		return false
	end
	local function hidden(name: string, size: Vector3, at: Vector3, solid: boolean): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = solid
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = size
		part.CFrame = origin * CFrame.new(at)
		part.Parent = result
		return part
	end
	if out > 0 then
		hidden("Stop", Vector3.new(6, 11, out + 0.8), Vector3.new(0, 5.5, 0.4 - out / 2), true)
	end
	local light = Instance.new("PointLight")
	light.Color = style.glow
	light.Range = 14
	light.Brightness = style.light or DefenseMapModels.doorLight
	light.Parent = hidden("Lamp", Vector3.one, Vector3.new(0, 12, 3), false)
	result.Name = "LighthouseDoor"
	result.Parent = parent
	return true
end

-- `feet` = the middle of the tower at the ground; the door looks along +Z. Yields while the model loads.
function LighthouseDoor.build(feet: Vector3, style: DefenseMapModels.Door, parent: Instance)
	if place(feet, style, parent) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "LighthouseDoor"
	local out = style.porch or 0

	-- `z` is the distance from the back of the opening to the middle of the block.
	local function block(name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, glowing: boolean?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = not glowing
		part.Material = if glowing then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = color
		part.Size = Vector3.new(sx, sy, sz)
		part.Position = feet + Vector3.new(x, y, BACK + out + z)
		part.Parent = model
		return part
	end

	local dark = style.panelDark:Lerp(Color3.new(), 0.5)
	block("Back", 0, 5.5, 0.1, 6, 11, 0.2, dark)
	for _, side in { -1, 1 } do
		block("Jamb", side * 2.75, 5.5, 0.55, 0.5, 11, 1.1, style.trim)
	end
	block("Lintel", 0, 9.25, 0.5, 5, 0.5, 1, style.trim)
	block("Top", 0, 10.75, 0.55, 5, 0.5, 1.1, style.trim)
	block("Light", 0, 10, 0.3, 5, 1, 0.2, style.glow, true) -- the window over the door
	for n = -1, 1 do
		block("Bar", n * 1.25, 10, 0.45, 0.25, 1, 0.3, style.trim)
	end

	for _, side in { -1, 1 } do
		local middle = side * (LEAF_WIDTH / 2 + 0.06)
		local bottom = 0.2
		if style.steel then
			local height = LEAF_HEIGHT / PANELS
			for n = 1, PANELS do
				local even = n % 2 == 0
				block("Panel", middle, bottom + (n - 0.5) * height, if even then 0.4 else 0.5, LEAF_WIDTH, height - 0.12, if even then 0.4 else 0.6, if even then style.panel else style.panelDark)
			end
			block("Strip", side * 0.3, bottom + LEAF_HEIGHT / 2, 0.85, 0.2, LEAF_HEIGHT - 1, 0.12, style.glow, true)
		else
			local width = LEAF_WIDTH / PLANKS
			for n = 1, PLANKS do
				local even = n % 2 == 0
				block("Plank", middle + (n - (PLANKS + 1) / 2) * width, bottom + LEAF_HEIGHT / 2, if even then 0.4 else 0.45, width - 0.06, LEAF_HEIGHT, if even then 0.4 else 0.5, if even then style.panel else style.panelDark)
			end
			for _, y in { 1, 4.4, 8.3 } do
				block("Rail", middle, y, 0.75, LEAF_WIDTH, 0.5, 0.2, style.trim)
			end
		end
		block("WindowFrame", middle, 6.5, 0.8, 1.7, 2, 0.3, style.metal)
		block("Window", middle, 6.5, 0.9, 1.2, 1.5, 0.2, style.glow, true)
		block("WindowBar", middle, 6.5, 0.98, 0.18, 1.5, 0.15, style.metal)
		block("WindowBar", middle, 6.5, 0.98, 1.2, 0.18, 0.15, style.metal)
		block("Handle", side * 0.6, 3.6, 1.05, 0.25, 1.4, 0.25, style.metal)
		for _, y in { 3, 4.2 } do
			block("Handle", side * 0.6, y, 0.9, 0.25, 0.25, 0.4, style.metal)
		end
		for _, y in { 1.9, 7.9 } do
			block("Hinge", side * 2.1, y, 0.85, 1, 0.35, 0.25, style.metal)
		end
	end

	if out > 0 then -- a small porch: walls and a roof from the tower to the door
		for _, side in { -1, 1 } do
			block("PorchWall", side * 2.85, 5.5, -out / 2, 0.7, 11, out, style.panelDark)
		end
		block("PorchRoof", 0, 11.25, 0.2 - out / 2, 7, 0.5, out + 2, style.trim)
		block("PorchEdge", 0, 11.25, 1.25, 7, 0.3, 0.15, style.glow, true)
		local stop = block("Stop", 0, 5.5, 0.4 - out / 2, 6, 11, out + 0.8, style.trim)
		stop.Transparency = 1
		stop.CanCollide = true
	end
	block("Step", 0, 0.12, 2.2, 7.5, 0.25, 2.6, style.trim)
	block("Step", 0, 0.25, 1.5, 6.5, 0.3, 1.6, style.metal:Lerp(style.trim, 0.5))
	block("LampArm", 0, 12.6, 1.6, 0.4, 0.4, 1.6, style.metal)
	block("LampCap", 0, 12.7, 2.4, 1.5, 0.3, 1.5, style.metal)
	local lamp = block("Lamp", 0, 12, 2.4, 0.9, 1.1, 0.9, style.glow, true)
	local light = Instance.new("PointLight")
	light.Color = style.glow
	light.Range = 14
	light.Brightness = style.light or DefenseMapModels.doorLight
	light.Parent = lamp
	model.Parent = parent
end

return LighthouseDoor
