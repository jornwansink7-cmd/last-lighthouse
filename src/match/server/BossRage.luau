--!strict
-- A furious boss (Config/BossRage): Roles/Boss calls begin() once. While it lives, attribute
-- BossRaging is true, the boss glows red and the danger of its location goes on. Everything is put
-- back when the boss dies or is cleared away.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.BossRage)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Themes = require(ReplicatedStorage.Shared.Config.Themes)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BossAttacks = require(script.Parent.BossAttacks)
local EnemyAI = require(script.Parent.EnemyAI)
local EnemySpeed = require(script.Parent.EnemySpeed)
local StormService = require(script.Parent.StormService)
local WaterService = require(script.Parent.WaterService)
local WorldSound = require(script.Parent.WorldSound)

local Attr = GameState.Attributes

local POOL_HEIGHT = 0.3 -- studs
local POOL_TICK = 1 -- seconds
local POOL_REACH = 3 -- studs above a pool that still count as standing in it
local FEET_OFFSET = 3 -- studs from a player's HumanoidRootPart down to the feet

local BossRage = {}

local random = Random.new()
local lastBurn: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- when a puddle last hurt this player

local function fade(goal: { [string]: any }, target: Instance)
	TweenService:Create(target, TweenInfo.new(Config.fadeTime, Enum.EasingStyle.Sine), goal):Play()
end

local function dim(color: Color3, factor: number): Color3
	return Color3.new(color.R * factor, color.G * factor, color.B * factor)
end

local function currentTheme(): any
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	local location = if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
	return if location then Themes[location.theme] else nil
end

-- Light and air to `light` × the theme and this fog (nil = the theme's own).
local function setMood(light: number, danger: Config.Danger?)
	local theme = currentTheme()
	if not theme then
		return
	end
	fade({
		Brightness = theme.brightness * light,
		Ambient = dim(theme.ambient, light),
		OutdoorAmbient = dim(theme.outdoorAmbient, light),
	}, Lighting)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		fade({
			Density = if danger and danger.density then danger.density else theme.atmosphere.density,
			Haze = if danger and danger.haze then danger.haze else theme.atmosphere.haze,
			Color = if danger and danger.color then danger.color else theme.atmosphere.color,
		}, atmosphere)
	end
end

local function disc(center: Vector3, radius: number, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = "RagePool"
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = Vector3.new(POOL_HEIGHT, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center + Vector3.new(0, POOL_HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return part
end

-- One volley of puddles round every player. `active` = the boss is still furious.
local function pools(enemy: EnemyAI.Enemy, danger: Config.Danger, folder: Folder, active: () -> boolean)
	local radius = danger.poolRadius or 6
	local color = danger.color or Bosses.markerColor
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if not root then
			continue
		end
		for _ = 1, danger.poolsPerPlayer or 1 do
			local angle = random:NextNumber(0, math.pi * 2)
			local away = random:NextNumber(0, danger.poolSpread or 10)
			local center = EnemyAI.groundAt(root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * away)
			if not center then
				continue
			end
			task.spawn(function()
				local warning = disc(center, radius, Bosses.markerColor, Bosses.markerTransparency)
				warning.Parent = folder
				task.wait(danger.poolWarning or 1.5)
				warning:Destroy()
				if not active() then
					return
				end
				local pool = disc(center, radius, color, 0.35)
				pool.Material = Enum.Material.Glass
				pool.Parent = folder
				local water = if danger.poolSlows then WaterService.addPool(center, radius) else nil
				local endsAt = os.clock() + (danger.poolLife or 10)
				while active() and os.clock() < endsAt do
					task.wait(POOL_TICK)
					local damage = danger.poolDamage
					if damage and active() then
						for _, other in Players:GetPlayers() do
							local body = EnemyAI.playerBody(other)
							if body then
								local above = body.Position.Y - FEET_OFFSET - center.Y
								local rested = os.clock() - (lastBurn[other] or 0) >= POOL_TICK * 0.9 -- puddles that overlap count once
								if rested and math.abs(above) <= POOL_REACH and EnemyAI.horizontalDistance(body.Position, center) <= radius then
									lastBurn[other] = os.clock()
									EnemyAI.damagePlayer(other, damage * enemy.damageMultiplier)
								end
							end
						end
					end
				end
				if water then
					WaterService.removePool(water)
				end
				pool:Destroy()
			end)
		end
	end
end

function BossRage.begin(enemy: EnemyAI.Enemy, danger: Config.Danger)
	local model = enemy.model
	local function active(): boolean
		return enemy.humanoid.Health > 0 and model.Parent ~= nil
	end

	ReplicatedStorage:SetAttribute(Attr.BossRaging, true)
	Remotes.get("BossAlert"):FireAllClients((string.gsub(Config.text, "{boss}", enemy.displayName)))
	WorldSound.play("BossRoar", enemy.feet)

	local base = model:GetAttribute(GameState.EnemyAttributes.BaseWalkSpeed)
	if typeof(base) == "number" then
		model:SetAttribute(GameState.EnemyAttributes.BaseWalkSpeed, base * Config.speed)
		EnemySpeed.refresh(model)
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = "Rage"
	highlight.FillColor = Config.color
	highlight.FillTransparency = Config.fillTransparency
	highlight.OutlineColor = Config.color
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		local light = Instance.new("PointLight")
		light.Name = "Rage"
		light.Color = Config.color
		light.Range = Config.glowRange
		light.Brightness = Config.glowBrightness
		light.Parent = root
	end

	local folder = Instance.new("Folder")
	folder.Name = "BossRage"
	folder.Parent = workspace

	task.spawn(function()
		task.wait(Config.dangerDelay)
		if active() then
			Remotes.get("BossAlert"):FireAllClients(danger.text)
			if danger.kind == "Outage" then
				StormService.setOutage(true)
				setMood(danger.light or 1, nil)
			elseif danger.kind == "Fog" then
				setMood(1, danger)
			end
		end
		local interval = danger.interval or 1
		local nextVolley = 0
		while active() do
			if os.clock() >= nextVolley then
				nextVolley = os.clock() + interval
				if danger.kind == "Rain" and danger.rain then
					BossAttacks.RocketRain(enemy, enemy.feet, danger.rain)
				elseif danger.kind == "Pools" then
					pools(enemy, danger, folder, active)
				end
			end
			task.wait(0.1)
		end
		highlight:Destroy()
		folder:Destroy()
		ReplicatedStorage:SetAttribute(Attr.BossRaging, false)
		if danger.kind == "Outage" then
			StormService.setOutage(false)
		end
		if danger.kind == "Outage" or danger.kind == "Fog" then
			setMood(1, nil)
		end
	end)
end

return BossRage
