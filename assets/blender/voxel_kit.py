# Shared voxel tools for the enemy models (Last Lighthouse): one colour palette, voxel shapes and
# greedy meshing. Used by build_enemies.py. A "voxel dict" maps (i, j, k) -> colour index.
# Characters face -Y, feet on Z=0, their left side is +X. 1 Blender unit = 1 Roblox stud.
import math
import random

import bpy

PALETTE = [
    ("WATER_LIGHT", "#2FC6C2"), ("WATER_MID", "#1C93A6"), ("WATER_DARK", "#155E8E"), ("WATER_DEEP", "#0F305E"),
    ("FOAM", "#E6F7F4"), ("NAVY", "#273F73"), ("STRIPE", "#C5D0D4"), ("LEATHER", "#5C3B21"),
    ("WEED", "#2E7D3B"), ("BARNACLE", "#8F9893"), ("EYE", "#FFE23D"), ("DRIP", "#7BE6F2"),
    ("ICE_LIGHT", "#A5E3F0"), ("ICE_MID", "#6FBEDC"), ("ICE_DARK", "#3E86B5"), ("RED", "#C8433F"),
    ("SLIME_LIGHT", "#B4E04A"), ("SLIME_MID", "#7DBB35"), ("SLIME_DARK", "#45802B"), ("SLIME_DEEP", "#264F26"),
    ("RAY_LIGHT", "#8A7BD8"), ("RAY_MID", "#5A4FB0"), ("RAY_DARK", "#352F7A"), ("BELLY", "#D9D3F2"),
    ("CRAB_LIGHT", "#E0703A"), ("CRAB_MID", "#B54A2C"), ("CRAB_DARK", "#74291F"), ("IRON", "#4A5058"),
    ("IRON_DARK", "#2B2F36"), ("RUST", "#9A5430"), ("WOOD_LIGHT", "#A9793F"), ("WOOD_MID", "#7C5428"),
    ("WOOD_DARK", "#4E3319"), ("GREEN_GLOW", "#6EE678"), ("ORANGE_GLOW", "#FF8C28"), ("WEED_LIGHT", "#57A84A"),
    ("WEED_DARK", "#1B5230"), ("BONE", "#E9DFC0"), ("ROPE", "#C9A866"), ("MOUTH", "#151A2A"),
    ("PINK", "#D98BA8"), ("BRASS", "#D8A93A"),
    # block 3a: Neon, Volcano, Moon (only add colours at the end: imported meshes point at these cells)
    ("STEEL_LIGHT", "#9AA6B8"), ("STEEL_MID", "#66728A"), ("STEEL_DARK", "#3A4258"), ("STEEL_DEEP", "#20263A"),
    ("NEON_CYAN", "#27F0FF"), ("NEON_PINK", "#FF2BD6"), ("NEON_SHIRT", "#7A2FB0"),
    ("ZOMBIE_LIGHT", "#8FB573"), ("ZOMBIE_MID", "#648A55"), ("ZOMBIE_DARK", "#3E5B3C"),
    ("ROCK_LIGHT", "#6A5552"), ("ROCK_MID", "#453536"), ("ROCK_DARK", "#271C1F"), ("LAVA_GLOW", "#FF6A1E"),
    ("EMBER", "#C23A1C"), ("EMBER_CLOTH", "#5A2420"), ("ORANGE", "#F07A2A"),
    ("SUIT_LIGHT", "#E8ECF2"), ("SUIT_MID", "#B8C0CE"), ("SUIT_DARK", "#7C8698"),
    ("MOON_LIGHT", "#C9C6D6"), ("MOON_MID", "#9793AB"), ("MOON_DARK", "#625E78"),
    ("ALIEN_LIGHT", "#9BE36B"), ("ALIEN_MID", "#5BAA48"), ("ALIEN_DARK", "#2F6B3A"), ("ALIEN_GLOW", "#78FF78"),
    ("VISOR", "#E0982A"), ("VISOR_LIGHT", "#FFD77A"),
    ("POLICE", "#2456C8"), ("OBSIDIAN_LIGHT", "#5A4A78"), ("OBSIDIAN_MID", "#33284A"), ("OBSIDIAN_DARK", "#191226"),
    ("XENO_LIGHT", "#C79BE8"), ("XENO_MID", "#8656B4"), ("XENO_DARK", "#4C2C72"),
    # block 3b: Polar, Underwater, Desert
    ("SNOW_LIGHT", "#F4F9FF"), ("SNOW_MID", "#D3E2F0"), ("SNOW_DARK", "#9FB6D0"),
    ("WOLF_LIGHT", "#C4CEDA"), ("WOLF_MID", "#8494A8"), ("WOLF_DARK", "#4C5B70"),
    ("FROST_LIGHT", "#A9D3E2"), ("FROST_MID", "#6B9DB8"), ("FROST_DARK", "#3F6A8A"),
    ("PARKA", "#B0483A"), ("PARKA_DARK", "#6F2A30"), ("PENGUIN", "#232B3D"), ("ICE_GLOW", "#8CF7FF"),
    ("WALRUS_LIGHT", "#B98A74"), ("WALRUS_MID", "#8C6151"), ("WALRUS_DARK", "#5C3D36"),
    ("SHARK_LIGHT", "#8FA9BC"), ("SHARK_MID", "#56748C"), ("SHARK_DARK", "#31495E"),
    ("CORAL_LIGHT", "#FF9E8A"), ("CORAL_MID", "#F0685F"), ("CORAL_DARK", "#A83A4A"),
    ("OCTO_LIGHT", "#F59AC0"), ("OCTO_MID", "#C8568F"), ("OCTO_DARK", "#7E2E63"),
    ("PUFFER_LIGHT", "#FFE9A8"), ("PUFFER_MID", "#F2B632"), ("PUFFER_DARK", "#B87A1E"),
    ("TURTLE_LIGHT", "#A8C76A"), ("TURTLE_MID", "#6E9A4A"), ("TURTLE_DARK", "#416B38"),
    ("SHELL_LIGHT", "#B98A4A"), ("SHELL_MID", "#80592E"), ("SHELL_DARK", "#4C341D"),
    ("JELLY_LIGHT", "#D9C2FF"), ("JELLY_MID", "#A583EE"), ("JELLY_DARK", "#6A4BC0"),
    ("FISH_LIGHT", "#8FD3B8"), ("FISH_MID", "#4F9E8C"), ("FISH_DARK", "#2B6466"), ("SEA_GLOW", "#4DFFD0"),
    ("DEEP_LIGHT", "#5B6B8C"), ("DEEP_MID", "#36425F"), ("DEEP_DARK", "#1E2740"),
    ("BANDAGE_LIGHT", "#EDE0BE"), ("BANDAGE_MID", "#CDB98C"), ("BANDAGE_DARK", "#978257"),
    ("SAND_LIGHT", "#EBCB8B"), ("SAND_MID", "#CFA35C"), ("SAND_DARK", "#9B7038"),
    ("LAPIS", "#2A5BB8"), ("GOLD", "#F2C23E"), ("GOLD_DARK", "#B5821F"), ("SAND_GLOW", "#FFC23D"),
    ("JACKAL_LIGHT", "#5E4B50"), ("JACKAL_MID", "#3A2E35"), ("JACKAL_DARK", "#1F181E"),
    ("VULTURE_LIGHT", "#8B6A50"), ("VULTURE_MID", "#5E4536"), ("VULTURE_DARK", "#38291F"),
    ("SCARAB_LIGHT", "#4FD0B4"), ("SCARAB_MID", "#1F8E86"), ("SCARAB_DARK", "#125458"),
    ("COBRA_LIGHT", "#E0C060"), ("COBRA_MID", "#8E8A3A"), ("COBRA_DARK", "#4E5424"),
    ("CLAY_LIGHT", "#D9824F"), ("CLAY_MID", "#B15E36"), ("CLAY_DARK", "#7A3B24"),
    ("SCORP_LIGHT", "#D08A4A"), ("SCORP_MID", "#8E4B2A"), ("SCORP_DARK", "#4F2519"),
    ("CACTUS", "#4F9A4A"), ("CURSE_GLOW", "#B36BFF"),
    # block 3c: Ghost, Jungle
    ("GHOST_LIGHT", "#DFF7F5"), ("GHOST_MID", "#A9DCDD"), ("GHOST_DARK", "#6AA3B0"), ("GHOST_GLOW", "#A8C8FF"),
    ("BONE_MID", "#CDBE96"), ("BONE_DARK", "#93835F"),
    ("PUMPKIN_LIGHT", "#FF9A3C"), ("PUMPKIN_MID", "#E06A1B"), ("PUMPKIN_DARK", "#9A3F14"),
    ("GRAVE_LIGHT", "#8E959C"), ("GRAVE_MID", "#666D76"), ("GRAVE_DARK", "#41474F"),
    ("WITCH_SKIN", "#8DB35E"), ("WITCH_LIGHT", "#5B4380"), ("WITCH_DARK", "#33244A"),
    ("BAT_LIGHT", "#8A5A78"), ("BAT_MID", "#553A55"), ("BAT_DARK", "#2D1F31"),
    ("SOIL_LIGHT", "#7A5A40"), ("SOIL_MID", "#553C2B"), ("SOIL_DARK", "#35251C"),
    ("APE_LIGHT", "#9A8360"), ("APE_MID", "#5E4C3A"), ("APE_DARK", "#3A2F27"),
    ("JAGUAR_LIGHT", "#F7DDA0"), ("JAGUAR_MID", "#E0A23E"), ("JAGUAR_SPOT", "#2A1D14"),
    ("PARROT_RED", "#E23B32"), ("PARROT_YELLOW", "#FFD53E"), ("PARROT_BLUE", "#2D6FE0"),
    ("FROG_LIGHT", "#C4F25A"), ("FROG_MID", "#58C43A"), ("FROG_DARK", "#2C7D2E"),
    ("VIPER_LIGHT", "#E6F08A"), ("VIPER_MID", "#2FA65A"), ("VIPER_DARK", "#17603F"),
    ("PETAL_LIGHT", "#F7C98B"), ("PETAL_MID", "#D8412F"), ("PETAL_DARK", "#8E1F2A"),
    ("LEAF_LIGHT", "#8FD14F"), ("LEAF_MID", "#4C9A3A"), ("LEAF_DARK", "#2A5F2C"),
    ("JADE_LIGHT", "#8FE0B8"), ("JADE_MID", "#3FA67E"), ("JADE_DARK", "#1F6652"),
    ("TEMPLE_LIGHT", "#B9B48F"), ("TEMPLE_MID", "#8B8768"), ("TEMPLE_DARK", "#5A5844"),
    ("BARK_LIGHT", "#9A7650"), ("BARK_MID", "#6B4E34"), ("BARK_DARK", "#432F20"),
    ("GORILLA_LIGHT", "#7D838C"), ("GORILLA_MID", "#434750"), ("GORILLA_DARK", "#262930"),
    # block 3d: Cloud, Abyss
    ("CLOUD_LIGHT", "#F7F9FF"), ("CLOUD_MID", "#CBD4EC"), ("CLOUD_DARK", "#8F9CC4"),
    ("STORM_LIGHT", "#7E8AB0"), ("STORM_MID", "#535E88"), ("STORM_DARK", "#323A5E"),
    ("BOLT", "#FFD930"), ("BOLT_DARK", "#E09A1A"), ("STORM_GLOW", "#FFF58A"),
    ("FOX_LIGHT", "#E9FBF6"), ("FOX_MID", "#8FD9D0"), ("FOX_DARK", "#4E9CA6"),
    ("SKY_LIGHT", "#8CC6FF"), ("SKY_MID", "#4C8FE6"), ("SKY_DARK", "#2A559E"),
    ("FAIRY_SKIN", "#B9DDF2"), ("FAIRY_HAIR", "#3F6FD0"),
    ("ARMOR_LIGHT", "#F2F0E4"), ("ARMOR_MID", "#C9CBD6"), ("ARMOR_DARK", "#8B90A6"),
    ("SHADE_LIGHT", "#4B4468"), ("SHADE_MID", "#2C2742"), ("SHADE_DARK", "#171426"),
    ("VOID_GLOW", "#FF3D8E"), ("VOID_MID", "#A3265F"), ("VOID_DARK", "#5A1840"),
    ("VIOLET_LIGHT", "#A06BE0"), ("VIOLET_MID", "#6A3FB0"), ("VIOLET_DARK", "#3C2370"),
    ("EYEBALL", "#EDE3E6"), ("EYEBALL_DARK", "#C39DA8"), ("ASH_LIGHT", "#8C8798"), ("ASH_MID", "#5F5A6C"),
]
GLOWING = {"NEON_CYAN", "NEON_PINK", "LAVA_GLOW", "ALIEN_GLOW", "ICE_GLOW", "SEA_GLOW", "SAND_GLOW", "CURSE_GLOW", "GHOST_GLOW", "STORM_GLOW",
           "VOID_GLOW"}
GRID = 16  # palette cells per row
CELL = 16  # pixels per cell: big cells keep the colours apart after Roblox compresses the texture
COLORS = {name: i for i, (name, _) in enumerate(PALETTE)}

# The Story models have their own imported texture, so their palette may differ: the colours of
# STORY_DROP make room for STORY_COLORS. The bosses (BossA, ...) work the same way.
STORY_DROP = ("NEON_", "MOON_", "XENO_", "OBSIDIAN_", "POLICE", "SCARAB_", "COBRA_", "SCORP_", "JACKAL_", "FOX_", "SHADE_", "VOID_",
              "VIOLET_", "WITCH_", "JAGUAR_", "GORILLA_", "APE_", "TEMPLE_", "VIPER_", "PETAL_", "CLAY_", "PARROT_", "FAIRY_", "ARMOR_")
