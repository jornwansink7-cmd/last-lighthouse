--!strict
-- Damaging areas on Story and Defense maps, for players only (enemies walk through them):
--   PoisonCloud (stage 11): parts with that attribute or directly in Map.PoisonClouds
--   IceWater    (stage 7): parts with that attribute or directly in Map.IceWater (WaterService also slows there)
--   Lava        (stage 13, Defense Vulkaanvuurtoren): parts with that attribute or directly in Map.Lava
-- A player whose feet are inside such a part's box takes the hazard's damage every interval
-- (Config/StoryStages poisonCloud / iceWater / lava). The parts have no collision or raycasts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local EnemyAI = require(script.Parent.EnemyAI)

local PLAYER_FEET_OFFSET = 3 -- studs from a player's HumanoidRootPart down to the feet
local TOP_MARGIN = 0.1 -- feet must be this far below the top of the part
local BOTTOM_MARGIN = 2 -- studs below the bottom that still count

type Hazard = {
	attribute: string,
	folder: string,
	settings: { damage: number, interval: number },
	parts: { BasePart },
	elapsed: number,
}

local HazardService = {}

local hazards: { Hazard } = {
	{ attribute = "PoisonCloud", folder = "PoisonClouds", settings = StoryStages.poisonCloud, parts = {}, elapsed = 0 },
	{ attribute = "IceWater", folder = "IceWater", settings = StoryStages.iceWater, parts = {}, elapsed = 0 },
	{ attribute = "Lava", folder = "Lava", settings = StoryStages.lava, parts = {}, elapsed = 0 },
}

local function collect()
	for _, hazard in hazards do
		table.clear(hazard.parts)
	end
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") then
			for _, hazard in hazards do
				local inFolder = item.Parent ~= nil and item.Parent.Name == hazard.folder and item.Parent.Parent == map
				if item:GetAttribute(hazard.attribute) == true or inFolder then
					table.insert(hazard.parts, item)
				end
			end
		end
	end
end

local function inside(parts: { BasePart }, feet: Vector3): boolean
	for _, part in parts do
		local localPos = part.CFrame:PointToObjectSpace(feet)
		local half = part.Size / 2
		if
			math.abs(localPos.X) <= half.X
			and math.abs(localPos.Z) <= half.Z
			and localPos.Y <= half.Y - TOP_MARGIN
			and localPos.Y >= -half.Y - BOTTOM_MARGIN
		then
			return true
		end
	end
	return false
end

local function hurtPlayersIn(hazard: Hazard)
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root and inside(hazard.parts, root.Position - Vector3.new(0, PLAYER_FEET_OFFSET, 0)) then
			EnemyAI.damagePlayer(player, hazard.settings.damage)
		end
	end
end

function HazardService:Start()
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			task.defer(collect) -- after the whole map is parented
		end
	end)
	workspace.ChildRemoved:Connect(function(child)
		if child.Name == "Map" then
			collect()
		end
	end)
	collect()

	RunService.Heartbeat:Connect(function(dt)
		for _, hazard in hazards do
			if #hazard.parts > 0 then
				hazard.elapsed += dt
				if hazard.elapsed >= hazard.settings.interval then
					hazard.elapsed = 0
					hurtPlayersIn(hazard)
				end
			end
		end
	end)
end

return HazardService
