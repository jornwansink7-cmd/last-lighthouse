--!strict
-- What enchantments do to enemies, made visible (this client only). The server only sets attributes
-- (match/server/EnchantEffects, CombatService, EnemySpeed); this adds the effects to the enemy:
--   Burning   flames and an orange glow          (Vuur, Pestvuur)
--   Slowed    snowflakes                          (IJs; also other slowing weapons)
--   Poisoned  green bubbles                       (Gif)
--   Zapped    a flash of sparks and light         (Bliksem, Onweer: the time of the jump)
--   Stunned   yellow stars above its head         (Verdoven)
--   Steam     a white burst of steam              (Stoom)
-- Colours from Config/Enchantments.kinds, sizes in Enchantments.fx.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local GameState = require(ReplicatedStorage.Shared.GameState)

local EnemyAttr = GameState.EnemyAttributes
local kinds = Enchantments.kinds
local fx = Enchantments.fx

local ENEMY_TAG = "Enemy"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local EnchantFxController = {}

type Fx = {
	burn: ParticleEmitter,
	frost: ParticleEmitter,
	poison: ParticleEmitter,
	sparks: ParticleEmitter,
	steam: ParticleEmitter,
	stars: ParticleEmitter,
	light: PointLight,
	zapUntil: number,
	stunUntil: number,
}

local tracked: { [Model]: Fx } = {}

local function emitter(parent: Instance, name: string, texture: string, color: Color3, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Enabled = false
	e.Parent = parent
	return e
end

local function body(enemy: Model): BasePart?
	local root = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart
	return if root and root:IsA("BasePart") then root else nil
end

local function setup(enemy: Model): Fx?
	local root = body(enemy)
	if not root then
		return nil
	end
	local height = math.max(root.Size.Y, 2)
	local center = Instance.new("Attachment")
	center.Name = "EnchantFx"
	center.Parent = root
	local top = Instance.new("Attachment")
	top.Name = "EnchantFxTop"
	top.Position = Vector3.new(0, height * 0.5 + 1.2, 0)
	top.Parent = root

	local burn = emitter(center, "Burn", FIRE, kinds.Fire.color, 1.2)
	burn.Rate = fx.burnRate
	burn.Lifetime = NumberRange.new(0.4, 0.8)
	burn.Speed = NumberRange.new(1, 3)
	burn.Acceleration = Vector3.new(0, 6, 0)
	burn.SpreadAngle = Vector2.new(25, 25)
	burn.Shape = Enum.ParticleEmitterShape.Box
	burn.LightEmission = 1

	local frost = emitter(center, "Frost", SPARKLE, kinds.Ice.color, 0.35)
	frost.Rate = fx.frostRate
	frost.Lifetime = NumberRange.new(0.8, 1.4)
	frost.Speed = NumberRange.new(0.5, 1.5)
	frost.Acceleration = Vector3.new(0, -2, 0)
	frost.SpreadAngle = Vector2.new(180, 180)

	local poison = emitter(center, "Poison", SPARKLE, kinds.Poison.color, 0.4)
	poison.Rate = fx.poisonRate
	poison.Lifetime = NumberRange.new(0.8, 1.2)
	poison.Speed = NumberRange.new(0.5, 1)
	poison.Acceleration = Vector3.new(0, 2.5, 0)
	poison.SpreadAngle = Vector2.new(60, 60)

	local sparks = emitter(center, "Sparks", SPARKLE, kinds.Lightning.color, 0.5)
	sparks.Lifetime = NumberRange.new(0.15, 0.35)
	sparks.Speed = NumberRange.new(6, 12)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.LightEmission = 1

	local steam = emitter(center, "Steam", SMOKE, Color3.fromRGB(235, 240, 245), 2.5)
	steam.Lifetime = NumberRange.new(0.6, 1.2)
	steam.Speed = NumberRange.new(4, 8)
	steam.Drag = 4
	steam.SpreadAngle = Vector2.new(180, 180)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4) })
	steam.Transparency = NumberSequence.new(0.4, 1)
	steam.LightEmission = 0

	local stars = emitter(top, "Stars", SPARKLE, Color3.fromRGB(255, 230, 90), 0.45)
	stars.Rate = 12
	stars.Lifetime = NumberRange.new(0.4, 0.6)
	stars.Speed = NumberRange.new(0.5, 1)
	stars.SpreadAngle = Vector2.new(180, 10)
	stars.RotSpeed = NumberRange.new(-200, 200)
	stars.LightEmission = 1

	local light = Instance.new("PointLight")
	light.Name = "EnchantLight"
	light.Range = fx.lightRange
	light.Brightness = 1.5
	light.Shadows = false
	light.Enabled = false
	light.Parent = root

	local entry: Fx = {
		burn = burn,
		frost = frost,
		poison = poison,
		sparks = sparks,
		steam = steam,
		stars = stars,
		light = light,
		zapUntil = 0,
		stunUntil = 0,
	}
	return entry
end

local function track(instance: Instance)
	if not instance:IsA("Model") or tracked[instance] then
		return
	end
	local enemy = instance :: Model
	local entry = setup(enemy)
	if not entry then
		return
	end
	tracked[enemy] = entry
	enemy:GetAttributeChangedSignal("Zapped"):Connect(function()
		entry.sparks:Emit(14)
		entry.zapUntil = os.clock() + fx.zapTime
	end)
	enemy:GetAttributeChangedSignal("Stunned"):Connect(function()
		entry.stunUntil = os.clock() + fx.stunTime
	end)
	enemy:GetAttributeChangedSignal("Steam"):Connect(function()
		entry.steam:Emit(fx.steamPuffs)
	end)
	enemy.AncestryChanged:Connect(function()
		if not enemy:IsDescendantOf(workspace) then
			tracked[enemy] = nil
		end
	end)
end

local function dead(enemy: Model): boolean
	local humanoid = enemy:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health <= 0
end

local function update()
	local now = os.clock()
	for enemy, entry in tracked do
		local alive = not dead(enemy)
		local burning = alive and enemy:GetAttribute(EnemyAttr.Burning) == true
		local zapped = alive and now < entry.zapUntil
		entry.burn.Enabled = burning
		entry.frost.Enabled = alive and enemy:GetAttribute(EnemyAttr.Slowed) == true
		entry.poison.Enabled = alive and enemy:GetAttribute("Poisoned") == true
		entry.stars.Enabled = alive and now < entry.stunUntil
		entry.light.Enabled = burning or zapped
		if zapped then
			entry.light.Color = kinds.Lightning.color
			entry.light.Brightness = 3
		elseif burning then
			entry.light.Color = kinds.Fire.color
			entry.light.Brightness = 1.2 + math.sin(now * 14) * 0.3
		end
	end
end

function EnchantFxController:Start()
	for _, enemy in CollectionService:GetTagged(ENEMY_TAG) do
		task.spawn(track, enemy)
	end
	CollectionService:GetInstanceAddedSignal(ENEMY_TAG):Connect(function(enemy: Instance)
		task.defer(track, enemy) -- after its parts have arrived
	end)
	RunService.Heartbeat:Connect(update)
end

return EnchantFxController
