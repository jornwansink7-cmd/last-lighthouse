--!strict
-- Effects made of blocks. The server only puts a folder with attributes (and tag Config/BlockFx.tag)
-- in the world; the players' clients draw it (match/client/BlockFxController) for as long as the
-- folder is there. disc() and shot() return the folder: destroy it when the effect is over; the
-- others clean up after themselves.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.BlockFx)

local CLEANUP = 1 -- seconds a folder stays after its effect

local BlockFx = {}

local function make(kind: string, attributes: { [string]: any }, life: number?, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = "BlockFx"
	folder:SetAttribute("Kind", kind)
	folder:SetAttribute("StartAt", workspace:GetServerTimeNow())
	for name, value in attributes do
		folder:SetAttribute(name, value)
	end
	CollectionService:AddTag(folder, Config.tag)
	folder.Parent = parent or workspace
	if life then
		Debris:AddItem(folder, life + CLEANUP)
	end
	return folder
end

-- Any other effect the clients know (match/client/BossSpecialFx and BossSpecialController). Without `life`
-- it stays until the folder is destroyed.
function BlockFx.show(kind: string, attributes: { [string]: any }, life: number?): Folder
	return make(kind, attributes, life)
end

-- A flat disc on the ground at `center`; `pool` = a puddle instead of a warning.
function BlockFx.disc(center: Vector3, radius: number, color: Color3, transparency: number, pool: boolean?, parent: Instance?): Folder
	return make("Disc", { Center = center, Radius = radius, Color = color, Transparency = transparency, Pool = pool == true }, nil, parent)
end

-- A ring that runs outwards until `radius` in `time` seconds. `model`: see Config/BlockFx.looks.
function BlockFx.ring(center: Vector3, radius: number, time: number, color: Color3, height: number, model: string?)
	make("Ring", { Center = center, Radius = radius, Time = time, Color = color, Height = height, Model = model }, time)
end

-- Something that falls on `impact` in `fallTime` seconds: `model` (Config/BlockFx.falling), which grows
-- with the radius of the impact, or blocks of `size`.
function BlockFx.rocket(impact: Vector3, radius: number, model: string?, size: Vector3?, color: Color3, glowing: boolean, fallTime: number)
	local falling = if model then Config.falling[model] else nil
	local scale = radius / Config.fallingRadius
	make("Rocket", {
		Center = impact,
		Model = if falling then model else nil,
		Scale = scale,
		Size = if falling then falling.size * scale else size or Config.rocket.size,
		Color = color,
		Glowing = if falling then falling.glowing == true else glowing,
		Time = fallTime,
	}, fallTime)
end

-- A lump that flies in a straight line. `shooter`: the model id of who shoots it (Config/BlockFx.shots).
function BlockFx.shot(from: Vector3, velocity: Vector3, size: number, color: Color3, shooter: string?): Folder
	return make("Shot", { Center = from, Velocity = velocity, Radius = size, Color = color, Shooter = shooter })
end

-- A cloud that hides something appearing or going away.
function BlockFx.smoke(position: Vector3, color: Color3)
	make("Smoke", { Center = position, Color = color }, Config.smoke.time)
end

-- A blast. It stays an Explosion, which the clients hear (SoundController) and draw in blocks.
function BlockFx.blast(position: Vector3, radius: number)
	local blast = Instance.new("Explosion")
	blast.Position = position
	blast.BlastRadius = radius
	blast.BlastPressure = 0 -- visual only: whoever calls this deals the damage
	blast.DestroyJointRadiusPercent = 0
	blast.Visible = false
	blast.Parent = workspace
end

return BlockFx