STORY_COLORS = {
    "StoryA": [  # stages 1-5
        ("FIDDLER_LIGHT", "#5C9BE0"), ("FIDDLER_MID", "#3563AE"), ("FIDDLER_DARK", "#1F3770"),
        ("CLAW_LIGHT", "#FFB04A"), ("CLAW_MID", "#F07F2E"), ("CLAW_DARK", "#B54E1E"),
        ("HERMIT_LIGHT", "#E0708A"), ("HERMIT_MID", "#AE3E5C"), ("HERMIT_DARK", "#6E2342"),
        ("SPIRAL_LIGHT", "#F3E2C4"), ("SPIRAL_MID", "#D0A677"), ("SPIRAL_DARK", "#8F6540"),
        ("SCALLOP_LIGHT", "#FFD9C2"), ("SCALLOP_MID", "#F09C86"), ("SCALLOP_DARK", "#B85E5E"),
        ("KING_LIGHT", "#CE5A42"), ("KING_MID", "#96352F"), ("KING_DARK", "#561D24"),
        ("BOAT_PAINT", "#3E8E8A"), ("BOAT_PAINT_DARK", "#2B6462"), ("BOAT_WHITE", "#E4DDCB"),
        ("GULL_WHITE", "#FAFAF5"), ("GULL_GREY", "#A7B3C2"), ("GULL_DARK", "#4A5563"), ("BEAK", "#FFB52B"), ("BEAK_DARK", "#D9801F"),
        ("OILSKIN_LIGHT", "#FFD23F"), ("OILSKIN_MID", "#E0A91F"), ("OILSKIN_DARK", "#A3741A"),
        ("DEAD_LIGHT", "#A9C0A2"), ("DEAD_MID", "#7C9A82"), ("DEAD_DARK", "#4F6B5E"),
        ("NET", "#D6C796"), ("NET_DARK", "#8A7D56"), ("JERSEY", "#2F5D73"), ("JERSEY_DARK", "#1E3D50"),
        ("MUD_LIGHT", "#8A7350"), ("MUD_MID", "#5F4E36"), ("MUD_DARK", "#3B3123"),
        ("SWAMP_LIGHT", "#93B35A"), ("SWAMP_MID", "#5F7F42"), ("SWAMP_DARK", "#3A5230"), ("LILY", "#5FB04A"), ("LILY_FLOWER", "#F59BC8"),
        ("LEECH_LIGHT", "#B5505A"), ("LEECH_MID", "#7A2A3C"), ("LEECH_DARK", "#431828"), ("LEECH_BELLY", "#E0968A"),
        ("EEL_LIGHT", "#D8D860"), ("EEL_MID", "#7D8F3A"), ("EEL_DARK", "#46572A"),
        ("COPPER_LIGHT", "#E8A465"), ("COPPER_MID", "#BC7038"), ("COPPER_DARK", "#784420"),
        ("CANVAS_LIGHT", "#D8C8A0"), ("CANVAS_MID", "#AE9A72"), ("CANVAS_DARK", "#776848"),
        ("SPECTRE_LIGHT", "#C8FFF0"), ("SPECTRE_MID", "#7FDCCB"), ("SPECTRE_DARK", "#3F9C98"), ("SPECTRE_DEEP", "#1F5E6A"), ("SPECTRE_GLOW", "#7CFFDC"),
        ("GHOST_COAT", "#34557E"), ("GHOST_COAT_DARK", "#20364F"),
    ],
    "StoryB": [  # stages 6-10
        ("SOOT_LIGHT", "#B8B0A4"), ("SOOT_MID", "#857C72"), ("SOOT_DARK", "#4A443F"), ("COAL", "#211F24"), ("DENIM_LIGHT", "#5C7FA8"), ("DENIM_DARK", "#324A6B"),
        ("HELMET_LIGHT", "#F26B3A"), ("HELMET_DARK", "#B23E1E"),
        ("MOTH_LIGHT", "#E8D3A8"), ("MOTH_MID", "#B58E5E"), ("MOTH_DARK", "#6E4A34"), ("MOTH_RED", "#A8433E"), ("MOTH_FUR", "#F7EBD2"),
        ("CAVE_LIGHT", "#8C8FA0"), ("CAVE_MID", "#5C6074"), ("CAVE_DARK", "#363A4B"), ("GEM_GLOW", "#4DFFB0"),
        ("COAT_LIGHT", "#F0883A"), ("COAT_MID", "#C65A22"), ("COAT_DARK", "#7E3518"), ("FUR", "#D9C6A8"), ("FUR_DARK", "#A08A6A"), ("COLD_SKIN", "#9CC4DC"), ("COLD_SKIN_DARK", "#5E8BAA"),
        ("SEAL_LIGHT", "#C9D3D8"), ("SEAL_MID", "#7F909C"), ("SEAL_DARK", "#485764"), ("SEAL_SPOT", "#2C3742"),
        ("BEAR_LIGHT", "#FFFBEF"), ("BEAR_MID", "#E8DFC8"), ("BEAR_DARK", "#B8AC92"),
        ("CRIMSON", "#A3263A"), ("CRIMSON_DARK", "#641728"), ("HAT_BLACK", "#26242E"),
        ("CROW_LIGHT", "#56607E"), ("CROW_MID", "#2E344A"), ("CROW_DARK", "#181B28"), ("RUBY", "#FF3B5C"),
        ("CANNON_LIGHT", "#7C8290"), ("CANNON_MID", "#4C515E"), ("CANNON_DARK", "#2C303A"), ("LINEN", "#E6DCC6"), ("LINEN_DARK", "#B3A688"),
        ("FIRE_LIGHT", "#FFD166"), ("FIRE_MID", "#FF8A3C"), ("FIRE_DARK", "#D6452B"), ("FIRE_DEEP", "#8A2230"), ("FLAME_GLOW", "#FFB52E"),
        ("VOLT_LIGHT", "#7C78D8"), ("VOLT_MID", "#40389A"), ("VOLT_DARK", "#241E5C"), ("VOLT_BELLY", "#F2B98C"), ("VOLT_GLOW", "#5CE6FF"),
        ("SHIRT_PINK", "#FF5E7A"), ("SHIRT_DARK", "#C23A5C"), ("KHAKI", "#C9B27A"), ("KHAKI_DARK", "#94804E"), ("LAGOON_SKIN", "#7CC7B0"), ("LAGOON_DARK", "#46897C"), ("JELLY_GLOW", "#FF8AE0"),
        ("CITY_LIGHT", "#CFCBAA"), ("CITY_MID", "#A19C7C"), ("CITY_DARK", "#69664F"), ("TWEED", "#5A5E70"), ("TWEED_LIGHT", "#80859A"), ("TWEED_DARK", "#393C4A"),
        ("RAT_LIGHT", "#A08C80"), ("RAT_MID", "#6E5C54"), ("RAT_DARK", "#41352F"), ("RAT_PINK", "#E8A09A"), ("RAT_PINK_DARK", "#B4686A"), ("TIN", "#C8D0D6"),
        ("GAS_LIGHT", "#C8D46A"), ("GAS_MID", "#8FA03E"), ("GAS_DARK", "#586628"), ("GAS_GLOW", "#C8FF3C"), ("RUBBER", "#34383A"), ("RUBBER_LIGHT", "#565C5E"),
    ],
    "StoryC": [  # stages 11-14
        ("CAP_LIGHT", "#E0566E"), ("CAP_MID", "#B22E56"), ("CAP_DARK", "#6E1B42"), ("GILL_LIGHT", "#F4E2CC"), ("GILL_DARK", "#C4A48C"), ("STALK_LIGHT", "#EADFC8"), ("STALK_MID", "#C8B798"), ("STALK_DARK", "#8F7D66"),
        ("SPORE_GLOW", "#5CFFD0"), ("TEAL_LIGHT", "#4FB8B0"), ("TEAL_MID", "#2A7F86"), ("TEAL_DARK", "#184E5C"), ("LODEN_LIGHT", "#7A8A4E"), ("LODEN_DARK", "#485632"),
        ("BOAR_LIGHT", "#9A7658"), ("BOAR_MID", "#65473A"), ("BOAR_DARK", "#3A2826"), ("SNOUT", "#D08A84"),
        ("PUFF_LIGHT", "#F6EBD6"), ("PUFF_MID", "#D6BFA0"), ("PUFF_DARK", "#9C7F68"), ("PUFF_SPOT", "#7A4E66"),
        ("OIL_LIGHT", "#FFD83A"), ("OIL_MID", "#E0A820"), ("OIL_DARK", "#9A6A16"), ("CHAR", "#2A2426"), ("PALE_LIGHT", "#C6D2C4"), ("PALE_MID", "#8FA39A"), ("XRAY", "#141B38"),
        ("THUNDER_LIGHT", "#7486B8"), ("THUNDER_MID", "#434F84"), ("THUNDER_DARK", "#252B54"), ("FLASH_GLOW", "#A8F0FF"),
        ("COPPER_LIGHT", "#F09A5C"), ("COPPER_MID", "#BE6434"), ("COPPER_DARK", "#743A22"), ("PATINA", "#5FB89A"), ("COIL_GLOW", "#D58CFF"), ("TAR_LIGHT", "#5A6070"), ("TAR_DARK", "#343845"),
        ("SALA_BLACK", "#26212B"), ("SALA_DARK", "#17141C"), ("SALA_LIGHT", "#433A4A"), ("SALA_ORANGE", "#FF8A1E"), ("SALA_YELLOW", "#FFC93C"), ("SALA_BELLY", "#E0613A"), ("TONGUE", "#E8506A"),
        ("BASALT_LIGHT", "#6E6266"), ("BASALT_MID", "#463C42"), ("BASALT_DARK", "#2A2328"), ("GLOWCRAB_LIGHT", "#FF7A4A"), ("GLOWCRAB_MID", "#D23A2A"), ("GLOWCRAB_DARK", "#7E1C22"), ("MAGMA_GLOW", "#FF9A2E"),
        ("TORT_LIGHT", "#B8A26A"), ("TORT_MID", "#7E7048"), ("TORT_DARK", "#4C4630"), ("MOSS", "#6E9A46"),
        ("MIST_LIGHT", "#EAF4F2"), ("MIST_MID", "#B4CCD0"), ("MIST_DARK", "#7796A4"), ("MIST_DEEP", "#44606E"), ("DRIFT_LIGHT", "#C8B8A0"), ("DRIFT_MID", "#968672"), ("DRIFT_DARK", "#5E5348"),
        ("MASK", "#FBF6E6"), ("MASK_DARK", "#CFC4AA"), ("MIST_GLOW", "#9CFFE8"), ("VEIL_LIGHT", "#D8C8F0"), ("VEIL_MID", "#A48FCC"), ("VEIL_DARK", "#665490"), ("KELP_LIGHT", "#4E8A6E"), ("KELP_DARK", "#28504A"),
    ],
    "BossA": [  # bosses of Defense locations 1-5
        ("KOLOS_YELLOW", "#F2B21E"), ("KOLOS_YELLOW_DARK", "#B87A12"), ("KOLOS_BLACK", "#22242C"), ("HULL_STEEL_LIGHT", "#8E9AAC"), ("HULL_STEEL_MID", "#596478"), ("HULL_STEEL_DARK", "#343C4E"),
        ("CONTAINER_RED", "#B8402E"), ("CONTAINER_RED_DARK", "#84291F"), ("CONTAINER_BLUE", "#2C6C9E"), ("CONTAINER_BLUE_DARK", "#1C486E"), ("SIGN_BOARD", "#181A28"),
        ("SIGN_PINK_GLOW", "#FF46DC"), ("SIGN_CYAN_GLOW", "#3CF0FF"), ("SIGN_YELLOW_GLOW", "#FFD23C"), ("KOLOS_GLOW", "#46EBE1"),
        ("DRAKE_LIGHT", "#5A4648"), ("DRAKE_MID", "#352A30"), ("DRAKE_DARK", "#1D171D"), ("DRAKE_BELLY", "#8A4632"), ("DRAKE_BELLY_DARK", "#5E2B24"), ("DRAKE_HORN", "#D8C4A0"), ("DRAKE_HORN_DARK", "#94795A"),
        ("WING_LIGHT", "#B4432A"), ("WING_MID", "#7C2822"), ("WING_DARK", "#48181C"), ("DRAKE_LAVA_GLOW", "#FF6420"), ("DRAKE_CORE_GLOW", "#FFC83C"),
        ("WORM_LIGHT", "#D9C6CC"), ("WORM_MID", "#A98C9C"), ("WORM_DARK", "#6E5468"), ("WORM_GROOVE", "#42304A"), ("WORM_PLATE", "#8C93A8"), ("WORM_PLATE_DARK", "#565D74"), ("GUM", "#B83E5E"), ("GUM_DARK", "#6C1E3A"),
        ("REGOLITH_LIGHT", "#C4C8D0"), ("REGOLITH_MID", "#8E939F"), ("REGOLITH_DARK", "#5A5F6C"), ("WORM_GLOW", "#AAFF50"),
        ("MAMMOTH_LIGHT", "#A87A54"), ("MAMMOTH_MID", "#74503A"), ("MAMMOTH_DARK", "#462F27"), ("MAMMOTH_SKIN", "#8C7468"), ("SNOW", "#F2F8FC"), ("SNOW_SHADE", "#C2D8E8"), ("SAIL_LIGHT", "#D8D4C4"), ("SAIL_DARK", "#9E9C94"), ("FROST_GLOW", "#50C8FF"),
        ("KRAKEN_LIGHT", "#C05A8C"), ("KRAKEN_MID", "#84305F"), ("KRAKEN_DARK", "#4C1C44"), ("KRAKEN_SPOT", "#E08A5A"), ("SUCKER_LIGHT", "#F4CDB8"), ("SUCKER_DARK", "#C08C86"), ("KRAKEN_GLOW", "#FFF078"),
    ],
    "BossB": [  # bosses of Defense locations 6-10
        ("DUNE_LIGHT", "#E8CB8E"), ("DUNE_MID", "#C39A5C"), ("DUNE_DARK", "#8C6638"), ("PHARAOH_GOLD", "#F5BE32"), ("PHARAOH_GOLD_DARK", "#B57A1A"), ("LAPIS", "#24459E"), ("TURQUOISE", "#2FA8A0"), ("KOHL", "#1C1826"),
        ("WRAP_LIGHT", "#EADFC4"), ("WRAP_MID", "#CDBB94"), ("WRAP_DARK", "#8F7C5A"), ("PHARAOH_GLOW", "#50E6DC"), ("SUN_GLOW", "#FFC83C"),
        ("KEEPER_COAT_LIGHT", "#3F5F66"), ("KEEPER_COAT_MID", "#2A434B"), ("KEEPER_COAT_DARK", "#182A32"), ("PLASTER", "#D5DDD2"), ("PLASTER_DARK", "#98A69E"), ("RED_PAINT", "#A8403C"), ("BRICK", "#8A5A48"), ("BRICK_DARK", "#5E3A32"),
        ("KEEPER_IRON", "#22282E"), ("STEEL_WORN", "#75838A"), ("BRASS", "#C79A3E"), ("ROPE_LIGHT", "#CDB98A"), ("ROPE_DARK", "#8C7850"), ("SKULL", "#EFEBD6"),
        ("SOUL_LIGHT", "#B4F5DC"), ("SOUL_MID", "#66C4A8"), ("SOUL_DARK", "#34806F"), ("SOUL_GLOW", "#5CD6A0"), ("KEEPER_GLOW", "#8CFFC8"),
        ("RUIN_LIGHT", "#A9AA8C"), ("RUIN_MID", "#7F836A"), ("RUIN_DARK", "#50553F"), ("RUIN_BLACK", "#1E2219"), ("MOSS_LIGHT", "#6FA03C"), ("AMBER_STONE", "#C98F4A"), ("JADE_INLAY", "#2E9C78"), ("VINE_LIGHT", "#7CC048"), ("VINE_DARK", "#3B6E2A"),
        ("JEWEL_GLOW", "#FFE650"), ("JEWEL_FIRE_GLOW", "#FF8A28"),
        ("PLUME_NAVY", "#232B66"), ("PLUME_BLUE", "#3650B4"), ("PLUME_SKY", "#5E9CF0"), ("PLUME_YELLOW", "#FFC62E"), ("THUNDERHEAD_LIGHT", "#A4AECB"), ("THUNDERHEAD_MID", "#69739A"), ("TALON_GOLD", "#E8A63A"), ("TALON_DARK", "#A06A22"), ("PHOENIX_GLOW", "#FFEB6E"),
        ("NIGHT_LIGHT", "#4A4460"), ("NIGHT_MID", "#2C2840"), ("NIGHT_DARK", "#161422"), ("OLD_GOLD", "#C79B3C"), ("OLD_GOLD_DARK", "#7E5C24"), ("PALE_BONE", "#D8CFC0"), ("PALE_BONE_DARK", "#958A80"),
        ("VOID_CLOTH_LIGHT", "#5A3596"), ("VOID_CLOTH", "#3A2168"), ("VOID_CLOTH_DARK", "#241442"), ("BLACKWOOD", "#33262C"), ("BLADE_LIGHT", "#9C98B4"), ("BLADE_DARK", "#57536E"),
        ("KING_GLOW", "#FF3C6E"), ("STAR_GLOW", "#C89CFF"), ("SCYTHE_GLOW", "#9646EB"),
    ],
    "BossC": [  # bosses of Story mode
        ("CAPT_COAT", "#7A2438"), ("CAPT_COAT_DARK", "#3E1526"), ("CAPT_COAT_LIGHT", "#A23A48"), ("CAPT_PLANK", "#5E4A3A"), ("CAPT_PLANK_DARK", "#35291F"), ("CAPT_PLANK_LIGHT", "#86705A"), ("CAPT_GOLD", "#DDB04A"), ("CAPT_GOLD_DARK", "#94702A"), ("CAPT_IRON", "#2A3036"), ("CAPT_IRON_LIGHT", "#5C6A72"), ("CAPT_GHOST", "#7CC9B0"), ("CAPT_GHOST_LIGHT", "#BDF2DE"), ("CAPT_GHOST_DARK", "#3C8272"), ("CAPT_HOLE", "#0F1C1E"), ("CAPT_ROPE", "#B09A70"), ("CAPT_BONE", "#E9E4D0"), ("CAPT_SAIL", "#C6CFC0"), ("CAPT_SAIL_DARK", "#8E9C92"), ("CAPT_WEED", "#3F6B3A"), ("CAPT_WEED_LIGHT", "#6C9A48"), ("CAPT_FEATHER", "#2F8F8A"), ("CAPT_FEATHER_LIGHT", "#6ED2C4"), ("CAPT_STEEL", "#93A8AC"), ("CAPT_STEEL_LIGHT", "#DDEBEA"), ("CAPT_GLOW", "#78FFBE"),
        ("SEW_SLIME", "#6E8C2E"), ("SEW_SLIME_DARK", "#42581E"), ("SEW_SLIME_LIGHT", "#A3C23C"), ("SEW_BRICK", "#8E4A38"), ("SEW_BRICK_DARK", "#66332A"), ("SEW_BRICK_LIGHT", "#B0684E"), ("SEW_MORTAR", "#5A504A"), ("SEW_CONCRETE", "#A6A49A"), ("SEW_CONCRETE_DARK", "#75736C"), ("SEW_RUST", "#9A5A2E"), ("SEW_RUST_DARK", "#623619"), ("SEW_RUST_LIGHT", "#C8803E"), ("SEW_IRON", "#3A3F44"), ("SEW_IRON_LIGHT", "#6C747A"), ("SEW_HOLE", "#12160E"), ("SEW_VALVE", "#C2372E"), ("SEW_TOOTH", "#E6DDB0"), ("SEW_RAT", "#75665E"), ("SEW_RAT_DARK", "#4C413C"), ("SEW_PINK", "#D58E90"), ("SEW_LAMP", "#2C4A44"), ("SEW_GLOW", "#96FF3C"), ("SEW_EYE_GLOW", "#FFD23C"), ("SEW_LAMP_GLOW", "#FFE6A0"),
        ("LEV_MID", "#1F6F80"), ("LEV_DEEP", "#103C50"), ("LEV_LIGHT", "#3FA5A2"), ("LEV_BELLY", "#D9D6B4"), ("LEV_BELLY_DARK", "#A09C7C"), ("LEV_CORAL", "#E0604E"), ("LEV_CORAL_LIGHT", "#FF9A78"), ("LEV_IRON", "#4A4440"), ("LEV_IRON_LIGHT", "#7E6A58"), ("LEV_FIN", "#6A4AA8"), ("LEV_FIN_LIGHT", "#9C7CDC"), ("LEV_SHELL", "#C9C2B2"), ("LEV_HOLE", "#0A1420"), ("LEV_WOOD", "#7A5636"), ("LEV_ROPE", "#C0A878"), ("LEV_MOUTH", "#6E1F3A"), ("LEV_TONGUE", "#D0587A"), ("LEV_TOOTH", "#F4EFDA"), ("LEV_WEED", "#4B8A44"), ("LEV_GLOW", "#3CDCFF"), ("LEV_EYE_GLOW", "#FFE23C"),
    ],
    "Smithy": [  # lobby: smithy, anvil and ghost smith
        ("SM_STONE_LIGHT", "#A3A5AE"), ("SM_STONE", "#7C7F8A"), ("SM_STONE_DARK", "#5A5D68"), ("SM_SEAM", "#3C3F49"),
        ("SM_BRICK_LIGHT", "#BE6E50"), ("SM_BRICK", "#97503C"), ("SM_BRICK_DARK", "#6C372D"),
        ("SM_TIMBER_LIGHT", "#A87845"), ("SM_TIMBER", "#7A5230"), ("SM_TIMBER_DARK", "#4C311D"),
        ("SM_SLATE_LIGHT", "#68829F"), ("SM_SLATE", "#4B617C"), ("SM_SLATE_DARK", "#324257"), ("SM_PLASTER", "#DCCDA8"),
        ("SM_IRON_LIGHT", "#A2A9B6"), ("SM_IRON", "#666D7B"), ("SM_IRON_DARK", "#393E4A"), ("SM_BRASS", "#DDAE45"),
        ("SM_COAL", "#211F26"), ("SM_COAL_LIGHT", "#413D48"), ("SM_ASH", "#8F8B88"),
        ("SM_MOSS_LIGHT", "#8BAF4E"), ("SM_MOSS", "#5E873D"), ("SM_MOSS_DARK", "#3B5E2C"), ("SM_RUST_LIGHT", "#C27442"), ("SM_RUST", "#85482B"),
        ("SM_WATER_LIGHT", "#9ADDF0"), ("SM_WATER", "#3F9CC4"), ("SM_LEATHER", "#7B5442"), ("SM_LEATHER_DARK", "#4C322A"),
        ("SM_CLOTH", "#C4483F"), ("SM_CLOTH_DARK", "#8C2F31"),
        ("SM_SPIRIT_LIGHT", "#D2F4FF"), ("SM_SPIRIT", "#93D8F2"), ("SM_SPIRIT_DARK", "#539FCC"), ("SM_SPIRIT_DEEP", "#2D6693"), ("SM_BEARD", "#F6FDFF"), ("SM_BEARD_DARK", "#BFE4F3"),
        ("SM_FORGE_GLOW", "#E8480C"), ("SM_EMBER_GLOW", "#FFA020"), ("SM_WINDOW_GLOW", "#D98A45"), ("SM_SPIRIT_GLOW", "#7CF0FF"),
    ],
    "IslandA": [  # lobby island; gets the smithy's colours for buildings too (see below)
        ("SM_COPPER", "#B8693C"), ("IL_OLD_LIGHT", "#948876"), ("IL_OLD", "#6E6354"), ("IL_OLD_DARK", "#494037"),
        ("IL_LEAF_LIGHT", "#8CC152"), ("IL_LEAF", "#5C9A3E"), ("IL_LEAF_DARK", "#3B7034"), ("IL_PINE_LIGHT", "#5B9A62"), ("IL_PINE", "#37724E"), ("IL_PINE_DARK", "#244E3C"),
        ("IL_DRY_LIGHT", "#C2B070"), ("IL_DRY", "#978A4F"), ("IL_ROPE", "#CDB27A"), ("IL_ROPE_DARK", "#9A7F4E"),
        ("IL_WHITE", "#EDE9DC"), ("IL_SHADE", "#B9B8B2"), ("IL_RED", "#C0433A"), ("IL_RED_DARK", "#7D2A2C"),
        ("IL_PINK", "#F07FA8"), ("IL_YELLOW", "#F7CF4D"), ("IL_BLUE", "#6FA8EE"), ("IL_PURPLE", "#A877E0"), ("IL_LANTERN_GLOW", "#DE8A2C"),
    ],
    "Chests": [  # the 15 weapon chests; they use only these colours
        ("CH_DRIFT_LIGHT", "#C9BDA6"), ("CH_DRIFT", "#A39479"), ("CH_DRIFT_DARK", "#7D6E57"), ("CH_DRIFT_SEAM", "#4B4034"), ("CH_ROPE", "#CDAE70"), ("CH_ROPE_DARK", "#8F7442"),
        ("CH_SHELL", "#F7E7D3"), ("CH_SHELL_PINK", "#E9A08E"), ("CH_CRAB_LIGHT", "#EF7A4C"), ("CH_CRAB", "#CF4530"), ("CH_CRAB_DARK", "#8C2A24"), ("CH_STAR", "#F2933A"), ("CH_WEED", "#4E8A44"),
        ("CH_TWIG_LIGHT", "#B98F58"), ("CH_TWIG", "#8A6238"), ("CH_TWIG_DARK", "#4F361F"), ("CH_TWIG_GREY", "#968A78"), ("CH_EGG", "#A9D4D6"), ("CH_EGG_SPOT", "#5E7F86"), ("CH_FEATHER", "#FBFBF6"), ("CH_FEATHER_GREY", "#B5C0CC"), ("CH_FEATHER_DARK", "#3F4854"),
        ("CH_BRASS", "#D6A53E"), ("CH_BRASS_DARK", "#8A6424"), ("CH_BLACK", "#1B1820"), ("CH_BONE", "#EFE5CC"),
        ("CH_ROOT_LIGHT", "#8E6D49"), ("CH_ROOT", "#684B33"), ("CH_ROOT_DARK", "#3D2B20"), ("CH_MOSS_LIGHT", "#9CC04E"), ("CH_MOSS", "#669038"), ("CH_MOSS_DARK", "#3D6129"), ("CH_TOAD", "#C9542F"), ("CH_SWAMP_GLOW", "#6FBF2A"),
        ("CH_OAK_LIGHT", "#A06A3A"), ("CH_OAK", "#7C4D2A"), ("CH_OAK_DARK", "#5E381F"), ("CH_OAK_SEAM", "#331E12"), ("CH_IRON_LIGHT", "#A7AFBA"), ("CH_IRON", "#646C7A"), ("CH_IRON_DARK", "#363B47"), ("CH_RUST", "#94512E"), ("CH_RUST_LIGHT", "#C27A46"),
        ("CH_COFFIN_LIGHT", "#5C5570"), ("CH_COFFIN", "#423C54"), ("CH_COFFIN_SEAM", "#231F30"), ("CH_SOUL_GLOW", "#2FBF78"), ("CH_SILVER_LIGHT", "#E9EFF6"), ("CH_SILVER", "#B4BECC"), ("CH_SILVER_DARK", "#7B8699"),
        ("CH_ORE_LIGHT", "#77727F"), ("CH_ORE", "#524E5C"), ("CH_ORE_DARK", "#33303B"), ("CH_GEM_GLOW", "#16A58C"), ("CH_AMETHYST", "#A05BD8"),
        ("CH_ICE_LIGHT", "#CDEFFB"), ("CH_ICE", "#86C8E8"), ("CH_ICE_DARK", "#5AA3D0"), ("CH_ICE_DEEP", "#2F6C9C"), ("CH_SNOW", "#F6FAFF"), ("CH_SNOW_SHADE", "#CFE0EF"), ("CH_FROST_GLOW", "#3FA8E0"),
        ("CH_RED_LIGHT", "#BE3A34"), ("CH_RED", "#982529"), ("CH_RED_DARK", "#56141C"), ("CH_GOLD_LIGHT", "#FFE48A"), ("CH_GOLD", "#EDB72F"), ("CH_GOLD_DARK", "#AE7A1C"), ("CH_RUBY", "#FF4468"),
        ("CH_GLASS_LIGHT", "#A5E6E8"), ("CH_GLASS", "#3E8FA0"), ("CH_CORAL", "#F0765E"), ("CH_JELLY_LIGHT", "#F3C0F2"), ("CH_JELLY", "#C77BDD"), ("CH_JELLY_DARK", "#8447B0"), ("CH_JELLY_GLOW", "#D63AA8"),
        ("CH_STEEL_LIGHT", "#8F9A94"), ("CH_STEEL", "#68736E"), ("CH_SLIME_LIGHT", "#B5D84A"), ("CH_SLIME", "#7AA52C"), ("CH_SLIME_GLOW", "#86C416"),
        ("CH_STEM_LIGHT", "#F1E4D2"), ("CH_STEM", "#D3BFA8"), ("CH_STEM_DARK", "#957E70"), ("CH_CAP_LIGHT", "#A765D6"), ("CH_CAP", "#7B3DB4"), ("CH_CAP_DARK", "#4E2380"), ("CH_GILL", "#E6C6DC"), ("CH_SPORE_GLOW", "#25B8A0"),
        ("CH_COPPER_LIGHT", "#F0A26C"), ("CH_COPPER", "#C26D3C"), ("CH_COPPER_DARK", "#743D25"), ("CH_PATINA", "#5EAE94"), ("CH_VOLT_GLOW", "#D6B41E"),
        ("CH_BASALT_LIGHT", "#5C5258"), ("CH_BASALT", "#3C343B"), ("CH_BASALT_DARK", "#211C22"), ("CH_MAGMA_GLOW", "#E0440C"), ("CH_FLAME_GLOW", "#F09A18"),
        ("CH_NIGHT", "#26304E"), ("CH_NIGHT_LIGHT", "#4B5C88"), ("CH_MOON_GLOW", "#6C9CE0"), ("CH_MIST", "#C3D4E2"), ("CH_MIST_LIGHT", "#EAF3FA"),
        ("CH_WHITE", "#F7F3E6"), ("CH_WHITE_SHADE", "#D2CCBC"), ("CH_LAMP_GLOW", "#E8B030"), ("CH_SEA", "#2E86AE"), ("CH_FOAM", "#DDF4F8"),
    ],
    "Weapons": [  # the twelve weapons and the keeper's hands; they use only these colours
        ("W_STEEL_LIGHT", "#A3ADBB"), ("W_STEEL", "#707A8A"), ("W_STEEL_DARK", "#474F5E"), ("W_BLACK_LIGHT", "#4A4E5A"), ("W_BLACK", "#33363F"), ("W_BLACK_DARK", "#22242B"), ("W_HOLE", "#101116"),
        ("W_WOOD_LIGHT", "#B5793F"), ("W_WOOD", "#8F5A2C"), ("W_WOOD_DARK", "#643B1C"), ("W_ROPE_LIGHT", "#DCC08A"), ("W_ROPE", "#B99A62"), ("W_ROPE_DARK", "#86693C"),
        ("W_COPPER_LIGHT", "#F0A868"), ("W_COPPER", "#C9763F"), ("W_COPPER_DARK", "#814526"),
        ("W_GREEN_LIGHT", "#7F9163"), ("W_GREEN", "#5F7049"), ("W_GREEN_DARK", "#414F33"), ("W_SAND_LIGHT", "#D6BD8B"), ("W_SAND", "#BA9E6C"), ("W_SAND_DARK", "#8F774E"),
        ("W_GLASS", "#2F7FB8"), ("W_GLASS_LIGHT", "#9BE0FF"), ("W_LAMP", "#FFD84A"), ("W_WHITE", "#F3EFE4"), ("W_RED", "#C2362F"),
        ("W_SKIN_LIGHT", "#EBC19D"), ("W_SKIN", "#D6AA82"), ("W_SKIN_DARK", "#A87B58"), ("W_LEATHER_LIGHT", "#86603F"), ("W_LEATHER", "#6B4A2F"), ("W_LEATHER_DARK", "#4A321F"),
        ("W_COAT_LIGHT", "#4A5F8A"), ("W_COAT", "#384A70"), ("W_COAT_DARK", "#28365A"), ("W_CUFF", "#202B49"), ("W_GOLD", "#E0B046"), ("W_TIER_GLOW", "#7864F0"),
    ],
}


