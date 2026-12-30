--!strict
-- Story: asks a fallen player whether they want to stand up again (story/server/StandUpService decides).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local OfferPanel = require(script.Parent.Common.OfferPanel)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes

local TICK = 0.2 -- seconds between updates of the clock

local StandUpController = {}

function StandUpController:Start()
	local player = Players.LocalPlayer
	local panel = OfferPanel.create(
		"StandUp",
		"Je bent gevallen",
		"Je kunt een keer weer opstaan op de plek waar je viel, met al je HP. Dit kan een keer per potje.",
		"Sta op",
		function()
			Remotes.get("DeclineStandUp"):FireServer()
		end,
		true
	)
	local shown = false
	while true do
		local offered = player:GetAttribute(PlayerAttr.StandUpOffer) == true
		if offered then
			local endsAt = ReplicatedStorage:GetAttribute(Attr.StandUpEndsAt)
			panel.setNote(
				if typeof(endsAt) == "number" and endsAt > 0
					then `Iedereen is gevallen. De stage stopt over {math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))} s.`
					else "Je medespelers gaan door."
			)
		end
		if offered ~= shown then
			shown = offered
			if offered then
				panel.open()
			else
				panel.close()
			end
		end
		task.wait(TICK)
	end
end

return StandUpController
