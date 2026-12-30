--!strict
-- Single place where every RemoteEvent is declared.
-- The server creates them at startup; clients wait for them.
-- Never create RemoteEvents anywhere else: add the name to EVENT_NAMES instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "RemoteEvents"
local CLIENT_WAIT_SECONDS = 10

local EVENT_NAMES: { string } = {
	"ClientReady", -- client -> server: client scripts have loaded
	"Announcement", -- server -> clients: (text: string, kind: string) big on-screen message
	"Toast", -- server -> one client: (text: string, kind: string) small message, e.g. a reward
	-- Shooting (match places)
	"Fire", -- client -> server: (direction: Vector3, aiming: boolean, from: Vector3) the player wants to shoot
	"Reload", -- client -> server: the player wants to reload
	"HitConfirmed", -- server -> shooter: (killed: boolean) a shot hit an enemy
	"DamageNumber", -- server -> shooter: (position: Vector3, damage: number, weakPoint: boolean, shieldHitsLeft: number?, critical: boolean?) show a floating damage number (0 = blocked by a shield)
	"BossAlert", -- server -> all clients: (text: string) a boss announces its next attack (big text in the middle)
	"ShotFired", -- server -> all clients: (shooter: Player?, origin: Vector3, hitPositions: { Vector3 }, weaponId: string) for tracers
	"Trigger", -- client -> server: (held: boolean) trigger pressed or released (Minigun spin-up)
	"SwitchWeapon", -- client -> server: (slot: number) switch to the weapon in this loadout slot
	-- Smithy (lobby)
	"OpenSmithy", -- server -> one client: open the chest menu
	"BuyChest", -- client -> server: buy the chest of the highest cleared story stage
	"OpenChest", -- client -> server: (stage: number, difficultyId: string) open one of your chests of this stage
	"ChestOpened", -- server -> one client: (reward: { stage, weaponId, tier, result, previousTier?, refund }) play the animation
	"SetLoadout", -- client -> server: (slot: number, weaponId: string) take a weapon into a match
	-- Upgrades (lobby)
	"BuyUpgrade", -- client -> server: (index: number) restore the next upgrade, at the ghost fisherman
	-- Workbench (lobby)
	"OpenWorkbench", -- server -> one client: open the workbench menu
	"EquipAttachment", -- client -> server: (weaponId: string, attachmentId: string) put an inventory attachment on a weapon
	"UnequipAttachment", -- client -> server: (weaponId: string, slotId: string) take an attachment off, back to the inventory
	"ScrapAttachment", -- client -> server: (attachmentId: string) dismantle an inventory attachment for coins
	-- Crow trader (lobby, Kraaienmarkt)
	"OpenCrowMarket", -- server -> one client: open the reroll menu at the crow
	"RerollAttachment", -- client -> server: (attachmentId: string, mode: "Tier" | "Rarity" | "Both") roll it again for Schroot
	"RerollResult", -- server -> one client: (old: Attachment, new: Attachment, mode: string) show the outcome
	-- Wizard (lobby, tower on the cliff)
	"OpenWizard", -- server -> one client: open the enchant menu at the wizard
	"EnchantAttachment", -- client -> server: (attachmentId: string) a random enchantment in an empty place, for Schroot
	"RemoveEnchant", -- client -> server: (attachmentId: string, index: number) empty that place, for Schroot
	"EnchantResult", -- server -> one client: (attachment: Attachment, enchant: Enchant?, removed: boolean) show the outcome
	-- Notice board with assignments (lobby)
	"OpenFinds", -- server -> one client: open the menu of the finds corner
	"OpenQuests", -- server -> one client: open the assignments menu at the board
	"ClaimQuest", -- client -> server: (index: number) fetch the Schroot of a finished assignment
	"SwapQuest", -- client -> server: (index: number) another assignment in this place (once a day)
	-- Titles
	"SetTitle", -- client -> server: (titleId: string) wear this title ("" = none)
	"TitleEarned", -- server -> one client: (text: string) a new title, with a sound
	-- Robux shop
	"BuyShopItem", -- client -> server: (itemId: string) buy it (Config/Shop), or use the one that was saved
	"SetSkin", -- client -> server: (weaponId: string or "All", skinId: string or "") put a skin on a weapon
	"SetBeamColor", -- client -> server: (colorId: string or "") the light beam in Defense
	"SetPet", -- client -> server: (petId: string or "") the pet that walks along (Config/Pets)
	"DeclineStandUp", -- client -> server: Story, this player stays down
	-- Lucky wheel (lobby)
	"OpenWheel", -- server -> one client: open the menu at the wheel
	"SpinWheel", -- client -> server: use today's free spin or an extra one
	"WheelResult", -- server -> one client: (result: WheelUtil.Result) let the wheel stop at this prize (already given)
	-- Guide for new players
	"GuideEvent", -- client -> server: (flag: string) remember this (Config/Guide.flags)
	-- Light beam (Defense)
	"AimLight", -- client -> server: (target: Vector3) where the Light Keeper aims the beam
	"ToggleLight", -- client -> server: Light Keeper switches the light on/off
	"ReleaseLight", -- client -> server: Light Keeper stops steering the beam
	-- Defense match
	"StopEndless", -- client -> server: this player wants to stop the endless match (during a pause)
	"RestartMatch", -- client -> server: play again after winning or losing ("Next": Defense, the next level)
	"ReturnToLobby", -- client -> server: teleport back to the island
	-- Location menu (lobby)
	"OpenLocationMenu", -- server -> one client: open the location menu at the harbour
	"StartDefense", -- client -> server: (locationId: string, difficultyId: string, level: number) sail to a Defense location
	-- Potion hut (lobby)
	"OpenPotions", -- server -> one client: open the menu of the frog
	"BuyPotion", -- client -> server: (kind: string, size: string, replace: boolean) buy a bottle; `replace` = throw away another kind
	"PotionBought", -- server -> one client: (kind: string) it worked
	-- Story menu (lobby)
	"OpenStoryMenu", -- server -> one client: open the story stage menu at the old rowboat
	"StartStory", -- client -> server: (stage: number, difficultyId: string) sail to a story stage
	-- Story match
	"StoryText", -- server -> all clients: (text: string) a story or tutorial line in the middle of the screen
	"SearchStart", -- server -> one client: (data: { token, kind, ... }) open a search minigame (lock, code, fish, radio)
	"SearchAnswer", -- client -> server: (what: string, a: any, b: any) "result" (token, success), "mark" (step id, mark name), "drop"
	-- Schrootexpeditie
	"OpenExpeditionMenu", -- server -> one client: open the expedition menu at the sailboat (lobby)
	"StartExpedition", -- client -> server: (areaId: string) sail to an expedition area
	"CloseBoatMenu", -- client -> server: the party leader closed the location or story menu (ends the party)
	"TeleportScreen", -- server -> one client: (destination: string) show the travel screen ("" = the teleport failed, hide it)
	-- Sound
	"WorldSound", -- server -> all clients: (name: string, position: Vector3, pitch: number?) a sound in the world (Config/Sounds.effects)
	"IntroDone", -- client -> server: the opening film is over or skipped (lobby)
	"SetAutoFire", -- client -> server: (on: boolean) whether the weapon fires by itself on a touch screen
	"SetGraphics", -- client -> server: (device: string, mode: string) how much the game draws on this kind of device (Config/Graphics)
	"SetVolume", -- client -> server: (group: string, volume: number) save a volume slider (0..1)
	-- Studio only
	"DevSpawnEnemy", -- client -> server: (roleId: string) spawn a test enemy; "Mix" spawns a group, "Clear" removes all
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
