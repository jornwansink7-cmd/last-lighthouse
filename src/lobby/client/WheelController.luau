--!strict
-- The lucky wheel beside the lane (this client only): worn until the upgrade Wheel.restoredBy, then
-- like new. It turns slowly, with a golden "!" above it, while a spin is waiting for you, and spins
-- along when you use one. Models LuckyWheel and LuckyWheelOld (assets/blender/island_shapes_j.py);
-- without them a simple wheel stands there. The solid block and the prompt come from the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local GuideUtil = require(ReplicatedStorage.Shared.GuideUtil)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Wheel = require(ReplicatedStorage.Shared.Config.Wheel)
local WheelUtil = require(ReplicatedStorage.Shared.WheelUtil)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local PlayerAttr = GameState.PlayerAttributes
local config = LobbyModels.luckyWheel

local WOOD = Color3.fromRGB(110, 78, 50)
local WOOD_OLD = Color3.fromRGB(92, 84, 74)
local RADIUS = 3.3 -- studs, of the simple wheel
local DISC_NAME = "Disc"

local player = Players.LocalPlayer

local WheelController = {}

local home = CFrame.new(config.position) * CFrame.Angles(0, math.rad(config.turn), 0)
local folder: Folder
local shown: Model? = nil
local shownRestored: boolean? = nil
local turning: { { part: BasePart, offset: CFrame } } = {} -- what turns, from the axle
local angle = 0 -- degrees, more = clockwise seen from the front
local spin: { startedAt: number, from: number, to: number }? = nil
local waiting = false -- a spin is waiting for this player

local function block(parent: Instance, name: string, size: Vector3, at: CFrame, color: Color3)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.CFrame = home * at
	part.Parent = parent
end

-- Stands there until the models are imported.
local function simpleWheel(restored: boolean): Model
	local model = Instance.new("Model")
	local wood = if restored then WOOD else WOOD_OLD
	block(model, "LegLeft", Vector3.new(0.6, 5.6, 0.6), CFrame.new(-1.6, 2.6, 0.6) * CFrame.Angles(0, 0, math.rad(-24)), wood)
	block(model, "LegRight", Vector3.new(0.6, 5.6, 0.6), CFrame.new(1.6, 2.6, 0.6) * CFrame.Angles(0, 0, math.rad(24)), wood)
	block(model, "Post", Vector3.new(1, 5.4, 0.6), CFrame.new(0, 7.2, 0.6), wood)
	block(model, "Pointer", Vector3.new(0.5, 0.9, 0.5), CFrame.new(0, 9, -1), Theme.post.colors.brass)
	local axle = CFrame.new(config.axle)
	local count = #Wheel.prizes
	for n, prize in Wheel.prizes do
		local color = if restored then prize.color else prize.color:Lerp(WOOD_OLD, 0.5)
		local at = axle * CFrame.Angles(0, 0, (n - 1) * math.pi * 2 / count)
		block(model, DISC_NAME, Vector3.new(2.3, 1.7, 0.3), at * CFrame.new(0, RADIUS - 0.9, 0), color)
		block(model, DISC_NAME, Vector3.new(1.2, 1.4, 0.28), at * CFrame.new(0, RADIUS - 2.2, 0), color)
		block(model, DISC_NAME, Vector3.new(0.3, RADIUS + 0.9, 0.36), at * CFrame.Angles(0, 0, math.pi / count) * CFrame.new(0, (RADIUS + 0.9) / 2, 0), wood)
	end
	block(model, DISC_NAME, Vector3.new(1, 1, 0.6), axle, Theme.post.colors.brass)
	return model
end

