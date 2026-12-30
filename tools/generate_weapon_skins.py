# Draws the weapon skins of the Robux shop (Config/Skins): copies of the weapon palette
# (assets/models/weapons/Weapons_texture.png) in other colours, so every weapon and attachment can wear
# every skin without a new model. Run with a Python that has numpy (the one inside Blender):
#   python tools/generate_weapon_skins.py   ->  assets/textures/skins/<id>.png
# Upload them (Studio, upload_image) and put the ids in Config/Skins.
import os, re, struct, zlib
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "assets/models/weapons/Weapons_texture.png")
OUT = os.path.join(ROOT, "assets/textures/skins")

# Per skin and material: light, middle, dark. Not named = as it was. Hands, lens and lamp never change.
SKINS = {
    # for sale
    "Navy": dict(STEEL="#E9EEF5 #B9C6D8 #7E90AB", BLACK="#33598F #234272 #152B50", WOOD="#F2EFE6 #D3CDBD #9C9482", ROPE="#E05548 #B8322C #7C1D1C", COPPER="#F0C860 #C99A36 #83601D", GREEN="#33598F #234272 #152B50", SAND="#F2EFE6 #D3CDBD #9C9482"),
    "Forest": dict(STEEL="#A6B38A #75845A #4A5638", BLACK="#55663B #3C4B29 #26311A", WOOD="#A87B45 #7C5629 #4F3517", ROPE="#CDBB7A #A08D50 #6B5C30", COPPER="#8FA85A #66803A #3F5222", GREEN="#7FA04A #587530 #35491B", SAND="#C9AE6E #9C814A #66522B"),
    "Ice": dict(STEEL="#F4FCFF #BFE6F7 #7FB9DA", BLACK="#7CC4EA #4A94C6 #29618F", WOOD="#D8F3FF #9AD4F0 #5C9FC8", ROPE="#FFFFFF #DCEBF5 #A5BFD2", COPPER="#A9F1FF #5CD0EE #2C8DB4", GREEN="#7CC4EA #4A94C6 #29618F", SAND="#F4FCFF #BFE6F7 #7FB9DA"),
    "Ghost": dict(STEEL="#D9FFEF #8FE0C0 #4C9A82", BLACK="#4B5A6E #313C4E #1D2532", WOOD="#6E7F92 #4B5A6E #2E3848", ROPE="#B6FFDD #6BE0AE #379873", COPPER="#8CFFD2 #3FD69C #1F8A63", GREEN="#5E7488 #415266 #283444", SAND="#C9D6DE #93A4B0 #5E6D79"),
    "Lava": dict(STEEL="#FFB43C #F2701A #A83408", BLACK="#4A3432 #2E1F1F #1A1112", WOOD="#5B3A32 #3B2420 #221312", ROPE="#FFD75A #FF9A22 #D2540E", COPPER="#FF8A2A #E8480F #9A2206", GREEN="#4A3432 #2E1F1F #1A1112", SAND="#FF9A3A #DB5312 #8A2A08"),
    "Gold": dict(STEEL="#FFF2B0 #F5CC4E #C08A1E", BLACK="#F2C53F #D09C22 #8E6512", WOOD="#FFFBEE #EADFC4 #B6A67F", ROPE="#FFFFFF #F1EAD8 #C2B797", COPPER="#FFE27A #E3AE2C #9C6E14", GREEN="#F2C53F #D09C22 #8E6512", SAND="#FFF2B0 #F5CC4E #C08A1E"),
    # only in a weapon pack
    "Sailor": dict(STEEL="#F6F3E8 #CFD4DA #8C97A6", BLACK="#2F6DA8 #1F4E80 #123355", WOOD="#D94B40 #AE2D28 #701A1A", ROPE="#FFFFFF #E4E0D4 #AAA493", COPPER="#F0C860 #C99A36 #83601D", GREEN="#2F6DA8 #1F4E80 #123355", SAND="#D94B40 #AE2D28 #701A1A"),
    "Skipper": dict(STEEL="#D9C08A #A98A54 #6D5630", BLACK="#3F7A74 #285752 #173632", WOOD="#A35E33 #7A4020 #4C2511", ROPE="#F0DEB0 #CDB67E #8F7A4A", COPPER="#6FC7A8 #3E9A7C #22614D", GREEN="#3F7A74 #285752 #173632", SAND="#D9C08A #A98A54 #6D5630"),
    "Helmsman": dict(STEEL="#C9CFDC #8E97AB #555E73", BLACK="#6E3FA0 #4C2776 #2E1549", WOOD="#35323F #24222C #15141B", ROPE="#D9A9FF #A968E0 #6B3A9A", COPPER="#C98BFF #9448DC #5B2391", GREEN="#6E3FA0 #4C2776 #2E1549", SAND="#C9CFDC #8E97AB #555E73"),
    "Captain": dict(STEEL="#F7DE8C #D2A640 #8B6820", BLACK="#26375E #172442 #0C1427", WOOD="#8E2F33 #651C22 #3C0F14", ROPE="#FFFFFF #E6E1D3 #A9A28E", COPPER="#FFE27A #D8A62E #916A18", GREEN="#26375E #172442 #0C1427", SAND="#8E2F33 #651C22 #3C0F14"),
    "Keeper": dict(STEEL="#FFFFFF #DDE1E6 #9AA2AD", BLACK="#D83A32 #A9221F #6B1214", WOOD="#FFFFFF #E3E0D8 #A8A397", ROPE="#FFE27A #F2B82E #A97814", COPPER="#FFE27A #F2B82E #A97814", GREEN="#D83A32 #A9221F #6B1214", SAND="#FFFFFF #DDE1E6 #9AA2AD"),
    "Legend": dict(STEEL="#FFEFA0 #F2BE38 #AE7616", BLACK="#3A1F45 #26122F #15081C", WOOD="#FF5C8A #D42A60 #851539", ROPE="#FFF6D0 #F5D877 #B9932F", COPPER="#FFE27A #F0AE24 #A06A10", GREEN="#3A1F45 #26122F #15081C", SAND="#FFEFA0 #F2BE38 #AE7616"),
    # pass VIP
    "Vip": dict(STEEL="#FFE9A0 #E3B540 #94701E", BLACK="#3B3B42 #26262C #141418", WOOD="#35323A #222026 #121114", ROPE="#FFFFFF #EDE6D2 #B5AA8C", COPPER="#FFF0B8 #F0C552 #A87F24", GREEN="#3B3B42 #26262C #141418", SAND="#FFE9A0 #E3B540 #94701E"),
}

