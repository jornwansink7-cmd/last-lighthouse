--!strict
-- Names of the attributes the server sets (on ReplicatedStorage, enemies and players).
-- Only the server writes them; clients read them to show the HUD.

local GameState = {
	-- On ReplicatedStorage
	Attributes = {
		PlaceKind = "PlaceKind", -- one of GameState.PlaceKinds, set by the place's server script at startup
		-- Written by LighthouseService (Defense)
		LightEnabled = "LightEnabled", -- true when someone in the group owns the Lighthouse upgrade
		LightOn = "LightOn", -- the beam is shining right now
		BeamYaw = "BeamYaw", -- degrees; 0 points towards +Z (the sea)
		BeamRange = "BeamRange", -- studs, including upgrade bonuses
		BeamAngle = "BeamAngle", -- degrees, including upgrade bonuses
		LightKeeper = "LightKeeper", -- UserId of the Light Keeper, 0 when nobody
		-- Written by DefenseMatchService (Defense)
		LighthouseHealth = "LighthouseHealth",
		LighthouseMaxHealth = "LighthouseMaxHealth",
	},
	-- On enemy models
	EnemyAttributes = {
		InLight = "InLight", -- true while the enemy stands in the beam
		BaseWalkSpeed = "BaseWalkSpeed", -- walk speed before the light or a weapon slows it
		Slowed = "Slowed", -- true while a weapon (Vuurtorenstraal) slows the enemy
		Burning = "Burning", -- true while the enemy burns (Signaalwerper)
		Role = "Role", -- role id (Config/Enemies.roles), set by EnemyService
	},
	-- On players
	PlayerAttributes = {
		DataLoaded = "DataLoaded", -- true once the player's saved data is loaded
		Coins = "Coins",
		UpgradesBought = "UpgradesBought", -- how many lobby upgrades are bought (they go in order)
		OwnedWeapons = "OwnedWeapons", -- comma-separated weapon ids
		Loadout = "Loadout", -- comma-separated weapon ids taken into a match (slot 1, slot 2)
		LoadoutSlots = "LoadoutSlots", -- how many loadout slots the player has (1, or 2 after Arsenal)
		ActiveSlot = "ActiveSlot", -- match: loadout slot of the weapon in the player's hands
		StoryStageCleared = "StoryStageCleared", -- highest story stage cleared (0 = none)
		IsLightKeeper = "IsLightKeeper",
		WeaponId = "WeaponId", -- the weapon in the player's hands
		FireRate = "FireRate", -- the weapon's fire rate including attachments (for the client cooldown)
	},
	PlaceKinds = {
		Lobby = "Lobby",
		Defense = "Defense",
		Story = "Story",
	},
	AnnouncementKinds = {
		Info = "Info",
		Good = "Good",
		Bad = "Bad",
	},
}

return GameState
