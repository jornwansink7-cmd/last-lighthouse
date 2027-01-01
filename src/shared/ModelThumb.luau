--!strict
-- A small 3D picture of a weapon or an attachment on a card or a plate. It loads the model when that
-- was not needed before; a weapon shows its simple blocks until then.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)

local SIDE = math.rad(90) -- a weapon from the side, muzzle to the right
local WEAPON_HEIGHT = 0.25 -- how far the camera looks down
local ATTACHMENT_ANGLE, ATTACHMENT_HEIGHT = 0.7, 0.35
local ATTACHMENTS_WITH = "Pistol" -- the attachments load together with a weapon

local ModelThumb = {}

local function window(parent: Instance, name: string, position: UDim2, size: Vector2): ViewportFrame
	local view = ModelWindow.new(parent, name)
	view.Position = position
	view.Size = UDim2.fromOffset(size.X, size.Y)
	return view
end

-- Draws now, and again once the model is there (if the picture still exists).
local function fill(view: ViewportFrame, loadId: string, draw: () -> ())
	draw()
	if WeaponModels.isLoaded(loadId) then
		return
	end
	task.spawn(function()
		if WeaponModels.load(loadId, Viewmodel.loadTimeout) and view:IsDescendantOf(game) then
			draw()
		end
	end)
end

-- A weapon as its owner has it: tier, attachments and skin from the collection.
function ModelThumb.weapon(parent: Instance, collection: AttachmentUtil.Collection, weaponId: string, position: UDim2, size: Vector2): ViewportFrame
	local view = window(parent, "Picture", position, size)
	fill(view, weaponId, function()
		local pieces = WeaponModels.build(weaponId, collection.tiers[weaponId], AttachmentUtil.onWeapon(collection, weaponId), collection.skins[weaponId])
		ModelWindow.show(view, ModelWindow.fromPieces(pieces), SIDE, WEAPON_HEIGHT, size.X / size.Y)
	end)
	return view
end

function ModelThumb.attachment(parent: Instance, attachment: AttachmentUtil.Attachment, position: UDim2, size: Vector2): ViewportFrame
	local view = window(parent, "Picture", position, size)
	fill(view, ATTACHMENTS_WITH, function()
		local pieces = WeaponModels.buildAttachment(attachment.slot, attachment.rarity, AttachmentUtil.tierOf(attachment))
		if pieces then
			ModelWindow.show(view, ModelWindow.fromPieces(pieces), ATTACHMENT_ANGLE, ATTACHMENT_HEIGHT, size.X / size.Y)
		end
	end)
	return view
end

return ModelThumb
