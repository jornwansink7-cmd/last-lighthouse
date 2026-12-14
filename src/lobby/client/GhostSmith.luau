--!strict
-- The ghost smith behind the anvil (this client only): his body and how he moves. On his own he
-- hovers, looks at you and works a little; ForgeAnimation takes over while he forges your weapon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)

local config = LobbyModels.smith

local GhostSmith = {}

local parts: { [string]: MeshPart }? = nil
local home = CFrame.identity
local controlled: number? = nil -- how high his hammer is, while ForgeAnimation moves him
local look = 0 -- degrees, smoothed

-- Loads him into `parent`. Yields; errors when he cannot load.
function GhostSmith.load(parent: Instance, smithyPosition: Vector3)
	home = CFrame.new(smithyPosition + config.offset)
	local loaded = LobbyModelBuilder.build(config.model, home)
	local model = Instance.new("Model")
	model.Name = config.model
	for _, part in loaded do
		if part.Material ~= Enum.Material.Neon then
			part.Transparency = config.transparency
		end
		part.CastShadow = false
		part.Parent = model
	end
	local light = Instance.new("PointLight")
	light.Color = config.light.color
	light.Range = config.light.range
	light.Brightness = config.light.brightness
	light.Parent = loaded.Torso
	model.Parent = parent
	parts = loaded
end

-- 0..1 (start to impact) -> how high the hammer is: slowly up, fast down.
function GhostSmith.swing(progress: number): number
	if progress <= 0 or progress >= 1 then
		return 0
	elseif progress < 0.78 then
		return math.sin(progress / 0.78 * math.pi / 2)
	end
	local down = (progress - 0.78) / 0.22
	return 1 - down * down
end

-- ForgeAnimation: the hammer this high (0 on the anvil, 1 up). nil = he is on his own again.
function GhostSmith.control(raise: number?)
	controlled = raise
end

function GhostSmith.isControlled(): boolean
	return controlled ~= nil
end

-- Every frame. `raise`: his own work; `target`: where he looks.
function GhostSmith.update(dt: number, time: number, raise: number, target: Vector3?)
	local body = parts
	if not body then
		return
	end
	local up = controlled or raise
	local wanted = 0
	if target then
		local direction = home:PointToObjectSpace(target)
		if direction.Magnitude < config.lookRange and direction.Z < 0 then
			wanted = math.clamp(math.deg(math.atan2(-direction.X, -direction.Z)), -config.lookAngle, config.lookAngle)
		end
	end
	look += (wanted - look) * math.min(1, dt * 5)

	-- Lower while the hammer is up, so it always comes down on the same height.
	local hover = math.sin(time * config.hoverSpeed) * config.hover * (if controlled then 0 else 1)
	local shapes = LobbyMeshParts[config.model]
	local function turned(parent: CFrame, name: string, angles: CFrame): CFrame
		local joint = CFrame.new(shapes[name].joint)
		return parent * joint * angles * joint:Inverse()
	end
	local function put(name: string, frame: CFrame)
		body[name].CFrame = frame * CFrame.new(shapes[name].center)
	end
	local torso = turned(home * CFrame.new(0, hover, 0), "Torso", CFrame.Angles(math.rad(config.leanAngle) * up, 0, 0))
	local head = turned(torso, "Head", CFrame.Angles(math.rad(-14 * up), math.rad(look), 0))
	put("Torso", torso)
	put("Head", head)
	put("Eyes", head)
	put("LeftArm", turned(torso, "LeftArm", CFrame.Angles(math.rad(math.sin(time * 1.1) * 2 - 6 * up), 0, 0)))
	put("RightArm", turned(torso, "RightArm", CFrame.Angles(math.rad(config.raiseAngle) * up, 0, 0)))
end

return GhostSmith
