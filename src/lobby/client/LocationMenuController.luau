--!strict
-- The location menu at the harbour (lobby): the sea chart (ChartMenu) with the 10 lighthouses to
-- defend. Opens when the server sends "OpenLocationMenu" (prompt "Uitvaren" at the motorboat).
-- Shows the seven levels of the chosen location (LevelPicker), its rule, its enemies and
-- boss in 3D, and the chances of every attachment rarity on the chosen level.
-- Only asks the server ("StartDefense"); the progress comes from the DefenseLevels attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Endless = require(ReplicatedStorage.Shared.Config.Endless)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local EndlessUtil = require(ReplicatedStorage.Shared.EndlessUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LevelBoss = require(ReplicatedStorage.Shared.LevelBoss)
local OddsUtil = require(ReplicatedStorage.Shared.OddsUtil)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ChartMenu = require(script.Parent.ChartMenu)
local EnemyPreview = require(script.Parent.EnemyPreview)
local DifficultyPicker = require(script.Parent.DifficultyPicker)
local LevelPicker = require(script.Parent.LevelPicker)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "LocationMenu"
local PARTY_WIDTH = 380
local PICKER_LEFT = ChartMenu.EDGE + PARTY_WIDTH + 14
local PICKER_WIDTH = 426

local player = Players.LocalPlayer

local LocationMenuController = {}

local chart: ChartMenu.ChartMenu
local selectedLocation = DefenseLocations.list[1].id
local selectedDifficulty = Difficulty.default
local selectedLevel = 1
local refreshPicker: DifficultyPicker.Refresh
local refreshLevels: LevelPicker.Refresh
local refreshParty: (PartySlots.LockCheck) -> ()

local function levels(): DefenseProgress.Levels
	return DefenseProgress.decode(player:GetAttribute(PlayerAttr.DefenseLevels))
end

-- The previous location, where every level has to be won on Normal before `locationId` opens.
local function previousLocation(locationId: string): DefenseLocations.LocationConfig?
	local index = DefenseProgress.locationIndex(locationId)
	return if index and index > 1 then DefenseLocations.list[index - 1] else nil
end

-- One row per rarity: its chance for this level, or on which difficulties you can get it.
local function chanceRows(location: number, difficultyId: string, level: number, luck: number): { ChartMenu.ListRow }
	local rows: { ChartMenu.ListRow } = {}
	for _, rarityId in Attachments.rarityOrder do
		local rarity = Attachments.rarities[rarityId]
		local chance = AttachmentUtil.chances(location, difficultyId, level, luck)[rarityId]
		local value = OddsUtil.percent(chance)
		if chance <= 0 then
			local names = {}
			for _, otherId in Difficulty.order do
				if AttachmentUtil.chances(location, otherId, level)[rarityId] > 0 then
					table.insert(names, Difficulty.list[otherId].displayName)
				end
			end
			value = if #names > 0
				then `alleen {table.concat(names, " en ")}`
				else `vanaf locatie {Attachments.rarityFromLocation[rarityId] or 1}`
		end
		table.insert(rows, { text = rarity.displayName, value = value, color = rarity.color, muted = chance <= 0, gem = true })
	end
	return rows
end

-- What endless mode gives: your record, the attachments on the way and who got the furthest.
local function endlessRows(): { ChartMenu.ListRow }
	local best = EndlessUtil.decodeBest(player:GetAttribute(PlayerAttr.EndlessBest))[selectedLocation]
	local rows: { ChartMenu.ListRow } = {
		{ text = "Jouw record", value = if best then `wave {best}` else "nog geen", color = colors.red, muted = best == nil },
	}
	for index, difficultyId in Endless.attachmentChances do
		local wave = index * Endless.attachmentEvery
		table.insert(rows, {
			text = if index == #Endless.attachmentChances then `Wave {wave}, {wave + Endless.attachmentEvery}, ...` else `Wave {wave}`,
			value = `attachment ({Difficulty.list[difficultyId].displayName})`,
			color = colors.brass,
		})
	end
	local ranking = EndlessUtil.decodeRanking(ReplicatedStorage:GetAttribute(GameState.Attributes.EndlessRanking))[selectedLocation]
	for rank = 1, 2 do
		local entry = if ranking then ranking[rank] else nil
		table.insert(rows, {
			text = if entry then `{rank}. {entry.name}` else `{rank}. nog niemand`,
			value = if entry then `wave {entry.wave}` else "",
			color = colors.blue,
			muted = entry == nil,
		})
	end
	return rows
end

local function refreshDifficulties(progress: DefenseProgress.Levels)
	local function isOpen(difficultyId: string): boolean
		return DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, difficultyId)
	end
	-- Pick the highest open difficulty when the chosen one is locked here.
	if not isOpen(selectedDifficulty) then
		selectedDifficulty = Difficulty.default
		for _, difficultyId in Difficulty.order do
			if isOpen(difficultyId) then
				selectedDifficulty = difficultyId
			end
		end
		selectedLevel = DefenseProgress.newestLevel(progress, selectedLocation, selectedDifficulty)
	end
	refreshPicker(selectedDifficulty, isOpen)
	-- The same for the level.
	if not DefenseProgress.isLevelUnlocked(progress, selectedLocation, selectedDifficulty, selectedLevel) then
		selectedLevel = DefenseProgress.newestLevel(progress, selectedLocation, selectedDifficulty)
	end
