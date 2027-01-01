--!strict
-- A window in a menu (ViewportFrame) with one 3D model, such as a chest, a weapon or an attachment.

local FOV = 30
local MARGIN = 1.08 -- space around the model

local ModelWindow = {}

function ModelWindow.new(parent: Instance, name: string): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = name
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(150, 150, 165)
	viewport.LightColor = Color3.fromRGB(255, 236, 200)
	viewport.LightDirection = Vector3.new(-0.6, -0.8, 1)
	viewport.Parent = parent
	return viewport
end

-- One model of loose parts with their offsets ({ part, offset }, from WeaponModels.build and buildAttachment).
function ModelWindow.fromPieces(pieces: { any }): Model
	local model = Instance.new("Model")
	for _, piece in pieces do
		piece.part.CFrame = CFrame.new(piece.offset)
		piece.part.Parent = model
	end
	return model
end

-- Puts a model in the window, filling it. Returns the function that turns the view: 0 is from the
-- front (-Z), in radians. `angle` is where it starts, `height` how far the camera looks down on it,
-- `ratio` the width of the window through its height, for one that is not on the screen yet.
function ModelWindow.show(viewport: ViewportFrame, model: Model, angle: number, height: number, ratio: number?): (angle: number) -> ()
	viewport:ClearAllChildren()
	model.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local box, size = model:GetBoundingBox()
	local frame = viewport.AbsoluteSize
	local aspect = ratio or if frame.Y > 0 then frame.X / frame.Y else 1
	local needed = math.max(size.Y * 1.15, math.max(size.X, size.Z) * 1.1 / aspect)
	local distance = needed / 2 / math.tan(math.rad(FOV / 2)) * MARGIN + math.min(size.X, size.Z) / 2
	local function turn(at: number)
		local direction = Vector3.new(math.sin(at), height, -math.cos(at)).Unit
		camera.CFrame = CFrame.lookAt(box.Position + direction * distance, box.Position)
	end
	turn(angle)
	return turn
end

return ModelWindow
