--!strict
-- Single place where every RemoteEvent is declared.
-- The server creates them at startup; clients wait for them.
-- Never create RemoteEvents anywhere else: add the name to EVENT_NAMES instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "RemoteEvents"
local CLIENT_WAIT_SECONDS = 10

local EVENT_NAMES: { string } = {
	"ClientReady", -- client -> server: client scripts have loaded (Phase 0 smoke test)
	"NightLost", -- server -> all clients: the door has fallen
	"Fire", -- client -> server: (direction: Vector3) the player wants to shoot
	"Reload", -- client -> server: the player wants to reload
	"HitConfirmed", -- server -> shooter: (killed: boolean) a shot hit an enemy
	"ShotFired", -- server -> all clients: (shooter: Player?, origin: Vector3, hitPositions: { Vector3 }) for tracers; shooter is nil for turrets
	"SkipDay", -- client -> server: start the night now (only accepted during the day)
	"Announcement", -- server -> all clients: (text: string, kind: string) big on-screen message
	"AimLight", -- client -> server: (target: Vector3) where the Light Keeper aims the beam
	"ToggleLight", -- client -> server: Light Keeper switches the light on/off
	"ReleaseLight", -- client -> server: Light Keeper stops steering the beam
	"BuyUpgrade", -- client -> server: (upgradeId: string) buy the next level
	"UpgradeFeedback", -- server -> buyer: (success: boolean, message: string)
	"Toast", -- server -> one client: (text: string, kind: string) small message, e.g. a pickup
	"Smelt", -- client -> server: (pieces: number) smelt driftwood at the Wrakkenwerf
	"SmeltResult", -- server -> smelter: (success: boolean, itemOrMessage: Item | string)
	"RequestInventory", -- client -> server: please send my inventory
	"InventoryUpdate", -- server -> owner: ({ items: { Item }, modSlots: { string } })
	"EquipItem", -- client -> server: (itemId: string)
	"UnequipItem", -- client -> server: (itemId: string)
	"ScrapItem", -- client -> server: (itemId: string) turn an item back into driftwood
	"RerollItem", -- client -> server: (itemId: string) spend a pearl to reroll type and grade
	"SetDifficulty", -- client -> server: (difficultyId: string) only on day 1
	"ReturnToLobby", -- client -> server: teleport me back to the lobby
	"BuyWeapon", -- client -> server: (weaponId: string) buy at the weapon rack (day only)
	"EquipWeapon", -- client -> server: (weaponId: string) switch to an owned weapon
}

local function getFolder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		return folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local folder = getFolder()

if RunService:IsServer() then
	for _, name in EVENT_NAMES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
end

local Remotes = {}

-- Returns the RemoteEvent with this name. Errors on unknown names so typos fail loudly.
function Remotes.get(name: string): RemoteEvent
	assert(table.find(EVENT_NAMES, name), `Unknown remote "{name}": add it to EVENT_NAMES in Remotes.luau`)
	local remote = if RunService:IsServer()
		then folder:FindFirstChild(name)
		else folder:WaitForChild(name, CLIENT_WAIT_SECONDS)
	assert(remote and remote:IsA("RemoteEvent"), `Remote "{name}" did not replicate`)
	return remote
end

return Remotes