STORY_COLORS["ExpeditionA"] = [  # Schrootexpeditie area 1: the abandoned suburb
    ("EX_SKIN_LIGHT", "#A9B89A"), ("EX_SKIN_MID", "#7E9070"), ("EX_SKIN_DARK", "#546449"), ("EX_MOUTH", "#2A1A1E"), ("EX_TOOTH", "#E6DDB8"), ("EX_HAIR", "#5E554C"),
    ("EX_ROBE_LIGHT", "#D69AC0"), ("EX_ROBE_MID", "#A8668F"), ("EX_ROBE_DARK", "#6C3E62"), ("EX_GOWN", "#DED6C4"), ("EX_SLIPPER", "#E8D8AE"), ("EX_SLIPPER_DARK", "#B8A47A"),
    ("EX_CURLER", "#5FA8D8"), ("EX_CURLER_PINK", "#F08AB0"), ("EX_COFFEE", "#5A3A24"), ("EX_MUG", "#E8E4DA"),
    ("EX_FUR_LIGHT", "#A88A62"), ("EX_FUR_MID", "#78603F"), ("EX_FUR_DARK", "#4A3A28"), ("EX_FUR_PALE", "#D2C2A0"), ("EX_SCAB", "#9A4A44"), ("EX_NOSE", "#241E1E"), ("EX_COLLAR", "#C23A32"), ("EX_TAG", "#E0B040"),
    ("EX_OVERALL", "#4F6F3C"), ("EX_OVERALL_DARK", "#344A28"), ("EX_SHIRT", "#C9B47A"), ("EX_CHECK", "#A0463A"), ("EX_STRAW", "#E2C46A"), ("EX_STRAW_DARK", "#B08E3E"),
    ("EX_HOSE", "#3E9A48"), ("EX_HOSE_DARK", "#276B30"), ("EX_TANK", "#D8D4C8"), ("EX_TANK_DARK", "#8E8A80"), ("EX_SPRAY_GLOW", "#A6FF4A"), ("EX_BOOT", "#3A3430"), ("EX_GLOVE", "#3C3C44"),
    ("EX_BAG", "#2C2F36"), ("EX_BAG_LIGHT", "#4A4F5A"), ("EX_BAG_SHINE", "#7C8290"), ("EX_BAG_GREEN", "#3F5A3A"), ("EX_TRASH", "#E0C040"), ("EX_TRASH_RED", "#C0402E"), ("EX_CAN", "#B8BEC4"),
    ("EX_FLY", "#121214"), ("EX_ROT", "#7A8A3A"), ("EX_GASKIN", "#8DA36A"), ("EX_ROT_GLOW", "#C4FF3A"),
    ("EX_UNIFORM", "#28344F"), ("EX_UNIFORM_DARK", "#18203A"), ("EX_VEST", "#1E2228"), ("EX_HELMET", "#1A1E28"), ("EX_VISOR", "#6E8CA8"), ("EX_VISOR_LIGHT", "#B4CCE0"),
    ("EX_BADGE", "#E0C050"), ("EX_POLICE_WHITE", "#E8ECF0"), ("EX_BATON", "#141418"), ("EX_SHIELD", "#5A7894"), ("EX_SHIELD_DARK", "#344A62"), ("EX_SHIELD_LIGHT", "#94B4CE"),
    ("EX_HIVIS", "#F07A1E"), ("EX_HIVIS_DARK", "#B4531A"), ("EX_REFLECT", "#E8E8D8"), ("EX_DUMP_GREEN", "#3C6A44"), ("EX_DUMP_DARK", "#24442C"), ("EX_DUMP_LID", "#2A2E30"), ("EX_TIRE", "#161616"),
]
STORY_COLORS["BossExpA"] = [  # De Sloper, boss of Schrootexpeditie area 1
    ("SL_YELLOW", "#E8B21E"), ("SL_YELLOW_DARK", "#A87814"), ("SL_BLACK", "#24242A"), ("SL_STEEL", "#6C7480"), ("SL_STEEL_DARK", "#3E444E"), ("SL_STEEL_LIGHT", "#A4AEB8"),
    ("SL_RUST", "#9A522A"), ("SL_RUST_DARK", "#5E3018"), ("SL_GLASS", "#1C2A34"), ("SL_GLASS_LIGHT", "#4E6A7A"), ("SL_SKIN", "#7E9468"), ("SL_SKIN_DARK", "#4E6040"), ("SL_SKIN_LIGHT", "#A6B88C"),
    ("SL_MOUTH", "#2A161A"), ("SL_TOOTH", "#E2D6AE"), ("SL_DENIM", "#3A5070"), ("SL_DENIM_DARK", "#24344C"), ("SL_RUBBER", "#1A1A1C"), ("SL_CONCRETE", "#9C9890"), ("SL_CONCRETE_DARK", "#6A665E"),
    ("SL_BRICK", "#9A4E38"), ("SL_CHAIN", "#545A62"), ("SL_CORE_GLOW", "#FF8A2A"), ("SL_VENT_GLOW", "#FFD24A"), ("SL_EYE_GLOW", "#FF3A2A"), ("SL_LAMP_GLOW", "#FFF0B0"),
]
STORY_COLORS["IslandA"] = [c for c in STORY_COLORS["Smithy"] if not c[0].startswith("SM_SPIRIT") and not c[0].startswith("SM_BEARD")] + STORY_COLORS["IslandA"]
STORY_COLORS["IslandB"] = STORY_COLORS["IslandA"] + [  # keeper's house, boathouse, garden
    ("IB_NAVY", "#2F5F90"), ("IB_NAVY_DARK", "#1F3F63"), ("IB_SAIL", "#EADFC2"), ("IB_SAIL_DARK", "#C9B88F"),
    ("IB_SOIL_LIGHT", "#76533A"), ("IB_SOIL", "#593C2B"), ("IB_ORANGE", "#E8862E"), ("IB_ORANGE_DARK", "#B85F1D"), ("IB_STRAW", "#DDBB62"),
    ("IB_GLASS", "#A9DCE0"), ("IB_SEA", "#4E9FB8"), ("IB_LAND", "#B7A35E"),
]
STORY_COLORS["IslandC"] = STORY_COLORS["IslandB"] + [  # radio tower, arsenal, campfire, cannon; only glowing colours, so the texture of IslandB still fits
    ("IC_BEACON_GLOW", "#D8261C"), ("IC_DIAL_GLOW", "#3FBF8A"),
]
STORY_COLORS["IslandD"] = STORY_COLORS["IslandC"]  # lighthouse, lamp, trophy hall: the same colours, so the texture of IslandB still fits
STORY_COLORS["IslandE"] = STORY_COLORS["IslandC"]  # the square, benches, planters: the same colours, so the texture of IslandB still fits
STORY_COLORS["IslandF"] = STORY_COLORS["IslandC"]  # rocks, shells and plants along the coast: the same colours
STORY_COLORS["IslandI"] = STORY_COLORS["IslandC"]  # the notice board: the same colours
STORY_COLORS["IslandJ"] = STORY_COLORS["IslandC"]  # the lucky wheel: the same colours
STORY_COLORS["IslandG"] = STORY_COLORS["IslandC"]  # the Kraaienmarkt and the crow trader: the same colours
STORY_COLORS["IslandH"] = STORY_COLORS["IslandC"] + [  # the wizard tower and the wizard: purples and glows after those of IslandC, so the old cells keep their place
    ("IH_ROBE_LIGHT", "#8B63D0"), ("IH_ROBE", "#5E3EA6"), ("IH_ROBE_DARK", "#3B2670"), ("IH_SKIN", "#E8B896"), ("IH_SKIN_DARK", "#C48E6E"),
    ("IH_BEARD", "#EEEDE8"), ("IH_BEARD_DARK", "#C8C6BE"), ("IH_MAGIC_GLOW", "#B47CFF"), ("IH_ORB_GLOW", "#6FE6FF"), ("IH_RUNE_GLOW", "#E0A8FF"),
]
STORY_COLORS["IslandL"] = STORY_COLORS["IslandC"] + [  # the finds corner: cabinet, chart, finds and little islands
    ("FI_PAPER", "#F0E4C2"), ("FI_PAPER_DARK", "#CDB887"), ("FI_INK", "#3E3640"), ("FI_WATER", "#3E8FB4"), ("FI_WATER_LIGHT", "#79BFD4"), ("FI_WATER_DARK", "#2A6488"), ("FI_FOAM", "#DDF1F4"),
    ("FI_SAND", "#E2C88C"), ("FI_SAND_DARK", "#B8985C"), ("FI_ROCK_LIGHT", "#A3A09E"), ("FI_ROCK", "#77757A"), ("FI_ROCK_DARK", "#4A4850"), ("FI_BASALT", "#38323A"), ("FI_BASALT_DARK", "#221E26"),
    ("FI_ICE_LIGHT", "#DDF3FC"), ("FI_ICE", "#9BD3EC"), ("FI_ICE_DARK", "#5E9FCB"), ("FI_SNOW", "#F7FAFD"), ("FI_GOLD_LIGHT", "#FFE58C"), ("FI_GOLD", "#EDB936"), ("FI_GOLD_DARK", "#AA7A20"), ("FI_SILVER", "#C3CCD6"), ("FI_SILVER_DARK", "#8590A0"),
    ("FI_BRONZE", "#C07A44"), ("FI_BRONZE_DARK", "#814C28"), ("FI_LEATHER", "#80482E"), ("FI_LEATHER_DARK", "#54301F"), ("FI_BLUE_BOOK", "#35598E"), ("FI_BLUE_BOOK_DARK", "#243E66"),
    ("FI_GLASS", "#86C9B4"), ("FI_GLASS_LIGHT", "#CDEFE2"), ("FI_GLASS_DARK", "#4C8F7E"), ("FI_CORK", "#B5834F"), ("FI_COAT", "#8A6440"), ("FI_COAT_DARK", "#614428"), ("FI_COAT_LIGHT", "#AC8458"),
    ("FI_ORANGE", "#EF7C2A"), ("FI_ORANGE_DARK", "#B4521A"), ("FI_JELLY", "#E58CC8"), ("FI_JELLY_DARK", "#AE569A"), ("FI_CAP", "#9A5ACA"), ("FI_CAP_DARK", "#66389A"), ("FI_CAP_SPOT", "#EBC8F4"),
    ("FI_GHOST", "#A8D8C4"), ("FI_GHOST_DARK", "#5F8F86"), ("FI_CLOUD", "#EEF2F6"), ("FI_CLOUD_SHADE", "#C2CCD8"), ("FI_STORM", "#6A7488"), ("FI_SKIN", "#EDC19C"), ("FI_SKIN_DEEP", "#8E5E40"), ("FI_BLACK", "#1E1C24"),
    ("FI_LAMP_GLOW", "#FFC860"), ("FI_LAVA_GLOW", "#FF6A24"), ("FI_RED_GLOW", "#F2402E"), ("FI_BOLT_GLOW", "#FFE24A"), ("FI_SOUL_GLOW", "#58E0A0"),
]
STORY_COLORS["IslandN"] = STORY_COLORS["IslandL"]  # the opening film: the same colours as the finds corner
STORY_COLORS["IslandM"] = STORY_COLORS["IslandL"]  # the shop boat, the support board and the pets: the same colours as the finds corner
STORY_COLORS["IslandK"] = STORY_COLORS["IslandH"]  # the potion hut and the frog: the same colours as the wizard tower
STORY_COLORS["Attachments"] = STORY_COLORS["Weapons"]  # the seven attachments: the weapon texture fits
STORY_COLORS["ExpeditionB"] = [  # Schrootexpeditie area 2: the industrial factory
    ("FB_SKIN_LIGHT", "#A2B496"), ("FB_SKIN_MID", "#78896C"), ("FB_SKIN_DARK", "#4E5E46"), ("FB_MOUTH", "#2A1A1E"), ("FB_TOOTH", "#E2D8B2"), ("FB_HAIR", "#3E3832"), ("FB_GAS_SKIN", "#9CB46A"),
    ("FB_OVERALL", "#2F5A8C"), ("FB_OVERALL_DARK", "#1E3C60"), ("FB_OIL", "#141618"), ("FB_BELT", "#2A2420"), ("FB_BADGE", "#E8E4D8"), ("FB_BADGE_PHOTO", "#6A8AA8"), ("FB_HIVIS", "#E8E070"),
    ("FB_BOOT", "#2E2A26"), ("FB_STEELCAP", "#8A9098"), ("FB_HELMET", "#E8C020"), ("FB_HELMET_DARK", "#A88A14"), ("FB_EARMUFF", "#C83A2A"), ("FB_GLOVE", "#4A4A50"),
    ("FB_LUNCHBOX", "#4E8A5A"), ("FB_LUNCHBOX_DARK", "#30603C"),
    ("FB_STEEL", "#8A929C"), ("FB_STEEL_DARK", "#4A5058"), ("FB_RUST", "#9A5430"), ("FB_RIVET", "#C2C8CE"), ("FB_CABLE", "#1E1E22"), ("FB_CABLE_RED", "#B83228"), ("FB_SPRING", "#B8BCC0"),
    ("FB_TOOTH_METAL", "#D8DCE0"), ("FB_SOOT", "#1A1818"), ("FB_EYE_GLOW", "#FF3020"),
    ("FB_SHIRT", "#6E6A60"), ("FB_SHIRT_DARK", "#4A463E"), ("FB_JEANS", "#3C4A62"), ("FB_JEANS_DARK", "#283246"), ("FB_LEATHER", "#7A5232"), ("FB_LEATHER_DARK", "#563820"),
    ("FB_BOTTLE_RED", "#B23A2E"), ("FB_BOTTLE_BLUE", "#3A6AA8"), ("FB_MASK", "#2A2C30"), ("FB_LENS", "#0E2018"), ("FB_GLOVE_LEATHER", "#9A7040"), ("FB_SPARK_GLOW", "#7AD8FF"),
    ("FB_BARREL", "#E0B420"), ("FB_BARREL_DARK", "#9A7A14"), ("FB_SIGN_RED", "#D03A2A"), ("FB_SIGN_BLACK", "#1A1A1C"), ("FB_GAS_GLOW", "#A8FF40"),
    ("FB_GUARD", "#6A6E74"), ("FB_GUARD_DARK", "#3E4248"), ("FB_GUARD_STRIPE", "#2A2E36"), ("FB_VISOR_BLACK", "#141416"), ("FB_BATON", "#121214"), ("FB_TORCH_GLOW", "#FFF2B0"),
    ("FB_PLATE", "#7A828C"), ("FB_PLATE_DARK", "#454B54"), ("FB_HAZARD_YELLOW", "#E8C020"),
    ("FB_FORK_YELLOW", "#E8A818"), ("FB_FORK_YELLOW_DARK", "#A87410"), ("FB_COUNTERWEIGHT", "#3A3E44"), ("FB_SEAT", "#24262A"), ("FB_TIRE", "#161616"), ("FB_PALLET", "#9A7448"), ("FB_WARN_GLOW", "#FF9A20"),
]
STORY_COLORS["BossExpB"] = [  # De Ploegbaas, boss of Schrootexpeditie area 2
    ("PB_ORANGE", "#E2742A"), ("PB_ORANGE_DARK", "#A04E1A"), ("PB_WHITE", "#E8E6E0"), ("PB_WHITE_DARK", "#B0AEA6"), ("PB_BLACK", "#222226"), ("PB_STEEL", "#6C7480"), ("PB_STEEL_DARK", "#3E444E"),
    ("PB_STEEL_LIGHT", "#A4AEB8"), ("PB_RUST", "#9A522A"), ("PB_TIRE", "#1A1A1C"), ("PB_TIRE_DARK", "#0E0E10"), ("PB_GRILLE", "#5A626C"), ("PB_HOSE", "#2A2C30"), ("PB_CABLE", "#4A4E54"),
    ("PB_SKIN", "#7E9468"), ("PB_SKIN_DARK", "#4E6040"), ("PB_SKIN_LIGHT", "#A6B88C"), ("PB_MOUTH", "#2A161A"), ("PB_TOOTH", "#E2D6AE"), ("PB_MOUSTACHE", "#8C8A84"), ("PB_TUSK", "#E2D6AE"),
    ("PB_HIVIS", "#E8E040"), ("PB_REFLECT", "#D8D8CC"), ("PB_MEGAPHONE_RIM", "#C83A2A"),
    ("PB_CORE_GLOW", "#FF5A2A"), ("PB_VENT_GLOW", "#FFC040"), ("PB_EYE_GLOW", "#FF3A2A"), ("PB_LIGHT_GLOW", "#FFF0B0"), ("PB_BEACON_GLOW", "#FF9A20"),
]
STORY_COLORS["ExpeditionC"] = [  # Schrootexpeditie area 3: the military research complex
    ("MC_SKIN_LIGHT", "#A2B496"), ("MC_SKIN_MID", "#78896C"), ("MC_SKIN_DARK", "#4E5E46"), ("MC_MOUTH", "#2A1A1E"), ("MC_TOOTH", "#E2D8B2"), ("MC_HAIR", "#3E3832"),
    ("MC_CAMO", "#5E6A44"), ("MC_CAMO_DARK", "#3C4430"), ("MC_CAMO_TAN", "#8A7E58"), ("MC_BOOT", "#2A2622"), ("MC_STRAP", "#2E3024"), ("MC_VEST", "#4A5236"), ("MC_POUCH", "#6A6448"),
    ("MC_PATCH", "#C83A2A"), ("MC_BEDROLL", "#7A6A4A"), ("MC_HELMET", "#4E5838"), ("MC_NET", "#2E3424"), ("MC_GUN", "#24262A"), ("MC_GUN_WOOD", "#6A4A2E"),
    ("MC_MASK", "#2E3236"), ("MC_MASK_FILTER", "#5A5E62"),
    ("MC_FUR", "#8A6A40"), ("MC_FUR_DARK", "#5E462A"), ("MC_FUR_LIGHT", "#B08A58"), ("MC_FUR_BLACK", "#1E1A18"), ("MC_NOSE", "#141212"), ("MC_COLLAR", "#3A2A20"), ("MC_STEEL_LIGHT", "#C2C8CE"),
    ("MC_DRONE", "#5A6440"), ("MC_DRONE_DARK", "#3A4028"), ("MC_STEEL_DARK", "#3E444C"), ("MC_GRENADE", "#4A5230"), ("MC_ROTOR", "#1C1C1E"), ("MC_CAMERA_GLOW", "#FF3A2A"),
    ("MC_SUIT", "#8A8270"), ("MC_SUIT_DARK", "#5E584A"), ("MC_SOOT", "#1A1818"), ("MC_TANK", "#B2462E"), ("MC_TANK_BAND", "#E0C040"), ("MC_HOSE", "#2A2C30"), ("MC_GLOVE", "#3C3C40"),
    ("MC_FLAME_GLOW", "#FF8A1E"),
    ("MC_BLOAT", "#8AA068"), ("MC_BLOAT_DARK", "#5A6E44"), ("MC_BLOAT_LIGHT", "#AABE88"), ("MC_MINE", "#4E5634"), ("MC_MINE_DARK", "#30361F"), ("MC_FUSE_GLOW", "#FF2A2A"),
    ("MC_ARMOUR", "#22262C"), ("MC_ARMOUR_LIGHT", "#3C424A"), ("MC_MP_WHITE", "#E8ECF0"), ("MC_VISOR", "#1A2A36"), ("MC_SHIELD", "#3A4048"), ("MC_SHIELD_DARK", "#22262C"), ("MC_SHIELD_GLASS", "#7A9AB4"),
    ("MC_COAT", "#D8D6CE"), ("MC_COAT_DARK", "#A8A69E"), ("MC_BLOOD", "#7A2420"), ("MC_MEDIC_BAND", "#C83A2A"), ("MC_CROSS_GLOW", "#5AFF8A"), ("MC_MASK_SURGICAL", "#8AC0C8"),
    ("MC_GLOVE_LATEX", "#C8D8E0"), ("MC_SYRINGE", "#D0E4EA"),
    ("MC_EOD", "#6A7258"), ("MC_EOD_DARK", "#3E4434"), ("MC_WARN_GLOW", "#FF9A20"),
]
STORY_COLORS["BossExpC"] = [  # De Proefreus, boss of Schrootexpeditie area 3
    ("PR_SUIT", "#D8B42A"), ("PR_SUIT_DARK", "#9A7C18"), ("PR_BLACK", "#222226"), ("PR_STEEL", "#6C7480"), ("PR_STEEL_DARK", "#3E444E"), ("PR_STEEL_LIGHT", "#A4AEB8"),
    ("PR_FLESH", "#7A8E5E"), ("PR_FLESH_DARK", "#4A5A3A"), ("PR_FLESH_LIGHT", "#A6B482"), ("PR_VEIN", "#5A2A4A"), ("PR_BONE", "#E0D6B4"), ("PR_BOOT", "#2A2A2E"),
    ("PR_TUBE", "#3A8A5A"), ("PR_TAG", "#E8E8E0"), ("PR_GOO", "#7AC03A"), ("PR_MASK", "#2E3236"), ("PR_MASK_FILTER", "#5A5E62"), ("PR_CANISTER", "#4A8AA8"),
    ("PR_CORE_GLOW", "#7AFF3A"), ("PR_VENT_GLOW", "#3AFFD0"), ("PR_EYE_GLOW", "#FF3A2A"), ("PR_PUSTULE_GLOW", "#C0FF40"), ("PR_SPRAY_GLOW", "#9AFF5A"),
]
STORY_COLORS["BossSpecial"] = [  # the special bosses of level 5 in Defense; they use only these colours
    ("PK_PLATE", "#39425E"), ("PK_PLATE_DARK", "#232A40"), ("PK_PLATE_LIGHT", "#5F6D92"), ("PK_COPPER", "#C8743A"), ("PK_COPPER_DARK", "#8A4A22"),
    ("PK_CERAMIC", "#D8D2C2"), ("PK_CERAMIC_DARK", "#8F8778"), ("PK_RUBBER", "#17181E"), ("PK_HAZARD", "#E8B820"), ("PK_GOLD", "#D8A83A"), ("PK_GOLD_DARK", "#97701F"),
    ("PK_CLOAK", "#5A2470"), ("PK_CLOAK_DARK", "#3A164A"), ("PK_GLOW", "#5ADCFF"), ("PK_SPARK_GLOW", "#8CC8FF"),
    ("LG_ROCK", "#4A4042"), ("LG_ROCK_DARK", "#2F282C"), ("LG_ROCK_LIGHT", "#6A5C5A"), ("LG_OBSIDIAN", "#1C1624"), ("LG_OBSIDIAN_LIGHT", "#43365A"),
    ("LG_LAVA_GLOW", "#FF6A1E"), ("LG_CORE_GLOW", "#FFC04A"), ("LG_EYE_GLOW", "#FFE88A"),
    ("MS_HULL", "#9AA3B4"), ("MS_HULL_DARK", "#6A7284"), ("MS_HULL_LIGHT", "#C6CEDA"), ("MS_PANEL", "#343A4C"), ("MS_PANEL_LIGHT", "#535C74"), ("MS_PATCH", "#A8643A"),
    ("MS_SKIN", "#5FA054"), ("MS_SKIN_DARK", "#3C6E3C"), ("MS_SKIN_LIGHT", "#8CC878"), ("MS_BRAIN", "#C67AA8"), ("MS_BRAIN_DARK", "#8E4A78"),
    ("MS_CORE_GLOW", "#82FF8C"), ("MS_BEAM_GLOW", "#5AE8FF"), ("MS_LAMP_GLOW", "#FFD24A"), ("MS_EYE_GLOW", "#F4FF6A"),
    ("SG_FUR", "#CBD8E6"), ("SG_FUR_DARK", "#93A8C2"), ("SG_FUR_LIGHT", "#EEF4FA"), ("SG_SNOW", "#FAFCFF"), ("SG_ICE", "#74B8E0"), ("SG_ICE_LIGHT", "#B4E2F6"),
    ("SG_SKIN", "#4F7096"), ("SG_SKIN_DARK", "#354E70"), ("SG_SKIN_LIGHT", "#6E90B4"), ("SG_CLAW", "#E8DFC4"), ("SG_MOUTH", "#3A1C2C"), ("SG_TRUNK", "#5A3E2A"), ("SG_WOOD", "#9A7044"),
    ("SG_PINE", "#2F6A4A"), ("SG_PINE_DARK", "#1F4A36"), ("SG_CORE_GLOW", "#78D7FF"), ("SG_EYE_GLOW", "#FFF0A0"),
    ("MO_SKIN", "#4F6B3A"), ("MO_DARK", "#2E4028"), ("MO_SPOT", "#D8C25A"), ("MO_BELLY", "#D0C48E"), ("MO_BELLY_DARK", "#A3965E"), ("MO_FIN", "#8A4A2E"), ("MO_FIN_LIGHT", "#B06A3E"),
    ("MO_FIN_EDGE", "#EFD98A"), ("MO_MOUTH", "#C25A62"), ("MO_MOUTH_DARK", "#8A343E"), ("MO_TOOTH", "#F2EEDC"), ("MO_SHELL", "#D8CFC0"), ("MO_ANEMONE", "#E07AA8"),
    ("MO_ROPE", "#A48A5A"), ("MO_BRASS", "#C2913A"), ("MO_BRASS_DARK", "#80591F"), ("MO_GLASS", "#22384A"), ("MO_CORE_GLOW", "#FFD75A"), ("MO_EYE_GLOW", "#7AFFE0"),
    ("SX_STONE", "#C9A46A"), ("SX_STONE_DARK", "#9C7A48"), ("SX_STONE_LIGHT", "#E4C78E"), ("SX_CRACK", "#6E5230"), ("SX_BLUE", "#2A5AA0"), ("SX_GOLD", "#E0AC36"), ("SX_GOLD_DARK", "#A67A20"),
    ("SX_TURQUOISE", "#2FA79A"), ("SX_RED", "#A8402E"), ("SX_PAINT", "#241C1A"), ("SX_CORE_GLOW", "#50EBDC"), ("SX_EYE_GLOW", "#FFF2A8"),
    ("MG_ROBE", "#4B5878"), ("MG_ROBE_DARK", "#323C58"), ("MG_ROBE_LIGHT", "#6C7C9E"), ("MG_GOLD", "#C29A4A"), ("MG_GOLD_DARK", "#846428"), ("MG_GOLD_LIGHT", "#E8C878"),
    ("MG_MIRROR", "#A8C6D6"), ("MG_MIRROR_LIGHT", "#DCEEF6"), ("MG_MIRROR_DARK", "#6E90A8"), ("MG_HAIR", "#20222E"), ("MG_ROSE", "#8E2A44"), ("MG_CORE_GLOW", "#96FFD7"), ("MG_EYE_GLOW", "#E4FFF6"),
    ("CP_STEM", "#4C8A3A"), ("CP_STEM_DARK", "#2F5E2A"), ("CP_STEM_LIGHT", "#7AB84E"), ("CP_ROOT", "#6E5236"), ("CP_ROOT_DARK", "#4A3522"), ("CP_LIP", "#C8D86A"), ("CP_MOUTH", "#C23A62"), ("CP_MOUTH_DARK", "#86204A"),
    ("CP_TOOTH", "#F0ECC8"), ("CP_PETAL", "#E07ABF"), ("CP_PETAL_DARK", "#A84488"), ("CP_BONE", "#E6DEC6"), ("CP_HAT", "#B08A54"), ("CP_CORE_GLOW", "#FF6EAA"), ("CP_EYE_GLOW", "#FFE24A"),
    ("CW_SKIN", "#51709E"), ("CW_SKIN_DARK", "#36507A"), ("CW_SKIN_LIGHT", "#7496C2"), ("CW_BELLY", "#D6DCE8"), ("CW_BELLY_DARK", "#A2AEC6"), ("CW_CLOUD", "#F2F5FC"), ("CW_CLOUD_DARK", "#C2CCE0"),
    ("CW_MARBLE", "#E6E0D2"), ("CW_MARBLE_DARK", "#B4AC9A"), ("CW_GOLD", "#DDB34A"), ("CW_GRASS", "#6AA04E"), ("CW_BARNACLE", "#C8C2B0"), ("CW_RAIN_GLOW", "#7AC8FF"), ("CW_CORE_GLOW", "#FFEB82"), ("CW_EYE_GLOW", "#FFFFFF"),
    ("ST_CLOTH", "#352A56"), ("ST_CLOTH_DARK", "#1E1736"), ("ST_CLOTH_LIGHT", "#544482"), ("ST_PALE", "#8E86A8"), ("ST_PALE_DARK", "#625A80"), ("ST_PALE_LIGHT", "#B8B0D0"), ("ST_MASK", "#EDE6F0"), ("ST_MASK_DARK", "#241A34"),
    ("ST_SILVER", "#A8A4C0"), ("ST_SILVER_DARK", "#6A6684"), ("ST_GOLD", "#B08A3E"), ("ST_CORE_GLOW", "#FF50C8"), ("ST_EYE_GLOW", "#FF8AE0"), ("ST_BLADE_GLOW", "#B46AFF"),
]
STORY_COLORS["DefenseA"] = [  # Defense maps Neon, Vulkaan, Maan: lighthouses, bridges and props
    ("DA_PLATE", "#3A3E52"), ("DA_PLATE_DARK", "#262938"), ("DA_PLATE_LIGHT", "#555B78"), ("DA_PLATE_SEAM", "#1A1C26"), ("DA_CABLE", "#14151C"),
    ("DA_DOOR", "#2E3244"), ("DA_SCREEN", "#10121C"), ("DA_CRATE", "#4A4E66"), ("DA_CRATE_DARK", "#33364A"),
    ("DA_NEON_CYAN_GLOW", "#3CE6FF"), ("DA_NEON_PINK_GLOW", "#FF46C8"),
    ("DA_BASALT", "#2E2828"), ("DA_BASALT_DARK", "#1E1A1A"), ("DA_BASALT_LIGHT", "#463C3A"), ("DA_MORTAR", "#181414"),
    ("DA_EMBER", "#B8461E"), ("DA_EMBER_DARK", "#7A2A14"), ("DA_IRON", "#3A3634"), ("DA_DOOR_WOOD", "#4A3020"),
    ("DA_LAVA_GLOW", "#FF6E1E"), ("DA_OBSIDIAN", "#1A1424"), ("DA_OBSIDIAN_LIGHT", "#3A2E52"),
    ("DA_PANEL_WHITE", "#E2E2E8"), ("DA_PANEL_DUST", "#C8C6C0"), ("DA_PANEL_GREY", "#9A9EA8"), ("DA_PANEL_DARK", "#5A5E68"), ("DA_PANEL_SEAM", "#7A7E88"),
    ("DA_SOLAR", "#1E3A6A"), ("DA_GRATING", "#7A7E86"), ("DA_GLASS", "#AADCFF"), ("DA_TYRE", "#2A2A2E"),
    ("DA_MOONROCK", "#8E8E98"), ("DA_MOONROCK_LIGHT", "#AEAEB8"), ("DA_MOONROCK_DARK", "#64646E"),
    ("DA_ALIEN_GREEN_GLOW", "#78FF78"), ("DA_SIGNAL_GLOW", "#FF3A3A"),
]
STORY_COLORS["DefenseB"] = [  # Defense maps Pool, Onderwater, Woestijn: lighthouses, bridges and props
    ("DB_SNOW", "#EEF4FA"), ("DB_SNOW_SHADE", "#C8D6E6"), ("DB_ICE", "#9CD2EE"), ("DB_ICE_LIGHT", "#CDEBFA"), ("DB_ICE_DARK", "#5E9CC6"),
    ("DB_WHITE", "#E8E8EC"), ("DB_WHITE_SHADE", "#BCC0C8"), ("DB_RED", "#C2343A"), ("DB_RED_DARK", "#82222A"), ("DB_STEEL", "#6A7280"), ("DB_STEEL_DARK", "#3E4450"),
    ("DB_WOOD", "#7A5634"), ("DB_WOOD_DARK", "#4E3620"), ("DB_DOOR_DARK", "#1E2430"), ("DB_PINE", "#2E5A42"), ("DB_PINE_DARK", "#1E3E2E"),
    ("DB_HULL", "#3E5A66"), ("DB_HULL_DARK", "#263C46"), ("DB_RIVET", "#1A2A32"), ("DB_TEAL", "#2E8A8C"), ("DB_BRASS", "#B08A3A"), ("DB_GRATE", "#5A7480"),
    ("DB_WEED", "#3E8A4A"), ("DB_WEED_DARK", "#24603A"), ("DB_REEF", "#5A5260"), ("DB_CORAL_PINK", "#E0608A"), ("DB_CORAL_ORANGE", "#E8823A"),
    ("DB_SHELL", "#C8A8C8"), ("DB_SHELL_DARK", "#8E6E92"),
    ("DB_PORTHOLE_GLOW", "#7AF0FF"), ("DB_CORAL_GLOW", "#FF8AC8"), ("DB_SEA_GLOW", "#5AFFD0"), ("DB_PEARL_GLOW", "#F4F0FF"),
    ("DB_SANDSTONE", "#D2B47A"), ("DB_SANDSTONE_LIGHT", "#E6CC94"), ("DB_SANDSTONE_DARK", "#A68A56"), ("DB_GOLD", "#D8A838"), ("DB_LAPIS", "#2A4A9A"),
    ("DB_TURQUOISE", "#3AA8A0"), ("DB_DOOR_WOOD", "#5A3A22"), ("DB_GLYPH", "#6A5230"), ("DB_TRUNK", "#8A6A40"), ("DB_TRUNK_DARK", "#5E4628"),
    ("DB_PALM", "#4E9A3A"), ("DB_PALM_DARK", "#327028"), ("DB_GOLD_GLOW", "#FFD24A"),
]
STORY_COLORS["DefenseC"] = [  # Defense maps Spook, Jungle: lighthouses, bridges and props
    ("DC_STONE", "#6E7276"), ("DC_STONE_LIGHT", "#8E9294"), ("DC_STONE_DARK", "#45494E"), ("DC_MORTAR", "#2A2C30"), ("DC_MOSS", "#4A5E3A"),
    ("DC_PURPLE_DARK", "#3E2E4A"), ("DC_IRON", "#2E2E34"), ("DC_DEAD_WOOD", "#5E5046"), ("DC_DEAD_DARK", "#3A3028"), ("DC_ROT", "#4A4A36"),
    ("DC_DIRT", "#3E3228"), ("DC_PUMPKIN", "#D2701E"), ("DC_PUMPKIN_DARK", "#9A4E14"),
    ("DC_SPIRIT_GLOW", "#78FFBE"), ("DC_CANDLE_GLOW", "#FFC24A"),
    ("DC_TEMPLE", "#8A8A6E"), ("DC_TEMPLE_DARK", "#5E5E48"), ("DC_MOSS_LIGHT", "#6E8E4A"), ("DC_JADE", "#2E8A62"),
    ("DC_TRUNK", "#6A4A2E"), ("DC_TRUNK_DARK", "#463020"), ("DC_ROPE", "#B09466"),
    ("DC_LEAF", "#3A7A32"), ("DC_LEAF_DARK", "#245622"), ("DC_LEAF_LIGHT", "#5EA244"), ("DC_JEWEL_GLOW", "#5AFF8A"),
]
STORY_COLORS["DefenseD"] = [  # Defense maps Wolken, Afgrond: lighthouses, bridges and props
    ("DD_MARBLE", "#EEEAE4"), ("DD_MARBLE_SHADE", "#C8C2BA"), ("DD_MARBLE_VEIN", "#A8B0C4"), ("DD_GOLD", "#D8AE40"), ("DD_SKY_BLUE", "#5A8ADA"),
    ("DD_SKY_DARK", "#2E4E8A"), ("DD_CLOUD", "#F6F8FC"), ("DD_CLOUD_SHADE", "#D0D8E6"), ("DD_GRASS", "#6EBE5A"), ("DD_DIRT", "#7A5A3E"),
    ("DD_ROCK", "#9A9488"), ("DD_ROCK_DARK", "#6E685E"), ("DD_SKY_GLOW", "#9AD8FF"),
    ("DD_VOID", "#2A2434"), ("DD_VOID_DARK", "#16121E"), ("DD_VOID_LIGHT", "#3E3650"), ("DD_VOID_PURPLE", "#4E2A6A"),
    ("DD_RIFT_GLOW", "#B45AFF"), ("DD_CRYSTAL_GLOW", "#E07AFF"),
]
STORY_COLORS["DefenseE"] = [  # Defense maps, extra decoration of all ten maps and the zombie boat
    ("DE_WOOD", "#7A5636"), ("DE_WOOD_DARK", "#4E3622"), ("DE_WOOD_LIGHT", "#9E7448"), ("DE_ROPE", "#B8996A"),
    ("DE_STEEL", "#6E7480"), ("DE_STEEL_DARK", "#3E434C"), ("DE_STEEL_LIGHT", "#9AA0AA"), ("DE_RUST", "#8A4E2E"),
    ("DE_YELLOW", "#E0B030"), ("DE_BLACK", "#22242A"), ("DE_WHITE", "#E8E8EC"), ("DE_RED", "#B83A32"),
    ("DE_CYAN_GLOW", "#2CA0B8"), ("DE_PINK_GLOW", "#B03C84"), ("DE_SIGNAL_GLOW", "#E03A3A"),
    ("DE_BASALT", "#3A3436"), ("DE_BASALT_LIGHT", "#565050"), ("DE_COAL", "#2A2628"), ("DE_LAVA_GLOW", "#FF7A22"), ("DE_GOLD", "#D8AE40"),
    ("DE_MOON", "#A8A8B4"), ("DE_MOON_DARK", "#6E6E7C"), ("DE_SOLAR", "#2E4A8A"), ("DE_PANEL_GLOW", "#5AC8E8"),
    ("DE_SNOW", "#F2F6FA"), ("DE_ICE", "#A8D8F0"), ("DE_FISH", "#9AB0BC"),
    ("DE_BRASS", "#B88A3A"), ("DE_BRASS_DARK", "#7A5A26"), ("DE_PORTHOLE_GLOW", "#7AE8E0"), ("DE_PIPE", "#3E6A5A"), ("DE_PIPE_DARK", "#284A3E"),
    ("DE_CHAIN", "#4A4E56"), ("DE_CORAL", "#E0705A"),
    ("DE_CLOTH_RED", "#B8463A"), ("DE_CLOTH_LIGHT", "#E8D8B0"), ("DE_CLOTH_BLUE", "#3A6AA8"), ("DE_SAND", "#D8BE88"),
    ("DE_CLAY", "#B86E42"), ("DE_CLAY_DARK", "#8A4E2E"),
    ("DE_DEAD", "#5E5046"), ("DE_DEAD_DARK", "#3A3028"), ("DE_STONE", "#6E7276"), ("DE_STONE_DARK", "#45494E"), ("DE_MOSS", "#4A5E3A"),
    ("DE_SPIRIT_GLOW", "#78FFBE"), ("DE_CANDLE_GLOW", "#FFC24A"),
    ("DE_BAMBOO", "#B8B060"), ("DE_BAMBOO_DARK", "#8A8440"), ("DE_THATCH", "#B09A5A"), ("DE_THATCH_DARK", "#8A7440"), ("DE_LEAF", "#3A7A32"),
    ("DE_MARBLE", "#EEEAE4"), ("DE_MARBLE_SHADE", "#C8C2BA"), ("DE_BALLOON_A", "#D84A4A"), ("DE_BALLOON_B", "#F0D060"), ("DE_SKY_GLOW", "#9AD8FF"),
    ("DE_VOID", "#2A2434"), ("DE_VOID_DARK", "#16121E"), ("DE_VOID_LIGHT", "#3E3650"), ("DE_RIFT_GLOW", "#B45AFF"),
]
STORY_COLORS["DefenseF"] = [  # Defense maps: spawn holes, gates and the new bridges of block 2
    ("DF_IRON", "#3C3E44"), ("DF_IRON_DARK", "#24262A"), ("DF_STONE", "#7A7E84"), ("DF_STONE_DARK", "#4E5258"),
    ("DF_DIRT", "#5E4632"), ("DF_DIRT_DARK", "#3E2E22"), ("DF_WOOD", "#7A5636"), ("DF_WOOD_DARK", "#4E3622"), ("DF_WOOD_LIGHT", "#9E7448"),
    ("DF_ROPE", "#B8996A"), ("DF_HOLE", "#121216"), ("DF_SEWER_GLOW", "#2E7A4E"), ("DF_BASALT", "#3A3436"), ("DF_BASALT_DARK", "#262224"),
    ("DF_LAVA_GLOW", "#FF7A22"), ("DF_LAVA_CORE_GLOW", "#FFC250"), ("DF_METAL", "#B4B8C0"), ("DF_METAL_DARK", "#6A6E78"), ("DF_HATCH_GLOW", "#4AB8D8"),
    ("DF_ICE", "#A8D8F0"), ("DF_ICE_LIGHT", "#D8F0FA"), ("DF_SNOW", "#F2F6FA"), ("DF_WATER_DARK", "#1E3E5A"),
    ("DF_ROCK", "#5A5E66"), ("DF_ROCK_DARK", "#3A3E46"), ("DF_BUBBLE", "#DFF6FF"), ("DF_SAND", "#D8BE88"), ("DF_SAND_DARK", "#B49A66"),
    ("DF_SAND_LIGHT", "#ECD6A4"), ("DF_LEAF", "#3E7A34"), ("DF_LEAF_DARK", "#2A5A26"), ("DF_LEAF_LIGHT", "#5E9E44"), ("DF_BARK", "#5E4630"),
    ("DF_VOID", "#2A2236"), ("DF_VOID_DARK", "#18141F"), ("DF_RIFT_GLOW", "#A050F0"), ("DF_RIFT_CORE_GLOW", "#F0C8FF"),
    ("DF_CANDLE_GLOW", "#FFC24A"), ("DF_MOSS", "#4A5E3A"), ("DF_RUST", "#8A4E2E"), ("DF_RED", "#B83A32"), ("DF_FLOWER", "#D85A8A"),
]
STORY_COLORS["StoryMapA"] = [  # Story maps of stages 2-5: huts, wrecks, swamp trees, the ghost ship
    ("MP_PLANK", "#968C7C"), ("MP_PLANK_DARK", "#6E665A"), ("MP_PLANK_LIGHT", "#B0A692"), ("MP_ROOF", "#46505C"), ("MP_ROOF_DARK", "#343C46"),
    ("MP_WOOD", "#7A5636"), ("MP_WOOD_DARK", "#4E3622"), ("MP_WOOD_LIGHT", "#9E7448"), ("MP_METAL", "#7C8088"), ("MP_METAL_DARK", "#4E525A"),
    ("MP_RUST", "#8A4E2E"), ("MP_RUST_DARK", "#5E3420"), ("MP_RED_GLOW", "#F03A32"), ("MP_WINDOW_GLOW", "#F0C878"),
    ("MP_TWIG", "#8A6E44"), ("MP_TWIG_DARK", "#5E4A2C"), ("MP_EGG", "#E6E0CC"), ("MP_EGG_SPOT", "#9A8E70"), ("MP_WHITE", "#E8E6DE"),
    ("MP_BARK", "#5C4632"), ("MP_BARK_DARK", "#3E2E20"), ("MP_LEAF", "#3E6A36"), ("MP_LEAF_DARK", "#2C5028"), ("MP_LEAF_LIGHT", "#5A8A44"),
    ("MP_REED", "#8A9A4E"), ("MP_REED_DARK", "#64723A"), ("MP_CATTAIL", "#5A3E26"), ("MP_MUD", "#4A3E2E"),
    ("MP_HULL", "#5E4430"), ("MP_HULL_DARK", "#3E2C20"), ("MP_HULL_LIGHT", "#7E5E40"), ("MP_BARNACLE", "#C8C0A8"), ("MP_SEAWEED", "#3E5A34"),
    ("MP_GHOST_WOOD", "#3A4246"), ("MP_GHOST_WOOD_DARK", "#262C30"), ("MP_GHOST_WOOD_LIGHT", "#4E585C"), ("MP_SAIL", "#8A9A92"), ("MP_SAIL_DARK", "#5E6E66"),
    ("MP_GHOST_GLOW", "#7AF0B0"), ("MP_ROPE", "#8A7A5A"), ("MP_STONE", "#7A7C82"), ("MP_STONE_DARK", "#55575E"), ("MP_STONE_LIGHT", "#9A9CA2"),
    ("MP_MOSS", "#4A5E3A"), ("MP_DIRT", "#5A4A38"), ("MP_DEADWOOD", "#4A4038"), ("MP_DEADWOOD_DARK", "#302A24"),
    ("MP_PAINT_TEAL", "#3E7E7A"), ("MP_PAINT_WHITE", "#D8D2C0"), ("MP_CANDLE_GLOW", "#FFC24A"),
]
STORY_COLORS["StoryMapB"] = [  # Story maps of stages 6-10: mine, ice, pirates, lagoon, town
    ("MQ_WOOD", "#7A5638"), ("MQ_WOOD_DARK", "#4C3624"), ("MQ_WOOD_LIGHT", "#A07A4C"), ("MQ_METAL", "#7E848C"), ("MQ_METAL_DARK", "#494E56"), ("MQ_RUST", "#8C5230"),
    ("MQ_IRON", "#33363E"), ("MQ_IRON_LIGHT", "#565A66"), ("MQ_BRASS", "#C89A44"), ("MQ_ROCK", "#6C665E"), ("MQ_ROCK_DARK", "#48443E"), ("MQ_STONE", "#8C867A"),
    ("MQ_STONE_DARK", "#5E5A52"), ("MQ_STONE_LIGHT", "#ACA698"), ("MQ_BLACK", "#1C1C22"), ("MQ_BONE", "#DED6BE"), ("MQ_LAMP_GLOW", "#FFC878"), ("MQ_CRYSTAL_GLOW", "#4AD8C4"),
    ("MQ_CRYSTAL_CORE_GLOW", "#A8F8E8"), ("MQ_ICE", "#94CCEC"), ("MQ_ICE_LIGHT", "#CCEAFA"), ("MQ_ICE_DARK", "#649EC8"), ("MQ_SNOW", "#F0F5FA"), ("MQ_HULL", "#5C4A42"),
    ("MQ_HULL_DARK", "#3C302C"), ("MQ_HULL_LIGHT", "#7C6656"), ("MQ_SAIL", "#C8C4B4"), ("MQ_SAIL_DARK", "#9A968A"), ("MQ_TENT", "#D07A34"), ("MQ_TENT_DARK", "#A05A28"),
    ("MQ_TENT_LIGHT", "#E89A50"), ("MQ_CLOTH", "#6A5A54"), ("MQ_CLOTH_DARK", "#524640"), ("MQ_FLAG", "#E6503A"), ("MQ_FLAG_DARK", "#B03A2C"), ("MQ_BARK", "#6A4E34"),
    ("MQ_BARK_DARK", "#4A3624"), ("MQ_LEAF", "#3E7A38"), ("MQ_LEAF_DARK", "#2A5628"), ("MQ_LEAF_LIGHT", "#5E9C48"), ("MQ_THATCH", "#A89458"), ("MQ_MOSS", "#5A7A40"),
    ("MQ_GREEN_GLOW", "#78FF96"), ("MQ_RED", "#C04438"), ("MQ_RED_GLOW", "#F23A32"), ("MQ_TEAL", "#3E7E80"), ("MQ_TEAL_DARK", "#2C5A5E"), ("MQ_CORAL", "#E88AA8"),
    ("MQ_CORAL_GLOW", "#E860B0"), ("MQ_CORAL_CORE_GLOW", "#FFB0DC"), ("MQ_DRIFT", "#8A9088"), ("MQ_DRIFT_DARK", "#646A64"), ("MQ_DRIFT_LIGHT", "#AAB0A6"), ("MQ_BRICK", "#8A5244"),
    ("MQ_BRICK_DARK", "#643A32"), ("MQ_BRICK_LIGHT", "#A66A58"), ("MQ_GREY", "#70747E"), ("MQ_GREY_DARK", "#50545E"), ("MQ_GREY_LIGHT", "#8C909A"), ("MQ_ROOF", "#3C3E48"),
    ("MQ_WINDOW_GLOW", "#F2C470"), ("MQ_GLASS", "#2C3644"), ("MQ_DOOR", "#3E5A4A"), ("MQ_DOOR_DARK", "#2A4034"), ("MQ_CAR", "#9A443A"), ("MQ_CAR_DARK", "#5E2C28"),
    ("MQ_PIPE", "#5E6862"), ("MQ_SLIME", "#5A8A34"), ("MQ_SLIME_GLOW", "#8CE044"),
]
STORY_COLORS["StoryMapC"] = [  # Story maps of stages 11-15: mushrooms, storm cliff, lava, mist, the last harbour
    ("MR_WOOD", "#7A5638"), ("MR_WOOD_DARK", "#4C3624"), ("MR_WOOD_LIGHT", "#A07A4C"), ("MR_METAL", "#7E848C"), ("MR_METAL_DARK", "#494E56"), ("MR_METAL_LIGHT", "#A4AAB2"),
    ("MR_RUST", "#8C5230"), ("MR_BLACK", "#1C1C22"), ("MR_BRASS", "#C89A44"), ("MR_ROPE", "#B49C6A"), ("MR_STONE", "#848690"), ("MR_STONE_DARK", "#585A66"),
    ("MR_STONE_LIGHT", "#A6A8B2"), ("MR_STEM", "#D2C8B4"), ("MR_STEM_DARK", "#AC9E88"), ("MR_RED_CAP", "#A83C48"), ("MR_RED_CAP_DARK", "#742838"), ("MR_RED_CAP_LIGHT", "#C45A5E"),
    ("MR_CAP_SPOT", "#E8DCC4"), ("MR_GILL", "#8E8272"), ("MR_BLUE_CAP", "#5C4E9C"), ("MR_BLUE_CAP_DARK", "#3E3470"), ("MR_BLUE_CAP_LIGHT", "#7A6CB8"), ("MR_BLUE_SPOT", "#A8A0DC"),
    ("MR_TEAL_GLOW", "#3C9C86"), ("MR_TEAL_CORE_GLOW", "#7CDCC0"), ("MR_BARK", "#58483A"), ("MR_BARK_DARK", "#3C3028"), ("MR_MOSS", "#5C7A44"), ("MR_FUNGUS", "#D08E48"),
    ("MR_LAMP_GLOW", "#F0BE70"), ("MR_ARMY", "#5E6E54"), ("MR_ARMY_DARK", "#424E3C"), ("MR_RED_GLOW", "#E83A32"), ("MR_COPPER", "#A86A46"), ("MR_COPPER_LIGHT", "#C88A5E"),
    ("MR_COPPER_GREEN", "#5E9484"), ("MR_SPARK_GLOW", "#9CC4F4"), ("MR_GREY", "#8E949E"), ("MR_GREY_DARK", "#646A76"), ("MR_GREY_LIGHT", "#AEB4BC"), ("MR_SLATE", "#484C5A"),
    ("MR_SLATE_DARK", "#343743"), ("MR_WHITE", "#DAD6CC"), ("MR_WHITE_DARK", "#B0ACA2"), ("MR_RED_PAINT", "#B04438"), ("MR_RED_DARK", "#7E3028"), ("MR_BLUE", "#4A6A84"),
    ("MR_GLASS", "#38465A"), ("MR_PAPER", "#E6DCC0"), ("MR_BASALT", "#4C464C"), ("MR_BASALT_DARK", "#342F34"), ("MR_BASALT_LIGHT", "#686066"), ("MR_LAVA_GLOW", "#F07028"),
    ("MR_LAVA_CORE_GLOW", "#FFB848"), ("MR_EMBER_GLOW", "#D85424"), ("MR_CHAR", "#3A3232"), ("MR_DRIFT", "#7E8480"), ("MR_DRIFT_DARK", "#5A605E"), ("MR_DRIFT_LIGHT", "#A0A6A0"),
    ("MR_WILLOW", "#788C7E"), ("MR_WILLOW_DARK", "#5A6E62"), ("MR_WILLOW_LIGHT", "#98AC9C"), ("MR_REED", "#A8A474"), ("MR_REED_DARK", "#827E56"), ("MR_BRICK", "#84503F"),
    ("MR_BRICK_DARK", "#5C382E"), ("MR_BRICK_LIGHT", "#A06A54"), ("MR_CRANE", "#B07A34"), ("MR_CRANE_DARK", "#7E5626"), ("MR_FORT", "#6E6C78"), ("MR_FORT_DARK", "#4A4854"),
    ("MR_FORT_LIGHT", "#8E8C98"), ("MR_PURPLE", "#54407A"), ("MR_PURPLE_DARK", "#3A2C58"), ("MR_WATER", "#2E5470"),
]
STORY_COLORS["DefenseG"] = [  # Defense maps: one big landmark behind every map (block 3)
    ("DG_NEON_WALL", "#2C2E3C"), ("DG_NEON_WALL_DARK", "#1C1E28"), ("DG_WINDOW_GLOW", "#E8C46A"), ("DG_PINK_GLOW", "#D04A9A"),
    ("DG_CYAN_GLOW", "#3AC8D8"), ("DG_RED_GLOW", "#F03A32"), ("DG_STEEL", "#8A8E98"), ("DG_STEEL_DARK", "#5A5E68"),
    ("DG_BASALT", "#3A3234"), ("DG_BASALT_DARK", "#262022"), ("DG_LAVA_GLOW", "#FF7A22"), ("DG_LAVA_CORE_GLOW", "#FFC250"),
    ("DG_SMOKE", "#5A5458"), ("DG_SMOKE_DARK", "#3E3A3E"), ("DG_CONCRETE", "#A8A8B0"), ("DG_CONCRETE_DARK", "#7E7E88"),
    ("DG_ROCKET", "#E8E8EE"), ("DG_RED", "#B83A32"), ("DG_ICE", "#8CC8EC"), ("DG_ICE_LIGHT", "#C8E8F8"), ("DG_ICE_DARK", "#5E9EC8"),
    ("DG_SNOW", "#F2F6FA"), ("DG_WOOD", "#6A4A30"), ("DG_WOOD_DARK", "#44301E"), ("DG_WOOD_LIGHT", "#8A6A46"), ("DG_SAIL", "#B8AC90"),
    ("DG_SEAWEED", "#3E6A3A"), ("DG_SANDSTONE", "#D4B07A"), ("DG_SANDSTONE_DARK", "#A88656"), ("DG_SANDSTONE_LIGHT", "#E6C898"),
    ("DG_TURQUOISE", "#3A9E9A"), ("DG_SUN_GLOW", "#FFD86A"), ("DG_SAND", "#D8BE88"), ("DG_GRAVE_STONE", "#5E6064"),
    ("DG_GRAVE_STONE_DARK", "#3E4044"), ("DG_ROOF", "#3A2E2A"), ("DG_GHOST_GLOW", "#6AF0B8"), ("DG_CANDLE_GLOW", "#FFC24A"),
    ("DG_CLIFF", "#6A6E62"), ("DG_CLIFF_DARK", "#4A4E44"), ("DG_MOSS", "#4E7A3A"), ("DG_LEAF", "#3E7A34"), ("DG_LEAF_DARK", "#2A5A26"),
    ("DG_WATER", "#3A8AB8"), ("DG_WATER_LIGHT", "#8AC8E8"), ("DG_FOAM", "#E8F4FA"), ("DG_SKY_ROCK", "#9A8E80"),
    ("DG_SKY_ROCK_DARK", "#6E6458"), ("DG_GRASS", "#6EAE58"), ("DG_MARBLE", "#ECE8E0"), ("DG_MARBLE_SHADE", "#C8C2B8"),
    ("DG_GOLD", "#D8B040"), ("DG_CLOUD", "#F4F6FA"), ("DG_VOID_ROCK", "#2E2638"), ("DG_VOID_ROCK_DARK", "#1A1622"),
    ("DG_RIFT_GLOW", "#A050F0"), ("DG_BONE", "#C8C0AE"),
]
STORY_COLORS["DefenseH"] = [  # Defense maps: the land in front of the field
    ("DH_CONCRETE", "#A4A8B4"), ("DH_CONCRETE_DARK", "#868A98"), ("DH_STEEL", "#8C94A4"), ("DH_STEEL_DARK", "#5A6070"), ("DH_STEEL_LIGHT", "#C0C8D4"), ("DH_WALL", "#6E7694"),
    ("DH_WALL_DARK", "#4C526C"), ("DH_YELLOW", "#E0B43C"), ("DH_RED", "#B8443A"), ("DH_CYAN_GLOW", "#3AC8D8"), ("DH_PINK_GLOW", "#D04A9A"), ("DH_WINDOW_GLOW", "#E8C46A"),
    ("DH_BASALT", "#6A5C5A"), ("DH_BASALT_DARK", "#4C4040"), ("DH_BASALT_LIGHT", "#8C7C76"), ("DH_LAVA_GLOW", "#FF7A22"), ("DH_SMOKE", "#8A8286"), ("DH_SMOKE_DARK", "#6E666A"),
    ("DH_CHAR", "#4A3E3A"), ("DH_CHAR_DARK", "#342A28"), ("DH_EMBER_GLOW", "#F0602A"), ("DH_MOON", "#B0B0BC"), ("DH_MOON_DARK", "#8E8E9C"), ("DH_GOLD", "#D8A83C"),
    ("DH_GOLD_DARK", "#A87C28"), ("DH_PANEL", "#2E4C8C"), ("DH_PANEL_LIGHT", "#4A70B8"), ("DH_WHITE", "#E8E8EC"), ("DH_RED_GLOW", "#F03A32"), ("DH_HULL", "#4A6A84"),
    ("DH_HULL_DARK", "#34506A"), ("DH_WOOD", "#8A6444"), ("DH_WOOD_DARK", "#5A402C"), ("DH_GLASS", "#34424E"), ("DH_SNOW", "#F2F6FA"), ("DH_ICE", "#8CC8EC"),
    ("DH_ICE_LIGHT", "#C8E8F8"), ("DH_ICE_DARK", "#5E9EC8"), ("DH_BRASS", "#B08A48"), ("DH_BRASS_DARK", "#80622E"), ("DH_RUST", "#8E5230"), ("DH_SEA_GLOW", "#5AE0D0"),
    ("DH_SAND", "#D4BE88"), ("DH_SAND_DARK", "#BCA470"), ("DH_CORAL_PINK", "#E0688E"), ("DH_CORAL_PINK_DARK", "#B84A70"), ("DH_CORAL_ORANGE", "#EE9448"), ("DH_CORAL_ORANGE_DARK", "#C47030"),
    ("DH_CORAL_PURPLE", "#9A62C8"), ("DH_CORAL_PURPLE_DARK", "#74449E"), ("DH_CORAL_GLOW", "#FFB8D8"), ("DH_SPONGE", "#E8C84A"), ("DH_SPONGE_DARK", "#BC9C30"), ("DH_SANDSTONE", "#D4B07A"),
    ("DH_SANDSTONE_DARK", "#AC8A58"), ("DH_SANDSTONE_LIGHT", "#E8CC9C"), ("DH_TURQUOISE", "#3A9E9A"), ("DH_DARK", "#2A2630"), ("DH_GRAVE", "#8A8E94"), ("DH_GRAVE_DARK", "#666A72"),
    ("DH_GRAVE_LIGHT", "#ACB0B6"), ("DH_SLATE", "#565C6C"), ("DH_SLATE_DARK", "#40465A"), ("DH_IRON", "#34363E"), ("DH_GHOST_GLOW", "#6AF0B8"), ("DH_MOSS", "#5E8248"),
    ("DH_MOSS_DARK", "#466638"), ("DH_BARK", "#5E5248"), ("DH_BARK_DARK", "#443A34"), ("DH_JUNGLE_BARK", "#7E5C3E"), ("DH_JUNGLE_BARK_DARK", "#5E422C"), ("DH_LEAF", "#4A8C3A"),
    ("DH_LEAF_LIGHT", "#72B04C"), ("DH_LEAF_DARK", "#336A2C"), ("DH_VINE", "#3E7A34"), ("DH_MOSS_BRIGHT", "#7CA848"),
]
STORY_COLORS["DefenseI"] = [  # Defense maps: what the enemies arrive in
    ("DI_STEEL_DARK", "#5A6070"), ("DI_BLACK", "#20222C"), ("DI_FLOOR", "#6E727E"), ("DI_STRIPE", "#E0B43C"), ("DI_BODY", "#C4CAD8"), ("DI_BODY_DARK", "#8E96AA"),
    ("DI_ROOF", "#7A8298"), ("DI_DOOR", "#5E6EA0"), ("DI_GLASS", "#2C3C5C"), ("DI_WINDOW_GLOW", "#E8C46A"), ("DI_LAMP_GLOW", "#FFE6B0"), ("DI_RED_GLOW", "#F03A32"),
    ("DI_WALL", "#5C6480"), ("DI_WALL_DARK", "#454C66"), ("DI_UFO", "#A8AEBE"), ("DI_UFO_DARK", "#767C90"), ("DI_UFO_LIGHT", "#CED4E0"), ("DI_BEAM_GLOW", "#7CF08C"),
    ("DI_DOME", "#3E9A6A"), ("DI_DOME_LIGHT", "#8CE0AC"), ("DI_ROCK", "#5C4A46"), ("DI_ROCK_DARK", "#40322F"), ("DI_LAVA_GLOW", "#FF7A22"), ("DI_ICE", "#8CC8EC"),
    ("DI_ICE_LIGHT", "#C8E8F8"), ("DI_SNOW", "#F2F6FA"), ("DI_BUBBLE", "#9CD8F0"), ("DI_WHITE", "#FFFFFF"),
]
STORY_COLORS["DefenseJ"] = [
    ("DJ_SAND_LIGHT", "#F4DCA4"), ("DJ_SAND", "#DDB878"), ("DJ_SAND_DARK", "#B88F54"), ("DJ_WOOD", "#7A5636"), ("DJ_STONE", "#8C8478"), ("DJ_BONE", "#E2DCC4"),
    ("DJ_BONE_DARK", "#A89E84"), ("DJ_RAG", "#5A4A6A"), ("DJ_RAG_DARK", "#3C3050"), ("DJ_GHOST_GLOW", "#78FFBE"), ("DJ_GOLD", "#C8A04A"), ("DJ_BLACK", "#24222E"),
    ("DJ_BLACK_LIGHT", "#484656"), ("DJ_PURPLE", "#56366E"), ("DJ_GHOST", "#A0D8C8"), ("DJ_GHOST_DARK", "#6CA89C"), ("DJ_VINE", "#6E8A3A"), ("DJ_VINE_DARK", "#4C6428"),
    ("DJ_LEAF", "#3E8A3C"), ("DJ_LEAF_LIGHT", "#78BE4C"), ("DJ_LEAF_DARK", "#28602E"), ("DJ_FLOWER", "#F06A9A"), ("DJ_CLOUD", "#8A92AC"), ("DJ_CLOUD_LIGHT", "#C4CCE0"),
    ("DJ_CLOUD_DARK", "#5A6280"), ("DJ_BOLT", "#FFFCE0"), ("DJ_BOLT_GLOW", "#FFE874"), ("DJ_EYE", "#E8DCE8"), ("DJ_EYE_DARK", "#8A7296"), ("DJ_VEIN", "#C23A6A"),
    ("DJ_IRIS", "#7A2CC8"), ("DJ_IRIS_GLOW", "#C65AFF"), ("DJ_LID", "#4A2C62"), ("DJ_LID_LIGHT", "#7C5096"), ("DJ_LID_DARK", "#30193F"), ("DJ_THORN", "#D8C8E4"),
]
STORY_COLORS["DefenseK"] = [  # doors, crystals and what bosses let fall
    ("KNE_P", "#A5B0DC"), ("KNE_PD", "#7882AF"), ("KNE_PL", "#B5BEE2"), ("KNE_T", "#545A82"), ("KNE_TD", "#3C415E"), ("KNE_M", "#D7DEF5"),
    ("KNE_MD", "#858A98"), ("KNE_GLOW", "#FFBE78"), ("KVO_P", "#895138"), ("KVO_PD", "#6D3F2E"), ("KVO_PL", "#9E705C"), ("KVO_T", "#433838"),
    ("KVO_TD", "#302828"), ("KVO_M", "#A89385"), ("KVO_MD", "#685B52"), ("KVO_GLOW", "#FF8C32"), ("KMO_P", "#EBEBEB"), ("KMO_PD", "#D2D9EB"),
    ("KMO_PL", "#EFEFEF"), ("KMO_T", "#858CA1"), ("KMO_TD", "#606574"), ("KMO_M", "#62687B"), ("KMO_MD", "#3D404C"), ("KMO_GLOW", "#78EB8C"),
    ("KPO_P", "#D24649"), ("KPO_PD", "#AB383E"), ("KPO_PL", "#DA676A"), ("KPO_T", "#EBEBEB"), ("KPO_TD", "#A9A9A9"), ("KPO_M", "#62687B"),
    ("KPO_MD", "#3D404C"), ("KPO_GLOW", "#FFCD7D"), ("KSE_P", "#62A5B0"), ("KSE_PD", "#437886"), ("KSE_PL", "#7EB5BE"), ("KSE_T", "#D2A554"),
    ("KSE_TD", "#97773C"), ("KSE_M", "#EBCF6A"), ("KSE_MD", "#928042"), ("KSE_GLOW", "#82E1EB"), ("KDE_P", "#AB7040"), ("KDE_PD", "#895732"),
    ("KDE_PL", "#BA8A62"), ("KDE_T", "#EBCC89"), ("KDE_TD", "#A99363"), ("KDE_M", "#EBC850"), ("KDE_MD", "#927C32"), ("KDE_GLOW", "#FFBE5A"),
    ("KGH_P", "#76685C"), ("KGH_PD", "#5A4E49"), ("KGH_PL", "#8F8379"), ("KGH_T", "#40434C"), ("KGH_TD", "#2E3037"), ("KGH_M", "#868C92"),
    ("KGH_MD", "#53575B"), ("KGH_GLOW", "#78E1CD"), ("KJU_P", "#9D6840"), ("KJU_PD", "#7B5135"), ("KJU_PL", "#AF8362"), ("KJU_T", "#9AA27E"),
    ("KJU_TD", "#6F755B"), ("KJU_M", "#62A854"), ("KJU_MD", "#3D6834"), ("KJU_GLOW", "#6EEBB4"), ("KCL_P", "#689AEB"), ("KCL_PD", "#4E78DA"),
    ("KCL_PL", "#83ACEF"), ("KCL_T", "#EBEBEB"), ("KCL_TD", "#A9A9A9"), ("KCL_M", "#EBC850"), ("KCL_MD", "#927C32"), ("KCL_GLOW", "#FFE296"),
    ("KAB_P", "#6D4992"), ("KAB_PD", "#513870"), ("KAB_PL", "#876AA6"), ("KAB_T", "#383249"), ("KAB_TD", "#282435"), ("KAB_M", "#A88CC4"),
    ("KAB_MD", "#68577A"), ("KAB_GLOW", "#D76EF5"), ("KA_CYAN_GLOW", "#46D2EB"), ("KA_PINK_GLOW", "#F04BB4"), ("KA_BLACK", "#22222C"), ("KA_IRON", "#4A4C56"),
    ("KA_IRON_LIGHT", "#7C7F8C"), ("KA_BASALT", "#4A4044"), ("KA_BASALT_DARK", "#302A2E"), ("KA_BASALT_LIGHT", "#685A5C"), ("KA_YELLOW", "#E6B934"), ("KA_YELLOW_DARK", "#A88420"),
    ("KA_RED", "#C83C37"), ("KA_LEAF", "#4E8C3C"), ("KA_LEAF_LIGHT", "#86BE50"), ("KA_LEAF_DARK", "#32622E"), ("KA_SNOW", "#F2F6FC"), ("KA_SNOW_DARK", "#BCCCE0"),
    ("KA_ICE", "#8CC8EB"), ("KA_ICE_LIGHT", "#D2F0FC"), ("KA_ICE_DARK", "#5A96C8"), ("KA_CORAL", "#F0788C"), ("KA_CORAL_LIGHT", "#FFB4AA"), ("KA_CORAL_DARK", "#BE4678"),
    ("KA_BARNACLE", "#BEB6A0"), ("KA_SEA_STONE", "#5E6E78"), ("KA_TURQUOISE", "#2EA8A4"), ("KA_RED_CLAY", "#B8482E"), ("KA_GOLD", "#E6BC46"), ("KA_WOOD_PALE", "#96866E"),
    ("KA_WOOD_GREY", "#6A5E50"), ("KA_BONE", "#E6DEC6"), ("KA_BONE_DARK", "#B4A88C"), ("KA_WEB", "#C8CED6"), ("KA_FLOWER", "#F06EA0"), ("KA_CLOUD", "#C6D2E8"),
    ("KA_EYE", "#DCCDE6"), ("KA_STEEL", "#7D879B"), ("KA_STEEL_LIGHT", "#B4BECD"), ("KA_STEEL_DARK", "#4B5264"), ("KA_MOON", "#9A9CAA"), ("KA_MOON_LIGHT", "#C4C6D0"),
    ("KA_MOON_DARK", "#6A6C7C"), ("KA_MOSS_STONE", "#8E9678"), ("KA_MOSS_STONE_DARK", "#5C6450"), ("KA_ALIEN_GLOW", "#78E682"), ("KA_FLOWER_GLOW", "#F05A96"), ("KA_FIRE_GLOW", "#FF8C32"),
    ("KA_GHOST_GLOW", "#6EE6B4"), ("KA_LAVA_GLOW", "#FF781E"), ("KA_TOXIC_GLOW", "#A0DC3C"), ("KA_RUNE_GLOW", "#6EE6B4"), ("KA_BOLT_GLOW", "#F5DC64"), ("KA_BOLT", "#FFF8D2"),
    ("KA_VOID_GLOW", "#C846F0"), ("KA_MORTAR", "#B4AC9E"), ("KA_BRICK", "#94523E"), ("KA_BRICK_LIGHT", "#B87058"), ("KA_CONCRETE", "#96968E"), ("KA_CONCRETE_DARK", "#6C6C68"),
    ("KA_RUST", "#96562E"), ("KA_ARMY", "#6E7A44"), ("KA_ARMY_DARK", "#485030"), ("KA_SAND", "#DCB878"), ("KA_SAND_LIGHT", "#F2D8A0"), ("KA_SAND_DARK", "#A88450"),
    ("KA_GRAVE", "#7C8288"), ("KA_GRAVE_LIGHT", "#A2A8AC"), ("KA_GRAVE_DARK", "#54585E"), ("KA_MIRROR", "#B4DCE6"), ("KA_POISON", "#6EAA46"), ("KA_POISON_LIGHT", "#A8D26E"),
    ("KA_POISON_DARK", "#46783C"), ("KA_SEED", "#965A3C"), ("KA_SEED_LIGHT", "#B9784B"), ("KA_SEED_DARK", "#64382C"), ("KC_NEON", "#2882B4"), ("KC_NEON_DARK", "#174B68"),
    ("KC_NEON_LIGHT", "#89BAD6"), ("KC_MOON", "#3C9650"), ("KC_MOON_DARK", "#23572E"), ("KC_MOON_LIGHT", "#94C59F"), ("KC_JUNGLE", "#BE3C78"), ("KC_JUNGLE_DARK", "#6E2346"),
    ("KC_JUNGLE_LIGHT", "#DB94B5"), ("KC_VOID", "#5A2896"), ("KC_VOID_DARK", "#341757"), ("KC_VOID_LIGHT", "#A489C5"),
    ("KD_PLANK", "#7A5A44"), ("KD_PLANK_DARK", "#50382C"), ("KD_BARK", "#745236"), ("KD_BARK_DARK", "#4C3424"),
]
STORY_COLORS["DefenseL"] = [  # the ring round every Defense lighthouse
    ("RG_NEON_DEEP", "#1C4C68"), ("RG_NEON", "#2A7494"), ("RG_NEON_LIGHT", "#4CA6C0"), ("RG_FOAM", "#CDE8F0"), ("RG_METAL", "#6C7288"), ("RG_METAL_DARK", "#3E4356"), ("RG_METAL_LIGHT", "#969EB6"),
    ("RG_NEON_YELLOW", "#DCB03C"), ("RG_CRATE", "#7C5AA0"), ("RG_CYAN_GLOW", "#2CB4C8"), ("RG_PINK_GLOW", "#D83CA0"), ("RG_LAVA_DEEP", "#8C2A14"), ("RG_LAVA", "#D2481A"), ("RG_LAVA_GLOW", "#E0561A"), ("RG_EMBER_GLOW", "#FF9A34"),
    ("RG_BASALT", "#564A4A"), ("RG_BASALT_DARK", "#342C2E"), ("RG_BASALT_LIGHT", "#786866"), ("RG_SEA_DEEP", "#1E4E7C"), ("RG_SEA", "#2E74A2"), ("RG_SEA_LIGHT", "#56A4C6"), ("RG_BUBBLE", "#BCE6F4"),
    ("RG_REEF", "#6C6274"), ("RG_REEF_DARK", "#4A4454"), ("RG_REEF_LIGHT", "#8E829A"), ("RG_SAND", "#C8B282"), ("RG_CORAL", "#E45C7E"), ("RG_CORAL_LIGHT", "#FFB0B4"), ("RG_ORANGE", "#E8843C"),
    ("RG_YELLOW", "#F0CC5A"), ("RG_PURPLE", "#9454C0"), ("RG_WEED", "#3C8C50"), ("RG_WEED_LIGHT", "#6CB85E"), ("RG_SHELL", "#E8D6E0"), ("RG_POISON_DEEP", "#4C7A24"), ("RG_POISON", "#74A830"),
    ("RG_POISON_LIGHT", "#A4D24C"), ("RG_TOXIC_GLOW", "#9CDC3C"), ("RG_MUD", "#64503A"), ("RG_MUD_DARK", "#453626"), ("RG_MOSS_STONE", "#808660"), ("RG_GRASS", "#5C8C40"), ("RG_ROOT", "#7A5638"),
    ("RG_ROOT_DARK", "#523824"), ("RG_LEAF", "#3E7E38"), ("RG_LEAF_LIGHT", "#78B04C"), ("RG_BONE", "#E0D8C0"), ("RG_FLOWER", "#F08CB8"), ("RG_CLOUD", "#F0F3FA"), ("RG_CLOUD_SHADE", "#D4DCEC"),
    ("RG_CLOUD_DARK", "#B2BED6"), ("RG_MARBLE", "#DCD8D0"), ("RG_MARBLE_LIGHT", "#F0EDE6"), ("RG_MARBLE_DARK", "#ACA69C"), ("RG_GOLD", "#DCB048"), ("RG_RIFT_DEEP", "#2C1450"), ("RG_RIFT", "#4C2284"),
    ("RG_RIFT_LIGHT", "#7A40BC"), ("RG_VOID_GLOW", "#B848EC"), ("RG_VOID_STONE", "#5E5078"), ("RG_VOID_DARK", "#3A3050"), ("RG_VOID_LIGHT", "#8674A6"), ("RG_CRYSTAL", "#A060DC"), ("RG_CRYSTAL_DARK", "#6A36A4"),
    ("RG_MOON", "#9A9CAA"), ("RG_MOON_LIGHT", "#C0C2CE"), ("RG_MOON_DARK", "#6E707E"), ("RG_ALIEN_GLOW", "#78E682"), ("RG_ICE", "#96CCEA"), ("RG_ICE_LIGHT", "#C4E8F8"), ("RG_ICE_DARK", "#68A6D0"),
    ("RG_SNOW", "#F0F5FC"), ("RG_SNOW_DARK", "#CAD8EA"), ("RG_WOOD_DARK", "#50382A"), ("RG_LAMP_GLOW", "#FFC46C"), ("RG_WOOD", "#7C5A3C"), ("RG_WOOD_LIGHT", "#9A7450"), ("RG_WOOD_PALE", "#B09670"),
    ("RG_BAG", "#BCA06C"), ("RG_BAG_LIGHT", "#D2B884"), ("RG_BAG_DARK", "#988054"), ("RG_SANDSTONE", "#C8A870"), ("RG_SANDSTONE_DARK", "#9A7E50"), ("RG_SANDSTONE_LIGHT", "#DEC28C"), ("RG_CLAY", "#B4603A"),
    ("RG_GRAVE", "#787E84"), ("RG_GRAVE_LIGHT", "#9CA2A6"), ("RG_GRAVE_DARK", "#52565C"), ("RG_MOSS", "#5E7848"), ("RG_IRON", "#34363E"), ("RG_IRON_LIGHT", "#5C606C"), ("RG_GHOST_GLOW", "#6EE6B4"),
]
STORY_COLORS["DefenseM"] = [  # what enemies and bosses shoot, spray, swing and send over the ground
    ("FX_SLIME", "#7CB446"), ("FX_SLIME_LIGHT", "#A8D86A"), ("FX_SLIME_DARK", "#527E30"), ("FX_WHITE", "#F0F0EC"), ("FX_BLACK", "#1E1E26"), ("FX_STEEL", "#7E8A9C"), ("FX_STEEL_LIGHT", "#B4C0D0"),
    ("FX_STEEL_DARK", "#4A5264"), ("FX_CYAN_GLOW", "#32BEDC"), ("FX_LAVA_GLOW", "#E85C1C"), ("FX_FIRE_GLOW", "#FF8C28"), ("FX_YELLOW_GLOW", "#FFC83C"), ("FX_EMBER", "#C8401C"), ("FX_BASALT", "#5A4C4A"),
    ("FX_BASALT_DARK", "#362E30"), ("FX_MOON", "#9A9CAA"), ("FX_MOON_LIGHT", "#C4C6D0"), ("FX_MOON_DARK", "#6A6C7C"), ("FX_ALIEN_GLOW", "#6EDC78"), ("FX_SNOW", "#DCE8F6"), ("FX_SNOW_DARK", "#B4C8E0"),
    ("FX_ICE", "#88C8EC"), ("FX_ICE_LIGHT", "#CCEEFC"), ("FX_ICE_DARK", "#5896CA"), ("FX_INK", "#4A3480"), ("FX_INK_LIGHT", "#7658B4"), ("FX_INK_DARK", "#2C2050"), ("FX_PURPLE_GLOW", "#C050F0"),
    ("FX_VENOM", "#86B432"), ("FX_VENOM_LIGHT", "#B8DC5A"), ("FX_VENOM_DARK", "#567A24"), ("FX_TOXIC_GLOW", "#A0E03C"), ("FX_BONE", "#E6DEC6"), ("FX_POTION_GLOW", "#DC50C8"), ("FX_GLASS", "#B8DCE4"),
    ("FX_GLASS_DARK", "#7EA6B4"), ("FX_CORK", "#9A6E44"), ("FX_LEAF", "#4C8C3E"), ("FX_LEAF_LIGHT", "#82BE52"), ("FX_LEAF_DARK", "#2E5E2C"), ("FX_THORN", "#8C5A3C"), ("FX_BOLT_GLOW", "#F0D250"),
    ("FX_CLOUD", "#C8D4E8"), ("FX_VEIN", "#C83C46"), ("FX_VOID", "#503A78"), ("FX_VOID_LIGHT", "#8468B0"), ("FX_VOID_DARK", "#2E2248"), ("FX_ROPE", "#C8AC74"), ("FX_ROPE_DARK", "#947A4C"),
    ("FX_GHOST_WHITE", "#CDEEDE"), ("FX_GHOST_GLOW", "#5CDCA8"), ("FX_IRON", "#4C505C"), ("FX_IRON_LIGHT", "#767C8A"), ("FX_IRON_DARK", "#30323C"), ("FX_CLAY", "#B8603E"), ("FX_CLAY_LIGHT", "#D28058"),
    ("FX_CLAY_DARK", "#88422C"), ("FX_SOIL", "#5C4432"), ("FX_PETAL", "#E85C8C"), ("FX_YELLOW", "#E8B83A"), ("FX_YELLOW_DARK", "#A8822A"), ("FX_RUST", "#9A5830"), ("FX_WELD_GLOW", "#78B4FF"),
    ("FX_WATER", "#3C88BE"), ("FX_WATER_LIGHT", "#72B6DC"), ("FX_WATER_DARK", "#285E92"), ("FX_FOAM", "#DAF0F8"), ("FX_LEATHER", "#7A4E34"), ("FX_LEATHER_DARK", "#503222"), ("FX_GOLD", "#DCB048"),
    ("FX_GOLD_DARK", "#96742C"), ("FX_EEL", "#5A7E50"), ("FX_EEL_DARK", "#3C5A3C"), ("FX_EEL_SPOT", "#A89A48"), ("FX_BELLY", "#C8C096"), ("FX_ROCK", "#80786E"), ("FX_ROCK_LIGHT", "#A89E90"),
    ("FX_ROCK_DARK", "#58524C"), ("FX_SAND", "#D8B474"), ("FX_SAND_LIGHT", "#F0D49A"), ("FX_SAND_DARK", "#A88650"), ("FX_HEAL", "#4C9654"), ("FX_HEAL_GLOW", "#64DC78"),
    ("TINT_COLOR", "#DCDCDC"),
]
STORY_COLORS["DefenseO"] = list(STORY_COLORS["DefenseM"])  # attacks of the big bosses: the same texture
STORY_COLORS["DefenseN"] = [  # lanterns, and what stands far away or in the sky
    ("LN_STEEL", "#7480A0"), ("LN_STEEL_LIGHT", "#B0BAD0"), ("LN_STEEL_DARK", "#444C66"), ("LN_CYAN_GLOW", "#2CB4D0"), ("LN_PINK_GLOW", "#D83CA0"), ("LN_YELLOW", "#E0B43C"),
    ("LN_LAVA_GLOW", "#E85C1C"), ("LN_BASALT", "#5E5050"), ("LN_BASALT_DARK", "#3A3032"), ("LN_IRON", "#3E424E"), ("LN_IRON_DARK", "#282A34"), ("LN_IRON_LIGHT", "#6A7080"),
    ("LN_WHITE", "#E6E8EE"), ("LN_ORANGE", "#DC7C34"), ("LN_GREEN_GLOW", "#64DC82"), ("LN_BLUE", "#3A64A8"), ("LN_RED", "#C04044"), ("LN_SNOW", "#F0F5FC"),
    ("LN_SNOW_DARK", "#C4D2E6"), ("LN_ICE", "#9CD2F0"), ("LN_BRASS", "#D0A450"), ("LN_BRASS_DARK", "#8E6C32"), ("LN_TEAL", "#3E7C88"), ("LN_WEED", "#4E9650"),
    ("LN_SAND", "#D8B880"), ("LN_SAND_DARK", "#A4844E"), ("LN_TURQUOISE", "#2EA8A4"), ("LN_GOLD", "#E0B848"), ("LN_GRAVE", "#747A80"), ("LN_GRAVE_LIGHT", "#9CA2A6"),
    ("LN_GRAVE_DARK", "#50545A"), ("LN_BLACK", "#1E1E26"), ("LN_STONE", "#8A9074"), ("LN_STONE_DARK", "#5C624C"), ("LN_MOSS", "#5E8040"), ("LN_JADE_GLOW", "#5CE0A8"),
    ("LN_WOOD", "#8A6240"), ("LN_WOOD_DARK", "#5A3E2A"), ("LN_LEAF", "#3E8038"), ("LN_LEAF_LIGHT", "#78B44E"), ("LN_MARBLE", "#E4E0D8"), ("LN_MARBLE_DARK", "#B8B2A8"),
    ("LN_VOID", "#584A76"), ("LN_VOID_DARK", "#342A4A"), ("LN_VOID_LIGHT", "#8470A8"), ("LN_VOID_GLOW", "#B850EC"), ("CT_A", "#5E6688"), ("CT_A_DARK", "#40465F"),
    ("CT_B", "#767E9E"), ("CT_B_DARK", "#535A76"), ("CT_C", "#4C4A6C"), ("CT_C_DARK", "#32304A"), ("CT_D", "#6C5E80"), ("CT_D_DARK", "#493F58"),
    ("CT_GLASS", "#222838"), ("CT_METAL", "#8A92A8"), ("CT_CYAN_GLOW", "#206E84"), ("CT_PINK_GLOW", "#862C6C"), ("CT_AMBER_GLOW", "#9A6A2C"), ("VC_ROCK", "#64545A"),
    ("VC_ROCK_LIGHT", "#847076"), ("VC_ROCK_DARK", "#443A3E"), ("VC_ASH", "#968880"), ("VC_LAVA_GLOW", "#DC5418"), ("VC_HOT_GLOW", "#F08C2C"), ("VC_SMOKE", "#5C5860"),
    ("VC_SMOKE_LIGHT", "#7E7A82"), ("VC_SMOKE_DARK", "#6E4A44"), ("CL_LIGHT", "#F4F6FC"), ("CL_MID", "#E0E6F2"), ("CL_SHADE", "#C2CCE0"), ("CL_STORM", "#8C98B4"),
    ("CL_BOLT_GLOW", "#F0D860"), ("WH_BODY", "#34526E"), ("WH_LIGHT", "#4C6E8C"), ("WH_DARK", "#223A52"), ("WH_BELLY", "#A0B4C0"), ("WH_BELLY_DARK", "#7E94A4"),
    ("WH_EYE", "#F0F0E0"), ("SK_BACK", "#303440"), ("SK_ICE_GLOW", "#A8B4C4"), ("SK_CLOUD_GLOW", "#969EAC"), ("SK_SEA_GLOW", "#1E488E"), ("SK_DEEP_GLOW", "#183C7C"),
    ("SK_LAND_GLOW", "#2C6836"), ("SK_DRY_GLOW", "#8A7440"), ("SK_MOON_GLOW", "#D0DBC7"), ("SK_MOON_DARK_GLOW", "#BCC8B4"), ("SK_CRATER_GLOW", "#98A494"), ("SK_RIM_GLOW", "#E0E8D8"),
    ("RF_CORE_GLOW", "#F060C8"), ("RF_GLOW", "#9448E0"), ("RF_ROCK", "#3A3052"), ("RF_ROCK_LIGHT", "#5C4E7C"), ("CR_FLOOR", "#565662"), ("CR_FLOOR_DARK", "#42424E"),
    ("CR_RIM", "#A2A2AE"), ("CR_RIM_LIGHT", "#C0C0CA"), ("CR_RIM_DARK", "#7C7C88"), ("DM_METAL", "#5A6E7C"), ("DM_DARK", "#3C4C58"), ("DM_BOLT", "#9CB0B8"),
]
STORY_COLORS["StoryMapH"] = [  # Story: what was still built from blocks
    ("SH_STONE", "#8A8E98"), ("SH_STONE_LIGHT", "#A8ACB4"), ("SH_STONE_DARK", "#646874"), ("SH_MOSS", "#6A8848"), ("SH_MOSS_DARK", "#4C6838"), ("SH_EARTH", "#6E5238"),
    ("SH_EARTH_LIGHT", "#8C6C48"), ("SH_EARTH_DARK", "#4C3828"), ("SH_HOLE", "#2A2224"), ("SH_WOOD", "#8A6442"), ("SH_WOOD_LIGHT", "#AC8458"), ("SH_WOOD_DARK", "#5E422C"),
    ("SH_WOOD_MOSS", "#76804C"), ("SH_WEED", "#4A7050"), ("SH_IRON", "#6A7080"), ("SH_IRON_LIGHT", "#98A0B0"), ("SH_IRON_DARK", "#3C404E"), ("SH_RUST", "#925A38"),
    ("SH_BRASS", "#C89C4C"), ("SH_BRASS_DARK", "#8E6A30"), ("SH_ROPE", "#C0A474"), ("SH_ROPE_DARK", "#94784E"), ("SH_RED", "#B8443C"), ("SH_YELLOW", "#D8AC3C"),
    ("SH_PAPER", "#EADFBE"), ("SH_PAPER_DARK", "#C8B48A"), ("SH_SEA", "#5E9A9C"), ("SH_CLOTH", "#74587E"), ("SH_CLOTH_LIGHT", "#A08AA8"), ("SH_CLOTH_B", "#4E7066"),
    ("SH_CLOTH_B_LIGHT", "#8AA898"), ("SH_CANVAS", "#9A8660"), ("SH_CANVAS_DARK", "#5E4C38"), ("SH_LEATHER", "#7A4C32"), ("SH_SOUP", "#B4723C"), ("SH_ASH", "#7C7874"),
    ("SH_BURNT", "#342C2A"), ("SH_EMBER_GLOW", "#E8702C"), ("SH_LAMP_GLOW", "#FFCD78"), ("SH_GHOST_GLOW", "#6CE8A0"), ("SH_SHIP", "#4C5C60"), ("SH_SHIP_DARK", "#343F46"),
    ("SH_SHIP_MOSS", "#4E7458"), ("SH_BRICK", "#A09488"), ("SH_BRICK_DARK", "#867A72"), ("SH_MORTAR", "#6E6662"),
]
STORY_COLORS["ExpMapD"] = [  # Schrootexpeditie: jetty, lamps, scum
    ("XD_WOOD", "#7E6A54"), ("XD_WOOD_LIGHT", "#9C866A"), ("XD_WOOD_DARK", "#544638"), ("XD_MOSS", "#6E7E48"), ("XD_WEED", "#48684A"), ("XD_IRON", "#4C5058"),
    ("XD_IRON_LIGHT", "#8A9098"), ("XD_YELLOW", "#CCA23A"), ("XD_RUBBER", "#26262C"), ("XD_RUST", "#8E5636"), ("XD_GREEN", "#4E6E62"), ("XD_GREEN_DARK", "#385048"),
    ("XD_SLUDGE", "#36462A"), ("XD_SLUDGE_LIGHT", "#526A38"), ("XD_FOAM", "#9CB860"), ("XD_FOAM_GLOW", "#A8D050"),
]
STORY_COLORS["ExpMapA"] = [  # Schrootexpeditie area 1: houses, wrecks, plants and the scrap itself
    ("OU_WOOD", "#7A5A3C"), ("OU_WOOD_DARK", "#4E3826"), ("OU_WOOD_LIGHT", "#9E7A50"), ("OU_CREAM", "#E2D6B8"), ("OU_SIDING", "#CDBF9E"), ("OU_SIDING_DARK", "#A89A7C"), ("OU_WHITE", "#E6E4DC"),
    ("OU_WHITE_DIRTY", "#C2BEB0"), ("OU_BLUE_WALL", "#7E98A8"), ("OU_BLUE_WALL_LIGHT", "#9CB2BE"), ("OU_BLUE_WALL_DARK", "#5E7684"), ("OU_GREEN_WALL", "#93A07C"), ("OU_GREEN_WALL_LIGHT", "#AEB896"), ("OU_GREEN_WALL_DARK", "#707C5C"),
    ("OU_BRICK", "#94523E"), ("OU_BRICK_LIGHT", "#B06A50"), ("OU_BRICK_DARK", "#6E3A2E"), ("OU_SAND", "#BCA27A"), ("OU_SAND_LIGHT", "#D2BC94"), ("OU_SAND_DARK", "#94805E"), ("OU_PLASTER", "#C8BEA6"),
    ("OU_PLASTER_DARK", "#A09680"), ("OU_ROOF_RED", "#A04A38"), ("OU_ROOF_RED_DARK", "#7A3428"), ("OU_ROOF_GREY", "#5A5E68"), ("OU_ROOF_DARK", "#3E424C"), ("OU_ROOF_BROWN", "#7E5C44"), ("OU_ROOF_BROWN_DARK", "#5C4232"),
    ("OU_FLOOR", "#8E6C48"), ("OU_FLOOR_LIGHT", "#A68258"), ("OU_FLOOR_DARK", "#6A4E34"), ("OU_TILE", "#C4C2B6"), ("OU_TILE_DARK", "#8E9490"), ("OU_GLASS", "#34424E"), ("OU_GLASS_EDGE", "#9CC0C8"),
    ("OU_METAL", "#8A9096"), ("OU_METAL_DARK", "#50565E"), ("OU_METAL_LIGHT", "#B2B8BC"), ("OU_RUST", "#96562E"), ("OU_RUST_LIGHT", "#B87440"), ("OU_RUST_DARK", "#663A22"), ("OU_CONCRETE", "#96948C"),
    ("OU_CONCRETE_DARK", "#706E68"), ("OU_CONCRETE_LIGHT", "#B0AEA4"), ("OU_IVY", "#4C7A34"), ("OU_IVY_LIGHT", "#6C9C44"), ("OU_IVY_DARK", "#345824"), ("OU_MOSS", "#6E8A3E"), ("OU_GRASS", "#6E9440"),
    ("OU_GRASS_LIGHT", "#90B054"), ("OU_GRASS_DARK", "#4E7032"), ("OU_LEAF", "#547E36"), ("OU_LEAF_LIGHT", "#769E48"), ("OU_LEAF_DARK", "#385A28"), ("OU_DRY", "#A08A44"), ("OU_DRY_LIGHT", "#C2AA5C"),
    ("OU_BARK", "#6A5038"), ("OU_BARK_DARK", "#4A3828"), ("OU_FLOWER", "#E8C0D8"), ("OU_MUD", "#5E4C38"), ("OU_BLACK", "#1E1E22"), ("OU_BAG", "#34363E"), ("OU_BLUE", "#46709C"),
    ("OU_BLUE_LIGHT", "#6890B8"), ("OU_BLUE_DARK", "#304E72"), ("OU_VAN", "#B87A34"), ("OU_VAN_LIGHT", "#D2964C"), ("OU_VAN_DARK", "#88561F"), ("OU_BURNT", "#3C3632"), ("OU_RED", "#B4402E"),
    ("OU_RED_DARK", "#7E2C22"), ("OU_YELLOW", "#D8AC3A"), ("OU_GREEN", "#48704A"), ("OU_GREEN_DARK", "#335236"), ("OU_COUCH", "#8C4E4A"), ("OU_COUCH_DARK", "#6A3838"), ("OU_DOOR", "#3E6656"),
    ("OU_DOOR_DARK", "#2C4A3E"), ("OU_BRASS", "#C89C48"), ("OU_COPPER", "#C87848"), ("OU_CARD", "#B08C5C"), ("OU_CARD_DARK", "#8C6C44"), ("OU_CRATE", "#A87E4A"), ("OU_CRATE_LIGHT", "#C69A60"),
    ("OU_CRATE_DARK", "#78582F"), ("OU_SAFE", "#5C6670"), ("OU_SAFE_DARK", "#424A54"), ("OU_LAMP_GLOW", "#FFC46C"), ("OU_RED_GLOW", "#F03C30"),
]
STORY_COLORS["ExpMapB"] = STORY_COLORS["ExpMapA"] + [  # area 2, the factory: the colours of ExpMapA first, so its models fit too
    ("FA_PANEL", "#6E8490"), ("FA_PANEL_LIGHT", "#8AA0AA"), ("FA_PANEL_DARK", "#526670"), ("FA_TAN", "#A8956E"), ("FA_TAN_LIGHT", "#C2B088"), ("FA_TAN_DARK", "#82724F"),
    ("FA_TEAL", "#4F7F78"), ("FA_TEAL_LIGHT", "#6C9C92"), ("FA_TEAL_DARK", "#3A605B"), ("FA_CRANE", "#D08A2C"), ("FA_CRANE_LIGHT", "#E6A648"), ("FA_CRANE_DARK", "#9C6218"),
    ("FA_LOCO", "#3C6048"), ("FA_LOCO_LIGHT", "#54805F"), ("FA_LOCO_DARK", "#284233"), ("FA_COAL", "#2C2C32"), ("FA_COAL_LIGHT", "#44454E"), ("FA_BALLAST", "#7C766C"), ("FA_BALLAST_DARK", "#5C574F"),
    ("FA_PANE", "#A9BFC0"), ("FA_PANE_DARK", "#5F7579"), ("FA_SILO", "#C9C6BA"), ("FA_SILO_DARK", "#A29F93"), ("FA_TOXIC", "#8CB83C"), ("FA_TOXIC_DARK", "#5E8228"),
    ("FA_TOXIC_GLOW", "#A6E83A"), ("FA_FIRE_GLOW", "#FF8A3C"),
]
STORY_COLORS["ExpMapC"] = STORY_COLORS["ExpMapB"] + [  # area 3, the army base: the colours of ExpMapB first
    ("MI_OLIVE", "#66703F"), ("MI_OLIVE_LIGHT", "#808A54"), ("MI_OLIVE_DARK", "#48502E"), ("MI_BROWN", "#75603E"), ("MI_SAND", "#B8A474"), ("MI_SAND_LIGHT", "#D0BE90"), ("MI_SAND_DARK", "#8C7A52"),
    ("MI_CANVAS", "#7E7E58"), ("MI_CANVAS_LIGHT", "#98986E"), ("MI_CANVAS_DARK", "#5E5E40"), ("MI_PLANE", "#8E9890"), ("MI_PLANE_LIGHT", "#AAB4AC"), ("MI_PLANE_DARK", "#6A746E"),
    ("MI_LAB", "#C4CCCC"), ("MI_LAB_LIGHT", "#DCE2E0"), ("MI_LAB_DARK", "#98A2A4"), ("MI_SPECIMEN_GLOW", "#5FD088"), ("MI_SCREEN_GLOW", "#58B8D0"),
]
STORY_COLORS["ExpMapE"] = STORY_COLORS["ExpMapA"] + [("FX_WHITE_GLOW", "#FFF0D0")]  # the signal rocket: the colours of ExpMapA first, so its texture fits
STORY_COLORS["StoryMapD"] = [  # Story maps, shared by every stage: containers, lanterns, piers, palms, the boat
    ("MS_WOOD", "#7C5838"), ("MS_WOOD_DARK", "#4E3824"), ("MS_WOOD_LIGHT", "#A07C50"), ("MS_WOOD_PALE", "#A89474"), ("MS_GREY", "#8E867A"), ("MS_GREY_DARK", "#5E584E"),
    ("MS_GREY_LIGHT", "#ACA496"), ("MS_IRON", "#50545C"), ("MS_IRON_DARK", "#34363E"), ("MS_RUST", "#8C5434"), ("MS_BRASS", "#C89C48"), ("MS_INSIDE", "#2E241C"),
    ("MS_MOSS", "#5E7A42"), ("MS_BOTTLE", "#4E8A66"), ("MS_CREAM", "#DCD2B8"), ("MS_RED", "#B0483C"), ("MS_BLUE", "#5A7C94"), ("MS_BLUE_DARK", "#3E586C"),
    ("MS_BLUE_LIGHT", "#7E9CB0"), ("MS_TEAL", "#4E7E78"), ("MS_TEAL_DARK", "#365A56"), ("MS_TEAL_LIGHT", "#6C9A92"), ("MS_CLOTH", "#8A6E8C"), ("MS_CLOTH_DARK", "#5E4A62"),
    ("MS_ROPE", "#B49C6A"), ("MS_CRATE", "#A07E50"), ("MS_CRATE_DARK", "#6E5434"), ("MS_CRATE_LIGHT", "#BE9A66"), ("MS_STRAW", "#C8AC5C"), ("MS_STRAW_DARK", "#96803E"),
    ("MS_STRAW_LIGHT", "#E0C878"), ("MS_WATER", "#2E5A6C"), ("MS_STONE", "#82848C"), ("MS_STONE_DARK", "#585A62"), ("MS_STONE_LIGHT", "#A2A4AC"), ("MS_ALGAE", "#4C6A3E"),
    ("MS_BARNACLE", "#C6BEA8"), ("MS_BARK", "#86684A"), ("MS_BARK_DARK", "#5C4632"), ("MS_BARK_LIGHT", "#A08060"), ("MS_LEAF", "#4C8A40"), ("MS_LEAF_DARK", "#32662E"),
    ("MS_LEAF_LIGHT", "#74AC50"), ("MS_COCONUT", "#5A3E28"), ("MS_HULL", "#3E6E8C"), ("MS_HULL_DARK", "#2C5068"), ("MS_HULL_LIGHT", "#5888A4"), ("MS_SAIL", "#C8BC9E"),
    ("MS_NET", "#6A7A5A"),
]
STORY_COLORS["StoryMapE"] = STORY_COLORS["ExpMapA"] + [  # buildings of stages 1 and 8: the colours of ExpMapA first, its houses are reused
    ("MT_WHITE", "#E2DED0"), ("MT_WHITE_MID", "#CCC6B4"), ("MT_WHITE_DARK", "#A29C8A"), ("MT_THATCH", "#B8984E"), ("MT_THATCH_DARK", "#8A6E36"), ("MT_THATCH_LIGHT", "#D2B468"),
    ("MT_DRIFT", "#8C8272"), ("MT_DRIFT_DARK", "#645C50"), ("MT_DRIFT_LIGHT", "#A89E8C"), ("MT_FORT", "#988E7C"), ("MT_FORT_DARK", "#6A6256"), ("MT_FORT_LIGHT", "#B2A894"),
    ("MT_FORT_SHADE", "#4C463E"), ("MT_NET", "#7E8E60"), ("MT_NET_DARK", "#56643E"), ("MT_GOLD", "#D8A830"), ("MT_GOLD_DARK", "#A47A20"), ("MT_GOLD_LIGHT", "#F2D060"),
    ("MT_GOLD_GLOW", "#FFC83C"), ("MT_EMBER_GLOW", "#F07A30"), ("MT_KEY_GLOW", "#60D88C"),
]
STORY_COLORS["StoryMapF"] = STORY_COLORS["StoryMapE"] + [  # the town of stage 10: the colours of StoryMapE first, its house builder is reused
    ("TW_STONE", "#A39C8E"), ("TW_STONE_DARK", "#6E685E"), ("TW_STONE_LIGHT", "#C2BBAC"), ("TW_BRICK", "#84503F"), ("TW_BRICK_LIGHT", "#9C6450"),
    ("TW_BRICK_DARK", "#5E3930"), ("TW_TILE", "#7E9484"), ("TW_TILE_LIGHT", "#9CB0A0"), ("TW_TILE_DARK", "#566A5C"), ("TW_PLUM", "#7A5C6C"),
    ("TW_PLUM_LIGHT", "#94748A"), ("TW_PLUM_DARK", "#5A4250"), ("TW_IRON", "#48505A"), ("TW_IRON_DARK", "#2E343C"), ("TW_PIPE", "#6C8A5C"),
    ("TW_PIPE_DARK", "#4A6440"), ("TW_VERDIGRIS", "#6FA08E"), ("TW_WINDOW_GLOW", "#E8B060"), ("TW_CROSS_GLOW", "#50D070"), ("TW_OVEN_GLOW", "#F07A30"),
]
STORY_COLORS["StoryMapJ"] = list(STORY_COLORS["StoryMapF"])  # more of the town of stage 10: the same colours, so the texture of StoryMapF fits
STORY_COLORS["StoryMapK"] = STORY_COLORS["StoryMapF"] + [  # the sewer of stage 10: dark slime
    ("SL_DEEP", "#33491F"), ("SL_DARK", "#40591F"), ("SL_MID", "#557528"), ("SL_LIGHT", "#739238"), ("SL_FOAM", "#A3B566"),
]
STORY_COLORS["StoryMapG"] = [  # Story: small things you carry, find, pull or break
    ("SI_DARK", "#3A3E4A"), ("SI_BLACK", "#20222A"), ("SI_STEEL", "#8C96A2"), ("SI_STEEL_LIGHT", "#BAC4CE"), ("SI_BRASS", "#C49846"), ("SI_BRASS_LIGHT", "#E8C468"), ("SI_BRASS_DARK", "#8E6A2C"),
    ("SI_COPPER", "#C87444"), ("SI_WOOD", "#926240"), ("SI_WOOD_DARK", "#5E4028"), ("SI_LEATHER", "#7E4E32"), ("SI_LEATHER_DARK", "#523222"), ("SI_RED", "#C43A30"), ("SI_RED_LIGHT", "#E66A54"),
    ("SI_RED_DARK", "#8A2822"), ("SI_YELLOW", "#DCAE38"), ("SI_YELLOW_DARK", "#9E7820"), ("SI_BLUE", "#4C82B4"), ("SI_GREEN", "#5E7E62"), ("SI_GREEN_DARK", "#40584A"), ("SI_CREAM", "#E6DCC0"),
    ("SI_CANVAS", "#967042"), ("SI_CANVAS_LIGHT", "#B48E5A"), ("SI_CANVAS_DARK", "#6C4E30"), ("SI_PAPER", "#EEE2C0"), ("SI_PAPER_DARK", "#CEBA8E"), ("SI_INK", "#463C46"), ("SI_GLASS", "#96D2E6"),
    ("SI_RUST", "#8E5232"), ("SI_WATER", "#46A0BE"), ("SI_WATER_LIGHT", "#86CCDC"), ("SI_LAMP_GLOW", "#FFCD6E"), ("SI_RED_GLOW", "#F04636"), ("SI_GREEN_GLOW", "#6EE68C"),
]
STORY_COLORS["StoryMapI"] = [  # Story: the five survivors, footprints and the float of a fishing spot
    ("SV_WHITE", "#EDEBE4"), ("SV_GREY_LIGHT", "#C9CBCF"), ("SV_GREY", "#8E939B"), ("SV_INK", "#2B2A33"), ("SV_CREAM", "#E8DCC0"), ("SV_PAPER", "#F2E8CC"), ("SV_PAPER_DARK", "#CDBB92"),
    ("SV_SKIN", "#F0C6A4"), ("SV_SKIN_DARK", "#D9A683"), ("SV_SKIN_TAN", "#C98F66"), ("SV_SKIN_TAN_DARK", "#AC744E"), ("SV_SKIN_RED", "#E2A583"), ("SV_SKIN_RED_DARK", "#CC8465"),
    ("SV_SKIN_DEEP", "#8A5A3E"), ("SV_SKIN_DEEP_DARK", "#6E442E"), ("SV_SKIN_WARM", "#D9A578"), ("SV_SKIN_WARM_DARK", "#BD865A"), ("SV_MOUTH", "#8E3F3A"), ("SV_BLUSH", "#DE8C70"), ("SV_FRECKLE", "#C98A62"), ("SV_GREASE", "#5B4C48"),
    ("SV_BROWN_DARK", "#3E2A22"), ("SV_HAIR_DARK", "#38292A"), ("SV_HAIR_BROWN", "#5E3E2C"), ("SV_HAIR_BROWN_LIGHT", "#7E5638"), ("SV_HAIR_GINGER", "#C9622E"), ("SV_HAIR_GINGER_DARK", "#9C4622"), ("SV_HAIR_GINGER_LIGHT", "#E28846"),
    ("SV_BEARD", "#C9C2B6"), ("SV_BEARD_DARK", "#A39A8E"), ("SV_RED", "#C43C36"), ("SV_RED_DARK", "#8C2A2C"), ("SV_RED_LIGHT", "#E0655A"), ("SV_BLUE", "#3C6CB4"), ("SV_BLUE_DARK", "#294C86"), ("SV_BLUE_LIGHT", "#6394D2"),
    ("SV_NAVY", "#34415E"), ("SV_YELLOW", "#DDAC38"), ("SV_YELLOW_DARK", "#AE8024"), ("SV_YELLOW_LIGHT", "#F0CC62"), ("SV_DENIM", "#4C6688"), ("SV_DENIM_DARK", "#364C6A"), ("SV_DENIM_LIGHT", "#7C98B8"),
    ("SV_GREEN", "#4C8A58"), ("SV_GREEN_DARK", "#2F6040"), ("SV_GREEN_LIGHT", "#76AE74"), ("SV_TEAL", "#2F8E8C"), ("SV_PURPLE", "#8450A8"), ("SV_PURPLE_DARK", "#5E367E"), ("SV_PURPLE_LIGHT", "#A878CA"),
    ("SV_LEATHER", "#8A5834"), ("SV_LEATHER_DARK", "#583722"), ("SV_TWEED", "#7C6850"), ("SV_TWEED_LIGHT", "#9C8868"), ("SV_WOOD", "#A6764A"), ("SV_ROPE", "#C8AA78"), ("SV_BRASS", "#CFA24C"), ("SV_BRASS_DARK", "#94702E"),
    ("SV_STEEL", "#8E98A4"), ("SV_STEEL_LIGHT", "#C2CBD4"), ("SV_GLASS", "#5C9CB4"), ("SV_GLASS_LIGHT", "#A6DAE6"), ("SV_FISH", "#7FA0B2"), ("SV_FISH_DARK", "#4C6C82"), ("SV_FOAM", "#B4DCE0"), ("SV_LAMP_GLOW", "#FFC864"),
]
STORY_COLORS["AttachPreview"] = STORY_COLORS["Weapons"]
STORY_COLORS["Keeper"] = STORY_COLORS["Smithy"]  # the ghost fisherman: the colours of the smithy, so its texture fits


