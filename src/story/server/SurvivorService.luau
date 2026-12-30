--!strict
-- The survivors of story stage 15 (Config/Survivors). The search step "rescue" places them in their
-- cells and frees them; a freed survivor walks behind the nearest living player to the boat, along
-- Map.Nav when a wall is in the way. Enemies can hurt them (EnemyAI allies): at 0 health one falls
-- down and stays there until a player holds "Overeind helpen". StoryMatchService only lets the boat
-- leave when missing() is empty. Figures of two blocks (Workspace.Survivors.<id>; each client draws the
-- voxel body over them: story/client/SurvivorFigureController), moved by the server like enemies are (anchored, no physics). clear() removes them when a match (re)starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local WalkGraph = require(script.Parent.Match.WalkGraph)
local WorldSound = require(script.Parent.Match.WorldSound)

local Attr = GameState.Attributes

local FOLDER_NAME = "Survivors"
local SKIN = Color3.fromRGB(230, 200, 170)
local HEAD_SIZE = 1.6
local ARRIVE = 0.5 -- studs: close enough to their place behind the player
local BAR_FULL = Theme.post.colors.green
local BAR_LOW = Theme.post.colors.red

type Follower = {
	id: string,
	name: string,
	model: Model,
	feet: Vector3,
	facing: Vector3,
	index: number,
	free: boolean,
	down: boolean,
	health: number,
	lastHit: number,
	ally: EnemyAI.Ally,
	bar: Frame,
	prompt: ProximityPrompt,
	walk: { [string]: any }, -- WalkGraph memory
}

local SurvivorService = {}

local folder: Folder
local followers: { Follower } = {}
local allies: { EnemyAI.Ally } = {}

-- Fires (name, down) when a survivor falls or stands up again.
SurvivorService.Changed = Instance.new("BindableEvent")

local function makePart(model: Model, name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- A placeholder figure; its pivot is at its feet. Returns the model, the health bar and the prompt.
local function build(survivor: Survivors.Survivor): (Model, Frame, ProximityPrompt)
	local model = Instance.new("Model")
	model.Name = survivor.id
	local bodyHeight = Survivors.height - HEAD_SIZE
	local body = makePart(model, "Body", Vector3.new(2, bodyHeight, 1.2), survivor.shirt)
	local head = makePart(model, "Head", Vector3.one * HEAD_SIZE, SKIN)
	body.CFrame = CFrame.new(0, bodyHeight / 2, 0)
	head.CFrame = CFrame.new(0, bodyHeight + HEAD_SIZE / 2, 0)
	local anchor = makePart(model, "Feet", Vector3.new(0.2, 0.2, 0.2), survivor.shirt)
	anchor.Transparency = 1
	anchor.CFrame = CFrame.new()
	model.PrimaryPart = anchor

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(120, 32)
	tag.StudsOffset = Vector3.new(0, Survivors.height + 1, 0)
	tag.AlwaysOnTop = false
	tag.MaxDistance = 60
	tag.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 22)
	label.BackgroundTransparency = 1
	label.Text = survivor.name
	label.TextColor3 = Theme.post.colors.cream
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.FontFace = Theme.post.fonts.body
	label.Parent = tag
	local track = Instance.new("Frame")
	track.Position = UDim2.new(0.15, 0, 0, 25)
	track.Size = UDim2.new(0.7, 0, 0, 6)
	track.BackgroundColor3 = Theme.post.colors.enamelLight
	track.BorderSizePixel = 0
	track.Parent = tag
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = BAR_FULL
	bar.BorderSizePixel = 0
	bar.Parent = track
	for _, part in { track, bar } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = part
	end
	local rim = Instance.new("UIStroke")
	rim.Color = Theme.post.colors.brass
	rim.Thickness = 1.5
	rim.Parent = track
	tag.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RevivePrompt"
	prompt.ActionText = "Overeind helpen"
	prompt.ObjectText = survivor.name
	prompt.HoldDuration = Survivors.reviveTime
	prompt.MaxActivationDistance = Survivors.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = body
	return model, bar, prompt
end

local function showHealth(follower: Follower)
	local share = math.clamp(follower.health / Survivors.health, 0, 1)
	follower.bar.Size = UDim2.fromScale(share, 1)
	follower.bar.BackgroundColor3 = BAR_LOW:Lerp(BAR_FULL, share)
end

-- Standing, or lying on their back when down.
local function pose(follower: Follower)
	local at = CFrame.lookAt(follower.feet, follower.feet + follower.facing)
	if follower.down then
		at *= CFrame.new(0, 0.7, Survivors.height / 2) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	follower.model:PivotTo(at)
	follower.ally.position = follower.feet + Vector3.new(0, 3, 0)
end

local function setDown(follower: Follower, down: boolean)
	follower.down = down
	follower.ally.active = follower.free and not down
	follower.prompt.Enabled = down
	follower.health = if down then 0 else Survivors.health * Survivors.reviveHealth
	showHealth(follower)
	pose(follower)
	WorldSound.play(if down then "Downed" else "Revived", follower.feet)
	SurvivorService.Changed:Fire(follower.name, down)
