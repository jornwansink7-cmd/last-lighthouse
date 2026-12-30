--!strict
-- Playing on a console: no chat window over the game (Roblox asks for that).

local TextChatService = game:GetService("TextChatService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Controls = require(ReplicatedStorage.Shared.Controls)

local ConsoleController = {}

function ConsoleController:Start()
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if window and Controls.isTv() then
		window.Enabled = false
	end
end

return ConsoleController