end

local function refresh()
	local progress = levels()
	local location = DefenseLocations.byId[selectedLocation]
	local index = DefenseProgress.locationIndex(selectedLocation) or 1
	local unlocked = DefenseProgress.isLocationUnlocked(progress, selectedLocation)
	local endless = selectedDifficulty == Difficulty.endless
	local difficultiesWon = DefenseProgress.clearedDifficulties(progress, selectedLocation)
	refreshDifficulties(progress)

	chart.header.Text = `Vuurtoren {index} van {#DefenseLocations.list}`
	chart.title.Text = location.displayName
	-- The levels lie where the other menus have the rule; the rule goes under the photo.
	local won = DefenseProgress.levelsWon(progress, selectedLocation, selectedDifficulty)
	refreshLevels(if endless then nil else selectedLevel, won, unlocked)
	chart.rule.Text = if endless then "Rondes van 5 waves, elke ronde met de grote baas. Na de eerste ronde wordt elke wave sterker, tot de vuurtoren valt of je stopt." else ""
	chart.enemies.Text = location.rule
	if not unlocked then
		local previous = previousLocation(selectedLocation)
		chart.status.Text = if previous then `Dicht: haal eerst {previous.displayName}` else "Dicht"
		chart.status.TextColor3 = colors.red
	else
		chart.status.Text = if not endless
			then `Level {selectedLevel}: {DefenseLevels.list[selectedLevel].displayName}`
			else `Alle levels gehaald op {Difficulty.list[Difficulty.order[difficultiesWon]].displayName}`
		chart.status.TextColor3 = colors.ink
	end

	local difficulty = Difficulty.list[selectedDifficulty]
	local playedLevel = if endless then nil else selectedLevel
	local scaling = DefenseLocations.scaling(selectedLocation, playedLevel)

	local levelConfig = DefenseLevels.list[selectedLevel]
	local levelBoss = LevelBoss.of(location, playedLevel)
	local boss: EnemyPreview.Boss = { id = levelBoss.id, name = levelBoss.name }
	chart.setPreview(selectedLocation, EnemyPreview.items(location.names, location.models, boss, difficulty.enemyHealth * scaling.health, levelBoss.scale * (scaling.bossHealth or 1)))
	if endless then
		chart.listTitle.Text = "Hoe ver kom jij?"
		chart.listNote.Text = "Na de baas wordt elke wave sterker:"
		chart.setList(endlessRows())
	else
		-- The potion you have works in this match, so the chances you see are with it.
		local lucky = PotionUtil.decode(player:GetAttribute(PlayerAttr.Potion)).kind == "Luck"
		chart.listTitle.Text = "Beloning als je wint"
		chart.listNote.Text = `+{math.floor(levelConfig.winBonus * 100 + 0.5)}% coins en 1 attachment, {if lucky then "met Geluksdrank" else `kans op {difficulty.displayName}`}:`
		chart.setList(chanceRows(DefenseProgress.locationIndex(selectedLocation) or 1, selectedDifficulty, selectedLevel, if lucky then Potions.luck else 1))
	end

	chart.setTheme("Defense", not unlocked)
	for position, other in DefenseLocations.list do
		chart.setPoint(position, {
			open = DefenseProgress.isLocationUnlocked(progress, other.id),
			selected = other.id == selectedLocation,
			cleared = DefenseProgress.clearedDifficulties(progress, other.id) > 0,
		})
	end

	chart.setStartEnabled(unlocked)
	chart.startNote.Text = if unlocked then PartySlots.summary() else "nog dicht"
	refreshParty(function(member: Player): string?
		local memberLevels = DefenseProgress.decode(member:GetAttribute(PlayerAttr.DefenseLevels))
		return if DefenseProgress.isLevelUnlocked(memberLevels, selectedLocation, selectedDifficulty, selectedLevel)
			then nil
			else "nog dicht"
	end)
