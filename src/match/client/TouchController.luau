--!strict
-- Playing with your fingers (phone, tablet): round buttons next to the jump button of Roblox. Hold
-- the fire button to shoot and slide that finger to turn. With "Auto" the weapon also fires by itself
-- at an enemy under the crosshair. The Light Keeper and somebody who carries something get their own
-- buttons. Places, sizes and times in Config/Controls (`touch`).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Config = require(ReplicatedStorage.Shared.Config.Controls)
local Controls = require(ReplicatedStorage.Shared.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local AimAssist = require(script.Parent.AimAssist)
local ViewmodelController = require(script.Parent.ViewmodelController)
local WeaponController = require(script.Parent.WeaponController)

local PlayerAttr = GameState.PlayerAttributes
local touch = Config.touch
local colors = Theme.post.colors
local player = Players.LocalPlayer

local ICON_CELL = 128 -- pixels of the picture
local RIM_ROOM = 8 / 120 -- the rim sticks out this much, share of the button

type Button = { root: ImageButton, spot: Config.TouchButton, lit: boolean }

local TouchController = {}

local gui: ScreenGui
local buttons: { [string]: Button } = {}
local actions: { [string]: () -> () } = {}
local held: { [InputObject]: Button } = {}
local fireFinger: InputObject? = nil
local fingerAt = Vector3.zero
local onTarget = false -- the automatic trigger
local checkedAt, seenAt, reloadedAt = 0, -math.huge, -math.huge

local function paint(button: Button, down: boolean)
	button.root.BackgroundColor3 = if down or button.lit then colors.red else colors.enamel
end

local function newButton(name: string, spot: Config.TouchButton)
	local root = Instance.new("ImageButton")
	root.Name = name
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	root.BackgroundTransparency = touch.transparency
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Visible = false
	root.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = root
	local rim = Relief.icon(root, "Rim", UiImages.sprites.touchRim, UDim2.fromScale(-RIM_ROOM, -RIM_ROOM), UDim2.fromScale(1 + RIM_ROOM * 2, 1 + RIM_ROOM * 2 + 6 / 120))
	rim.ZIndex = 2
	local icon = Relief.icon(root, "Icon", UiImages.sprites.touchIcons, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.56, 0.56))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ImageRectSize = Vector2.new(ICON_CELL, ICON_CELL)
	icon.ImageRectOffset = Vector2.new(spot.icon * ICON_CELL, 0)
	icon.ZIndex = 3
	local button: Button = { root = root, spot = spot, lit = false }
	buttons[name] = button
	paint(button, false)
	root.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return -- a finger that slides over it
		end
		held[input] = button
		paint(button, true)
		if name == "Fire" then
			fireFinger, fingerAt = input, input.Position
			WeaponController.press()
		else
			actions[name]()
		end
	end)
	if spot.label then
		local label = PostKit.text(root, "Label", spot.label, touch.labelSize, colors.cream)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 1, 5)
		label.Size = UDim2.new(2, 0, 0, touch.labelSize + 2)
		PostKit.outline(label)
	end
end

-- Around the jump button, which Roblox puts in the corner (bigger on a tablet).
local function place()
	local screen = gui.AbsoluteSize
	local middle = screen - touch.jumpSpot
	local unit = touch.unit
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local jump = if playerGui then playerGui:FindFirstChild("JumpButton", true) else nil
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		middle = jump.AbsolutePosition + jump.AbsoluteSize / 2 - gui.AbsolutePosition
		unit = math.min(jump.AbsoluteSize.X, touch.maxUnit)
	end
	for _, button in buttons do
		local at = middle + button.spot.at * unit
		button.root.Position = UDim2.fromOffset(at.X, at.Y)
		button.root.Size = UDim2.fromOffset(button.spot.size * unit, button.spot.size * unit)
	end
end

local function releaseAll()
	for _, button in held do
		paint(button, false)
	end
	table.clear(held)
	fireFinger = nil
	onTarget = false
	WeaponController.release()
end

