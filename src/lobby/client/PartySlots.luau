--!strict
-- The row of party slots in the location and story menus (parchment style): up to
-- Config/Places.maxPartySize boxes with the names of everyone near the boat, the leader first with
-- a crown. A member who may not play the current choice gets a red cross and the reason.
-- Reads the leader's PartyMembers attribute (set by the server's PartyService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Places = require(ReplicatedStorage.Shared.Config.Places)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local SLOT_GAP = 10
local HEIGHT = 64

export type LockCheck = (member: Player) -> string?

local PartySlots = {}

-- The players in the local player's party (leader first); just the local player without one.
function PartySlots.members(): { Player }
	local leader = Players.LocalPlayer
	local members = {}
	local text = leader:GetAttribute(PlayerAttr.PartyMembers)
	if typeof(text) == "string" then
		for id in string.gmatch(text, "%d+") do
			local member = Players:GetPlayerByUserId(tonumber(id) :: number)
			if member then
				table.insert(members, member)
			end
		end
	end
	if #members == 0 then
		table.insert(members, leader)
	end
	return members
end

-- Builds the row in `menu` at `y` pixels from the top. Returns a refresh function that takes the
-- lock check for the current choice.
function PartySlots.create(menu: Frame, y: number, padding: number): (LockCheck) -> ()
	local row = Instance.new("Frame")
	row.Name = "Party"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(padding, y)
	row.Size = UDim2.new(1, -padding * 2, 0, HEIGHT)
	row.Parent = menu

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.FontFace = Theme.fonts.title
	title.TextSize = 20
	title.TextColor3 = colors.parchmentText
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Party"
	title.Size = UDim2.new(0, 70, 1, 0)
	title.Parent = row

	local holder = Instance.new("Frame")
	holder.Name = "Slots"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(80, 0)
	holder.Size = UDim2.new(1, -80 + SLOT_GAP, 1, 0)
	holder.Parent = row

	local slots: { { box: Frame, name: TextLabel, note: TextLabel } } = {}
	local count = Places.maxPartySize
	for index = 1, count do
		local box = Instance.new("Frame")
		box.Name = `Slot{index}`
		box.BackgroundColor3 = colors.parchment
		box.BackgroundTransparency = 0.4
		box.Position = UDim2.fromScale((index - 1) / count, 0)
		box.Size = UDim2.new(1 / count, -SLOT_GAP, 1, 0)
		box.Parent = holder
		Instance.new("UICorner").Parent = box
		local stroke = Instance.new("UIStroke")
		stroke.Color = colors.goldDark
		stroke.Thickness = 2
		stroke.Parent = box

		local name = Instance.new("TextLabel")
		name.Name = "PlayerName"
		name.BackgroundTransparency = 1
		name.FontFace = Theme.fonts.title
		name.TextSize = 20
		name.TextColor3 = colors.parchmentText
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.Position = UDim2.fromOffset(8, 4)
		name.Size = UDim2.new(1, -16, 0, 28)
		name.Parent = box
		local note = Instance.new("TextLabel")
		note.Name = "Note"
		note.BackgroundTransparency = 1
		note.FontFace = Theme.fonts.body
		note.TextSize = 15
		note.TextColor3 = colors.parchmentText
		note.TextTruncate = Enum.TextTruncate.AtEnd
		note.Position = UDim2.fromOffset(8, 32)
		note.Size = UDim2.new(1, -16, 0, 24)
		note.Parent = box
		slots[index] = { box = box, name = name, note = note }
	end

	return function(lockReason: LockCheck)
		local members = PartySlots.members()
		for index, slot in slots do
			local member = members[index]
			if not member then
				slot.name.Text = "Vrij"
				slot.name.TextTransparency = 0.5
				slot.note.Text = "Kom bij de boot staan"
				slot.note.TextColor3 = colors.parchmentText
				slot.box.BackgroundTransparency = 0.7
				continue
			end
			local reason = lockReason(member)
			slot.name.Text = member.DisplayName
			slot.name.TextTransparency = 0
			slot.box.BackgroundTransparency = 0.2
			if reason then
				slot.note.Text = reason
				slot.note.TextColor3 = colors.danger
			else
				slot.note.Text = if index == 1 then "Leider" else "Gaat mee"
				slot.note.TextColor3 = colors.good
			end
		end
	end
end

return PartySlots
