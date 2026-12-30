--!strict
-- Search step "carry" (Config/StorySearch): bring every item to the goal. While you carry one you cannot shoot and enemies come for you.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


local PlayerAttr = GameState.PlayerAttributes

type Item = { part: BasePart, home: CFrame, carrier: Player?, weld: WeldConstraint?, prompt: ProximityPrompt, delivered: boolean }

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.carry
	local goal = folder:FindFirstChild("Goal")
	-- The goal of this step stands where a signal step found its transmitter.
	local other = step.goalAt and folder.Parent and folder.Parent:FindFirstChild(step.goalAt)
	local found = other and other:FindFirstChild("Found")
	if goal and goal:IsA("BasePart") and found and found:IsA("BasePart") then
		goal.CFrame = CFrame.new(found.Position + Vector3.new(0, goal.Size.Y / 2, 0))
	end
	local items: { Item } = {}
	local delivered = 0
	local deaths: { RBXScriptConnection } = {}

	local function release(item: Item, at: CFrame?)
		if item.weld then
			item.weld:Destroy()
			item.weld = nil
		end
		if item.carrier then
			item.carrier:SetAttribute(PlayerAttr.Carrying, "")
		end
		item.carrier = nil
		item.part.Anchored = true
		item.part.CanCollide = true
		if at then
			item.part.CFrame = at
		end
	end

	local function dropAt(item: Item, root: BasePart?)
		local position = if root then root.Position - Vector3.new(0, 2, 0) else item.home.Position
		local hit = Util.ground(ctx.map, position + Vector3.new(0, 4, 0), 30)
		-- Nothing below (it would be out of reach): back to where it lay.
		release(item, if hit then CFrame.new(position.X, hit.Position.Y + item.part.Size.Y / 2, position.Z) else item.home)
		item.prompt.Enabled = true
	end

	for _, part in Util.onePerName(Util.parts(folder, "Items"), ctx.random) do
		local item: Item = { part = part, home = part.CFrame, carrier = nil, weld = nil, prompt = nil :: any, delivered = false }
		item.prompt = ctx.prompt(part, "Oppakken", part.Name, settings.pickTime)
		local glow = Instance.new("PointLight")
		glow.Name = "Glow"
		glow.Color = settings.glow.color
		glow.Range = settings.glow.range
		glow.Brightness = settings.glow.brightness
		glow.Parent = part
		item.prompt.Triggered:Connect(function(player: Player)
			if not ctx.alive() or item.carrier or item.delivered then
				return
			end
			local carrying = player:GetAttribute(PlayerAttr.Carrying)
			if typeof(carrying) == "string" and carrying ~= "" then
				ctx.toast(player, "Je draagt al iets", Kinds.Info)
				return
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
				return
			end
			item.prompt.Enabled = false
			item.carrier = player
			part.Anchored = false
			part.CanCollide = false
			part.Massless = true
			part.CFrame = root.CFrame * settings.holdOffset
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = part
			weld.Parent = part
			item.weld = weld
			pcall(function()
				part:SetNetworkOwner(player)
			end)
			player:SetAttribute(PlayerAttr.Carrying, part.Name)
			table.insert(deaths, humanoid.Died:Connect(function()
				if item.carrier == player and not item.delivered then
					dropAt(item, root)
				end
			end))
		end)
		table.insert(items, item)
	end
	ctx.progress(0, #items)
	if #items == 0 or not goal or not goal:IsA("BasePart") then
		ctx.done()
		return {}
	end

	return {
		tick = function()
			for _, item in items do
				local carrier = item.carrier
				local character = carrier and carrier.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if carrier and not carrier.Parent then
					dropAt(item, nil) -- the carrier left the game
				elseif carrier and root and root:IsA("BasePart") and Util.inside(goal, root.Position) then
					item.delivered = true
					delivered += 1
					local spot = goal.CFrame * CFrame.new((delivered - 1) * 2 - goal.Size.X / 4, -goal.Size.Y / 2 + item.part.Size.Y / 2, 0)
					release(item, spot)
					ctx.sound("Lever", spot.Position)
					local glow = item.part:FindFirstChild("Glow")
					if glow then
						glow:Destroy()
					end
					local missing: { string } = {}
					for _, other in items do
						if not other.delivered then
							table.insert(missing, other.part.Name)
						end
					end
					local text = ctx.itemText(delivered) or "Afgeleverd!"
					ctx.say(if #missing > 0 then `{text} {string.format(settings.missingText, table.concat(missing, ", "))}` else text)
					ctx.progress(delivered, #items)
					if delivered >= #items then
						ctx.done()
						return
					end
				end
			end
		end,
		answer = function(player: Player, what: string)
			if what ~= "drop" then
				return
			end
			for _, item in items do
				if item.carrier == player then
					local character = player.Character
					local root = character and character:FindFirstChild("HumanoidRootPart")
					dropAt(item, if root and root:IsA("BasePart") then root else nil)
					ctx.toast(player, settings.dropText, Kinds.Info)
				end
			end
		end,
		stop = function()
			for _, connection in deaths do
				connection:Disconnect()
			end
			for _, item in items do
				if item.carrier then
					release(item, nil)
					item.part.Anchored = true
				end
			end
		end,
	}
end
