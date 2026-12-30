--!strict
-- The health bar above every enemy (this client only): its name, a brass tube and, for a shield
-- bearer, how many shots its shield still takes. It shows when the enemy is near or was just hit
-- (Config/EnemyBar), and is only built then. Walls hide it, on dark maps an enemy
-- that is near also has to be in your flashlight or the lighthouse beam, and enemies hidden by MistGhostController have none. Bosses have BossHudController.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyBar = require(ReplicatedStorage.Shared.Config.EnemyBar)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.Attributes
local EnemyAttr = GameState.EnemyAttributes
local colors = EnemyBar.colors

local ENEMY_TAG = "Enemy"
local HITS_LEFT = "HitsLeft" -- on the shield, set by CombatService
local PIP = 9 -- pixels, width of a little shield
local PIP_GAP = 6
local PIP_ROOM = 20 -- pixels kept free under the tube for them
local SCREW_ROOM = 12 -- brass left and right of the tube
local BRASS_ROOM = 4 -- and above and below it
local SCALE_STEP = 0.05 -- every other scale has to be drawn again

type Bar = {
	gui: BillboardGui,
	group: CanvasGroup,
	scale: UIScale,
	fill: Frame,
	trail: Frame,
	glow: UIStroke,
	pips: { { Frame } },
	shown: number, -- 0..1
}
type Entry = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	isBig: boolean,
	hitUntil: number,
	diedAt: number?,
	fraction: number,
	bar: Bar?,
}

local EnemyHealthBarController = {}

local tracked: { [Model]: Entry } = {}
local folder: Folder
local isDark = false

local function frame(parent: Instance, name: string, color: Color3, position: UDim2, size: UDim2, layer: number, corner: number?): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.BorderSizePixel = 0
	new.BackgroundColor3 = color
	new.Position = position
	new.Size = size
	new.ZIndex = layer
	if corner then
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, corner)
		round.Parent = new
	end
	new.Parent = parent
	return new
end

-- Three colours from top to bottom.
local function paint(target: Frame, list: { Color3 })
	target.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, list[1]),
		ColorSequenceKeypoint.new(0.4, list[2]),
		ColorSequenceKeypoint.new(1, list[3]),
	})
	gradient.Parent = target
end

local function shieldOf(entry: Entry): BasePart?
	local shield = entry.model:FindFirstChild(Enemies.shieldPartName)
	return if shield and shield:IsA("BasePart") then shield else nil
end

local function shieldHits(shield: BasePart): (number, number)
	local own = shield:GetAttribute(Enemies.shieldHitsAttribute)
	local total = if typeof(own) == "number" then own else Enemies.shieldHits
	local left = shield:GetAttribute(HITS_LEFT)
	return if typeof(left) == "number" then left else total, total
end

local function refreshShield(entry: Entry)
	local bar = entry.bar
	if not bar then
		return
	end
	local shield = shieldOf(entry)
	local left = if shield then (shieldHits(shield)) else 0
	for n, pieces in bar.pips do
		for _, piece in pieces do
			piece.Visible = left > 0
			piece.BackgroundColor3 = if n <= left then colors.shield else colors.shieldLost
		end
	end
end

-- Top of the body as it stands now, in studs above its root.
local function topOf(entry: Entry): number
	local top = entry.root.Position.Y + entry.root.Size.Y / 2
	for _, part in entry.model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local cf, size = part.CFrame, part.Size / 2
			local half = math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z
			top = math.max(top, cf.Position.Y + half)
		end
	end
	return top - entry.root.Position.Y
end

