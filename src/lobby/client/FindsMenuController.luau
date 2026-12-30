--!strict
-- The menu of the finds corner (opens when the server sends "OpenFinds"): a work surface with left the
-- 15 finds in 3D (dark shapes for the ones you do not have), right a sheet with the chosen one, where
-- it comes from and its piece of the story. Only for looking. Walking away closes it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local FindModels = require(script.Parent.FindModels)
local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Finds"
local EDGE = 20 -- pixels kept free on the work surface and on the sheet
local COLUMNS = 5
local CELL = Vector2.new(126, 174) -- a find in the list
local LIST_TOP = 74
local LIST_WIDTH = COLUMNS * (CELL.X + 8) + 14
local SHEET_X = EDGE + LIST_WIDTH + 14
local PHOTO_HEIGHT = 300
local VIEW_ANGLE, VIEW_HEIGHT = -0.45, 0.25

local player = Players.LocalPlayer

type Row = { button: TextButton, name: TextLabel, window: ViewportFrame, shown: boolean? }

local FindsMenuController = {}

local gui: ScreenGui
local menu: Frame
local photo: Frame
local preview: ViewportFrame
local nameLabel: TextLabel
local placeLabel: TextLabel
local textLabel: TextLabel
local countLabel: TextLabel
local badge: TextLabel
local rows: { Row } = {}
local selected = 1
local turnPreview: ((angle: number) -> ())? = nil
local previewKey = ""

local function cleared(): number
	local value = player:GetAttribute(PlayerAttr.StoryStageCleared)
	return if typeof(value) == "number" then value else 0
end

local function showPreview(stage: number, found: boolean)
	local key = `{stage}:{found}`
	if previewKey == key then
		return
	end
	previewKey = key
	turnPreview = nil
	preview:ClearAllChildren()
	task.spawn(function()
		local model = FindModels.find(stage, CFrame.identity, 1, found)
		if model and previewKey == key then
			turnPreview = ModelWindow.show(preview, model, VIEW_ANGLE, VIEW_HEIGHT)
		end
	end)
end

local function refresh()
	local done = cleared()
	countLabel.Text = `{math.min(done, #Finds.list)} van {#Finds.list} gevonden`
	for stage, row in rows do
		local found = stage <= done
		row.name.Text = if found then Finds.list[stage].name else "???"
		row.name.TextColor3 = if found then colors.ink else colors.inkMuted
		PostKit.choose(row.button, stage == selected)
		if row.shown ~= found then
			row.shown = found
			task.spawn(function()
				local model = FindModels.find(stage, CFrame.identity, 1, found)
				if model and row.shown == found then
					ModelWindow.show(row.window, model, VIEW_ANGLE, VIEW_HEIGHT)
				end
			end)
		end
	end

	local found = selected <= done
	local find = Finds.list[selected]
	showPreview(selected, found)
	nameLabel.Text = if found then find.name else "Nog niet gevonden"
	nameLabel.TextColor3 = if found then colors.red else colors.inkMuted
	placeLabel.Text = `Stage {selected}: {StoryStages.list[selected].displayName}`
	textLabel.Text = if found then find.text else `Haal stage {selected} van Story en hij komt vanzelf in de kast te staan.`
	local modes = StoryProgress.decodeModes(player:GetAttribute(PlayerAttr.StoryModes))
	local difficultyId = Difficulty.order[StoryProgress.clearedLevel(done, modes, selected)]
	badge.Visible = difficultyId ~= nil
	if difficultyId then
		badge.Text = `Gehaald op {Difficulty.list[difficultyId].displayName}`
		badge.BackgroundColor3 = Difficulty.story[difficultyId].color
	end
end

local function buildList(surface: Frame)
	local list = PostKit.list(surface, "FindsList", UDim2.fromOffset(EDGE - 4, LIST_TOP), UDim2.new(0, LIST_WIDTH, 1, -LIST_TOP - 12), CELL)
	for stage in Finds.list do
		local button = PostKit.card(list, `Find{stage}`, UDim2.new(), UDim2.new())
		button.LayoutOrder = stage
		local window = ModelWindow.new(button, "Model")
		window.Position = UDim2.fromOffset(6, 6)
		window.Size = UDim2.fromOffset(CELL.X - 12, 108)
		local name = PostKit.paragraph(button, "Name", 16, colors.ink, UDim2.fromOffset(6, 116), UDim2.new(1, -12, 0, 52))
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		button.Activated:Connect(function()
			if selected ~= stage then
				selected = stage
				PostKit.sway(photo)
				refresh()
			end
		end)
		rows[stage] = { button = button, name = name, window = window, shown = nil }
	end
end

local function buildSheet(surface: Frame)
	local sheet = PostKit.paper(surface, "Sheet", UDim2.fromOffset(SHEET_X, EDGE + 12), UDim2.new(1, -SHEET_X - EDGE, 1, -EDGE * 2 - 12))
	local window: Frame
	photo, window = PostKit.photo(sheet, "Photo", UDim2.fromOffset(EDGE, EDGE), UDim2.new(1, -EDGE * 2, 0, PHOTO_HEIGHT))
	preview = ModelWindow.new(window, "Find")
	preview.Size = UDim2.fromScale(1, 1)
	local y = EDGE + PHOTO_HEIGHT + 14
	nameLabel = PostKit.paragraph(sheet, "Name", 28, colors.red, UDim2.fromOffset(EDGE, y), UDim2.new(1, -EDGE * 2, 0, 66))
	nameLabel.FontFace = Theme.post.fonts.typed
	nameLabel.TextYAlignment = Enum.TextYAlignment.Center
	placeLabel = PostKit.text(sheet, "Place", "", 18, colors.inkMuted)
	placeLabel.Position = UDim2.fromOffset(EDGE, y + 70)
	placeLabel.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	textLabel = PostKit.paragraph(sheet, "Text", 20, colors.ink, UDim2.fromOffset(EDGE, y + 104), UDim2.new(1, -EDGE * 2, 0, 150))
	badge = PostKit.tierBadge(sheet, "", colors.green, UDim2.new(0, EDGE, 1, -EDGE - 28), UDim2.fromOffset(230, 28))
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "FindsMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local board, surface = PostKit.workSurface(gui, Lobby.findsMenuSize, "Vondsten", 260)
	menu = board
	countLabel = PostKit.text(surface, "Count", "", 22, colors.cream, true)
	countLabel.TextXAlignment = Enum.TextXAlignment.Right
	countLabel.Position = UDim2.fromOffset(EDGE + 290, 26)
	countLabel.Size = UDim2.fromOffset(LIST_WIDTH - 300, 34)
	buildList(surface)
	buildSheet(surface)
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
			refresh()
		end
	end)
end

function FindsMenuController:Start()
	build()
	Remotes.get("OpenFinds").OnClientEvent:Connect(function()
		selected = math.clamp(cleared(), 1, #Finds.list) -- the newest one first
		MenuStack.open(MENU_NAME)
	end)
	player:GetAttributeChangedSignal(PlayerAttr.StoryStageCleared):Connect(function()
		if MenuStack.isOpen(MENU_NAME) then
			refresh()
		end
	end)
	RunService.RenderStepped:Connect(function()
		if not MenuStack.isOpen(MENU_NAME) then
			return
		end
		if turnPreview then
			turnPreview(VIEW_ANGLE + math.sin(os.clock() * Finds.previewSpin) * 0.8)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - LobbyModels.findsCorner.position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude > Finds.menuDistance then
				MenuStack.close(MENU_NAME)
			end
		end
	end)
end

return FindsMenuController
