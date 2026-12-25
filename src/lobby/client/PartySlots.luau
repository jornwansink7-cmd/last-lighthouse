--!strict
-- The row of party slots in the location and story menus: up to Config/Places.maxPartySize paper
-- cards with the names of everyone near the boat, the leader first with a brass border.
-- A member who may not play the current choice gets the reason in red.
-- Reads the leader's PartyMembers attribute (set by the server's PartyService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Places = require(ReplicatedStorage.Shared.Config.Places)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local SLOT_GAP = 8
local FACE = 36 -- pixels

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

-- "Je vaart alleen" / "3 spelers varen mee", for the start button.
function PartySlots.summary(): string
	local count = #PartySlots.members()
	return if count <= 1 then "Je vaart alleen" else `{count} spelers varen mee`
end

-- Builds the row in `menu` at `position`, `width` pixels wide. Returns a refresh function that
-- takes the lock check for the current choice.
function PartySlots.create(menu: Frame, position: Vector2, width: number, height: number): (LockCheck) -> ()
	local slots: { { box: Frame, name: TextLabel, note: TextLabel, face: ImageLabel } } = {}
	local count = Places.maxPartySize
	local slotWidth = (width - SLOT_GAP * (count - 1)) / count
	for index = 1, count do
		local box = UiKit.frame(
			menu,
			`PartySlot{index}`,
			colors.card,
			UDim2.fromOffset(position.X + (index - 1) * (slotWidth + SLOT_GAP), position.Y),
			UDim2.fromOffset(slotWidth, height)
		)
		Relief.raise(box)
		if index == 1 then
			UiKit.border(box, colors.brass, 3)
		end
		local function line(name: string, size: number, y: number, lineHeight: number): TextLabel
			local label = PostKit.text(box, name, "", size, colors.ink)
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.TextWrapped = true
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Position = UDim2.new(0, 4, 0.5, y)
			label.Size = UDim2.new(1, -8, 0, lineHeight)
			return label
		end
		slots[index] = {
			box = box,
			name = line("PlayerName", 18, -34, 28),
			note = line("Note", 14, -6, 36),
			face = PostKit.portrait(box, UDim2.new(0.5, -FACE / 2, 0, 9), FACE),
		}
	end

	return function(lockReason: LockCheck)
		local members = PartySlots.members()
		for index, slot in slots do
			local member = members[index]
			slot.box.BackgroundColor3 = if member then colors.card else colors.paperDark
			Relief.setSunken(slot.box, not member)
			-- With a face the texts move down.
			slot.face.Visible = if member then true else false
			slot.name.Position = UDim2.new(0, 4, 0.5, if member then 3 else -34)
			slot.note.Position = UDim2.new(0, 4, 0.5, if member then 20 else -6)
			slot.note.Size = UDim2.new(1, -8, 0, if member then 22 else 36)
			slot.name.TextSize = if member then 16 else 18
			if not member then
				slot.name.Text = "Vrij"
				slot.name.TextColor3 = colors.inkMuted
				slot.note.Text = "kom bij de boot"
				slot.note.TextColor3 = colors.inkMuted
				continue
			end
			local reason = lockReason(member)
			PostKit.setPortrait(slot.face, member)
			slot.name.Text = member.DisplayName
			slot.name.TextColor3 = colors.ink
			slot.note.Text = reason or (if index == 1 then "Leider" else "Gaat mee")
			slot.note.TextColor3 = if reason then colors.red else colors.inkMuted
		end
	end
end

return PartySlots
