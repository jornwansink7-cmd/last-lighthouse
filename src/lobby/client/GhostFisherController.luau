--!strict
-- The ghost fisherman on his crate by the lighthouse door (this client only). He hovers a little,
-- looks at you, says something when you come near, and "Praten" opens the upgrade menu
-- (UpgradeMenuController). Model GhostFisher (assets/blender/keeper_shapes.py); without it the
-- prompt still works.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local UpgradeMenuController = require(script.Parent.UpgradeMenuController)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes
local config = LobbyModels.fisher

local HEAD_HEIGHT = 6 -- studs above the ground: where the prompt and his speech bubble are

local player = Players.LocalPlayer

local GhostFisherController = {}

local home = CFrame.new(config.position) * CFrame.Angles(0, math.rad(config.turn), 0)
local parts: { [string]: MeshPart }? = nil
local look = 0 -- degrees, smoothed
local time = 0

local function load(parent: Instance)
	local loaded = LobbyModelBuilder.build(config.model, home)
	local model = Instance.new("Model")
	model.Name = config.model
	for name, part in loaded do
		local onCrate = string.sub(name, 1, 5) == "Crate"
		if part.Material ~= Enum.Material.Neon and not onCrate then
			part.Transparency = config.transparency
		end
		part.CastShadow = onCrate
		part.CanCollide = false -- the crate's collision block comes from tools/generate_lobby.py
		part.Parent = model
	end
	local light = Instance.new("PointLight")
	light.Color = config.light.color
	light.Range = config.light.range
	light.Brightness = config.light.brightness
	light.Parent = loaded.Torso
	model.Parent = parent
	parts = loaded
end

-- Every frame: hover and turn his head to `target`.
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
			if part then
				part.CFrame = frame * CFrame.new(shapes[partName].center)
			end
		end
	end
	local hover = math.sin(time * config.hoverSpeed) * config.hover
	local torso = turned(home * CFrame.new(0, hover, 0), "Torso", CFrame.Angles(math.rad(math.sin(time * 0.7) * 1.5), 0, 0))
	local head = turned(torso, "Head", CFrame.Angles(0, math.rad(look), math.rad(math.sin(time * 0.5) * 2)))
	put("Torso", torso)
	put("Head", head)
	put("Eyes", head)
	put("LeftArm", turned(torso, "LeftArm", CFrame.Angles(math.rad(math.sin(time * 1.1) * 2), 0, 0)))
	-- now and then a little tug on the rod
	local tug = math.max(0, math.sin(time * 0.9)) ^ 8
	put("RightArm", turned(torso, "RightArm", CFrame.Angles(math.rad(tug * 8), 0, 0)))
end

local function speechBubble(anchor: BasePart): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Speech"
	gui.Size = UDim2.fromOffset(280, 70)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.MaxDistance = 60
	gui.Adornee = anchor
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 30, 40)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(205, 245, 255)
	label.TextWrapped = true
	label.TextSize = 17
	label.Font = Enum.Font.GothamMedium
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	gui.Parent = anchor
	return gui, label
end

local function nextLine(count: number): string
	local bought = player:GetAttribute(PlayerAttr.UpgradesBought)
	local done = if typeof(bought) == "number" then bought else 0
	local nextUpgrade = Upgrades.list[done + 1]
	if not nextUpgrade then
		return config.doneLines[(count - 1) % #config.doneLines + 1]
	end
	local line = config.lines[(count - 1) % #config.lines + 1]
	return (string.gsub(line, "{next}", nextUpgrade.displayName))
end

function GhostFisherController:Start()
	local folder = Instance.new("Folder")
	folder.Name = "GhostFisher"
	folder.Parent = workspace

	-- The prompt and the speech bubble hang on an invisible block at his head.
	local anchor = Instance.new("Part")
	anchor.Name = "TalkSpot"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = home * CFrame.new(0, HEAD_HEIGHT, 0)
	anchor.Parent = folder

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Praten"
	prompt.ObjectText = "Spookvisser"
	prompt.MaxActivationDistance = config.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(UpgradeMenuController.open)

	local bubble, label = speechBubble(anchor)
	local said = 0
	local near = false
	local token = 0
	local function say(text: string)
		token += 1
		local mine = token
		label.Text = text
		bubble.Enabled = true
		task.delay(config.talkTime, function()
			if token == mine then
				bubble.Enabled = false
			end
		end)
	end

	task.spawn(function()
		local ok, err = (pcall :: any)(load, folder)
		if not ok then
			warn(`[GhostFisherController] no fisherman: {err}`)
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera.CFrame.Position
		if (camera - config.position).Magnitude <= config.distance then
			update(dt, camera)
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - config.position
			local isNear = Vector3.new(offset.X, 0, offset.Z).Magnitude < config.greetDistance
			if isNear and not near and not UpgradeMenuController.isOpen() then
				said += 1
				say(nextLine(said))
			end
			near = isNear
		end
	end)
end

return GhostFisherController
