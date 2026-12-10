--!strict
-- Teleports players to another place of this experience (Config/Places), with retries.
-- Players teleported in one call arrive in the same server. With `reserve` they get a reserved
-- server of their own (a match: no strangers join).
-- Teleporting only works in the published game: in Studio, or while a place id is still 0, the
-- player gets a message instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Places = require(ReplicatedStorage.Shared.Config.Places)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local TeleportUtil = {}

local function tell(players: { Player }, text: string)
	for _, player in players do
		Remotes.get("Toast"):FireClient(player, text, GameState.AnnouncementKinds.Bad)
	end
end

-- Starts the teleport in the background. Returns false (and tells the players why) when it
-- cannot start at all.
function TeleportUtil.teleport(
	players: { Player },
	placeId: number,
	teleportData: { [string]: any }?,
	reserve: boolean?
): boolean
	if placeId == 0 then
		tell(players, "Teleporteren kan nog niet: vul de place-ids in Config/Places in.")
		return false
	end
	if RunService:IsStudio() then
		tell(players, "Teleporteren werkt alleen in de gepubliceerde game.")
		return false
	end
	local options = Instance.new("TeleportOptions")
	if teleportData then
		options:SetTeleportData(teleportData)
	end
	task.spawn(function()
		local accessCode: string? = nil
		for attempt = 0, Places.teleportRetries do
			local stillHere = {}
			for _, player in players do
				if player.Parent == Players then
					table.insert(stillHere, player)
				end
			end
			if #stillHere == 0 then
				return
			end
			local ok, message = pcall(function()
				if reserve then
					-- A reserved server of their own (reserved once, so a retry goes to the same one).
					if not accessCode then
						accessCode = (TeleportService:ReserveServerAsync(placeId)) :: string
					end
					TeleportService:TeleportToPrivateServer(placeId, accessCode :: string, stillHere, nil, teleportData)
				else
					TeleportService:TeleportAsync(placeId, stillHere, options)
				end
			end)
			if ok then
				return
			end
			warn(`[TeleportUtil] attempt {attempt + 1} failed: {message}`)
			if attempt == Places.teleportRetries then
				tell(stillHere, "Teleporteren is mislukt. Probeer het opnieuw.")
			else
				task.wait(Places.teleportRetryDelay)
			end
		end
	end)
	return true
end

-- How many players the lobby sent along (teleport data field `party`), at least 1. Passes
-- through the client, so it is clamped to Config/Places.maxPartySize.
function TeleportUtil.partySize(teleportData: any): number
	local party = if typeof(teleportData) == "table" then teleportData.party else nil
	local size = if typeof(party) == "table" then #party else 1
	return math.clamp(size, 1, Places.maxPartySize)
end

return TeleportUtil
