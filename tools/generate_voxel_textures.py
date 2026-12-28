# Draws the voxel textures of the ground and walls (assets/textures/*.png, 512x512, grey: the colour of
# the part tints them). One picture is 8x8 voxels and repeats without a seam. Uploaded by hand; the ids
# are in src/shared/Config/VoxelMaterials.luau. Also writes src/world/VoxelMaterials.model.json from that
# file: the MaterialVariants (a script of the game may not make those), which every *.project.json puts
# in MaterialService. Run with a Python that has numpy (the one of Blender).
import json, os, re, struct, zlib
import numpy as np

N, CELLS = 512, 8
T = N // CELLS
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures")

def save(name, image):
    data = (np.clip(image, 0, 1) * 255).astype(np.uint8)
    if data.ndim == 2: data = np.repeat(data[:, :, None], 3, axis=2)
    n = data.shape[2]
    rows = np.concatenate([np.zeros((N, 1), np.uint8), data.reshape(N, N * n)], axis=1).tobytes()
    chunk = lambda kind, body: struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2 if n == 3 else 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))

def block(image, x, y, w, h, shade, edge=3, light=1.08, dark=0.8):
    """One voxel (pixels, wraps round the border) with a light upper left and a dark lower right edge."""
    piece = np.full((h, w), shade)
    piece[:edge, :] = piece[:, :edge] = shade * light
    piece[-edge:, :] = piece[:, -edge:] = shade * dark
    image[np.ix_(np.arange(y, y + h) % N, np.arange(x, x + w) % N)] = piece

def soil(rng):
    image = np.zeros((N, N))
    for j in range(CELLS):
        for i in range(CELLS):
            block(image, i * T, j * T, T, T, rng.choice([1, .96, .92, .92, .87, .82]), 2, 1.05, .88)
    return image

def rock(rng):
    image = np.zeros((N, N)); taken = np.zeros((CELLS, CELLS), bool)
    for j in range(CELLS):
        for i in range(CELLS):
            if taken[j, i]: continue
            w, h = rng.choice([(1, 1), (1, 1), (2, 1), (2, 2), (1, 2), (3, 1)])
            spots = [((j + b) % CELLS, (i + a) % CELLS) for a in range(w) for b in range(h)]
            if any(taken[s] for s in spots): w = h = 1; spots = [(j, i)]
            for s in spots: taken[s] = True
            block(image, i * T, j * T, w * T, h * T, rng.choice([.98, .92, .86, .8, .74]), 4, 1.1, .74)
    return image