local function build(entry: Entry): Bar
	local size = if entry.isBig then EnemyBar.bigSize else EnemyBar.size
	local textSize = if entry.isBig then EnemyBar.bigNameSize else EnemyBar.nameSize
	local textHeight = textSize + 6

	local gui = Instance.new("BillboardGui")
	gui.Name = "EnemyBar"
	gui.Size = UDim2.fromOffset(size.X + 60, size.Y + textHeight + PIP_ROOM + 8)
	gui.SizeOffset = Vector2.new(0, 0.5) -- stands on the point above the enemy
	gui.StudsOffsetWorldSpace = Vector3.new(0, topOf(entry) + EnemyBar.gap, 0)
	gui.LightInfluence = 0 -- the flashlight would burn it white
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.Adornee = entry.root

	local group = Instance.new("CanvasGroup") -- fades as one
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	group.AnchorPoint = Vector2.new(0.5, 1)
	group.Position = UDim2.fromScale(0.5, 1)
	group.Size = UDim2.fromScale(1, 1)
	group.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = group

	local name = Instance.new("TextLabel")
	name.Name = "EnemyName"
	name.BackgroundTransparency = 1
	name.FontFace = Theme.post.fonts.body
	name.TextSize = textSize
	name.TextColor3 = Theme.post.colors.cream
	name.TextStrokeColor3 = Theme.post.colors.shadow
	name.TextStrokeTransparency = 0.25
	name.Text = entry.humanoid.DisplayName
	name.Size = UDim2.new(1, 0, 0, textHeight)
	name.Parent = group

	local at = UDim2.new(0.5, -size.X / 2, 0, textHeight)
	local area = UDim2.fromOffset(size.X, size.Y)
	frame(group, "Lip", colors.brassEdge, at + UDim2.fromOffset(0, 3), area, 1, 7) -- the thickness under it
	local brass = frame(group, "Brass", Color3.new(), at, area, 2, 7)
	paint(brass, colors.brass)
	local glow = Instance.new("UIStroke")
	glow.Color = colors.brassEdge
	glow.Thickness = 1.5
	glow.Parent = brass
	for _, x in { SCREW_ROOM / 2 - 1, size.X - SCREW_ROOM / 2 + 1 } do
		local screw = frame(brass, "Screw", colors.brassEdge, UDim2.new(0, x, 0.5, 0), UDim2.fromOffset(6, 6), 1, 3)
		screw.AnchorPoint = Vector2.new(0.5, 0.5)
	end

	local tube = frame(brass, "Tube", colors.tube, UDim2.fromOffset(SCREW_ROOM, BRASS_ROOM), UDim2.new(1, -SCREW_ROOM * 2, 1, -BRASS_ROOM * 2), 2, 5)
	local fraction = UDim2.fromScale(entry.fraction, 1)
	local trail = frame(tube, "Trail", colors.trail, UDim2.new(), fraction, 1, 5)
	local fill = frame(tube, "Fill", Color3.new(), UDim2.new(), fraction, 2, 5)
	paint(fill, colors.fill)
	local shine = frame(tube, "Shine", Color3.new(1, 1, 1), UDim2.fromOffset(3, 1), UDim2.new(1, -6, 0.35, 0), 3, 3)
	shine.BackgroundTransparency = 0.68

	local pips: { { Frame } } = {}
	local shield = shieldOf(entry)
	if shield then
		local _, total = shieldHits(shield)
		local width = total * PIP + (total - 1) * PIP_GAP
		for n = 1, total do
			local left = at + UDim2.fromOffset(size.X / 2 - width / 2 + (n - 1) * (PIP + PIP_GAP), size.Y + 6)
			local top = frame(group, "Shield", colors.shield, left, UDim2.fromOffset(PIP, 6), 3)
			local point = frame(group, "ShieldPoint", colors.shield, left + UDim2.fromOffset(PIP / 2, 6), UDim2.fromOffset(PIP * 0.707, PIP * 0.707), 3)
			point.AnchorPoint = Vector2.new(0.5, 0.5)
			point.Rotation = 45
			table.insert(pips, { top, point })
		end
	end

	gui.Parent = folder
	return { gui = gui, group = group, scale = scale, fill = fill, trail = trail, glow = glow, pips = pips, shown = 0 }
end

local function onHealth(entry: Entry)
	local humanoid = entry.humanoid
	local fraction = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 0
	local before = entry.fraction
	entry.fraction = fraction
	if fraction < before then
		entry.hitUntil = os.clock() + EnemyBar.hitTime
	end
	if humanoid.Health <= 0 and not entry.diedAt then
		entry.diedAt = os.clock()
	end
	local bar = entry.bar
	if not bar then
		return -- built with this fraction once it shows
	end
	local size = UDim2.fromScale(fraction, 1)
	TweenService:Create(bar.fill, TweenInfo.new(EnemyBar.fillTime), { Size = size }):Play()
	if fraction < before then
		-- The part that was lost stays light for a moment. A next hit starts this again.
		TweenService:Create(bar.trail, TweenInfo.new(EnemyBar.trailTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, EnemyBar.trailDelay), { Size = size }):Play()
	else
		TweenService:Create(bar.trail, TweenInfo.new(EnemyBar.fillTime), { Size = size }):Play()
	end
end

