--!strict
-- Picking a lock: a needle sweeps over a bar; press (click, space or E) while it is in the green part.
-- `hits` good presses open the lock; one miss makes noise (the server sends enemies).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = Theme.colors

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local hits = tonumber(data.hits) or 3
	local sweep = tonumber(data.sweepTime) or 1
	local zoneWidth = tonumber(data.zone) or 0.15
	local shrink = tonumber(data.shrink) or 0
	SearchPanel.text(panel, "Title", "Slot openbreken", 30, 18)
	local info = SearchPanel.text(panel, "Info", `Klik als de naald in het groen staat (0/{hits})`, 20, 64, colors.textMuted)
	local bar = SearchPanel.bar(panel, "Bar", 120, 44)
	local zone = UiKit.frame(bar, "Zone", colors.good, UDim2.fromScale(0.5, 0), UDim2.fromScale(zoneWidth, 1))
	local needle = UiKit.frame(bar, "Needle", colors.text, UDim2.fromScale(0, -0.15), UDim2.new(0, 4, 1.3, 0))
	needle.AnchorPoint = Vector2.new(0.5, 0)
	local button = SearchPanel.button(panel, "Press", "Nu!", UDim2.new(0.5, -90, 0, 190), UDim2.fromOffset(180, 54))
	local random = Random.new()
	local good = 0
	local over = false
	local t = 0
	local function placeZone()
		zone.Size = UDim2.fromScale(zoneWidth, 1)
		zone.Position = UDim2.fromScale(random:NextNumber(0.05, 0.95 - zoneWidth), 0)
	end
	placeZone()
	local function needleAt(): number
		local phase = (t / sweep) % 2
		return if phase < 1 then phase else 2 - phase
	end
	local function press()
		if over then
			return
		end
		local at = needleAt()
		local left = zone.Position.X.Scale
		if at >= left and at <= left + zoneWidth then
			good += 1
			SoundPlayer.play("LockPin")
			UiKit.flash(zone, colors.goldHover)
			info.Text = `Klik als de naald in het groen staat ({good}/{hits})`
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
			info.TextColor3 = colors.dangerText
			finish(false, "miss")
		end
	end
	button.Activated:Connect(press)
	local input = UserInputService.InputBegan:Connect(function(object: InputObject)
		if object.KeyCode == Enum.KeyCode.Space or object.KeyCode == Enum.KeyCode.E then
			press()
		end
	end)
	local step = RunService.RenderStepped:Connect(function(dt: number)
		if not over then
			t += dt
			needle.Position = UDim2.fromScale(needleAt(), -0.15)
		end
	end)
	return function()
		input:Disconnect()
		step:Disconnect()
	end
end

return open