def rgb(text): return tuple(int(text[i:i + 2], 16) for i in (1, 3, 5))

def helpers():
    text = open(os.path.join(ROOT, "assets/ui/build.py"), encoding="utf8").read()
    space = {"struct": struct, "zlib": zlib, "np": np}
    exec(text[text.index("def read_png"):text.index("cells = []")], space)
    return space["read_png"], space["write_png"]

kit = open(os.path.join(ROOT, "assets/blender/voxel_kit.py"), encoding="utf8").read()
start = kit.index('    "Weapons": [')
palette = dict(re.findall(r'\("W_(\w+)", "(#\w+)"\)', kit[start:kit.index("\n    ],", start)]))
read_png, write_png = helpers()
source = read_png(SOURCE)[:, :, :3]
os.makedirs(OUT, exist_ok=True)
for name, materials in SKINS.items():
    image = source.copy()
    for material, shades in materials.items():
        for key, shade in zip((material + "_LIGHT", material, material + "_DARK"), shades.split()):
            cell = (source == rgb(palette[key])).all(axis=2)
            assert cell.sum() == 256, (name, key, cell.sum()) # one cell of 16 x 16
            image[cell] = rgb(shade)
    write_png(os.path.join(OUT, name + ".png"), image)
print(len(SKINS), "skins in", OUT)