local function removeBar(entry: Entry)
	if entry.bar then
		entry.bar.gui:Destroy()
		entry.bar = nil
	end
end

local function track(instance: Instance)
	if not instance:IsA("Model") or tracked[instance] then
		return
	end
	local model = instance :: Model
	local humanoid = model:WaitForChild("Humanoid", 10)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or not root or not root:IsA("BasePart") or not model:IsDescendantOf(workspace) then
		return
	end
	local role = model:GetAttribute(EnemyAttr.Role)
	if typeof(role) == "string" and EnemyBar.hiddenRoles[role] then
		return
	end
	local entry: Entry = {
		model = model,
		humanoid = humanoid,
		root = root,
		isBig = typeof(role) == "string" and EnemyBar.bigRoles[role] == true,
		hitUntil = 0,
		diedAt = nil,
		fraction = 1,
		bar = nil,
	}
	tracked[model] = entry
	humanoid.HealthChanged:Connect(function()
		onHealth(entry)
	end)
	onHealth(entry)
	local shield = shieldOf(entry)
	if shield then
		shield:GetAttributeChangedSignal(HITS_LEFT):Connect(function()
			entry.hitUntil = os.clock() + EnemyBar.hitTime
			refreshShield(entry)
		end)
		shield.AncestryChanged:Connect(function() -- broken
			refreshShield(entry)
		end)
	end
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			tracked[model] = nil
			removeBar(entry)
		end
	end)
end

-- On dark maps: in the light of the lighthouse or of your own flashlight.
local function isLit(entry: Entry, camera: Camera): boolean
	if entry.model:GetAttribute(EnemyAttr.InLight) == true then
		return true
	end
	local offset = entry.root.Position - camera.CFrame.Position
	if offset.Magnitude < 1 then
		return true
	end
	local angle = math.acos(math.clamp(camera.CFrame.LookVector:Dot(offset.Unit), -1, 1))
	return angle <= math.rad(StoryStages.flashlight.angle / 2)
end

local function update(deltaTime: number)
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local now = os.clock()
	for _, entry in tracked do
		local distance = (entry.root.Position - eye).Magnitude
		local isNear = distance <= EnemyBar.nearDistance and (not isDark or isLit(entry, camera))
		local visible = isNear or (now < entry.hitUntil and distance <= EnemyBar.hitDistance)
		if entry.diedAt then
			visible = entry.bar ~= nil and now - entry.diedAt < EnemyBar.deathTime
		end
		local isHidden = entry.root.LocalTransparencyModifier >= 1 -- a ghost outside the flashlight
		local bar = entry.bar
		if visible and not isHidden and not bar then
			bar = build(entry)
			entry.bar = bar
			refreshShield(entry)
		end
		if bar then
			local step = deltaTime / EnemyBar.fadeTime
			bar.shown = if isHidden then 0 else math.clamp(bar.shown + (if visible then step else -step), 0, 1)
			if bar.shown <= 0 then
				removeBar(entry)
			else
				bar.group.GroupTransparency = 1 - bar.shown
				local scale = math.clamp(EnemyBar.fullSizeDistance / distance, EnemyBar.minScale, 1)
				bar.scale.Scale = math.round(scale / SCALE_STEP) * SCALE_STEP
				local isLow = entry.fraction < EnemyBar.low
				bar.glow.Color = if isLow then colors.glow else colors.brassEdge
				bar.glow.Thickness = if isLow then 2.5 + math.sin(now * EnemyBar.pulse) else 1.5
			end
		end
	end
end

local function refreshDark()
	local stage = ReplicatedStorage:GetAttribute(Attr.StoryStage)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	local location = if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
	isDark = (config ~= nil and config.dark == true) or (location ~= nil and location.dark == true)
end

function EnemyHealthBarController:Start()
	folder = Instance.new("Folder")
	folder.Name = "EnemyBars"
	folder.Parent = workspace -- not in PlayerGui: that is emptied when you respawn

	ReplicatedStorage:GetAttributeChangedSignal(Attr.StoryStage):Connect(refreshDark)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.LocationId):Connect(refreshDark)
	refreshDark()
	CollectionService:GetInstanceAddedSignal(ENEMY_TAG):Connect(function(enemy: Instance)
		task.spawn(track, enemy)
	end)
	for _, enemy in CollectionService:GetTagged(ENEMY_TAG) do
		task.spawn(track, enemy)
	end
	RunService.RenderStepped:Connect(update)
end

return EnemyHealthBarController
