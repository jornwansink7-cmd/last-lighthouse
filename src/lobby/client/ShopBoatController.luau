--!strict
-- The shop boat at the beach beside the harbour, with the otter who runs it, and the support board next
-- to it (this client only; Config/LobbyModels.shopBoat and supportBoard). "Winkel bekijken" opens the
-- same menu as the button (ShopMenuController). Models: assets/blender/island_shapes_m.py; without them
-- simple blocks stand there. What you walk against comes from tools/generate_lobby.py.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local ShopMenuController = require(script.Parent.ShopMenuController)

local boat = LobbyModels.shopBoat
local board = LobbyModels.supportBoard
local colors = Theme.post.colors

local RED, WHITE = Color3.fromRGB(192, 67, 58), Color3.fromRGB(237, 233, 220)
local NAVY, WOOD, FUR = Color3.fromRGB(47, 95, 144), Color3.fromRGB(122, 82, 48), Color3.fromRGB(138, 100, 64)

local player = Players.LocalPlayer

local ShopBoatController = {}

local folder: Folder

local function frameOf(spot: { position: Vector3, turn: number }): CFrame
	return CFrame.new(spot.position) * CFrame.Angles(0, math.rad(spot.turn), 0)
end

local boatFrame = frameOf(boat)
local boardFrame = frameOf(board)
local keeperFrame = boatFrame * CFrame.new(boat.keeperOffset)

local function block(parent: Instance, home: CFrame, name: string, size: Vector3, at: Vector3, color: Color3): Part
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
	return part
end

-- Until the models are imported ----------------------------------------------------------------------

local function simpleBoat(): Model
	local model = Instance.new("Model")
	block(model, boatFrame, "Hull", Vector3.new(21, 4, 10), Vector3.new(0, 2, 0), NAVY)
	block(model, boatFrame, "Counter", Vector3.new(13, 2.4, 2), Vector3.new(1.6, 5.2, -3), RED)
	block(model, boatFrame, "Back", Vector3.new(13, 8, 0.6), Vector3.new(1.6, 8, 3.6), WOOD)
	for n = 0, 6 do
		block(model, boatFrame, "Awning", Vector3.new(2.2, 0.4, 11), Vector3.new(-5 + n * 2.2, 12.4, -0.8), if n % 2 == 0 then RED else WHITE)
	end
	return model
end

local function simpleBoard(): Model
	local model = Instance.new("Model")
	for _, side in { -1, 1 } do
		block(model, boardFrame, "Post", Vector3.new(0.6, 8, 0.6), Vector3.new(side * 3.9, 4, 0.15), WOOD)
	end
	block(model, boardFrame, "Sheet", Vector3.new(7.2, 6, 0.3), Vector3.new(0, 4.65, 0), Color3.fromRGB(240, 228, 194))
	block(model, boardFrame, "Roof", Vector3.new(10, 0.6, 2.6), Vector3.new(0, 8.4, 0), RED)
	return model
end

local function place(modelId: string, home: CFrame, fallback: () -> Model)
	local model: Model? = nil
	if LobbyMeshParts[modelId] then
		local ok, result = (pcall :: any)(LobbyModelBuilder.place, modelId, home, Pets.texture)
		if ok then
			model = result
		else
			warn(`[ShopBoatController] {modelId} did not load: {result}`)
		end
	end
	local new = model or fallback()
	new.Name = modelId
	new.Parent = folder
end

-- The otter ------------------------------------------------------------------------------------------

type Piece = { part: BasePart, center: Vector3, joint: Vector3 }
local otter: { [string]: Piece } = {}

local function loadOtter()
	local model = Instance.new("Model")
	model.Name = boat.keeper
	local shapes = LobbyMeshParts[boat.keeper]
	local loaded: { [string]: BasePart }? = nil
	if shapes then
		local ok, result = (pcall :: any)(LobbyModelBuilder.build, boat.keeper, keeperFrame, Pets.texture)
		if ok then
			loaded = result
		else
			warn(`[ShopBoatController] no otter: {result}`)
		end
	end
	local scale = boat.keeperScale
	if loaded then
		for name, part in loaded do
			part.Size *= scale
			part.Parent = model
			otter[name] = { part = part, center = shapes[name].center * scale, joint = shapes[name].joint * scale }
		end
	else
		local bodyAt, headAt = Vector3.new(0, 1.2, 0) * scale, Vector3.new(0, 2.8, -0.2) * scale
		otter.Body = { part = block(model, keeperFrame, "Body", Vector3.new(1.2, 2.4, 1) * scale, bodyAt, NAVY), center = bodyAt, joint = Vector3.zero }
		otter.Head = { part = block(model, keeperFrame, "Head", Vector3.new(1.2, 1.1, 1.1) * scale, headAt, FUR), center = headAt, joint = Vector3.new(0, 2.2, 0) * scale }
	end
	model.Parent = folder
end

local clock = 0
local look = 0
local waveUntil = 0 -- he waves when you come near, and after a sale

