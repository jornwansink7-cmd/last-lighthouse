--!strict
-- Choosing a kind of attachment on a weapon (crow and wizard): a photo of a weapon with all seven
-- attachments and a label at each. A click on a label or on the attachment itself shows only that
-- kind in the list; a second click shows everything again. Weapon, look and places in Config/Lobby.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)

local colors = Theme.post.colors
local config = Lobby.attachmentKinds

export type Kinds = {
	-- `counts`: how many you have per slot; `chosen`: the kind in the list, nil = all.
	update: (counts: { [string]: number }, chosen: string?) -> (),
}

local AttachmentKinds = {}

local function invisibleButton(parent: Instance, name: string, onClick: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
end

-- Where the parts of an attachment are in the window: middle and size, as fractions of it.
local function areaOf(view: ViewportFrame, slotId: string, aspect: number): (Vector2?, Vector2?)
	local camera = view.CurrentCamera
	if not camera then
		return nil, nil
	end
	local tangent = math.tan(math.rad(camera.FieldOfView / 2))
	local low, high = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for _, part in view:GetDescendants() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, #slotId) == slotId then
			for corner = 0, 7 do
				local offset = Vector3.new(if corner % 2 == 0 then -0.5 else 0.5, if corner // 2 % 2 == 0 then -0.5 else 0.5, if corner // 4 == 0 then -0.5 else 0.5)
				local seen = camera.CFrame:PointToObjectSpace(part.CFrame * (offset * part.Size))
				local at = Vector2.new(0.5 + seen.X / -seen.Z / (2 * tangent * aspect), 0.5 - seen.Y / -seen.Z / (2 * tangent))
				low, high = low:Min(at), high:Max(at)
			end
		end
	end
	if low.X > high.X then
		return nil, nil
	end
	return (low + high) / 2, high - low
end

function AttachmentKinds.new(surface: Frame, position: UDim2, size: Vector2, pick: (slotId: string) -> ()): Kinds
	local _, window = PostKit.photo(surface, "Kinds", position, UDim2.fromOffset(size.X, size.Y))
	local area = size - Vector2.new(24, 24) -- of the window in the photo
	local view = ModelWindow.new(window, "Weapon")
	view.Size = UDim2.fromScale(1, 1)

	-- Around the chosen attachment.
	local ring = UiKit.frame(window, "Ring", colors.red, UDim2.new(), UDim2.new())
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.ZIndex = 3
	ring.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = ring
	UiKit.border(ring, colors.red, 3)

	local labels: { [string]: TextLabel } = {}
	local rims: { [string]: UIStroke } = {}
	local areas: { [string]: { middle: Vector2, size: Vector2 } } = {}
	local shown: string? = nil

	local function drawRing()
		local place = if shown then areas[shown] else nil
		ring.Visible = place ~= nil
		if place then
			ring.Position = UDim2.fromScale(place.middle.X, place.middle.Y)
			ring.Size = UDim2.new(place.size.X, 8, place.size.Y, 8)
		end
	end

	for _, slotId in Attachments.slotOrder do
		local at = config.labels[slotId]
		-- The label is small, the area you can click around it is not.
		local button = invisibleButton(window, slotId, function()
			pick(slotId)
		end)
		button.ZIndex = 5
		button.Position = UDim2.fromScale(at.X, at.Y)
		button.Size = UDim2.fromOffset(config.labelWidth[slotId] + 8, config.labelHeight + 14)
		local label = PostKit.text(button, "Label", "", 15, colors.cream)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromOffset(config.labelWidth[slotId], config.labelHeight)
		label.BackgroundTransparency = 0
		label.BackgroundColor3 = colors.enamel
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = label
		rims[slotId] = UiKit.border(label, colors.brass, 2)
		labels[slotId] = label
	end

	local function draw()
		local worn: { [string]: any } = {}
		for _, slotId in Attachments.slotOrder do
			worn[slotId] = { rarity = config.rarity, tier = config.tier }
		end
		ModelWindow.show(view, ModelWindow.fromPieces(WeaponModels.build(config.weapon, config.tier, worn)), math.rad(90), config.height)
		local camera = view.CurrentCamera
		if camera then
			camera.CFrame *= CFrame.new(0, 0, -config.closer)
		end
		for _, slotId in Attachments.slotOrder do
			local middle, extent = areaOf(view, slotId, area.X / area.Y)
			if middle and extent then
				areas[slotId] = { middle = middle, size = extent }
				local button = invisibleButton(window, `{slotId}Part`, function()
					pick(slotId)
				end)
				button.ZIndex = 4
				button.Position = UDim2.fromScale(middle.X, middle.Y)
				button.Size = UDim2.new(extent.X, 6, extent.Y, 6)
			end
		end
		drawRing()
	end

	local started = false
	return {
		update = function(counts: { [string]: number }, chosen: string?)
			-- The model loads the first time the menu is open (a closed one has no size yet).
			if not started and view.AbsoluteSize.Y > 0 then
				started = true
				task.spawn(function()
					if WeaponModels.load(config.weapon, Viewmodel.loadTimeout) then
						draw()
					else
						started = false
					end
				end)
			end
			for slotId, label in labels do
				local count = counts[slotId] or 0
				label.Text = `{Attachments.slots[slotId].displayName}  {count}`
				label.TextColor3 = if count > 0 or slotId == chosen then colors.cream else colors.creamMuted
				label.BackgroundColor3 = if slotId == chosen then colors.red else colors.enamel
				rims[slotId].Color = if slotId == chosen then colors.note elseif count > 0 then colors.brass else colors.brassDark
			end
			shown = chosen
			drawRing()
		end,
	}
end

return AttachmentKinds