def use_story_palette(name):
    """Call this before importing the shape modules: they copy COLORS."""
    kept = [] if name in ("Chests", "Weapons", "Attachments", "AttachPreview", "BossSpecial") or name.startswith(("Island", "Defense", "StoryMap", "ExpMap")) else [(n, c) for n, c in PALETTE if not n.startswith(STORY_DROP)]
    PALETTE[:] = kept + STORY_COLORS[name]
    assert len(PALETTE) <= GRID * GRID
    COLORS.clear()
    COLORS.update({n: i for i, (n, _) in enumerate(PALETTE)})
    GLOWING.intersection_update(COLORS)
    GLOWING.update(n for n in COLORS if n.endswith("_GLOW") and n not in ("GREEN_GLOW", "ORANGE_GLOW"))


rng = random.Random(11)


def reseed(seed):
    rng.seed(seed)


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


# --- Colour functions (i, j, k) -> colour ------------------------------------------------------
def solid(c):
    return lambda i, j, k: c


def ramp(levels, jitter=0.18):
    """levels: [(top_k, colour), ...] from low to high; the borders are ragged."""
    def fn(i, j, k):
        kk = k + (rng.choice((-1, 1)) if rng.random() < jitter else 0)
        for top, c in levels:
            if kk < top:
                return c
        return levels[-1][1]
    return fn


