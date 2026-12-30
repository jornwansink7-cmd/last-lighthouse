--!strict
-- The names on the support board at the harbour: everybody who bought a thank-you (Config/Shop items
-- with `support`). Their total is kept in an OrderedDataStore (Shop.support.storeName) only to put the
-- names in order; the clients get the names alone, as the ReplicatedStorage attribute Supporters.
-- Without DataStore access (Studio) the board shows the supporters who are here now.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local DataService = require(script.Parent.Common.DataService)

local config = Shop.support

type Entry = { userId: number, total: number }

local SupportBoardService = {}

local store: OrderedDataStore? = nil
local names: { [number]: string } = {}
local written: { [number]: number } = {} -- user id -> the total that is in the store
local ranking: { Entry } = {} -- as last read

local function nameOf(userId: number): string?
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if ok and typeof(name) == "string" then
			names[userId] = name
		end
	end
	return names[userId]
end

-- The ranking with the players who are here now, so your name is there right after buying.
local function publish()
	local totals: { [number]: number } = {}
	for _, entry in ranking do
		totals[entry.userId] = entry.total
	end
	for _, player in Players:GetPlayers() do
		names[player.UserId] = player.Name
		local total = DataService.getSupport(player)
		if total > 0 then
			totals[player.UserId] = total
		end
	end
	local entries: { Entry } = {}
	for userId, total in totals do
		table.insert(entries, { userId = userId, total = total })
	end
	table.sort(entries, function(a: Entry, b: Entry): boolean
		return if a.total ~= b.total then a.total > b.total else a.userId < b.userId
	end)
	local list: { string } = {}
	for index = 1, math.min(#entries, config.size) do
		local name = nameOf(entries[index].userId)
		if name then
			table.insert(list, name)
		end
	end
	ReplicatedStorage:SetAttribute(GameState.Attributes.Supporters, HttpService:JSONEncode(list))
end

local function save(player: Player)
	local ordered = store
	local total = DataService.getSupport(player)
	if ordered and total > 0 and written[player.UserId] ~= total then
		written[player.UserId] = total
		local ok, message = pcall(ordered.SetAsync, ordered, tostring(player.UserId), total)
		if not ok then
			written[player.UserId] = nil
			warn(`[SupportBoardService] saving a supporter failed: {message}`)
		end
	end
end

local function read()
	local ordered = store
	if not ordered then
		return
	end
	local ok, pages = pcall(ordered.GetSortedAsync, ordered, false, config.size)
	if not ok then
		warn(`[SupportBoardService] reading the supporters failed: {pages}`)
		return
	end
	local entries: { Entry } = {}
	for _, item in (pages :: DataStorePages):GetCurrentPage() do
		local userId = tonumber(item.key)
		if userId then
			table.insert(entries, { userId = userId, total = item.value })
		end
	end
	ranking = entries
end

function SupportBoardService:Init()
	ReplicatedStorage:SetAttribute(GameState.Attributes.Supporters, "[]")
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, config.storeName)
	if ok then
		store = result
	end
end

function SupportBoardService:Start()
	local known: { [Player]: number } = {}
	DataService.Changed.Event:Connect(function(player: Player)
		local total = DataService.getSupport(player)
		if total > (known[player] or 0) and player.Parent == Players then
			known[player] = total
			task.spawn(publish)
			task.spawn(save, player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		known[player] = nil
	end)
	while true do
		read()
		publish()
		task.wait(config.refresh)
	end
end

return SupportBoardService
