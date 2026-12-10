--!strict
-- Parties in the lobby: whoever opens the location or story menu at a boat is the leader, and
-- everyone standing near that boat (Config/Places.partyRadius) sails along, up to maxPartySize.
--   * One leader per boat at a time; a player in someone's party cannot open a menu themselves.
--   * The party is refreshed every partyRefresh seconds and published as player attributes:
--     PartyMembers on the leader (user ids, leader first) and PartyLeader on the others.
--   * It ends when the leader closes the menu (remote CloseBoatMenu), walks away, leaves or sails.
-- LocationMenuService and StoryMenuService check every member and teleport them together.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.Common.DataService)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)

local PlayerAttr = GameState.PlayerAttributes
local Kinds = GameState.AnnouncementKinds

type Session = { boat: BasePart, members: { Player } }

local PartyService = {}

local sessions: { [Player]: Session } = {}

local function rootPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- The leader whose party this player is in (not counting their own party).
local function leaderOf(player: Player): Player?
	for leader, session in sessions do
		if leader ~= player and table.find(session.members, player) then
			return leader
		end
	end
	return nil
end

local function publish(leader: Player, session: Session?)
	local ids = {}
	local members: { Player } = if session then session.members else {}
	for _, member in members do
		table.insert(ids, tostring(member.UserId))
		if member ~= leader then
			member:SetAttribute(PlayerAttr.PartyLeader, leader.UserId)
		end
	end
	leader:SetAttribute(PlayerAttr.PartyMembers, table.concat(ids, ","))
end

-- Everyone near the boat (loaded, not a leader themselves), nearest first, leader always first.
local function collect(leader: Player, boat: BasePart): { Player }
	local nearby: { { player: Player, distance: number } } = {}
	for _, player in Players:GetPlayers() do
		local position = rootPosition(player)
		if player ~= leader and position and not sessions[player] and DataService.isLoaded(player) then
			local distance = (position - boat.Position).Magnitude
			local other = leaderOf(player)
			if distance <= Places.partyRadius and (other == nil or other == leader) then
				table.insert(nearby, { player = player, distance = distance })
			end
		end
	end
	table.sort(nearby, function(a, b)
		return a.distance < b.distance
	end)
	local members = { leader }
	for _, entry in nearby do
		if #members >= Places.maxPartySize then
			break
		end
		table.insert(members, entry.player)
	end
	return members
end

local function refresh(leader: Player, session: Session)
	local old = session.members
	session.members = collect(leader, session.boat)
	for _, member in old do
		if not table.find(session.members, member) and member.Parent == Players then
			member:SetAttribute(PlayerAttr.PartyLeader, 0)
		end
	end
	publish(leader, session)
end

function PartyService.close(leader: Player)
	local session = sessions[leader]
	if not session then
		return
	end
	sessions[leader] = nil
	for _, member in session.members do
		if member ~= leader and member.Parent == Players then
			member:SetAttribute(PlayerAttr.PartyLeader, 0)
		end
	end
	if leader.Parent == Players then
		publish(leader, nil)
	end
end

-- Makes this player the leader at this boat. Returns false (with a message) when someone else is
-- already choosing there, or this player is in another party.
function PartyService.open(leader: Player, boat: BasePart): boolean
	local other = leaderOf(leader)
	if other then
		Remotes.get("Toast"):FireClient(leader, `{other.DisplayName} kiest al waar jullie heen varen`, Kinds.Info)
		return false
	end
	for otherLeader, session in sessions do
		if otherLeader ~= leader and session.boat == boat then
			Remotes.get("Toast"):FireClient(leader, `{otherLeader.DisplayName} gebruikt deze boot al`, Kinds.Info)
			return false
		end
	end
	PartyService.close(leader)
	local session = { boat = boat, members = { leader } }
	sessions[leader] = session
	refresh(leader, session)
	return true
end

-- The party that sails with this leader (just the player when they have no open menu).
function PartyService.members(leader: Player): { Player }
	local session = sessions[leader]
	if not session then
		return { leader }
	end
	refresh(leader, session)
	return table.clone(session.members)
end

-- Sends the leader's party to a match in a reserved server of its own. `lockReason` checks one
-- member (nil = may play it); if anyone may not, nobody sails and everyone hears who and why.
-- Returns true when the teleport started.
function PartyService.sail(
	leader: Player,
	placeId: number,
	teleportData: { [string]: any },
	lockReason: (member: Player) -> string?,
	destination: string
): boolean
	local members = PartyService.members(leader)
	local problems = {}
	for _, member in members do
		local reason = if DataService.isLoaded(member) then lockReason(member) else "gegevens nog niet geladen"
		if reason then
			local who = if member == leader then "Jij" else member.DisplayName
			table.insert(problems, `{who}: {reason}`)
		end
	end
	if #problems > 0 then
		for _, member in members do
			Remotes.get("Toast"):FireClient(member, table.concat(problems, "  ·  "), Kinds.Bad)
		end
		return false
	end
	local ids = {}
	for _, member in members do
		table.insert(ids, member.UserId)
	end
	teleportData.party = ids
	if not TeleportUtil.teleport(members, placeId, teleportData, true) then
		return false
	end
	for _, member in members do
		Remotes.get("Toast"):FireClient(member, `Op weg naar {destination}...`, Kinds.Info)
	end
	PartyService.close(leader)
	return true
end

function PartyService:Init()
	Remotes.get("CloseBoatMenu").OnServerEvent:Connect(function(player: Player)
		PartyService.close(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		PartyService.close(player)
		for leader, session in sessions do
			local index = table.find(session.members, player)
			if index then
				table.remove(session.members, index)
				publish(leader, session)
			end
		end
	end)
end

function PartyService:Start()
	task.spawn(function()
		while true do
			task.wait(Places.partyRefresh)
			for leader, session in sessions do
				local position = rootPosition(leader)
				-- The client closes the menu too; this is the safety net.
				local tooFar = position == nil
					or (position - session.boat.Position).Magnitude > Places.partyRadius + Lobby.locationMenuCloseDistance
				if leader.Parent ~= Players or tooFar then
					PartyService.close(leader)
				else
					refresh(leader, session)
				end
			end
		end
	end)
end

return PartyService