local function isAlive(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Which buttons there are now.
local function wanted(): { [string]: boolean }
	if MenuStack.isAnyOpen() or not isAlive() or player:GetAttribute(PlayerAttr.Downed) == true then
		return {}
	end
	if player:GetAttribute(PlayerAttr.IsLightKeeper) == true then
		return { Light = true, LetGo = true }
	end
	local carrying = player:GetAttribute(PlayerAttr.Carrying)
	if typeof(carrying) == "string" and carrying ~= "" then
		return { Drop = true }
	end
	local two = #WeaponUtil.splitList(player:GetAttribute(PlayerAttr.Loadout)) > 1
	return { Fire = true, Aim = true, Reload = true, Switch = two, Auto = true }
end

local function currentWeapon(): Weapons.WeaponConfig?
	local weaponId = player:GetAttribute(PlayerAttr.WeaponId)
	return if typeof(weaponId) == "string" and Weapons[weaponId] then AttachmentUtil.stats(AttachmentUtil.forPlayer(player), weaponId) else nil
end

-- The automatic trigger: holds on for a moment when the crosshair slips off.
local function updateAuto(now: number)
	if now - checkedAt < touch.autoInterval then
		return
	end
	checkedAt = now
	local weapon = currentWeapon()
	local allowed = weapon ~= nil and player:GetAttribute(PlayerAttr.AutoFire) ~= false and (not weapon.scope or ViewmodelController.isScoped())
	if allowed and weapon and AimAssist.onTarget(weapon.range * touch.autoRange) then
		seenAt = now
		if player:GetAttribute("Ammo") == 0 and player:GetAttribute("Reloading") ~= true and now - reloadedAt > 1 then
			reloadedAt = now
			Remotes.get("Reload"):FireServer()
		end
	end
	onTarget = allowed and now - seenAt < touch.autoHold
end

local wasFiring = false

local function step()
	local using = Controls.isTouch()
	if gui.Enabled ~= using then
		gui.Enabled = using
		if not using then
			releaseAll()
			wasFiring = false
		end
	end
	if not using then
		return
	end
	local shown = wanted()
	place()
	for name, button in buttons do
		button.root.Visible = shown[name] == true
	end
	buttons.Aim.lit = ViewmodelController.isAimHeld()
	buttons.Auto.lit = player:GetAttribute(PlayerAttr.AutoFire) ~= false
	for _, button in buttons do
		local down = false
		for _, other in held do
			down = down or other == button
		end
		paint(button, down)
	end
	if not shown.Fire then
		if fireFinger or wasFiring then
			releaseAll()
			wasFiring = false
		end
		ViewmodelController.setAim(false)
		return
	end
	updateAuto(os.clock())
	local firing = fireFinger ~= nil or onTarget
	if firing ~= wasFiring then
		wasFiring = firing
		if firing then
			WeaponController.hold()
		else
			WeaponController.release()
		end
	end
end

function TouchController:Start()
	gui = Instance.new("ScreenGui")
	gui.Name = "TouchButtons"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	for name, spot in touch.buttons do
		newButton(name, spot)
	end
	gui.Parent = player:WaitForChild("PlayerGui")

	actions.Aim = function()
		ViewmodelController.setAim(not ViewmodelController.isAimHeld())
	end
	actions.Reload = function()
		Remotes.get("Reload"):FireServer()
	end
	actions.Switch = WeaponController.switchNext
	actions.Auto = function()
		Remotes.get("SetAutoFire"):FireServer(player:GetAttribute(PlayerAttr.AutoFire) == false)
	end
	actions.Light = function()
		Remotes.get("ToggleLight"):FireServer()
	end
	actions.LetGo = function()
		Remotes.get("ReleaseLight"):FireServer()
	end
	actions.Drop = function()
		Remotes.get("SearchAnswer"):FireServer("drop")
	end

	UserInputService.InputChanged:Connect(function(input: InputObject)
		local finger = fireFinger
		if not finger or (input ~= finger and not (finger.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			return
		end
		local moved = input.Position - fingerAt
		fingerAt = input.Position
		ViewmodelController.turn(-moved.X * touch.look.X, -moved.Y * touch.look.Y)
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if held[input] then
			held[input] = nil
		end
		if input == fireFinger then
			fireFinger = nil
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return TouchController