def brick(rng):
    image = np.zeros((N, N))
    for j in range(CELLS):
        for i in range(CELLS // 2):
            block(image, i * 2 * T + (j % 2) * T, j * T, 2 * T, T, rng.choice([1, .94, .88, .82]), 4, 1.05, .62)
    return image

def cobble(rng):
    image = np.zeros((N, N))
    for j in range(CELLS):
        for i in range(CELLS):
            block(image, i * T + (j % 2) * T // 2, j * T, T, T, rng.choice([1, .92, .86, .8, .74]), 5, 1.06, .66)
    return image

def planks(rng):
    image = np.zeros((N, N))
    for j in range(CELLS):
        start = int(rng.integers(0, 8))
        for i in range(2):
            shade = rng.choice([1, .95, .9, .84])
            x = (start + i * 4) * T
            block(image, x, j * T, 4 * T, T, shade, 3, 1.05, .68)
            for _ in range(5):  # grain, a quarter of a voxel high
                a, q, l = int(rng.integers(1, 12)), int(rng.integers(0, 4)), int(rng.integers(3, 6))
                l = min(l, 15 - a)
                rows, cols = np.arange(j * T + q * T // 4, j * T + (q + 1) * T // 4) % N, np.arange(x + a * T // 4, x + (a + l) * T // 4) % N
                image[np.ix_(rows, cols)] *= .92
    return image

def plates(rng):
    image = np.zeros((N, N))
    for j in range(CELLS // 2):
        for i in range(CELLS // 2):
            x, y = i * 2 * T, j * 2 * T
            block(image, x, y, 2 * T, 2 * T, rng.choice([1, .96, .92, .88]), 4, 1.05, .74)
            for a in (12, 2 * T - 22):
                for b in (12, 2 * T - 22): block(image, x + a, y + b, 10, 10, .8, 2, 1.2, .8)
    return image

def tiles(rng):
    image = np.zeros((N, N))
    for j in range(CELLS // 2):
        for i in range(CELLS // 2):
            shade = rng.choice([1, .96, .92, .88])
            for a in range(2):
                for b in range(2): block(image, (i * 2 + a) * T, (j * 2 + b) * T, T, T, shade * rng.choice([1, .97]), 2, 1.02, .95)
            image[j * 2 * T:j * 2 * T + 4, i * 2 * T:(i * 2 + 2) * T] *= .8
            image[j * 2 * T:(j * 2 + 2) * T, i * 2 * T:i * 2 * T + 4] *= .8
    return image

def lava(rng):
    image = np.zeros((N, N))
    for j in range(CELLS):
        for i in range(CELLS):
            hot = rng.random() < .3
            block(image, i * T, j * T, T, T, rng.choice([1, .9]) if hot else rng.choice([.42, .34, .28]), 3, 1.1, .8)
    return image

def water(rng):
    """White voxels with a changing transparency: laid over the sea twice, moving in two directions."""
    alpha = np.zeros((N, N))
    for j in range(CELLS):
        for i in range(CELLS):
            block(alpha, i * T, j * T, T, T, rng.choice([0, 0, 0, .1, .2, .34, .5]), 2, 1.1, .8)
    return np.dstack([np.ones((N, N, 3)), alpha])

def cube(rng):
    """One white block with a light and a dark edge: the picture of every particle (VoxelMaterials.particle)."""
    image = np.zeros((N, N, 4)); a, b, e = N // 16, N - N // 16, N // 9
    image[a:b, a:b] = (.9, .9, .9, 1)
    image[a:a + e, a:b, :3] = 1; image[a:b, a:a + e, :3] = 1
    image[b - e:b, a:b, :3] = .7; image[a:b, b - e:b, :3] = .7
    return image

ENUM = {"Grass": 1280, "LeafyGrass": 1284, "Sand": 1296, "Ground": 1360, "Mud": 1344, "Snow": 1328, "Asphalt": 1376, "Salt": 1392,
        "Rock": 896, "Slate": 800, "Basalt": 788, "Granite": 832, "Limestone": 820, "Sandstone": 912, "Ice": 1536, "Glacier": 1552,
        "Brick": 848, "Cobblestone": 880, "Pebble": 864, "Wood": 512, "WoodPlanks": 528, "Metal": 1088, "DiamondPlate": 1056,
        "CorrodedMetal": 1040, "Foil": 1072, "Concrete": 816, "Pavement": 836, "Marble": 784, "CrackedLava": 804, "Fabric": 1312}  # Enum.Material

def write_variants():
    root = os.path.dirname(os.path.dirname(OUT))
    text = open(os.path.join(root, "src", "shared", "Config", "VoxelMaterials.luau"), encoding="utf-8").read()
    patterns = {n: (tex, float(studs)) for n, tex, studs in re.findall(r'(\w+) = \{ texture = "([^"]+)", studs = ([\d.]+) \}', text)}
    materials = re.findall(r'(\w+) = "(\w+)"', text[text.index("	materials = {"):text.index("	-- The sea")])
    children = [{"Name": "Voxel" + name, "ClassName": "MaterialVariant", "Properties": {"BaseMaterial": {"Enum": ENUM[name]},
        "ColorMap": patterns[pattern][0], "StudsPerTile": patterns[pattern][1], "MaterialPattern": {"Enum": 0}}} for name, pattern in materials]
    with open(os.path.join(root, "src", "world", "VoxelMaterials.model.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"ClassName": "Folder", "Children": children}, f, indent=1); f.write("\n")

if __name__ == "__main__":
    write_variants()
    os.makedirs(OUT, exist_ok=True)
    for n, draw in enumerate((soil, rock, brick, cobble, planks, plates, tiles, lava, water, cube)):
        save(draw.__name__, draw(np.random.default_rng(40 + n)))
    print("done")