local function show(restored: boolean)
	if shownRestored == restored then
		return
	end
	shownRestored = restored
	local id = if restored then config.model else config.old
	local model: Model? = nil
	if LobbyMeshParts[id] then
		local ok, result = (pcall :: any)(LobbyModelBuilder.place, id, home, LobbyModels.islandTexture)
		if ok then
			model = result
		else
			warn(`[WheelController] {id} did not load: {result}`)
		end
	end
	if shownRestored ~= restored then
		return -- changed while loading
	end
	local new = model or simpleWheel(restored)
	new.Name = id
	turning = {}
	local axle = home * CFrame.new(config.axle)
	for _, part in new:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, #DISC_NAME) == DISC_NAME then
			table.insert(turning, { part = part, offset = axle:ToObjectSpace(part.CFrame) })
		end
	end
	if shown then
		shown:Destroy()
	end
	new.Parent = folder
	shown = new
end

local function turn(deltaTime: number)
	local current = spin
	if current then
		local fraction = (os.clock() - current.startedAt) / Wheel.spinTime
		angle = current.from + (current.to - current.from) * WheelUtil.ease(fraction)
		if fraction >= 1 then
			spin = nil
		end
	elseif waiting then
		angle += Wheel.idleSpeed * deltaTime
	else
		return
	end
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - config.position).Magnitude > Wheel.viewDistance then
		return
	end
	local axle = home * CFrame.new(config.axle) * CFrame.Angles(0, 0, math.rad(angle))
	for _, piece in turning do
		piece.part.CFrame = axle * piece.offset
	end
end

function WheelController:Start()
	folder = Instance.new("Folder")
	folder.Name = "LuckyWheel"
	folder.Parent = workspace

	local anchor = Instance.new("Part")
	anchor.Name = "Light"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = home * CFrame.new(config.light.at)
	anchor.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = config.light.color
	light.Range = config.light.range
	light.Brightness = config.light.brightness
	light.Parent = anchor

	local mark = Instance.new("BillboardGui")
	mark.Name = "SpinMark"
	mark.Size = UDim2.fromScale(1.6, 2.2)
	mark.StudsOffsetWorldSpace = Vector3.new(0, config.markHeight - config.light.at.Y, 0)
	mark.MaxDistance = 120
	mark.Enabled = false
	mark.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Theme.post.fonts.typed
	label.TextScaled = true
	label.TextColor3 = Theme.post.colors.note
	label.TextStrokeTransparency = 0.2
	label.Text = "!"
	label.Parent = mark
	mark.Parent = anchor

	local neededUpgrade = table.find(Upgrades.list, Upgrades.byId[Wheel.restoredBy]) or math.huge
	local function refreshModel()
		local bought = player:GetAttribute(PlayerAttr.UpgradesBought)
		task.spawn(show, typeof(bought) == "number" and bought >= neededUpgrade)
	end
	local function refreshSpins()
		local state = WheelUtil.decode(player:GetAttribute(PlayerAttr.Wheel))
		local bought = player:GetAttribute(PlayerAttr.UpgradesBought)
		waiting = player:GetAttribute(PlayerAttr.DataLoaded) == true
			and GuideUtil.isDone(GuideUtil.decode(player:GetAttribute(PlayerAttr.Guide)), if typeof(bought) == "number" then bought else 0)
			and WheelUtil.spins(state, WheelUtil.today(workspace:GetServerTimeNow())) > 0
		mark.Enabled = waiting
	end
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(function()
		refreshModel()
		refreshSpins()
	end)
	player:GetAttributeChangedSignal(PlayerAttr.Guide):Connect(refreshSpins)
	player:GetAttributeChangedSignal(PlayerAttr.Wheel):Connect(refreshSpins)
	player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Connect(refreshSpins)
	refreshModel()
	refreshSpins()
	Remotes.get("WheelResult").OnClientEvent:Connect(function(result: WheelUtil.Result)
		spin = { startedAt = os.clock(), from = angle, to = WheelUtil.stopAngle(result.prizeId, angle, 0) }
	end)
	RunService.Heartbeat:Connect(turn)
	task.spawn(function()
		while true do
			task.wait(20) -- a new day starts while you stand here
			refreshSpins()
		end
	end)
end

return WheelController
