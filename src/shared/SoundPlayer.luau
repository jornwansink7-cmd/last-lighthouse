--!strict
-- Plays the sounds of Config/Sounds on this client (client only). Everything goes through one of
-- three SoundGroups (Effects, Ambience, Music), so the volume menu can set them apart.
--   SoundPlayer.play("Click")                                  - for this player only
--   SoundPlayer.play("Bell", { position = bell.Position })     - somewhere in the world
--   SoundPlayer.loop(config, "Music")                          - a loop you fade in and out
-- A limit per sound and in total keeps 30 enemies from turning into noise.

local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(script.Parent.Config.Sounds)

type PlayOptions = { position: Vector3?, pitch: number?, volume: number? }

export type Loop = {
	sound: Sound,
	volume: number, -- at full strength
	sway: number,
}

local SAFETY_SECONDS = 20 -- a sound that never ends by itself (did not load) is removed after this

local SoundPlayer = {}

local random = Random.new()
local groups: { [string]: SoundGroup } = {}
local playing: { [string]: number } = {}
local lastPlayed: { [string]: number } = {}
local total = 0

local function getGroup(name: string): SoundGroup
	local existing = groups[name]
	if existing then
		return existing
	end
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = Sounds.defaultVolumes[name] or 1
	group.Parent = SoundService
	groups[name] = group
	return group
end

-- 0..1 for one of the groups (the sliders).
function SoundPlayer.setVolume(groupName: string, volume: number)
	getGroup(groupName).Volume = volume
end

local function assetId(id: number): string
	return `rbxassetid://{id}`
end

-- Plays a sound of Sounds.effects once. Returns nil when it is skipped (too many already).
function SoundPlayer.play(name: string, options: PlayOptions?): Sound?
	local config = Sounds.effects[name]
	assert(config, `Unknown sound "{name}": add it to Config/Sounds.luau`)
	if not RunService:IsClient() then
		return nil
	end
	local now = os.clock()
	local count = playing[name] or 0
	if
		total >= Sounds.maxSounds
		or count >= (config.limit or Sounds.defaultLimit)
		or now - (lastPlayed[name] or -math.huge) < (config.gap or Sounds.defaultGap)
	then
		return nil
	end
	local position = options and options.position
	local distance = config.distance or Sounds.defaultDistance
	local camera = workspace.CurrentCamera
	if position and camera and (camera.CFrame.Position - position).Magnitude > distance then
		return nil -- too far away to hear: do not use up a place
	end
	lastPlayed[name] = now

	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = assetId(config.id)
	sound.Volume = config.volume * (options and options.volume or 1)
	local spread = config.pitchSpread or 0
	sound.PlaybackSpeed = (config.pitch or 1) * (options and options.pitch or 1) * (1 + random:NextNumber(-spread, spread))
	sound.SoundGroup = getGroup("Effects")
	if config.start or config.length then
		local start = config.start or 0
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(start, if config.length then start + config.length else 600)
	end

	local holder: Instance = sound
	if position then
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = Sounds.fullVolumeDistance
		sound.RollOffMaxDistance = distance
		local attachment = Instance.new("Attachment")
		attachment.Name = "Sound"
		attachment.Parent = workspace.Terrain
		attachment.WorldPosition = position
		sound.Parent = attachment
		holder = attachment
	else
		sound.Parent = SoundService
	end

	playing[name] = count + 1
	total += 1
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		playing[name] -= 1
		total -= 1
		holder:Destroy()
	end
	sound.Ended:Connect(finish)
	task.delay(SAFETY_SECONDS, finish)
	sound:Play()
	return sound
end

-- Starts a silent loop in a group; SoundPlayer.fade makes it heard.
function SoundPlayer.loop(config: Sounds.LoopConfig, groupName: string, volume: number?, pitch: number?): Loop
	local sound = Instance.new("Sound")
	sound.Name = groupName
	sound.SoundId = assetId(config.id)
	sound.Looped = true
	sound.Volume = 0
	sound.PlaybackSpeed = (config.pitch or 1) * (pitch or 1)
	sound.SoundGroup = getGroup(groupName)
	sound.Parent = SoundService
	sound:Play()
	return { sound = sound, volume = config.volume * (volume or 1), sway = config.sway or 0 }
end

-- Fades a loop to 0..1 of its volume; at 0 it stops and is removed.
function SoundPlayer.fade(loop: Loop, strength: number, seconds: number)
	local tween = TweenService:Create(loop.sound, TweenInfo.new(seconds), { Volume = loop.volume * strength })
	if strength <= 0 then
		tween.Completed:Connect(function()
			loop.sound:Destroy()
		end)
	end
	tween:Play()
end

-- Loads the effects in the background, so the first shot is not silent. Roblox drops a sound from
-- memory (0.3 s to load again) when no Sound uses it any more, so one of each stays around.
function SoundPlayer.preload()
	local seen: { [number]: boolean } = {}
	local instances: { Instance } = {}
	local loaded = Instance.new("Folder")
	loaded.Name = "Loaded"
	loaded.Parent = SoundService
	for _, config in Sounds.effects do
		if not seen[config.id] then
			seen[config.id] = true
			local sound = Instance.new("Sound")
			sound.SoundId = assetId(config.id)
			sound.Parent = loaded
			table.insert(instances, sound)
		end
	end
	ContentProvider:PreloadAsync(instances, function(contentId: string, status: Enum.AssetFetchStatus)
		if status == Enum.AssetFetchStatus.Failure then
			warn(`[SoundPlayer] could not load {contentId}`)
		end
	end)
end

return SoundPlayer
