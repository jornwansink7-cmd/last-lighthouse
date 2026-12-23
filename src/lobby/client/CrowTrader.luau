--!strict
-- The crow trader on the perch of the Kraaienmarkt (this client only): his body and how he moves.
-- He looks at you, now and then hops and tilts his head, says something when you come near, and
-- flaps his wings after a reroll (react). Model CrowTrader (assets/blender/island_shapes_g.py);
-- without it the prompt on CrowSpot (lobby/server/RerollService) still works.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Reroll = require(ReplicatedStorage.Shared.Config.Reroll)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local config = LobbyModels.crow

local player = Players.LocalPlayer

local CrowTrader = {}

local parts: { [string]: MeshPart }? = nil
local home = CFrame.identity
local look = 0 -- degrees, smoothed
local time = 0
local hopAt = 0 -- time of the next hop
local hopStart = -10
local flapUntil = 0
local bubble: BillboardGui? = nil
local bubbleLabel: TextLabel? = nil
local talkToken = 0

local function load(parent: Instance)
	local spot = LobbyModels.spots[Reroll.upgradeId]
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
	gui.Size = UDim2.fromOffset(280, 70)
	gui.StudsOffset = Vector3.new(0, 1.6, 0)
	gui.MaxDistance = 60
	gui.Adornee = anchor
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(28, 24, 34)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(255, 226, 150)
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

-- Shows a line above his head for a few seconds.
function CrowTrader.say(text: string)
	local gui, label = bubble, bubbleLabel
	if not gui or not label then
		return
	end
	talkToken += 1
	local mine = talkToken
	label.Text = text
	gui.Enabled = true
	SoundPlayer.play("CrowCaw", { position = home.Position })
	task.delay(config.talkTime, function()
		if talkToken == mine then
			gui.Enabled = false
		end
	end)
end

-- After a reroll: he flaps his wings and says something (happy when it got better).
function CrowTrader.react(better: boolean)
	flapUntil = time + config.flapTime
	SoundPlayer.play("CrowFlap", { position = home.Position })
	local lines = if better then config.winLines else config.loseLines
	CrowTrader.say(lines[math.random(1, #lines)])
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
	look += (wanted - look) * math.min(1, dt * 6)
	if time >= hopAt then
		hopStart = time
		hopAt = time + config.hopEvery * (0.5 + math.random())
	end
	local hop = time - hopStart
	local up = if hop < 0.35 then math.sin(hop / 0.35 * math.pi) * 0.25 else 0
	local tilt = if hop < 1.2 then math.sin(hop / 1.2 * math.pi) * 18 else 0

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
	local breathe = math.sin(time * 2) * 1.5
	local torso = turned(home * CFrame.new(0, up, 0), "Body", CFrame.Angles(math.rad(breathe), 0, 0))
	local head = turned(torso, "Head", CFrame.Angles(math.rad(math.sin(time * 0.8) * 4), math.rad(look), math.rad(tilt)))
	put("Body", torso)
	put("Head", head)
	put("Eyes", head)
	local flap = if time < flapUntil then math.abs(math.sin(time * 18)) * 70 else math.sin(time * 1.3) * 2
	put("LeftWing", turned(torso, "LeftWing", CFrame.Angles(0, 0, math.rad(flap))))
	put("RightWing", turned(torso, "RightWing", CFrame.Angles(0, 0, math.rad(-flap))))
end

-- `restored`: the restored Kraaienmarkt (in the workspace only once this player has restored it).
function CrowTrader.start(restored: Instance)
	local spot = LobbyModels.spots[Reroll.upgradeId]
	home = LobbyModels.frame(spot) * CFrame.new(config.offset)
	local anchor = restored:WaitForChild("CrowSpot", 30)
	if anchor and anchor:IsA("BasePart") then
		speechBubble(anchor)
	end
	task.spawn(function()
		local ok, err = (pcall :: any)(load, restored)
		if not ok then
			warn(`[CrowTrader] no crow: {err}`)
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
				CrowTrader.say(config.lines[(said - 1) % #config.lines + 1])
			end
			near = isNear
		end
	end)
end

-- Where he stands (for the menu: walk away and it closes).
function CrowTrader.position(): Vector3
	local spot = LobbyModels.spots[Reroll.upgradeId]
	return (LobbyModels.frame(spot) * CFrame.new(config.offset)).Position
end

return CrowTrader
