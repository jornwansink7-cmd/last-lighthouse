--!strict
-- Story: a fallen player may stand up again where they fell, once per match, with the shop product
-- StandUp (Config/Shop; saved ones go first). StoryMatchService asks this service before a match is
-- lost: when everybody is down and somebody may still stand up, a clock runs first (attribute
-- StandUpEndsAt), a little longer while they are paying. The panel is story/client/StandUpController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local ShopService = require(script.Parent.Common.ShopService)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local WorldSound = require(script.Parent.Match.WorldSound)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes

local ITEM_ID = "StandUp"
local CHECK_INTERVAL = 0.25 -- seconds
local STAND_HEIGHT = 3 -- studs above the ground where the character appears

local StandUpService = {}

local used: { [Player]: boolean } = {} -- stood up this match
local fallenAt: { [Player]: CFrame } = {} -- while they may stand up
local standing: { [Player]: CFrame } = {} -- between the choice and the new character
local endsAt = 0 -- workspace:GetServerTimeNow(); 0 = no clock
local clockToken = 0
local changed: () -> () = function() end

local function setClock(time: number)
	endsAt = time
	ReplicatedStorage:SetAttribute(Attr.StandUpEndsAt, time)
end

local function withdraw(player: Player)
	fallenAt[player] = nil
	player:SetAttribute(PlayerAttr.StandUpOffer, false)
end

-- Called when it changes who may stand up (StoryMatchService: is the match lost now?).
function StandUpService.onChanged(callback: () -> ())
	changed = callback
end

-- A new match, or the end of one.
function StandUpService.reset()
	clockToken += 1
	setClock(0)
	table.clear(used)
	table.clear(standing)
	for _, player in Players:GetPlayers() do
		withdraw(player)
	end
end

-- A player fell during the match.
function StandUpService.fell(player: Player, at: CFrame)
	if not used[player] and ShopUtil.canOffer(player, ITEM_ID) then
		fallenAt[player] = at
		player:SetAttribute(PlayerAttr.StandUpOffer, true)
	end
end

-- True between choosing to stand up and having a living character again.
function StandUpService.isStandingUp(player: Player): boolean
	return if standing[player] then true else false
end

-- Where the new character has to appear, when this player stands up (once).
function StandUpService.takeSpawn(player: Player): CFrame?
	local at = standing[player]
	standing[player] = nil
	return at
end

function StandUpService.stopClock()
	if endsAt ~= 0 then
		clockToken += 1
		setClock(0)
	end
end

-- Everybody is down. Returns true while somebody may still stand up: the match goes on for now.
function StandUpService.holdMatch(): boolean
	if next(fallenAt) == nil then
		StandUpService.stopClock()
		return false
	end
	if endsAt == 0 then
		setClock(workspace:GetServerTimeNow() + Shop.standUp.offerTime)
		clockToken += 1
		local token = clockToken
		task.spawn(function()
			while clockToken == token do
				local now = workspace:GetServerTimeNow()
				for player in fallenAt do
					if ShopService.isBusy(player) and endsAt - now < Shop.standUp.buyingTime then
						setClock(now + Shop.standUp.buyingTime)
					end
				end
				if now >= endsAt then
					for player in table.clone(fallenAt) do
						withdraw(player)
					end
					changed()
					return
				end
				task.wait(CHECK_INTERVAL)
			end
		end)
	end
	return true
end

-- On the ground under where they fell; at the start when there is none.
local function standUp(player: Player)
	local at = fallenAt[player]
	used[player] = true
	withdraw(player)
	local ground = EnemyAI.groundAt(at.Position)
	local position = if ground then ground + Vector3.new(0, STAND_HEIGHT, 0) else nil
	local start = workspace:FindFirstChild("Map") and (workspace :: any).Map:FindFirstChild("StartSpawn")
	if not position and start and start:IsA("BasePart") then
		position = start.Position + Vector3.new(0, STAND_HEIGHT, 0)
	end
	local _, yaw = at:ToOrientation()
	standing[player] = CFrame.new(position or at.Position) * CFrame.Angles(0, yaw, 0)
	StandUpService.stopClock()
	player:SetAttribute(PlayerAttr.Untargetable, true)
	task.spawn(function()
		player:LoadCharacterAsync()
		local character = player.Character
		WorldSound.play("Revived", position or at.Position)
		for _, other in Players:GetPlayers() do
			Remotes.get("Toast"):FireClient(other, `{player.DisplayName} staat weer op!`, GameState.AnnouncementKinds.Good)
		end
		task.wait(Shop.standUp.protectTime)
		if player.Character == character then
			player:SetAttribute(PlayerAttr.Untargetable, false)
		end
	end)
end

function StandUpService:Init()
	ShopService.register(ITEM_ID, {
		canUse = function(player: Player): boolean
			return if fallenAt[player] then true else false
		end,
		use = standUp,
	})
	Remotes.get("DeclineStandUp").OnServerEvent:Connect(function(player: Player)
		if fallenAt[player] and not ShopService.isBusy(player) then
			withdraw(player)
			changed()
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		used[player] = nil
		fallenAt[player] = nil
		standing[player] = nil
	end)
end

return StandUpService