def planks(width, colors, axis=0):
    """Planks with dark seams along `axis` (0 = x, 1 = y, 2 = z)."""
    def fn(i, j, k):
        v = (i, j, k)[axis]
        if v % width == 0:
            return COLORS["WOOD_DARK"]
        return colors[(v // width) % len(colors)]
    return fn


# --- Shapes ------------------------------------------------------------------------------------
def box(vox, i0, i1, j0, j1, k0, k1, fn):
    if not callable(fn):
        fn = solid(fn)
    for k in range(k0, k1 + 1):
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                vox[(i, j, k)] = fn(i, j, k)


def ellipsoid(vox, center, radii, fn, keep=None):
    cx, cy, cz = center
    rx, ry, rz = radii
    for k in range(math.floor(cz - rz), math.ceil(cz + rz)):
        for j in range(math.floor(cy - ry), math.ceil(cy + ry)):
            for i in range(math.floor(cx - rx), math.ceil(cx + rx)):
                d = ((i + .5 - cx) / rx) ** 2 + ((j + .5 - cy) / ry) ** 2 + ((k + .5 - cz) / rz) ** 2
                if d <= 1 and (keep is None or keep(i, j, k)):
                    vox[(i, j, k)] = fn(i, j, k)


def limb(vox, i0, i1, j0, j1, top, length, fn, slope=0.0, side=0.0):
    """A limb going down from `top`; every step it shifts `slope` forwards (-Y) and `side` in X."""
    for n in range(length):
        dj, di = -int(round(n * slope)), int(round(n * side))
        box(vox, i0 + di, i1 + di, j0 + dj, j1 + dj, top - n, top - n, fn)
    return -int(round((length - 1) * slope)), int(round((length - 1) * side))


def hang(vox, i, j, k, length, c):
    for n in range(length):
        vox[(i, j, k - n)] = c


def paint(vox, points, c):
    """Recolours voxels that exist."""
    for p in points:
        if p in vox:
            vox[p] = c


def speckle(vox, c, chance, test=lambda i, j, k: True):
    for p in list(vox):
        if test(*p) and rng.random() < chance:
            vox[p] = c


def mirror(vox):
    """The same shape on the other side of the body."""
    return {(-i - 1, j, k): c for (i, j, k), c in vox.items()}


def front_of(vox):
    """(i, k) -> the front-most j."""
    front = {}
    for (i, j, k) in vox:
        front[(i, k)] = min(j, front.get((i, k), 999))
    return front


def cracks(vox, c, count, length, test=lambda i, j, k: True):
    """Thin random cracks over the surface."""
    around = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    surface = sorted(p for p in vox if test(*p) and any(tuple(p[n] + d[n] for n in range(3)) not in vox for d in around))
    inside = set(surface)
    for _ in range(count):
        if not surface:
            return
        p = rng.choice(surface)
        direction = rng.choice(around)
        for _ in range(length):
            vox[p] = c
            if rng.random() < .45:
                direction = rng.choice(around)
            q = tuple(p[n] + direction[n] for n in range(3))
            if q not in inside:
                options = [tuple(p[n] + d[n] for n in range(3)) for d in around]
                options = [o for o in options if o in inside and vox[o] != c]
                if not options:
                    break
                q = rng.choice(options)
            p = q


def tube(vox, points, fn):
    """A round, bending limb through points (i, j, k, radius)."""
    for a, b in zip(points, points[1:]):
        steps = max(1, math.ceil(max(abs(a[n] - b[n]) for n in range(3))))
        for s in range(steps + 1):
            i, j, k, r = (a[n] + (b[n] - a[n]) * s / steps for n in range(4))
            ellipsoid(vox, (i, j, k), (r, r, r), fn)


def crystal(vox, base, tip, width, fn):
    """A pointed crystal or spike from base (i, j, k) to tip."""
    tube(vox, [(*base, width), (*[base[n] * .4 + tip[n] * .6 for n in range(3)], width * .8), (*tip, .9)], fn)


# --- Greedy meshing: merges same-coloured faces ---------------------------------------------------
DIRS = [(0, -1), (0, 1), (1, -1), (1, 1), (2, -1), (2, 1)]
CYCLIC = {(0, 1, 2), (1, 2, 0), (2, 0, 1)}


def greedy(vox):
    quads = []
    for d, s in DIRS:
        u, v = [x for x in range(3) if x != d]
        slices = {}
        for p, c in vox.items():
            n = list(p)
            n[d] += s
            if tuple(n) not in vox:
                slices.setdefault(p[d] + (1 if s > 0 else 0), {})[(p[u], p[v])] = c
        for w, mask in slices.items():
            done = set()
            for key in sorted(mask):
                if key in done:
                    continue
                c = mask[key]
                a0, b0 = key
                a1, b1 = a0, b0

                def free(a, b):
                    return mask.get((a, b)) == c and (a, b) not in done
                while free(a1 + 1, b0):
                    a1 += 1
                while all(free(a, b1 + 1) for a in range(a0, a1 + 1)):
                    b1 += 1
                done.update((a, b) for a in range(a0, a1 + 1) for b in range(b0, b1 + 1))
                corners = []
                for aa, bb in [(a0, b0), (a1 + 1, b0), (a1 + 1, b1 + 1), (a0, b1 + 1)]:
                    pt = [0, 0, 0]
                    pt[d], pt[u], pt[v] = w, aa, bb
                    corners.append(tuple(pt))
                if ((d, u, v) in CYCLIC) == (s < 0):
                    corners.reverse()
                quads.append((corners, c))
    return quads


def make_object(name, vox, joint, voxel, offset, mat, collection):
    """joint: pivot in voxels; offset: where the character's feet stand (studs)."""
    index, verts, faces, cols = {}, [], [], []
    for corners, c in greedy(vox):
        face = []
        for pt in corners:
            if pt not in index:
                index[pt] = len(verts)
                verts.append(tuple((pt[n] - joint[n]) * voxel for n in range(3)))
            face.append(index[pt])
        faces.append(face)
        cols.append(c)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="UVMap")
    for poly, c in zip(me.polygons, cols):
        x, y = c % GRID, c // GRID
        for li, (a, b) in zip(poly.loop_indices, [(.35, .35), (.65, .35), (.65, .65), (.35, .65)]):
            uv.data[li].uv = ((x + a) / GRID, (y + b) / GRID)
        poly.use_smooth = False
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = tuple(joint[n] * voxel + offset[n] for n in range(3))
    collection.objects.link(ob)
    return ob, len(faces) * 2


def save_palette(path, palette=PALETTE, name="Enemies_texture"):
    size = GRID * CELL
    rows = []
    for y in range(GRID):
        row = []
        for x in range(GRID):
            c = y * GRID + x
            row += [*(hex_rgb(palette[c][1]) if c < len(palette) else (0, 0, 0)), 1.0] * CELL
        rows.append(row)
    img = bpy.data.images.new(name, size, size, alpha=False)
    img.pixels = [v for row in rows for _ in range(CELL) for v in row]
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img