local function moveOtter(dt: number, target: Vector3)
	clock += dt
	local direction = keeperFrame:PointToObjectSpace(target)
	local wanted = if direction.Z < 0 then math.clamp(math.deg(math.atan2(-direction.X, -direction.Z)), -boat.lookAngle, boat.lookAngle) else 0
	look += (wanted - look) * math.min(1, dt * 5)
	local function put(name: string, base: CFrame, angles: CFrame): CFrame
		local piece = otter[name]
		if not piece then
			return base
		end
		local frame = base * CFrame.new(piece.joint) * angles * CFrame.new(-piece.joint)
		piece.part.CFrame = frame * CFrame.new(piece.center)
		return frame
	end
	local waving = clock < waveUntil
	local hop = if waving then math.abs(math.sin(clock * 7)) * 0.2 else 0
	local body = put("Body", keeperFrame * CFrame.new(0, hop, 0), CFrame.Angles(math.rad(math.sin(clock * 1.9) * 1.5), 0, math.rad(math.sin(clock * 0.8) * 2)))
	put("Head", body, CFrame.Angles(math.rad(math.sin(clock * 0.9) * 3), math.rad(look), math.rad(math.sin(clock * 0.6) * 5)))
	put("LeftArm", body, CFrame.Angles(math.rad(math.sin(clock * 1.4) * 5), 0, 0))
	put("RightArm", body, if waving then CFrame.Angles(math.rad(95), 0, math.rad(math.sin(clock * 14) * 22)) else CFrame.Angles(math.rad(math.sin(clock * 1.6) * 4), 0, 0))
end

-- The names -------------------------------------------------------------------------------------------

local function nameSheet()
	local sheet = block(folder, boardFrame, "Names", Vector3.new(6.4, 5.5, 0.05), Vector3.new(0, 4.65, -0.36), WHITE)
	sheet.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.MaxDistance = 90
	gui.Parent = sheet
	local function label(name: string, text: string, size: number, color: Color3, position: UDim2, area: UDim2, typed: boolean?): TextLabel
		local result = PostKit.text(gui, name, text, size, color, typed)
		result.TextXAlignment = Enum.TextXAlignment.Center
		result.Position = position
		result.Size = area
		return result
	end
	label("Title", "Bedankt!", 44, colors.red, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 50), true)
	label("Under", "Deze wachters steunen het spel", 18, colors.inkMuted, UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 24))
	local lines: { TextLabel } = {}
	local perColumn = Shop.support.perPage // 2
	for index = 1, Shop.support.perPage do
		local column, row = (index - 1) // perColumn, (index - 1) % perColumn
		local line = label(`Name{index}`, "", 21, colors.ink, UDim2.new(column / 2, 6, 0, 90 + row * 34), UDim2.new(0.5, -12, 0, 30))
		line.TextTruncate = Enum.TextTruncate.AtEnd
		table.insert(lines, line)
	end
	local empty = label("Empty", "Hier komen de namen van iedereen\ndie een bedankje koopt in de winkel.", 21, colors.ink, UDim2.fromScale(0, 0.4), UDim2.new(1, 0, 0, 70))

	local page = 0
	local function refresh()
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(ReplicatedStorage:GetAttribute(GameState.Attributes.Supporters) :: any)
		end)
		local names: { any } = if ok and typeof(decoded) == "table" then decoded else {}
		local pages = math.max(1, math.ceil(#names / #lines))
		local first = (page % pages) * #lines
		for index, line in lines do
			local name = names[first + index]
			line.Text = if typeof(name) == "string" then name else ""
		end
		empty.Visible = #names == 0
	end
	ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.Supporters):Connect(refresh)
	refresh()
	task.spawn(function()
		while true do
			task.wait(Shop.support.pageTime)
			page += 1
			refresh()
		end
	end)
end

local function anchorAt(name: string, frame: CFrame): Part
	local anchor = block(folder, frame, name, Vector3.one, Vector3.zero, WHITE)
	anchor.Transparency = 1
	return anchor
end

local function light(anchor: Part, config: { color: Color3, range: number, brightness: number })
	local lamp = Instance.new("PointLight")
	lamp.Color = config.color
	lamp.Range = config.range
	lamp.Brightness = config.brightness
	lamp.Parent = anchor
end

function ShopBoatController:Start()
	folder = Instance.new("Folder")
	folder.Name = "ShopBoat"
	folder.Parent = workspace
	task.spawn(place, boat.model, boatFrame, simpleBoat)
	task.spawn(place, board.model, boardFrame, simpleBoard)
	task.spawn(loadOtter)
	nameSheet()
	light(anchorAt("BoatLight", boatFrame * CFrame.new(boat.light.at)), boat.light)
	light(anchorAt("BoardLight", boardFrame * CFrame.new(board.light.at)), board.light)

	local spot = anchorAt("ShopSpot", boatFrame * CFrame.new(boat.promptAt))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = "Winkel bekijken"
	prompt.ObjectText = "Otter Otis"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = boat.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(ShopMenuController.open)

	local bubble, bubbleLabel = PostKit.speech(spot, boat.speechHeight, boat.speechForward)
	local token = 0
	local function say(text: string)
		token += 1
		local mine = token
		bubbleLabel.Text = text
		bubble.Enabled = true
		waveUntil = clock + 1.6
		task.delay(boat.talkTime, function()
			if token == mine then
				bubble.Enabled = false
			end
		end)
	end

	local function boughtItems(): number
		local count = 0
		for _ in ShopUtil.goods(player).owned do
			count += 1
		end
		return count
	end
	local bought = boughtItems()
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.ShopGoods):Connect(function()
		local now = boughtItems()
		if now > bought and (workspace.CurrentCamera.CFrame.Position - keeperFrame.Position).Magnitude < boat.distance then
			say(boat.soldLine)
		end
		bought = now
	end)

	local said, near = 0, false
	RunService.RenderStepped:Connect(function(dt: number)
		local eye = workspace.CurrentCamera.CFrame.Position
		if (eye - keeperFrame.Position).Magnitude <= boat.distance then
			moveOtter(dt, eye)
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local isNear = (root.Position - keeperFrame.Position).Magnitude < boat.greetDistance
			if isNear and not near then
				said += 1
				say(boat.lines[(said - 1) % #boat.lines + 1])
			end
			near = isNear
		end
	end)
end

return ShopBoatController
