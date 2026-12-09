--!strict
-- Lobby piers: players who stand on a pier form a group (max Places.maxGroupSize).
-- When the first player steps on, a countdown starts; at zero the whole group is
-- teleported together to a fresh reserved server of the coast place.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Coasts = require(ReplicatedStorage.Shared.Config.Coasts)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local GameState = require(ReplicatedStorage.Shared.GameState)

local PlayerAttr = GameState.PlayerAttributes
local PierAttr = GameState.PierAttributes

local POLL_INTERVAL = 0.25
local STATUS_TIME = 4 -- seconds a status message (e.g. teleport failed) stays on the pier
local LAUNCH_GRACE = 15 -- seconds a launched group stays locked while the teleport runs

type Group = {
	coastId: string,
	pier: Model,
	zone: BasePart,
	signLabel: TextLabel,
	members: { Player },
	endsAt: number, -- server time, 0 when no countdown
	launching: boolean,
	status: string,
}

local LobbyService = {}

local groups: { Group } = {}

-- Returns why teleporting can't work here, or nil when it can.
local function teleportBlocker(): string?
	if RunService:IsStudio() then
		return "In Studio kun je niet teleporteren: test via Roblox (website of app)"
	elseif Places.coastPlaceId == 0 then
		return "coastPlaceId is nog 0: vul hem in bij Config/Places.luau"
	end
	return nil
end

local function isInside(zone: BasePart, position: Vector3): boolean
	local localPos = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

local function getRootPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function buildSign(sign: BasePart): TextLabel
	local surface = Instance.new("SurfaceGui")
	surface.Name = "SignGui"
	surface.Face = Enum.NormalId.Front -- faces the spawn (-Z)
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.Parent = sign

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Theme.colors.panel
	label.FontFace = Theme.fonts.title
	label.TextColor3 = Theme.colors.text
	label.TextScaled = true
	label.Parent = surface
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.PaddingTop = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 12)
	padding.Parent = label
	UiKit.skin(surface)
	return label
end

local function refreshGroup(group: Group)
	local coast = Coasts.list[group.coastId]
	local count = #group.members
	local line: string
	if group.status ~= "" then
		line = group.status
	elseif group.launching then
		line = "Vertrekt nu!"
	elseif group.endsAt > 0 then
		local left = math.max(0, math.ceil(group.endsAt - workspace:GetServerTimeNow()))
		line = `Groep {count}/{Places.maxGroupSize}  ·  vertrek over {left}s`
	else
		line = `Stap op de steiger (max {Places.maxGroupSize})`
	end
	local text = `{coast.displayName}\n{coast.description}\n{line}`
	if group.signLabel.Text ~= text then
		group.signLabel.Text = text
	end
	group.pier:SetAttribute(PierAttr.Members, count)
	group.pier:SetAttribute(PierAttr.EndsAt, group.endsAt)
	group.pier:SetAttribute(PierAttr.Status, group.status)
end

local function showStatus(group: Group, text: string)
	group.status = text
	refreshGroup(group)
	task.delay(STATUS_TIME, function()
		if group.status == text then
			group.status = ""
		end
	end)
end

local function launch(group: Group)
	group.launching = true
	refreshGroup(group)
	local members = table.clone(group.members)

	local blocker = teleportBlocker()
	if blocker then
		showStatus(group, blocker)
	else
		local ok, err = pcall(function()
			local options = Instance.new("TeleportOptions")
			-- A private server just for this group. (Cast: the bundled type definitions miss this property.)
			local untypedOptions: any = options
			untypedOptions.ShouldReserveServer = true
			options:SetTeleportData({ coast = group.coastId })
			TeleportService:TeleportAsync(Places.coastPlaceId, members, options)
		end)
		if ok then
			-- Keep the group locked while the players load into the new server.
			task.wait(LAUNCH_GRACE)
		else
			warn(`[LobbyService] Teleport failed: {err}`)
			showStatus(group, "Teleporteren mislukt, probeer het opnieuw")
		end
	end

	group.launching = false
	group.endsAt = 0
	group.members = {}
end

-- Re-checks who stands on which pier and runs the countdowns.
local function update()
	local now = workspace:GetServerTimeNow()
	local taken: { [Player]: string } = {}

	for _, group in groups do
		if group.launching then
			for _, player in group.members do
				taken[player] = group.coastId
			end
			continue
		end

		-- Keep members that are still on the pier (in join order), then add newcomers.
		local members: { Player } = {}
		for _, player in group.members do
			local position = player.Parent and getRootPosition(player)
			if position and isInside(group.zone, position) then
				table.insert(members, player)
			end
		end
		for _, player in Players:GetPlayers() do
			if #members >= Places.maxGroupSize then
				break
			end
			if not table.find(members, player) and not taken[player] then
				local position = getRootPosition(player)
				if position and isInside(group.zone, position) then
					table.insert(members, player)
				end
			end
		end
		group.members = members
		for _, player in members do
			taken[player] = group.coastId
		end

		if #members == 0 then
			group.endsAt = 0
		elseif group.endsAt == 0 then
			group.endsAt = now + Places.countdown
		end

		if group.endsAt > 0 and now >= group.endsAt then
			task.spawn(launch, group)
		end
		refreshGroup(group)
	end

	for _, player in Players:GetPlayers() do
		local coastId = taken[player] or ""
		if player:GetAttribute(PlayerAttr.LobbyCoast) ~= coastId then
			player:SetAttribute(PlayerAttr.LobbyCoast, coastId)
		end
	end
end

function LobbyService:Init()
	local piers = workspace:WaitForChild("Lobby"):WaitForChild("Piers")
	for _, coastId in Coasts.order do
		local pier = piers:FindFirstChild(`Pier_{coastId}`)
		if not (pier and pier:IsA("Model")) then
			warn(`[LobbyService] No pier for coast {coastId}`)
			continue
		end
		local zone = pier:FindFirstChild("Zone")
		local sign = pier:FindFirstChild("Sign")
		if not (zone and zone:IsA("BasePart") and sign and sign:IsA("BasePart")) then
			warn(`[LobbyService] Pier_{coastId} needs a Zone and a Sign part`)
			continue
		end
		local group: Group = {
			coastId = coastId,
			pier = pier,
			zone = zone,
			signLabel = buildSign(sign),
			members = {},
			endsAt = 0,
			launching = false,
			status = "",
		}
		table.insert(groups, group)
		refreshGroup(group)
	end
end

function LobbyService:Start()
	while true do
		update()
		task.wait(POLL_INTERVAL)
	end
end

return LobbyService
