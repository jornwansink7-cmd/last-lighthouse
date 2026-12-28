--!strict
-- The frog behind the cauldron of the potion hut (this client only): his body and how he moves. He
-- stirs the brew, looks at you, now and then hops, says something when you come near, and after a sale
-- (serve) stirs fast while bubbles in the colour of the potion fly out of the cauldron.
-- Model FrogBrewer (assets/blender/island_shapes_k.py); without it the prompt on PotionSpot
-- (lobby/server/PotionShopService) and the bubbles still work.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local PostKit = require(ReplicatedStorage.Shared.PostKit)

local config = LobbyModels.brewer

local player = Players.LocalPlayer

local FrogBrewer = {}

local parts: { [string]: MeshPart }? = nil
local home = CFrame.identity
local look = 0 -- degrees, smoothed
local time = 0
local stir = 0 -- radians the spoon has gone round
local hopAt = 0 -- time of the next hop
local hopStart = -10
local brewUntil = 0
local bubbles: ParticleEmitter? = nil
local bubbleToken = 0
local bubble: BillboardGui? = nil
local bubbleLabel: TextLabel? = nil
local talkToken = 0

-- Where he stands: on the crate, looking over the cauldron.
local function homeFrame(): CFrame
	local spot = LobbyModels.spots[Potions.upgradeId]
	return LobbyModels.frame(spot) * CFrame.new(config.offset)
end

local function load(parent: Instance)
	local spot = LobbyModels.spots[Potions.upgradeId]
	local loaded = LobbyModelBuilder.build(config.model, home, spot and spot.texture)
	local model = Instance.new("Model")
	model.Name = config.model
	for _, part in loaded do
		part.Size *= config.scale
		part.CanCollide = false
		part.CanQuery = false
		part.Parent = model
	end
	model.Parent = parent
	parts = loaded
end

local function makeBubbles(anchor: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Bubbles"
	emitter.Texture = VoxelMaterials.particle
	emitter.LightEmission = 0.6
	emitter.Color = ColorSequence.new(config.bubbleColor)
	emitter.Lifetime = NumberRange.new(0.8, 1.6)
	emitter.Speed = NumberRange.new(1, 2.5)
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.Acceleration = Vector3.new(0, 1, 0)
	emitter.Drag = 1
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.6, 0.26), NumberSequenceKeypoint.new(1, 0) })
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = config.bubblesPerSecond
	emitter.Parent = anchor
	bubbles = emitter
end

-- Shows a line above his head for a few seconds.
function FrogBrewer.say(text: string)
	local gui, label = bubble, bubbleLabel
	if not gui or not label then
		return
	end
	talkToken += 1
	local mine = talkToken
	label.Text = text
	gui.Enabled = true
	task.delay(config.talkTime, function()
		if talkToken == mine then
			gui.Enabled = false
		end
	end)
end

-- After a sale: he stirs fast, the cauldron bubbles in the colour of the potion, and he says something.
function FrogBrewer.serve(color: Color3)
	brewUntil = time + config.brewTime
	SoundPlayer.play("PotionBrew", { position = home.Position })
	local emitter = bubbles
	if emitter then
		bubbleToken += 1
		local mine = bubbleToken
		emitter.Color = ColorSequence.new(color)
		emitter:Emit(40)
		task.delay(config.talkTime, function()
			if bubbleToken == mine then
				emitter.Color = ColorSequence.new(config.bubbleColor)
			end
		end)
	end
	FrogBrewer.say(config.soldLines[math.random(1, #config.soldLines)])
end

local function update(dt: number, target: Vector3)
	local body = parts
	if not body then
		return
	end
	time += dt
	local wanted = 0
	local direction = home:PointToObjectSpace(target)
	if direction.Magnitude < config.lookRange and direction.Z < 0 then
		wanted = math.clamp(math.deg(math.atan2(-direction.X, -direction.Z)), -config.lookAngle, config.lookAngle)
	end
	look += (wanted - look) * math.min(1, dt * 4)

	local shapes = LobbyMeshParts[config.model]
	local function turned(parent: CFrame, name: string, angles: CFrame): CFrame
		local joint = CFrame.new(shapes[name].joint * config.scale)
		return parent * joint * angles * joint:Inverse()
	end
	local function put(name: string, frame: CFrame)
		for _, partName in { name, name .. "Glow" } do
			local part = body[partName]
			if part and shapes[partName] then
				part.CFrame = frame * CFrame.new(shapes[partName].center * config.scale)
			end
		end
	end
	if time >= hopAt then
		hopStart = time
		hopAt = time + config.hopEvery * (0.5 + math.random())
	end
	local hop = time - hopStart
	local up = if hop < 0.4 then math.sin(hop / 0.4 * math.pi) * 0.3 else 0
	stir += dt * config.stirSpeed * (if time < brewUntil then 5 else 1)
	local breathe = math.sin(time * 1.8) * 1.5
	local torso = turned(home * CFrame.new(0, up, 0), "Body", CFrame.Angles(math.rad(breathe), 0, 0))
	local head = turned(torso, "Head", CFrame.Angles(math.rad(math.sin(time * 0.7) * 3), math.rad(look), math.rad(math.sin(time * 0.5) * 3)))
	put("Body", torso)
	put("Head", head)
	put("Eyes", head)
	put("RightArm", turned(torso, "RightArm", CFrame.Angles(math.rad(math.sin(stir) * 4), math.rad(math.cos(stir) * 9), 0)))
	put("LeftArm", turned(torso, "LeftArm", CFrame.Angles(math.rad(math.sin(time * 1.1) * 5), 0, 0)))
end

-- `restored`: the restored hut (in the workspace only once this player has restored it).
function FrogBrewer.start(restored: Instance)
	home = homeFrame()
	local brew = restored:WaitForChild("BrewSpot", 30)
	if brew and brew:IsA("BasePart") then
		makeBubbles(brew)
	end
	local anchor = restored:WaitForChild("PotionSpot", 30)
	if anchor and anchor:IsA("BasePart") then
		bubble, bubbleLabel = PostKit.speech(anchor, 4, config.speechForward)
	end
	task.spawn(function()
		local ok, err = (pcall :: any)(load, restored)
		if not ok then
			warn(`[FrogBrewer] no frog: {err}`)
		end
	end)

	local said = 0
	local near = false
	RunService.RenderStepped:Connect(function(dt: number)
		if not restored:IsDescendantOf(workspace) then
			near = false
			return
		end
		local camera = workspace.CurrentCamera.CFrame.Position
		if (camera - home.Position).Magnitude <= config.distance then
			update(dt, camera)
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - home.Position
			local isNear = Vector3.new(offset.X, 0, offset.Z).Magnitude < config.greetDistance
			if isNear and not near then
				said += 1
				FrogBrewer.say(config.lines[(said - 1) % #config.lines + 1])
			end
			near = isNear
		end
	end)
end

-- Where he stands (for the menu: walk away and it closes).
function FrogBrewer.position(): Vector3
	return homeFrame().Position
end

return FrogBrewer
