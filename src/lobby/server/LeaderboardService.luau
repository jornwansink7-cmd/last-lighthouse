--!strict
-- The kills ranking of the Trofeeënhal: every player's total kills (DataService TotalKills) go into
-- an OrderedDataStore (Lobby.leaderboardStoreName). Every Lobby.leaderboardRefresh seconds the lobby
-- writes the totals of the players here and reads the top Lobby.leaderboardSize, which it publishes
-- as the ReplicatedStorage attribute KillsLeaderboard (JSON list of { name, kills }).
-- Endless mode of Defense: one OrderedDataStore per location (Endless.storeName) with the most waves a
-- player has beaten there. Every Endless.rankingStep seconds one location is read, in turn (DataStore
-- limits); together they are the attribute EndlessRanking.
-- Without DataStore access (Studio without "API Services") the attribute stays "" and the board says
-- the ranking is not available.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Endless = require(ReplicatedStorage.Shared.Config.Endless)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local EndlessUtil = require(ReplicatedStorage.Shared.EndlessUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local DataService = require(script.Parent.Common.DataService)

local Attr = GameState.Attributes

type Entry = { name: string, kills: number }

local LeaderboardService = {}

local store: OrderedDataStore? = nil
local names: { [number]: string } = {}
local written: { [Player]: number } = {} -- the total last written for each player

local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	local result = if ok and typeof(name) == "string" then name else `Speler {userId}`
	names[userId] = result
	return result
end

local function save(player: Player)
	local ordered = store
	if not ordered or not DataService.isLoaded(player) then
		return
	end
	local kills = DataService.getTotalKills(player)
	if kills <= 0 or written[player] == kills then
		return
	end
	local ok, message = pcall(ordered.SetAsync, ordered, tostring(player.UserId), kills)
	if ok then
		written[player] = kills
	else
		warn(`[LeaderboardService] saving {player.Name} failed: {message}`)
	end
end

-- Endless mode

local endlessStores: { [string]: OrderedDataStore } = {}
local endlessRanking: EndlessUtil.Ranking = {}
local endlessWritten: { [Player]: EndlessUtil.Best } = {} -- the records last written for each player

local function saveEndless(player: Player)
	if not DataService.isLoaded(player) then
		return
	end
	local best = table.clone(DataService.getEndlessBest(player)) -- also after the player left while writing
	local done = endlessWritten[player] or {}
	endlessWritten[player] = done
	for locationId, wave in best do
		local ordered = endlessStores[locationId]
		if ordered and done[locationId] ~= wave then
			local ok, message = pcall(ordered.SetAsync, ordered, tostring(player.UserId), wave)
			if ok then
				done[locationId] = wave
			else
				warn(`[LeaderboardService] saving the endless record of {player.Name} failed: {message}`)
			end
		end
	end
end

local function readEndless(locationId: string)
	local ordered = endlessStores[locationId]
	if not ordered then
		return
	end
	local ok, pages = pcall(ordered.GetSortedAsync, ordered, false, Endless.rankingSize)
	if not ok then
		warn(`[LeaderboardService] reading the endless ranking failed: {pages}`)
		return
	end
	local entries: { EndlessUtil.Entry } = {}
	for _, item in (pages :: DataStorePages):GetCurrentPage() do
		local userId = tonumber(item.key)
		if userId then
			table.insert(entries, { name = nameOf(userId), wave = item.value })
		end
	end
	endlessRanking[locationId] = entries
	ReplicatedStorage:SetAttribute(Attr.EndlessRanking, EndlessUtil.encode(endlessRanking))
end

local function runEndless()
	while true do
		for _, location in DefenseLocations.list do
			for _, player in Players:GetPlayers() do
				saveEndless(player)
			end
			readEndless(location.id)
			-- The first round goes faster, so the board is not empty for long.
			task.wait(if endlessRanking[DefenseLocations.list[#DefenseLocations.list].id] then Endless.rankingStep else Endless.rankingStep / 2)
		end
	end
end

local function refresh()
	local ordered = store
	if not ordered then
		return
	end
	for _, player in Players:GetPlayers() do
		save(player)
	end
	local ok, pages = pcall(ordered.GetSortedAsync, ordered, false, Lobby.leaderboardSize)
	if not ok then
		warn(`[LeaderboardService] reading the ranking failed: {pages}`)
		return
	end
	local entries: { Entry } = {}
	for _, item in (pages :: DataStorePages):GetCurrentPage() do
		local userId = tonumber(item.key)
		if userId then
			table.insert(entries, { name = nameOf(userId), kills = item.value })
		end
	end
	ReplicatedStorage:SetAttribute(Attr.KillsLeaderboard, HttpService:JSONEncode(entries))
end

function LeaderboardService:Init()
	ReplicatedStorage:SetAttribute(Attr.KillsLeaderboard, "")
	ReplicatedStorage:SetAttribute(Attr.EndlessRanking, "")
	for _, location in DefenseLocations.list do
		local ok, ordered = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Endless.storeName .. location.id)
		if ok then
			endlessStores[location.id] = ordered
		end
	end
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Lobby.leaderboardStoreName)
	if ok then
		store = result
	else
		warn(`[LeaderboardService] no ranking: {result}`)
	end
end

function LeaderboardService:Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		save(player)
		written[player] = nil
		endlessWritten[player] = nil
	end)
	-- Someone back from a match: put their new total on the board soon.
	Players.PlayerAdded:Connect(function()
		task.delay(Lobby.leaderboardJoinDelay, refresh)
	end)
	task.spawn(runEndless)
	task.spawn(function()
		while true do
			refresh()
			task.wait(Lobby.leaderboardRefresh)
		end
	end)
end

return LeaderboardService
