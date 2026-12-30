--!strict
-- The pets (Config/Pets) of all players, in every place: each client draws them itself, behind their
-- owners. Which one somebody has with them is in the replicated attribute ShopGoods. A pet touches
-- nothing: no collisions, and bullets and enemies ignore it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local PetFigure = require(ReplicatedStorage.Shared.PetFigure)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)

local follow = Pets.follow

type Companion = {
	petId: string,
	pet: Pets.Pet?,
	figure: PetFigure.Figure?,
	position: Vector3?, -- on the ground, or where it hovers
	heading: number, -- radians
	flying: number, -- 0..1
	speed: number, -- studs per second, smoothed
	stillFor: number, -- seconds its owner stands still
	wander: Vector3,
	wanderAt: number,
}

local PetController = {}

local companions: { [Player]: Companion } = {}
local folder: Folder
local isLobby = false
local rayParams = RaycastParams.new()

local function refresh(player: Player)
	local petId = ShopUtil.goods(player).pet
	local before = companions[player]
	if before and before.petId == petId then
		return
	end
	if before and before.figure then
		before.figure.model:Destroy()
	end
	local pet = Pets.byId[petId]
	local companion: Companion = {
		petId = petId,
		pet = pet,
		figure = nil,
		position = if before then before.position else nil,
		heading = 0,
		flying = 0,
		speed = 0,
		stillFor = 0,
		wander = Vector3.zero,
		wanderAt = 0,
	}
	companions[player] = companion
	if pet then
		task.spawn(function()
			local figure = PetFigure.build(pet)
			if companions[player] == companion then
				companion.figure = figure
			else -- another pet, or the player left, while it was loading
				figure.model:Destroy()
			end
		end)
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then root else nil
end

local function hide(companion: Companion)
	companion.position = nil
	if companion.figure then
		companion.figure.model.Parent = nil
	end
end

local function step(companion: Companion, figure: PetFigure.Figure, pet: Pets.Pet, root: BasePart, eye: Vector3, dt: number)
	local owner = root.Position
	local _, yaw = root.CFrame:ToOrientation()
	local pace = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	companion.stillFor = if pace < 1 then companion.stillFor + dt else 0
	local now = os.clock()
	if companion.stillFor < follow.wanderAfter then
		companion.wander = Vector3.zero
	elseif now >= companion.wanderAt then
		companion.wanderAt = now + follow.wanderEvery * (0.6 + math.random() * 0.8)
		local angle = math.random() * math.pi * 2
		companion.wander = Vector3.new(math.cos(angle), 0, math.sin(angle)) * follow.wanderRadius * math.random()
	end
	local offset = if isLobby then follow.lobby else follow.match
	local goal = owner + CFrame.Angles(0, yaw, 0) * offset + companion.wander

	local from: Vector3 = companion.position or goal
	if (goal - from).Magnitude > follow.snapDistance then
		from = goal
	end
	local gap = (goal - from) * Vector3.new(1, 0, 1)
	-- Turning your head should not make it run circles: it only starts walking when it is too far off.
	local reach = if companion.speed > 1 then 0.3 else 1.4
	local stride = if gap.Magnitude > reach then math.min(gap.Magnitude * math.min(1, dt * follow.speed), follow.maxSpeed * dt) else 0
	local moved = if stride > 0 then gap.Unit * stride else Vector3.zero
	companion.speed += (moved.Magnitude / math.max(dt, 1 / 240) - companion.speed) * math.min(1, dt * 8)

	local at = from + moved
	local top = Vector3.new(at.X, owner.Y + follow.probeUp, at.Z)
	local hit = workspace:Raycast(top, Vector3.new(0, -follow.probeUp - follow.probeDown, 0), rayParams)
	local ground = if hit then hit.Position.Y else owner.Y - 3 -- over an edge it stays level with its owner
	local wantsToFly = pet.flies == "Always" or (pet.flies == "Moving" and (companion.speed > follow.flySpeed or ground < owner.Y - 7))
	companion.flying += ((if wantsToFly then 1 else 0) - companion.flying) * math.min(1, dt * 4)
	local height = ground + pet.height * companion.flying
	at = Vector3.new(at.X, from.Y + (height - from.Y) * math.min(1, dt * 12), at.Z)
	if not companion.position then
		at = Vector3.new(at.X, height, at.Z)
	end
	companion.position = at

	-- It looks where it goes, and at the camera when it stands still.
	local look = if companion.speed > 1.5 then moved else (eye - at) * Vector3.new(1, 0, 1)
	if look.Magnitude > 0.001 then
		local wanted = math.atan2(-look.X, -look.Z)
		local difference = (wanted - companion.heading + math.pi) % (math.pi * 2) - math.pi
		companion.heading += difference * math.min(1, dt * (if companion.speed > 1.5 then 9 else 3))
	end
	figure.update(CFrame.new(at) * CFrame.Angles(0, companion.heading, 0), dt, companion.speed, companion.flying, 0)
end

local function update(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	rayParams.FilterDescendantsInstances = characters
	for player, companion in companions do
		local pet, figure = companion.pet, companion.figure
		if not pet or not figure then
			continue
		end
		local root = rootOf(player)
		if not root or (root.Position - eye).Magnitude > follow.drawDistance then
			hide(companion)
			continue
		end
		step(companion, figure, pet, root, eye, math.min(dt, 0.1))
		if figure.model.Parent ~= folder then
			figure.model.Parent = folder
		end
	end
end

function PetController:Start()
	folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = workspace
	isLobby = workspace:FindFirstChild("Lobby") ~= nil
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true

	local function onPlayer(player: Player)
		player:GetAttributeChangedSignal(GameState.PlayerAttributes.ShopGoods):Connect(function()
			if player.Parent == Players then
				refresh(player)
			end
		end)
		refresh(player)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local companion = companions[player]
		companions[player] = nil
		if companion and companion.figure then
			companion.figure.model:Destroy()
		end
	end)
	RunService.RenderStepped:Connect(update)
end

return PetController
