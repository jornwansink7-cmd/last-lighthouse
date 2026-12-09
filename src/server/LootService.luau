--!strict
-- Beach pickups during the day (driftwood, oil barrels) and smelting at the Wrakkenwerf.
-- All rolls happen here; the client only asks to smelt a number of pieces.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lenses = require(ReplicatedStorage.Shared.Config.Lenses)
local Loot = require(ReplicatedStorage.Shared.Config.Loot)
local Mods = require(ReplicatedStorage.Shared.Config.Mods)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local LighthouseService = require(script.Parent.LighthouseService)

local Attr = GameState.Attributes
local Phases = GameState.Phases
local Kinds = GameState.AnnouncementKinds

local DRIFTWOOD_COLOR = Color3.fromRGB(120, 86, 56)
local BARREL_COLOR = Color3.fromRGB(70, 52, 36)

local LootService = {}

local pickupFolder: Folder
local random = Random.new()
local lastSmelt: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function isHighTide(): boolean
	return ReplicatedStorage:GetAttribute(Attr.HighTide) == true
end

local function randomBeachCFrame(height: number): CFrame
	local x = random:NextNumber(Loot.pickupAreaMin.X, Loot.pickupAreaMax.X)
	local z = random:NextNumber(Loot.pickupAreaMin.Y, Loot.pickupAreaMax.Y)
	local position = Vector3.new(x, Loot.groundHeight + height / 2, z)
	return CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
end

local function getToucher(hit: BasePart): Player?
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if player and humanoid and humanoid.Health > 0 then
		return player
	end
	return nil
end

local function spawnPickup(part: BasePart, onCollect: (Player) -> ())
	local collected = false
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Touched:Connect(function(hit: BasePart)
		if collected then
			return
		end
		local player = getToucher(hit)
		if player then
			collected = true
			part:Destroy()
			onCollect(player)
		end
	end)
	part.Parent = pickupFolder
end

local function spawnDriftwood()
	local part = Instance.new("Part")
	part.Name = "Driftwood"
	part.Size = Vector3.new(3.2, 0.6, 1)
	part.Color = DRIFTWOOD_COLOR
	part.Material = Enum.Material.Wood
	part.CFrame = randomBeachCFrame(part.Size.Y)
	spawnPickup(part, function(player: Player)
		DataService.addDriftwood(player, 1)
		toast(player, "+1 drijfgoed", Kinds.Good)
	end)
end

local function spawnOilBarrel()
	local part = Instance.new("Part")
	part.Name = "OilBarrel"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(2.4, 1.8, 1.8) -- cylinder lies on its side
	part.Color = BARREL_COLOR
	part.Material = Enum.Material.Metal
	part.CFrame = randomBeachCFrame(part.Size.Z)
	spawnPickup(part, function(player: Player)
		LighthouseService.addOil(Loot.oilPerBarrel)
		toast(player, `+{Loot.oilPerBarrel} olie`, Kinds.Good)
	end)
end

local function clearPickups()
	pickupFolder:ClearAllChildren()
end

local function onDayStarted()
	local day = ReplicatedStorage:GetAttribute(Attr.Night)
	local highTide = typeof(day) == "number" and day % Loot.tideEvery == 0
	ReplicatedStorage:SetAttribute(Attr.HighTide, highTide)

	clearPickups()
	local multiplier = if highTide then Loot.tidePickupMultiplier else 1
	for _ = 1, math.floor(Loot.driftwoodPerDay * multiplier + 0.5) do
		spawnDriftwood()
	end
	for _ = 1, math.floor(Loot.oilBarrelsPerDay * multiplier + 0.5) do
		spawnOilBarrel()
	end
end

export type Traits = { subtype: string, grade: string, value: number }

-- Rolls the type and grade of an item of a given kind and rarity (used by smelting and rerolls).
function LootService.rollTraits(kind: string, rarityId: string): Traits
	local gradeWeights: { number } = {}
	for index, grade in Rarities.grades do
		gradeWeights[index] = grade.weight
	end
	local grade = Rarities.grades[LootMath.pickIndex(gradeWeights, random:NextNumber())]

	local choices = if kind == "Lens" then Lenses.order else Mods.order
	local subtype = choices[random:NextInteger(1, #choices)]
	return {
		subtype = subtype,
		grade = grade.id,
		value = LootMath.itemValue(kind, subtype, rarityId, grade.id),
	}
end

local function rollItem(luck: number): LootMath.Item
	local rarityIndex = LootMath.pickIndex(LootMath.getChances(luck), random:NextNumber())
	local rarity = Rarities.tiers[rarityIndex]
	local kind = if random:NextNumber() < Loot.lensChance then "Lens" else "Mod"
	local traits = LootService.rollTraits(kind, rarity.id)
	return {
		id = HttpService:GenerateGUID(false),
		kind = kind,
		subtype = traits.subtype,
		rarity = rarity.id,
		grade = traits.grade,
		value = traits.value,
	}
end

local function onSmelt(player: Player, pieces: any)
	local function fail(message: string)
		Remotes.get("SmeltResult"):FireClient(player, false, message)
	end
	if typeof(pieces) ~= "number" or not LootMath.getSmeltOption(pieces) then
		return
	end
	local now = os.clock()
	if now - (lastSmelt[player] or 0) < Loot.smeltCooldown then
		return
	end
	lastSmelt[player] = now

	if ReplicatedStorage:GetAttribute(Attr.Phase) ~= Phases.Day then
		fail("Omsmelten kan alleen overdag")
		return
	end
	if not DataService.getData(player) then
		fail("Je gegevens worden nog geladen")
		return
	end
	if DataService.isInventoryFull(player) then
		fail("Je inventaris is vol: smelt eerst iets om")
		return
	end
	if not DataService.trySpendDriftwood(player, pieces) then
		fail("Niet genoeg drijfgoed")
		return
	end

	local item = rollItem(LootMath.getLuck(pieces, isHighTide()))
	DataService.addItem(player, item)
	local gotPearl = random:NextNumber() < LootMath.getPearlChance(pieces)
	if gotPearl then
		DataService.addPearls(player, 1)
	end
	Remotes.get("SmeltResult"):FireClient(player, true, item, gotPearl)
end

function LootService:Init()
	pickupFolder = Instance.new("Folder")
	pickupFolder.Name = "Pickups"
	pickupFolder.Parent = workspace

	-- The Wrakkenwerf workbench: clients open their menu when this prompt triggers.
	local workbench = workspace:WaitForChild("Map"):WaitForChild("Lighthouse"):WaitForChild("Shipyard")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShipyardPrompt"
	prompt.ActionText = "Openen"
	prompt.ObjectText = "Wrakkenwerf"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = workbench

	ReplicatedStorage:SetAttribute(Attr.HighTide, false)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.Phase):Connect(function()
		local phase = ReplicatedStorage:GetAttribute(Attr.Phase)
		if phase == Phases.Day then
			onDayStarted()
		elseif phase == Phases.Night then
			clearPickups() -- what you didn't pick up washes away
		end
	end)

	Remotes.get("Smelt").OnServerEvent:Connect(onSmelt)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastSmelt[player] = nil
	end)
end

return LootService
