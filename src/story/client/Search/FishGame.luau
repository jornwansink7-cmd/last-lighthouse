--!strict
-- Fishing: wait until the float goes under, then press (click, space or E) in time. `hits` bites
-- reel it in; three misses (too early or too late) break the line.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.SearchPanel)

local colors = SearchPanel.colors
local MISSES = 3

local function open(panel: Frame, data: { [string]: any }, finish: SearchPanel.Finish): () -> ()
	local hits = tonumber(data.hits) or 3
	local waitMin = tonumber(data.waitMin) or 1.5
	local waitMax = tonumber(data.waitMax) or 4
	local window = tonumber(data.window) or 0.9
	SearchPanel.title(panel, "Hengelen")
	local info = SearchPanel.text(panel, "Info", "Wacht tot de dobber zakt...", 20, 70)
	-- A window on the sea: the float hangs on its line, half in the water.
	local view = SearchPanel.plate(panel, "Water", 112, 104)
	view.ClipsDescendants = true
	UiKit.gradient(view, colors.sea, colors.card)
	local float = UiKit.frame(view, "Float", colors.red, UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(20, 34))
	float.AnchorPoint = Vector2.new(0.5, 0)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = float
	local line = UiKit.frame(float, "Line", colors.ink, UDim2.fromScale(0.5, 0), UDim2.fromOffset(2, 120))
	line.AnchorPoint = Vector2.new(0.5, 1)
	local waves = UiKit.frame(view, "Waves", colors.blue, UDim2.fromScale(0, 0.55), UDim2.fromScale(1, 0.45))
	waves.BackgroundTransparency = 0.15
	waves.ZIndex = 2
	UiKit.frame(waves, "Foam", colors.card, UDim2.new(), UDim2.new(1, 0, 0, 3)).ZIndex = 2
	local count = SearchPanel.text(panel, "Count", `0/{hits}`, 22, 220)
	local button = SearchPanel.button(panel, "Press", "Ophalen!", UDim2.new(0.5, -110, 0, 262), UDim2.fromOffset(220, 58), colors.red)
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
			info.TextColor3 = colors.red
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
		local bob = if biting then 0.5 else 0.32 + math.sin(now * 3) * 0.06
		float.Position = UDim2.fromScale(0.5, bob)
	end)
	return function()
		input:Disconnect()
		step:Disconnect()
	end
end

return open
