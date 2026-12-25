--!strict
-- The photo in the boat menus (ChartMenu) that shows the enemies of a destination in 3D, one at
-- a time, with arrows to the next and the previous one and the name on its white border.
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
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local colors = Theme.post.colors

local PLATE_HEIGHT = 62 -- white border under the picture
local BORDER = 12
local ARROW_SIZE = Vector2.new(38, 56)
local SWAY = 0.45 -- radians the view turns left and right
local SWAY_SPEED = 0.7
local FOV = 35
local MARGIN = 1.12 -- space around the body
local NAME_SIZE = 24

export type Item = { roleId: string, modelId: string, bossId: string?, name: string, note: string }
export type Boss = { id: string, name: string }

local EnemyPreview = {}

local cache: { [string]: Model } = {} -- model id -> finished body

-- The enemies of a location or stage: the strongest first, the boss last. `healthScale` is how much
-- stronger they are there, `bossScale` counts for the boss only (default 1).
function EnemyPreview.items(names: { [string]: string }, models: { [string]: string }?, boss: Boss?, healthScale: number, bossScale: number?): { Item }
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
		local health = Enemies.roles.Boss.maxHealth * Bosses.list[boss.id].healthScale * healthScale * (bossScale or 1)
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
	local photo, window = PostKit.photo(page, "View", position, UDim2.fromOffset(size.X, size.Y), nil, PLATE_HEIGHT)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Model"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(150, 150, 165)
	viewport.LightColor = Color3.fromRGB(255, 236, 200)
	viewport.LightDirection = Vector3.new(-0.6, -0.8, 1)
	viewport.Parent = window
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local function centred(parent: Instance, name: string, textSize: number, color: Color3, position: UDim2, height: number, typed: boolean?): TextLabel
		local label = PostKit.text(parent, name, "", textSize, color, typed)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = position
		label.Size = UDim2.new(1, -16, 0, height)
		return label
	end
	local nameLabel = centred(photo, "Name", NAME_SIZE, colors.ink, UDim2.new(0, 8, 1, 4 - PLATE_HEIGHT), 32, true)
	nameLabel.TextScaled = true -- long names get smaller
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = NAME_SIZE
	limit.Parent = nameLabel
	local noteLabel = centred(photo, "Note", 15, colors.inkMuted, UDim2.new(0, 8, 1, 35 - PLATE_HEIGHT), 20)
	local loadingLabel = centred(window, "Loading", 18, colors.ink, UDim2.new(0, 8, 0.5, -12), 24)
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
			local aspect = (size.X - BORDER * 2) / (size.Y - PLATE_HEIGHT - BORDER)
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
		local button = PostKit.button(
			window,
			if step < 0 then "Previous" else "Next",
			if step < 0 then "<" else ">",
			UDim2.new(if step < 0 then 0 else 1, if step < 0 then 6 else -6, 0.5, 0),
			UDim2.fromOffset(ARROW_SIZE.X, ARROW_SIZE.Y)
		)
		button.AnchorPoint = Vector2.new(if step < 0 then 0 else 1, 0.5)
		button.TextSize = 26
		button.Activated:Connect(function()
			selected = (selected - 1 + step) % #items + 1
			update()
			PostKit.sway(photo)
		end)
		table.insert(arrows, button)
	end

	return function(key: string, newItems: { Item })
		if key ~= destination then
			destination = key
			PostKit.sway(photo)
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
