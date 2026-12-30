--!strict
-- The order of the attachments in the workbench, at the crow and at the wizard: one button that goes
-- through the ways to sort. The choice counts for all three menus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)

local MODES: { { id: AttachmentUtil.SortMode, text: string } } = {
	{ id = "Best", text = "Beste eerst" },
	{ id = "Slot", text = "Per soort" },
	{ id = "Tier", text = "Op tier" },
}

local AttachmentSort = {}

local current = 1
local buttons: { TextButton } = {}

-- Sorts the list itself.
function AttachmentSort.apply(list: { AttachmentUtil.Attachment }): { AttachmentUtil.Attachment }
	return AttachmentUtil.sort(list, MODES[current].id)
end

function AttachmentSort.button(parent: Instance, position: UDim2, size: UDim2, refresh: () -> ()): TextButton
	local button = PostKit.button(parent, "Sort", MODES[current].text, position, size)
	button.TextSize = 15
	table.insert(buttons, button)
	button.Activated:Connect(function()
		current = current % #MODES + 1
		for _, other in buttons do
			other.Text = MODES[current].text
		end
		refresh()
	end)
	return button
end

return AttachmentSort
