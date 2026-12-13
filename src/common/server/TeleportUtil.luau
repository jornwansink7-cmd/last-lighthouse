--!strict
-- Teleports players to another place of this experience (Config/Places), with retries.
-- Players teleported in one call arrive in the same server. With `reserve` they get a reserved
-- server of their own (a match: no strangers join).
-- A teleport can fail in two ways: the call itself errors, or Roblox refuses a player afterwards
-- (TeleportInitFailed). Both are tried again; when it keeps failing the player gets a message.
-- Meanwhile the players see a dark screen with the destination (remote TeleportScreen, shown by
-- common/client/TeleportScreenController).
-- Teleporting only works in the published game: in Studio, or while a place id is still 0, the
-- player gets a message instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Places = require(ReplicatedStorage.Shared.Config.Places)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

-- One call of TeleportUtil.teleport; shared by everyone who travels together.
type Trip = { placeId: number, options: TeleportOptions, reserved: boolean }
type Traveller = { trip: Trip, failures: number }

local TeleportUtil = {}

local travellers: { [Player]: Traveller } = {}

local function tell(players: { Player }, text: string)
	for _, player in players do
		Remotes.get("Toast"):FireClient(player, text, GameState.AnnouncementKinds.Bad)
	end
end

local function showScreen(player: Player, destination: string)
	Remotes.get("TeleportScreen"):FireClient(player, destination)
end

-- Ends the trip of a player who is still here: the screen goes away and they can try again.
local function giveUp(player: Player, trip: Trip)
	local traveller = travellers[player]
	if not traveller or traveller.trip ~= trip then
		return
	end
	travellers[player] = nil
	if player.Parent == Players then
		showScreen(player, "")
		tell({ player }, "Teleporteren is mislukt. Probeer het opnieuw.")
	end
end

-- The players of this trip who are still in the server.
local function waiting(players: { Player }, trip: Trip): { Player }
	local here = {}
	for _, player in players do
		local traveller = travellers[player]
		if player.Parent == Players and traveller and traveller.trip == trip then
			table.insert(here, player)
		end
	end
	return here
end

local function start(players: { Player }, trip: Trip)
	for attempt = 0, Places.teleportRetries do
		local here = waiting(players, trip)
		if #here == 0 then
			return
		end
		local ok, message = pcall(function()
			local options = trip.options :: any -- these two properties are missing from the type definitions
			options.ShouldReserveServer = trip.reserved
			local result = TeleportService:TeleportAsync(trip.placeId, here, trip.options)
			if trip.reserved then
				-- A player who is refused afterwards tries again with this code: the same server.
				options.ShouldReserveServer = false
				options.ReservedServerAccessCode = result.ReservedServerAccessCode
			end
		end)
		if ok then
			return
		end
		warn(`[TeleportUtil] attempt {attempt + 1} failed: {message}`)
		if attempt < Places.teleportRetries then
			task.wait(Places.teleportRetryDelay)
		end
	end
	for _, player in players do
		giveUp(player, trip)
	end
end

-- Starts the teleport in the background. `destination` is shown on the loading screen, there and
-- here. Returns false (and tells the players why) when it cannot start at all.
function TeleportUtil.teleport(
	players: { Player },
	placeId: number,
	destination: string,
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
	local data: { [string]: any } = if teleportData then table.clone(teleportData) else {}
	data.destination = destination
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData(data)

	local trip: Trip = { placeId = placeId, options = options, reserved = reserve == true }
	for _, player in players do
		travellers[player] = { trip = trip, failures = 0 }
		showScreen(player, destination)
	end
	task.spawn(start, players, trip)
	-- Nothing heard from Roblox at all: do not leave anyone behind a dark screen.
	task.delay(Places.teleportTimeout, function()
		for _, player in waiting(players, trip) do
			giveUp(player, trip)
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

TeleportService.TeleportInitFailed:Connect(function(
	player: Player,
	result: Enum.TeleportResult,
	message: string,
	_placeId: number,
	options: Instance
)
	local traveller = travellers[player]
	if not traveller or result == Enum.TeleportResult.IsTeleporting then
		return -- not ours, or already on the way
	end
	traveller.failures += 1
	local trip = traveller.trip
	warn(`[TeleportUtil] {player.Name} was refused ({result.Name}): {message}`)
	if traveller.failures > Places.teleportRetries then
		giveUp(player, trip)
		return
	end
	task.wait(Places.teleportRetryDelay)
	if #waiting({ player }, trip) == 0 then
		return
	end
	-- A match: the same reserved server. The lobby: the options Roblox gives back lead to the
	-- server the others went to.
	local again = if trip.reserved or not options:IsA("TeleportOptions") then trip.options else options
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(trip.placeId, { player }, again)
	end)
	if not ok then
		warn(`[TeleportUtil] retry failed: {err}`)
		giveUp(player, trip)
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	travellers[player] = nil
end)

return TeleportUtil
