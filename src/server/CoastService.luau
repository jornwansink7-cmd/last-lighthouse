--!strict
-- Which coast this server plays, taken from the teleport data the lobby sends along.
-- Also sends players back to the lobby when they ask for it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Coasts = require(ReplicatedStorage.Shared.Config.Coasts)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local Kinds = GameState.AnnouncementKinds

local RETURN_COOLDOWN = 3 -- seconds between two return requests by one player

local CoastService = {}

local current = if Coasts.list[Places.studioCoast] then Places.studioCoast else Coasts.default
local decided = false -- the first player with teleport data decides the coast
local lastReturn: { [Player]: number } = {}

function CoastService.getId(): string
	return current
end

function CoastService.get(): Coasts.CoastConfig
	return Coasts.list[current]
end

local function readCoast(player: Player)
	if decided then
		return
	end
	local joinData = player:GetJoinData()
	local data = joinData.TeleportData
	if typeof(data) == "table" then
		local coast = (data :: any).coast
		if typeof(coast) == "string" and Coasts.list[coast] then
			current = coast
			decided = true
			ReplicatedStorage:SetAttribute(Attr.Coast, current)
		end
	end
end

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function returnToLobby(player: Player)
	local now = os.clock()
	if now - (lastReturn[player] or 0) < RETURN_COOLDOWN then
		return
	end
	lastReturn[player] = now

	if RunService:IsStudio() then
		toast(player, "In Studio kun je niet teleporteren: test via Roblox (website of app)", Kinds.Bad)
		return
	elseif Places.lobbyPlaceId == 0 then
		toast(player, "lobbyPlaceId is nog 0: vul hem in bij Config/Places.luau", Kinds.Bad)
		return
	end
	toast(player, "Terug naar de lobby...", Kinds.Info)
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(Places.lobbyPlaceId, { player })
	end)
	if not ok then
		warn(`[CoastService] Teleport to lobby failed: {err}`)
		toast(player, "Teleporteren mislukt, probeer het opnieuw", Kinds.Bad)
	end
end

function CoastService:Init()
	ReplicatedStorage:SetAttribute(Attr.Coast, current)
	ReplicatedStorage:SetAttribute(Attr.RunOver, false)
	Players.PlayerAdded:Connect(readCoast)
	for _, player in Players:GetPlayers() do
		readCoast(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lastReturn[player] = nil
	end)
	Remotes.get("ReturnToLobby").OnServerEvent:Connect(returnToLobby)
end

return CoastService