end

local function hurt(follower: Follower, damage: number)
	if not follower.free or follower.down then
		return
	end
	follower.health -= damage
	follower.lastHit = os.clock()
	if follower.health <= 0 then
		setDown(follower, true)
	else
		showHealth(follower)
	end
end

local function nearestPlayerRoot(position: Vector3): BasePart?
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = root, distance
			end
		end
	end
	return best
end

-- One step towards `goal`; false when there is no ground there or a deep drop (beside a pier).
local function stepTo(follower: Follower, goal: Vector3, stop: number, dt: number): boolean
	local flat = Vector3.new(goal.X - follower.feet.X, 0, goal.Z - follower.feet.Z)
	local distance = flat.Magnitude
	if distance <= stop or distance < 0.01 then
		return true
	end
	local ground = EnemyAI.groundAt(follower.feet + flat.Unit * math.min(Survivors.followSpeed * dt, distance))
	if not ground or follower.feet.Y - ground.Y > Survivors.maxDrop then
		return false
	end
	follower.feet = ground
	follower.facing = flat.Unit
	pose(follower)
	return true
end

local function walk(follower: Follower, root: BasePart, dt: number)
	-- Round corners along Map.Nav; in sight of the player to a spot behind them, side by side in a row.
	local target = WalkGraph.waypoint(follower.feet, root.Position, follower.walk)
	local stop = 0
	if not target then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local side = root.CFrame.RightVector * ((follower.index - (#followers + 1) / 2) * Survivors.spread)
		target = root.Position - look * Survivors.followDistance + side
		stop = ARRIVE
	end
	if not stepTo(follower, target :: Vector3, stop, dt) then
		stepTo(follower, root.Position, Survivors.followDistance, dt) -- straight behind the player instead
	end
end

local function step(dt: number)
	local now = os.clock()
	for _, follower in followers do
		if follower.free and not follower.down then
			if follower.health < Survivors.health and now - follower.lastHit > Survivors.regenDelay then
				follower.health = math.min(Survivors.health, follower.health + Survivors.regen * dt)
				showHealth(follower)
			end
			local root = nearestPlayerRoot(follower.feet)
			if root then
				walk(follower, root, dt)
			end
		end
	end
end

-- The next survivor of the list waits at `at` (feet below it), looking along it. They cannot be hurt
-- until free(). Returns nil when everyone has a place already.
function SurvivorService.place(at: CFrame): Survivors.Survivor?
	local index = #followers + 1
	local survivor = Survivors.list[index]
	if not survivor then
		return nil
	end
	local model, bar, prompt = build(survivor)
	local look = Vector3.new(at.LookVector.X, 0, at.LookVector.Z)
	local follower: Follower
	follower = {
		id = survivor.id,
		name = survivor.name,
		model = model,
		feet = EnemyAI.groundAt(at.Position) or at.Position,
		facing = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis,
		index = index,
		free = false,
		down = false,
		health = Survivors.health,
		lastHit = 0,
		ally = {
			position = at.Position,
			active = false,
			hurt = function(damage: number)
				hurt(follower, damage)
			end,
		},
		bar = bar,
		prompt = prompt,
		walk = {},
	}
	prompt.Triggered:Connect(function()
		if follower.down then
			setDown(follower, false)
		end
	end)
	table.insert(followers, follower)
	table.insert(allies, follower.ally)
	pose(follower)
	model.Parent = folder
	return survivor
end

-- This survivor comes along from now on.
function SurvivorService.free(id: string)
	for _, follower in followers do
		if follower.id == id then
			follower.free = true
			follower.ally.active = true
		end
	end
	ReplicatedStorage:SetAttribute(Attr.SurvivorsFollowing, true)
end

-- The names of who is not within `radius` of `position` on their feet.
function SurvivorService.missing(position: Vector3, radius: number): { string }
	local names: { string } = {}
	for _, follower in followers do
		if not follower.free or follower.down or EnemyAI.horizontalDistance(follower.feet, position) > radius then
			table.insert(names, follower.name)
		end
	end
	return names
end

-- True when there are survivors in this match (not when their cells hold zombies).
function SurvivorService.any(): boolean
	return #followers > 0
end

-- The name of a survivor who is down, or nil.
function SurvivorService.fallen(): string?
	for _, follower in followers do
		if follower.down then
			return follower.name
		end
	end
	return nil
end

function SurvivorService.clear()
	for _, follower in followers do
		follower.model:Destroy()
	end
	table.clear(followers)
	table.clear(allies)
	ReplicatedStorage:SetAttribute(Attr.SurvivorsFollowing, false)
end

function SurvivorService:Init()
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = workspace
	EnemyAI.setAllies(allies, Survivors.enemyDistanceFactor)
end

function SurvivorService:Start()
	ReplicatedStorage:SetAttribute(Attr.SurvivorsFollowing, false)
	RunService.Heartbeat:Connect(step)
end

return SurvivorService
