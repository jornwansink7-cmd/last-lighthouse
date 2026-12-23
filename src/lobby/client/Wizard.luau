--!strict
-- The wizard in front of his tower on the cliff (this client only): his body and how he moves. He
-- looks at you, breathes, leans on his staff, says something when you come near, and after an
-- enchantment raises his staff with a burst of sparks in the colour of the enchantment (cast).
-- Model Wizard (assets/blender/island_shapes_h.py); without it the prompt on WizardSpot
-- (lobby/server/WizardService) still works and the sparks come from that block.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)

local config = LobbyModels.wizard

local player = Players.LocalPlayer

local Wizard = {}

local parts: { [string]: MeshPart }? = nil
local home = CFrame.identity
local look = 0 -- degrees, smoothed
local time = 0
local castStart = -10
local bubble: BillboardGui? = nil
local bubbleLabel: TextLabel? = nil
local sparks: ParticleEmitter? = nil
local sparkAnchor: Attachment? = nil
local talkToken = 0

-- Where he stands: on the rune circle, turned to face the stairs (his model looks at -Z).
local function homeFrame(): CFrame
	local spot = LobbyModels.spots[Enchantments.upgradeId]
	return LobbyModels.frame(spot) * CFrame.new(config.offset) * CFrame.Angles(0, math.pi, 0)
end

local function load(parent: Instance)
	local spot = LobbyModels.spots[Enchantments.upgradeId]
	local loaded = LobbyModelBuilder.build(config.model, home, spot and spot.texture)
	local model = Instance.new("Model")
	model.Name = config.model
	for _, part in loaded do
		part.CanCollide = false
		part.CanQuery = false
		part.Parent = model
	end
	model.Parent = parent
	parts = loaded
end

local function speechBubble(anchor: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Speech"
	gui.Size = UDim2.fromOffset(300, 70)
	gui.StudsOffset = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = 60
	gui.Adornee = anchor
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(30, 22, 48)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(226, 200, 255)
	label.TextWrapped = true
	label.TextSize = 17
	label.Font = Enum.Font.GothamMedium
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	gui.Parent = anchor
	bubble, bubbleLabel = gui, label
end

local function makeSparks(anchor: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Name = "CastSparks"
	attachment.Parent = anchor
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Speed = NumberRange.new(4, 9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, 3, 0)
	emitter.Drag = 3
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Parent = attachment
	sparks, sparkAnchor = emitter, attachment
end

-- Shows a line above his head for a few seconds.
function Wizard.say(text: string)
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

-- After an enchantment: he raises his staff, sparks fly in `color`, and he says something.
function Wizard.cast(color: Color3, strong: boolean)
	castStart = time
	local emitter, attachment = sparks, sparkAnchor
	if emitter and attachment then
		local body = parts
		local staff = body and body.RightArmGlow -- the stone on his staff
		attachment.WorldPosition = if staff then staff.Position else home.Position + Vector3.new(0, 4.5, 0)
		emitter.Color = ColorSequence.new(color)
		emitter:Emit(if strong then 80 else 40)
	end
	local lines = if strong then config.strongLines else config.castLines
	Wizard.say(lines[math.random(1, #lines)])
end

-- After emptying a place.
function Wizard.removed()
	Wizard.say(config.removeLines[math.random(1, #config.removeLines)])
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
		local joint = CFrame.new(shapes[name].joint)
		return parent * joint * angles * joint:Inverse()
	end
	local function put(name: string, frame: CFrame)
		for _, partName in { name, name .. "Glow" } do
			local part = body[partName]
			if part and shapes[partName] then
				part.CFrame = frame * CFrame.new(shapes[partName].center)
			end
		end
	end
	local since = time - castStart
	local raise = 0 -- 0..1: how far the staff is up
	if since < config.castTime then
		raise = math.min(1, since / 0.25) * math.min(1, (config.castTime - since) / 0.35)
	end
	local breathe = math.sin(time * 1.6) * 1.2
	local torso = turned(home, "Body", CFrame.Angles(math.rad(breathe - raise * 6), math.rad(look * 0.25), 0))
	local head = turned(torso, "Head", CFrame.Angles(math.rad(math.sin(time * 0.7) * 3 - raise * 10), math.rad(look * 0.75), 0))
	put("Body", torso)
	put("Head", head)
	put("Eyes", head)
	local sway = math.sin(time * 1.1) * 3
	put("RightArm", turned(torso, "RightArm", CFrame.Angles(math.rad(sway * 0.5 + raise * 75), 0, math.rad(-raise * 15))))
	put("LeftArm", turned(torso, "LeftArm", CFrame.Angles(math.rad(-sway + raise * 40), 0, math.rad(raise * 25))))
end

-- `restored`: the restored tower (in the workspace only once this player has restored it).
function Wizard.start(restored: Instance)
	home = homeFrame()
	local anchor = restored:WaitForChild("WizardSpot", 30)
	if anchor and anchor:IsA("BasePart") then
		speechBubble(anchor)
		makeSparks(anchor)
	end
	task.spawn(function()
		local ok, err = (pcall :: any)(load, restored)
		if not ok then
			warn(`[Wizard] no wizard: {err}`)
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
				Wizard.say(config.lines[(said - 1) % #config.lines + 1])
			end
			near = isNear
		end
	end)
end

-- Where he stands (for the menu: walk away and it closes).
function Wizard.position(): Vector3
	return homeFrame().Position
end

return Wizard
