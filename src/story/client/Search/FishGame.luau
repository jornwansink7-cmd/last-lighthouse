--!strict
-- Fishing: wait until the float goes under, then press (click, space or E) in time. `hits` bites
-- reel it in; three misses (too early or too late) break the line.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = Theme.colors
local MISSES = 3

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local hits = tonumber(data.hits) or 3
	local waitMin = tonumber(data.waitMin) or 1.5
	local waitMax = tonumber(data.waitMax) or 4
	local window = tonumber(data.window) or 0.9
	SearchPanel.text(panel, "Title", "Hengelen", 30, 18)
	local info = SearchPanel.text(panel, "Info", "Wacht tot de dobber zakt...", 20, 64, colors.textMuted)
	local water = UiKit.frame(panel, "Water", colors.sea, UDim2.new(0, 40, 0, 110), UDim2.new(1, -80, 0, 60))
	local float = UiKit.frame(water, "Float", colors.danger, UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(18, 18))
	float.AnchorPoint = Vector2.new(0.5, 0)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = float
	local count = SearchPanel.text(panel, "Count", `0/{hits}`, 22, 180)
	local button = SearchPanel.button(panel, "Press", "Ophalen!", UDim2.new(0.5, -90, 0, 216), UDim2.fromOffset(180, 50))
	local random = Random.new()
	local good, misses = 0, 0
	local over = false
	local biteAt = os.clock() + random:NextNumber(waitMin, waitMax)
	local biting = false
	local function miss(text: string)
		misses += 1
		SoundPlayer.play("LockFail")
		info.Text = text
		biting = false
		biteAt = os.clock() + random:NextNumber(waitMin, waitMax)
		if misses >= MISSES then
			over = true
			info.Text = "De lijn breekt!"
			info.TextColor3 = colors.dangerText
			finish(false, "miss")
		end
	end
	local function press()
		if over then
			return
		end
		if not biting then
			miss(`Te vroeg! ({MISSES - misses - 1} kansen over)`)
			return
		end
		good += 1
		biting = false
		SoundPlayer.play("Splash")
		count.Text = `{good}/{hits}`
		if good >= hits then
			over = true
			info.Text = "Binnen!"
			finish(true)
			return
		end
		info.Text = "Goed zo! Wacht op de volgende beet..."
		biteAt = os.clock() + random:NextNumber(waitMin, waitMax)
	end
	button.Activated:Connect(press)
	local input = UserInputService.InputBegan:Connect(function(object: InputObject)
		if object.KeyCode == Enum.KeyCode.Space or object.KeyCode == Enum.KeyCode.E then
			press()
		end
	end)
	local step = RunService.RenderStepped:Connect(function()
		if over then
			return
		end
		local now = os.clock()
		if not biting and now >= biteAt then
			biting = true
			info.Text = "Beet! Nu ophalen!"
			SoundPlayer.play("Splash")
		elseif biting and now >= biteAt + window then
			miss(`Te laat! ({MISSES - misses - 1} kansen over)`)
		end
		local bob = if biting then 0.55 else 0.2 + math.sin(now * 3) * 0.06
		float.Position = UDim2.fromScale(0.5, bob)
	end)
	return function()
		input:Disconnect()
		step:Disconnect()
	end
end

return open
