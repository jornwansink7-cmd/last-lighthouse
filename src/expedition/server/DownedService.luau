--!strict
-- Schrootexpeditie: falling down instead of dying. Damage that would kill a player (all of it goes
-- through EnemyAI.damagePlayer) lays them down instead:
--   * Downed = true, Untargetable = true (enemies leave them alone), they crawl and cannot shoot;
--   * a teammate holds "Overeind helpen" next to them (Config/Expeditions.reviveTime) and they stand
--     up with reviveHealth of their max health;
--   * after downedTime nobody did, or right away when nobody is left who could, they die: the match
--     service counts them as out (they keep deathKeep of their backpack).
-- Who still plays comes from the RunResult attribute that ExpeditionMatchService sets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local WorldSound = require(script.Parent.Match.WorldSound)

local PlayerAttr = GameState.PlayerAttributes
local Kinds = GameState.AnnouncementKinds

local PROMPT_NAME = "RevivePrompt"
local ALONE_DELAY = 3 -- seconds before a fallen player with nobody left to help is out
local WALK_SPEED_ATTRIBUTE = "StandingWalkSpeed" -- on the humanoid while downed

local DownedService = {}

local function isDowned(player: Player): boolean
	return player:GetAttribute(PlayerAttr.Downed) == true
end

local function stillPlaying(player: Player): boolean
	local result = player:GetAttribute(PlayerAttr.RunResult)
	return result == nil or result == ""
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- True when someone else is still in the run and standing.
local function someoneCanHelp(fallen: Player): boolean
	for _, other in Players:GetPlayers() do
		local humanoid = humanoidOf(other)
		if other ~= fallen and stillPlaying(other) and not isDowned(other) and humanoid and humanoid.Health > 0 then
			return true
		end
	end
	return false
end

local function clearPrompt(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local prompt = root and root:FindFirstChild(PROMPT_NAME)
	if prompt then
		prompt:Destroy()
	end
end

local function standUp(player: Player, health: number?)
	clearPrompt(player)
	player:SetAttribute(PlayerAttr.Downed, false)
	player:SetAttribute(PlayerAttr.DownedEndsAt, 0)
	player:SetAttribute(PlayerAttr.Untargetable, not stillPlaying(player))
	local humanoid = humanoidOf(player)
	if humanoid then
		local speed = humanoid:GetAttribute(WALK_SPEED_ATTRIBUTE)
		if typeof(speed) == "number" then
			humanoid.WalkSpeed = speed
		end
		humanoid:SetAttribute(WALK_SPEED_ATTRIBUTE, nil)
		humanoid.JumpHeight = 7.2
		if health then
			humanoid.Health = health
		end
	end
end

local function revive(fallen: Player, helper: Player)
	if not isDowned(fallen) or helper == fallen or isDowned(helper) or not stillPlaying(helper) then
		return
	end
	local humanoid = humanoidOf(fallen)
	if not humanoid then
		return
	end
	standUp(fallen, humanoid.MaxHealth * Expeditions.reviveHealth)
	local root = fallen.Character and fallen.Character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		WorldSound.play("Revived", root.Position)
	end
	Remotes.get("Toast"):FireClient(fallen, `{helper.DisplayName} helpt je overeind!`, Kinds.Good)
	Remotes.get("Toast"):FireClient(helper, `Je helpt {fallen.DisplayName} overeind`, Kinds.Good)
end

local function down(player: Player, humanoid: Humanoid)
	if isDowned(player) then
		return
	end
	humanoid.Health = 1
	humanoid:SetAttribute(WALK_SPEED_ATTRIBUTE, humanoid.WalkSpeed)
	humanoid.WalkSpeed = Expeditions.downedWalkSpeed
	humanoid.JumpHeight = 0
	player:SetAttribute(PlayerAttr.Downed, true)
	player:SetAttribute(PlayerAttr.Untargetable, true)
	local delay = if someoneCanHelp(player) then Expeditions.downedTime else ALONE_DELAY
	player:SetAttribute(PlayerAttr.DownedEndsAt, workspace:GetServerTimeNow() + delay)

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		WorldSound.play("Downed", root.Position)
	end
	if root then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = PROMPT_NAME
		prompt.ActionText = "Overeind helpen"
		prompt.ObjectText = player.DisplayName
		prompt.HoldDuration = Expeditions.reviveTime
		prompt.MaxActivationDistance = Expeditions.reviveDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = root
		prompt.Triggered:Connect(function(helper: Player)
			revive(player, helper)
		end)
	end
end

-- Bleeding out: dies for real; ExpeditionMatchService sees the death and counts the player out.
local function bleedOut(player: Player)
	local humanoid = humanoidOf(player)
	standUp(player, nil)
	player:SetAttribute(PlayerAttr.Untargetable, true)
	if humanoid then
		humanoid.Health = 0
	end
end

-- Stands a fallen player up without help (a new run, getting away).
function DownedService.reset(player: Player)
	if isDowned(player) then
		standUp(player, nil)
	end
end

function DownedService:Init()
	EnemyAI.setPlayerDamageHandler(function(player: Player, humanoid: Humanoid, damage: number): boolean
		if humanoid.Health - damage > 0 or not stillPlaying(player) then
			return false
		end
		down(player, humanoid)
		return true
	end)
end

function DownedService:Start()
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for _, player in Players:GetPlayers() do
			if isDowned(player) then
				local humanoid = humanoidOf(player)
				local endsAt = player:GetAttribute(PlayerAttr.DownedEndsAt)
				if typeof(endsAt) == "number" and not someoneCanHelp(player) and endsAt - now > ALONE_DELAY then
					endsAt = now + ALONE_DELAY
					player:SetAttribute(PlayerAttr.DownedEndsAt, endsAt)
				end
				if not humanoid or humanoid.Health <= 0 or (typeof(endsAt) == "number" and now >= endsAt) then
					bleedOut(player)
				elseif humanoid.Health ~= 1 then
					humanoid.Health = 1 -- no healing while down
				end
			end
		end
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			player:SetAttribute(PlayerAttr.Downed, false)
			player:SetAttribute(PlayerAttr.DownedEndsAt, 0)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return DownedService