end

local function build()
	chart = ChartMenu.create(MENU_NAME, #DefenseLocations.list, function(index: number)
		selectedLocation = DefenseLocations.list[index].id
		selectedLevel = DefenseProgress.newestLevel(levels(), selectedLocation, selectedDifficulty)
		refresh()
	end, UiImages.places.Defense)
	local ids = table.clone(Difficulty.order)
	table.insert(ids, Difficulty.endless)
	refreshPicker = DifficultyPicker.create(chart.paper, PICKER_LEFT, PICKER_WIDTH, ids, function(difficultyId: string)
		if DefenseProgress.isDifficultyUnlocked(levels(), selectedLocation, difficultyId) then
			selectedDifficulty = difficultyId
			selectedLevel = DefenseProgress.newestLevel(levels(), selectedLocation, difficultyId)
			refresh()
		end
	end)
	refreshLevels = LevelPicker.create(chart.paper, ChartMenu.RULE_POSITION, ChartMenu.RULE_SIZE, function(level: number)
		if DefenseProgress.isLevelUnlocked(levels(), selectedLocation, selectedDifficulty, level) then
			selectedLevel = level
			refresh()
		end
	end)
	refreshParty = PartySlots.create(chart.paper, Vector2.new(ChartMenu.EDGE, ChartMenu.BOTTOM_Y), PARTY_WIDTH, ChartMenu.BOTTOM_HEIGHT)
	chart.start.Activated:Connect(function()
		if chart.start.Active then
			Remotes.get("StartDefense"):FireServer(selectedLocation, selectedDifficulty, selectedLevel)
		end
	end)
end

local function open()
	-- Start on the newest open location and level.
	local progress = levels()
	for _, location in DefenseLocations.list do
		if DefenseProgress.isLocationUnlocked(progress, location.id) then
			selectedLocation = location.id
		end
	end
	selectedLevel = DefenseProgress.newestLevel(progress, selectedLocation, selectedDifficulty)
	refresh()
	chart.open()
end

function LocationMenuController:Start()
	build()
	refresh()
	Remotes.get("OpenLocationMenu").OnClientEvent:Connect(open)
	player:GetAttributeChangedSignal(PlayerAttr.DefenseLevels):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.EndlessBest):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Potion):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.EndlessRanking):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.PartyMembers):Connect(refresh)
end

return LocationMenuController
