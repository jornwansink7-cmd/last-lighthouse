--!strict
-- The dark window in the boat menus (ChartMenu) that shows the enemies of a destination in 3D, one at
-- a time, with arrows to the next and the previous one and a name plate below.
-- The voxel models (shared/EnemyMeshBuilder) load when they are first shown and are kept for the next
-- time. A boss without a voxel model or a model that cannot load is shown as the placeholder body.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyMeshes = require(ReplicatedStorage.Shared.Config.EnemyMeshes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local EnemyMeshBuilder = require(ReplicatedStorage.Shared.EnemyMeshBuilder)
local EnemyShapes = require(ReplicatedStorage.Shared.EnemyShapes)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.colors

local PLATE_HEIGHT = 62
local ARROW_SIZE = Vector2.new(42, 64)
local SWAY = 0.45 -- radians the view turns left and right
local SWAY_SPEED = 0.7
local FOV = 35
local MARGIN = 1.12 -- space around the body
local NAME_SIZE = 30

export type Item = { roleId: string, modelId: string, bossId: string?, name: string, note: string }
export type Boss = { id: string, name: string }

local EnemyPreview = {}

local cache: { [string]: Model } = {} -- model id -> finished body

-- The enemies of a location or stage: the strongest first, the boss last. `healthScale` is how much
-- stronger they are there.
function EnemyPreview.items(names: { [string]: string }, models: { [string]: string }?, boss: Boss?, healthScale: number): { Item }
	local roleIds = {}
	for _, roleId in Enemies.order do
		if roleId ~= "Boss" and names[roleId] then
			table.insert(roleIds, roleId)
		end
	end
	table.sort(roleIds, function(a: string, b: string): boolean
		return Enemies.roles[a].maxHealth > Enemies.roles[b].maxHealth
	end)
	local items: { Item } = {}
	for index, roleId in roleIds do
		table.insert(items, {
			roleId = roleId,
			modelId = if models and models[roleId] then models[roleId] else roleId,
			name = names[roleId],
			note = `Vijand {index} van {#roleIds} · {UiKit.formatNumber(Enemies.roles[roleId].maxHealth * healthScale)} HP`,
		})
	end
	if boss then
		local health = Enemies.roles.Boss.maxHealth * Bosses.list[boss.id].healthScale * healthScale
		table.insert(items, {
			roleId = "Boss",
			modelId = Bosses.list[boss.id].model or "Boss",
			bossId = boss.id,
			name = boss.name,
			note = `Baas · {UiKit.formatNumber(health)} HP`,
		})
	end
	return items
end

-- A voxel model to look at (menus, statues in the trophy hall), or nil when there is none or it
-- cannot load. Yields the first time a model is needed.
function EnemyPreview.voxelBody(modelId: string): Model?
	if not EnemyMeshes.models[modelId] then
		return nil
	end
	local cached = cache[modelId]
	if cached then
		return cached:Clone()
	end
	local ok, result = pcall(EnemyMeshBuilder.build, modelId)
	if not ok then
		warn(`[EnemyPreview] could not load the model {modelId}, using the placeholder: {result}`)
		return nil
	end
	-- Only to look at: without the invisible root, which would count for the size.
	local root = result:FindFirstChild("HumanoidRootPart")
	if root then
		root:Destroy()
	end
	ContentProvider:PreloadAsync({ result }) -- otherwise it shows up in pieces
	cache[modelId] = result
	return result:Clone()
end

local function bodyOf(item: Item): Model
	return EnemyPreview.voxelBody(item.modelId) or EnemyShapes.build(item.roleId, item.bossId)
end

-- Builds the window. Returns the function that fills it: `key` names the destination; with the same
-- key the chosen enemy stays.
function EnemyPreview.create(page: Frame, gui: ScreenGui, position: UDim2, size: Vector2): (string, { Item }) -> ()
	local window = UiKit.frame(page, "View", colors.panel, position, UDim2.fromOffset(size.X, size.Y))
	UiKit.gradient(window, colors.panel, colors.sea)
	UiKit.border(window, colors.gold, 3)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Model"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.new(1, 0, 1, -PLATE_HEIGHT)
	viewport.Ambient = Color3.fromRGB(150, 150, 165)
	viewport.LightColor = Color3.fromRGB(255, 236, 200)
	viewport.LightDirection = Vector3.new(-0.6, -0.8, 1)
	viewport.Parent = window
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local function centred(parent: Instance, name: string, font: Font, textSize: number, color: Color3, y: number, height: number): TextLabel
		local label = UiKit.label(parent, name, "", font, textSize, color)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromOffset(8, y)
		label.Size = UDim2.new(1, -16, 0, height)
		return label
	end
	local plate = UiKit.frame(window, "Plate", colors.textStroke, UDim2.new(0, 0, 1, -PLATE_HEIGHT), UDim2.new(1, 0, 0, PLATE_HEIGHT))
	local nameLabel = centred(plate, "Name", Theme.fonts.title, NAME_SIZE, colors.text, 2, 34)
	nameLabel.TextScaled = true -- long names get smaller
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = NAME_SIZE
	limit.Parent = nameLabel
	local noteLabel = centred(plate, "Note", Theme.fonts.body, 18, colors.textMuted, 34, 22)
	local loadingLabel = centred(viewport, "Loading", Theme.fonts.body, 20, colors.textMuted, (size.Y - PLATE_HEIGHT) / 2 - 12, 24)
	loadingLabel.Text = "Laden..."
	loadingLabel.Visible = false

	local centre, distance = Vector3.zero, 10
	RunService.RenderStepped:Connect(function()
		if gui.Enabled then
			local angle = math.sin(os.clock() * SWAY_SPEED) * SWAY
			-- Bodies face -Z, so the camera stands there.
			local direction = Vector3.new(math.sin(angle), 0.12, -math.cos(angle)).Unit
			camera.CFrame = CFrame.lookAt(centre + direction * distance, centre)
		end
	end)

	local destination = ""
	local items: { Item } = {}
	local selected = 1
	local shown: string? = nil -- the body in the window, or on its way
	local turn = 0 -- counts the bodies asked for; a slow one that is no longer wanted is dropped

	local function showBody(item: Item)
		local key = `{item.modelId}/{item.bossId or ""}`
		if key == shown then
			return
		end
		shown = key
		turn += 1
		local myTurn = turn
		local old = viewport:FindFirstChildOfClass("Model")
		if old then
			old:Destroy()
		end
		loadingLabel.Visible = true
		task.spawn(function()
			local model = bodyOf(item)
			if turn ~= myTurn then -- another one was chosen while this one loaded
				model:Destroy()
				return
			end
			loadingLabel.Visible = false
			local boxCFrame, boxSize = model:GetBoundingBox()
			centre = boxCFrame.Position
			-- Far enough for the whole body, also while the view turns.
			local aspect = size.X / (size.Y - PLATE_HEIGHT)
			local needed = math.max(boxSize.Y, math.max(boxSize.X, boxSize.Z) * 1.1 / aspect)
			distance = needed / 2 / math.tan(math.rad(FOV / 2)) * MARGIN + boxSize.Z / 2
			model.Parent = viewport
		end)
	end

	local function update()
		local item = items[selected]
		if item then
			nameLabel.Text = item.name
			noteLabel.Text = item.note
			if gui.Enabled then -- nothing loads while the menu is closed
				showBody(item)
			end
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(update)

	local arrows: { TextButton } = {}
	for _, step in { -1, 1 } do
		local button = Instance.new("TextButton")
		button.Name = if step < 0 then "Previous" else "Next"
		button.Text = if step < 0 then "<" else ">"
		button.FontFace = Theme.fonts.title
		button.TextSize = 34
		button.TextColor3 = colors.gold
		button.BackgroundColor3 = colors.textStroke
		button.BackgroundTransparency = 0.3
		button.BorderSizePixel = 0
		button.AnchorPoint = Vector2.new(if step < 0 then 0 else 1, 0.5)
		button.Position = UDim2.new(if step < 0 then 0 else 1, if step < 0 then 6 else -6, 0.5, -PLATE_HEIGHT / 2)
		button.Size = UDim2.fromOffset(ARROW_SIZE.X, ARROW_SIZE.Y)
		button.Parent = window
		button.Activated:Connect(function()
			selected = (selected - 1 + step) % #items + 1
			update()
		end)
		table.insert(arrows, button)
	end

	return function(key: string, newItems: { Item })
		if key ~= destination then
			destination = key
			selected = 1
		end
		items = newItems
		for _, arrow in arrows do
			arrow.Visible = #items > 1
		end
		update()
	end
end

return EnemyPreview
