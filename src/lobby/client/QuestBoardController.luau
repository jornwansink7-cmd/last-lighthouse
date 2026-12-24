--!strict
-- The notice board with assignments on the square (this client only): the broken board until the
-- upgrade is restored, then the new one with a light, and a golden "!" above it while a reward is
-- waiting. Models QuestBoard and QuestBoardOld (assets/blender/island_shapes_i.py); without them a
-- simple wooden board stands there. The solid block and the prompt come from the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local QuestUtil = require(ReplicatedStorage.Shared.QuestUtil)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local PlayerAttr = GameState.PlayerAttributes
local config = LobbyModels.questBoard

local WOOD = Color3.fromRGB(110, 78, 50)
local WOOD_OLD = Color3.fromRGB(92, 84, 74)
local PAPER = Color3.fromRGB(234, 223, 194)

local player = Players.LocalPlayer

local QuestBoardController = {}

local home = CFrame.new(config.position) * CFrame.Angles(0, math.rad(config.turn), 0)
local folder: Folder
local shown: Model? = nil
local shownRestored: boolean? = nil

local function block(parent: Instance, name: string, size: Vector3, at: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.CFrame = home * CFrame.new(at)
	part.Parent = parent
end

-- Stands there until the models are imported.
local function simpleBoard(restored: boolean): Model
	local model = Instance.new("Model")
	local wood = if restored then WOOD else WOOD_OLD
	block(model, "PostLeft", Vector3.new(0.4, 6.4, 0.4), Vector3.new(-3.2, 3.2, 0), wood)
	block(model, "PostRight", Vector3.new(0.4, if restored then 6.4 else 3.6, 0.4), Vector3.new(3.2, if restored then 3.2 else 1.8, 0), wood)
	block(model, "Board", Vector3.new(if restored then 6 else 4, 3.6, 0.3), Vector3.new(if restored then 0 else -1, 3.8, 0), wood)
	if restored then
		block(model, "Roof", Vector3.new(7.6, 0.3, 2.2), Vector3.new(0, 6.6, 0), Color3.fromRGB(170, 60, 55))
		for n = -1, 1 do
			block(model, "Notice", Vector3.new(1.5, 2, 0.5), Vector3.new(n * 1.8, 3.9 + (n % 2) * 0.2, 0), PAPER)
		end
	end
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
			warn(`[QuestBoardController] {id} did not load: {result}`)
		end
	end
	if shownRestored ~= restored then
		return -- changed while loading
	end
	local new = model or simpleBoard(restored)
	new.Name = id
	if shown then
		shown:Destroy()
	end
	new.Parent = folder
	shown = new
end

function QuestBoardController:Start()
	folder = Instance.new("Folder")
	folder.Name = "QuestBoard"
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
	light.Enabled = false
	light.Parent = anchor

	local mark = Instance.new("BillboardGui")
	mark.Name = "RewardMark"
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

	local neededUpgrade = table.find(Upgrades.list, Upgrades.byId[Quests.upgradeId]) or math.huge
	local function refresh()
		local bought = player:GetAttribute(PlayerAttr.UpgradesBought)
		local restored = typeof(bought) == "number" and bought >= neededUpgrade
		local ready = false
		for _, quest in QuestUtil.decode(player:GetAttribute(PlayerAttr.Quests)).list do
			ready = ready or QuestUtil.isReady(quest)
		end
		light.Enabled = restored
		mark.Enabled = restored and ready
		task.spawn(show, restored)
	end
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Quests):Connect(refresh)
	refresh()
end

return QuestBoardController
