--!strict
-- Picking a lock: a pick sweeps over a bar; press (click anywhere, space or E) while it is in the green part.
-- What you saw counts: touching the green with the side of the pick is good (`edge`), and so is a press
-- just after it left the green (`grace`: hands and screens are a little late).
-- `hits` good presses open the lock; one miss makes noise (the server sends enemies).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Controls = require(ReplicatedStorage.Shared.Controls)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local Relief = require(ReplicatedStorage.Shared.Relief)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = SearchPanel.colors
local sprites = UiImages.sprites
local PICK_TOP = 6 -- pixels from the top of the slot to the tip of the pick

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local hits = tonumber(data.hits) or 3
	local sweep = tonumber(data.sweepTime) or 1
	local zoneWidth = tonumber(data.zone) or 0.15
	local shrink = tonumber(data.shrink) or 0
	local edge = tonumber(data.edge) or 0
	local grace = tonumber(data.grace) or 0
	SearchPanel.title(panel, "Slot openbreken")
	local info = SearchPanel.text(panel, "Info", `Klik als de loper in het groen staat (0/{hits})`, 20, 74)
	-- The slot in the brass plate; the pick sticks into it from below.
	Relief.icon(panel, "Plate", sprites.lockPlate, UDim2.fromOffset(40, 112), UDim2.fromOffset(444, 118))
	local lamps = SearchPanel.lamps(panel, hits, 134)
	local bar = UiKit.frame(panel, "Bar", colors.shadow, UDim2.fromOffset(70, 158), UDim2.fromOffset(384, 44))
	bar.BackgroundTransparency = 1
	local zone = UiKit.frame(bar, "Zone", colors.green, UDim2.fromScale(0.5, 0), UDim2.fromScale(zoneWidth, 1))
	Relief.shade(zone, 0)
	local needle = Relief.icon(bar, "Needle", sprites.pick, UDim2.fromOffset(0, PICK_TOP), UDim2.fromOffset(24, 104))
	needle.ZIndex = 3
	needle.AnchorPoint = Vector2.new(0.5, 0)
	SearchPanel.button(panel, "Press", "Nu!", UDim2.new(0.5, -110, 0, 288), UDim2.fromOffset(220, 56), colors.red)
	local random = Random.new()
	local good = 0
	local over = false
	local t = 0
	local function placeZone()
		zone.Size = UDim2.fromScale(zoneWidth, 1)
		zone.Position = UDim2.fromScale(random:NextNumber(0.05, 0.95 - zoneWidth), 0)
	end
	placeZone()
	local function needleAt(time: number): number
		local phase = (math.max(time, 0) / sweep) % 2
		return if phase < 1 then phase else 2 - phase
	end
	local function inGreen(time: number): boolean
		local at = needleAt(time)
		local left = zone.Position.X.Scale
		return at >= left - edge and at <= left + zoneWidth + edge
	end
	local function press()
		if over then
			return
		end
		if inGreen(t) or inGreen(t - grace / 2) or inGreen(t - grace) then
			good += 1
			lamps(good)
			SoundPlayer.play("LockPin")
			UiKit.flash(zone, colors.note)
			info.Text = Controls.text(`Klik als de loper in het groen staat ({good}/{hits})`)
			if good >= hits then
				over = true
				info.Text = "Open!"
				finish(true)
				return
			end
			zoneWidth = math.max(0.05, zoneWidth - shrink)
			placeZone()
		else
			over = true
			SoundPlayer.play("LockFail")
			info.Text = "Mis! Het slot maakt lawaai..."
			info.TextColor3 = colors.red
			finish(false, "miss")
		end
	end
	local input = SearchPanel.onPress(panel, press)
	local step = RunService.RenderStepped:Connect(function(dt: number)
		if not over then
			t += dt
			needle.Position = UDim2.new(needleAt(t), 0, 0, PICK_TOP)
		end
	end)
	return function()
		input:Disconnect()
		step:Disconnect()
	end
end

return open
