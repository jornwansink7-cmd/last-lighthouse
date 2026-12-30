# Pictures for the products and passes of the Robux shop (Config/Shop): 512x512 in assets/products, one
# per item id, made from the game's own models.
#   blender -b --factory-startup --python assets/blender/product_icons.py [-- Id Id ...]
# Roblox may cut a picture to a circle, so everything stays inside the brass ring.
import json
import math
import os
import re
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

ASSETS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(os.path.dirname(ASSETS), "src", "shared", "Config")
OUT = os.path.join(ASSETS, "products")
SIZE = 512
FILL = .74  # part of the picture the models fill

TIERS = {"E": "#78BE6E", "D": "#3CAFA5", "C": "#468CEB", "B": "#7864F0", "A": "#C355E6", "S": "#F5AA28", "SS": "#FF5F2D", "SSS": "#FF326E"}
RARITIES = {"Uncommon": "#6EC85A", "Rare": "#468CEB", "Epic": "#AA5AE6", "Legendary": "#F5AA28", "Mythic": "#EB3C5A"}
NAVY, NIGHT, SEA, RED, GREEN, PURPLE, SAND = "#35538A", "#22304E", "#3F8FB4", "#A8433C", "#4C8A55", "#6A4C9A", "#B98F4E"
RAYS = ("#FF785F", "#FFAF50", "#7DFF8C", "#6EB4FF", "#BE82FF", "#FF8CD2")


def rgb(text):
    return [int(text[n:n + 2], 16) / 255 for n in (1, 3, 5)]


def linear(text):
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in rgb(text)) + (1,)


# --- Models ------------------------------------------------------------------------------------------------
sets, materials = {}, {}


def load(path):
    """An exported set: its sizes, its palette and per model the triangles in studs from its feet."""
    if path not in sets:
        base = os.path.join(ASSETS, "models", path)
        info = json.load(open(base + "_parts.json"))
        before = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=base + ".fbx")
        obs = [o for o in bpy.data.objects if o not in before]
        bpy.context.view_layer.update()
        found = {}
        for ob in obs:
            if ob.type != "MESH":
                continue
            role, part = ob.name.split(".")[0].rsplit("_", 1)
            size = info[role]["parts"][part]["size"]
            points = [ob.matrix_world @ v.co for v in ob.data.vertices]
            scale = (max(p.x for p in points) - min(p.x for p in points)) / size[0]
            mesh = ob.data.copy()
            mesh.transform(Matrix.Translation((-info[role]["x"], 0, 0)) @ Matrix.Scale(1 / scale, 4) @ ob.matrix_world)
            found.setdefault(role, {})[part] = mesh
        for ob in obs:
            bpy.data.objects.remove(ob)
        sets[path] = (info, found, base + "_texture.png")
    return sets[path]


def material(texture=None, glow=None, paint=None):
    key = texture or glow or paint + "paint"
    if key not in materials:
        mat = bpy.data.materials.new("Icon")
        mat.use_nodes = True
        tree = mat.node_tree
        shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Roughness"].default_value = .65
        if texture:
            image = tree.nodes.new("ShaderNodeTexImage")
            image.image = bpy.data.images.load(texture)
            image.interpolation = "Closest"
            tree.links.new(image.outputs[0], shader.inputs["Base Color"])
        elif paint:
            shader.inputs["Base Color"].default_value = linear(paint)
        else:
            shader.inputs["Base Color"].default_value = linear(glow)
            shader.inputs["Emission Color"].default_value = linear(glow)
            shader.inputs["Emission Strength"].default_value = .75
        materials[key] = mat
    return materials[key]


def model(path, role, at=(0, 0, 0), scale=1.0, turn=0, only=None, texture=None, glow=None, grip=False):
    """Puts a model at `at` (Blender: x right for the viewer is -x of the game; front = -y)."""
    info, found, palette = load(path)
    parts = info[role]["parts"]
    move = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(scale, 4)
    if grip:  # from the grip point (or the origin of an attachment) instead of the feet
        x, y, z = parts["Body"]["joint"]
        move = move @ Matrix.Translation((x, -z, -y))
    for part, mesh in found[role].items():
        if only and part not in only:
            continue
        ob = bpy.data.objects.new(role + part, mesh.copy())
        ob.data.materials.clear()
        color = parts[part]["color"]
        ob.data.materials.append(material(glow=glow or color) if color else material(texture=texture or palette))
        ob.matrix_world = move
        bpy.context.scene.collection.objects.link(ob)


mounts = open(os.path.join(CONFIG, "AttachmentMounts.luau"), encoding="utf8").read()


def weapon(name, skin=None, tier="C", slot=None, rarity=None, at=(0, 0, 0), scale=1.0):
    texture = os.path.join(ASSETS, "textures", "skins", skin + ".png") if skin else None
    model("weapons/Weapons", name, at, scale, texture=texture, glow=TIERS[tier], grip=True)
    if slot:
        line = re.search(r"\t%s = \{(.*)\}" % name, mounts).group(1)
        x, y, z = map(float, re.search(slot + r" = v3\(([^)]*)\)", line).group(1).split(","))
        spot = Vector(at) + Vector((-x, z, y)) * scale
        model("weapons/Attachments", "Attachment" + slot, spot, scale, texture=texture, glow=RARITIES[rarity], grip=True)


# --- The pictures: (id, colour behind it, view (turn, height in degrees), what stands there) ----------------
SIDE = (68, 14)
HEARTS = (-24, 14)
FRONT = (-28, 16)


def pack(*args, pet=None):
    def draw():
        weapon(*args)
        if pet:
            model("lobby/IslandM", pet, (1.1, -.7, -1.75), .5, turn=62)
    return draw


def skin(name):
    return lambda: weapon("StormRifle", name, "C")


def pet(name):
    return lambda: model("lobby/IslandM", name)


def heart(*spots):
    def draw():
        for x, z, scale in spots:
            model("lobby/IslandM", "SupportBoard", (x, 0, z - 10.2 * scale), scale, only=("Heart",))
    return draw


def more_space():
    model("lobby/Chests", "ChestLighthouse")
    for n, (slot, rarity) in enumerate((("Sight", "Rare"), ("Barrel", "Epic"), ("Magazine", "Legendary"))):
        model("weapons/Attachments", "Attachment" + slot, ((n - 1) * 1.7, -.6, 3.3 + (n == 1) * 1.3), 2.6, turn=50, glow=RARITIES[rarity], grip=True)


def stand_up():
    model("story/StoryMapI", "SurvivorBram")
    model("lobby/IslandM", "SupportBoard", (0, 0, 6.8 - 10.2 * .8), .8, only=("Heart",))


# Things that are no model in the game: blocks of one colour, {(x, y, z): colour}; y is depth, front = -y.
def blocks(vox, at=(0, 0, 0), size=.2, turn=0, tilt=0):
    for color in sorted(set(vox.values())):
        verts, faces = [], []
        for (i, j, k), c in vox.items():
            if c != color:
                continue
            for axis in range(3):
                for side in (0, 1):
                    near = [i, j, k]
                    near[axis] += side * 2 - 1
                    if tuple(near) in vox:
                        continue
                    a, b = (axis + 1) % 3, (axis + 2) % 3
                    corners = []
                    for da, db in ((0, 0), (1, 0), (1, 1), (0, 1)) if side else ((0, 0), (0, 1), (1, 1), (1, 0)):
                        p = [i, j, k]
                        p[axis] += side
                        p[a] += da
                        p[b] += db
                        corners.append(tuple(v * size for v in p))
                    faces.append(tuple(range(len(verts), len(verts) + 4)))
                    verts += corners
        mesh = bpy.data.meshes.new("Blocks")
        mesh.from_pydata(verts, [], faces)
        mesh.materials.append(material(paint=color))
        ob = bpy.data.objects.new("Blocks", mesh)
        ob.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X")
        bpy.context.scene.collection.objects.link(ob)


GOLD, GOLD_RIM, GOLD_MARK = "#F0B53C", "#C27F1E", "#FFE28A"


def coin():
    """A round coin standing up, with a little lighthouse on it."""
    vox = {}
    for i in range(-7, 7):
        for k in range(-7, 7):
            r = math.hypot(i + .5, k + .5)
            if r < 7.1:
                for j in (-1, 0):
                    vox[(i, j, k)] = GOLD_RIM if r > 5.6 else GOLD
                if r > 5.6:
                    vox[(i, -2, k)] = GOLD_RIM
    for i, k in [(i, k) for k in range(-4, 2) for i in (-1, 0)] + [(i, -4) for i in (-2, 1)] + [(i, 2) for i in (-2, -1, 0, 1)] + [(-1, 3), (0, 3)]:
        vox[(i, -2, k)] = GOLD_MARK
    return vox


def coins(*spots):
    def draw():
        for x, y, z, turn, tilt in spots:
            blocks(coin(), (x, y, z), .2, turn, tilt)
    return draw


def sack():
    vox = {}
    for k in range(0, 17):
        wide = 7.4 - .055 * (k - 5) ** 2 if k < 13 else 3.2 if k == 13 else 4.4 + (k - 14) * .7
        for i in range(-9, 9):
            for j in range(-9, 9):
                if math.hypot(i + .5, j + .5) < wide:
                    vox[(i, j, k)] = "#8E3B34" if k == 13 else "#C39A63" if (i * 3 + j + k * 5) % 7 else "#B08850"
    blocks(vox, size=.22)
    blocks({(i, -1 if j else 0, k): c for (i, j, k), c in coin().items() if j > -2 or c != GOLD_RIM}, (0, -1.75, 1.35), .13)
    for x, y, turn in ((-.55, -.1, 25), (.5, .2, -30), (0, -.5, 5)):
        blocks(coin(), (x, y, 4.1), .11, turn, -20)
    coins((-1.7, -1.2, .16, 20, 90), (1.6, -1.6, .16, 0, 90), (1.8, -1.4, .5, 40, 90))()


def coin_chest():
    model("lobby/Chests", "ChestPirate", scale=1.25)
    coins((-2.3, -2.6, 1.4, 18, -14), (2.2, -2.9, 1.4, -20, -14), (0, -3.6, .2, 0, 90), (.3, -3.4, .6, 30, 90))()


def scrap(*spots):
    def draw():
        for role, x, y, z, scale, turn in spots:
            model("expedition/ExpMapA", role, (x, y, z), scale, turn)
    return draw


# What a potion does, on the front of its bottle.
SIGNS = {
    "Strength": ("...#...", "..###..", ".##.##.", "##.#.##", "..###..", ".##.##."),
    "Health": (".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."),
    "Coins": ("..###..", ".#...#.", "#..#..#", "#..#..#", ".#...#.", "..###.."),
    "Scrap": ("..###..", ".#####.", "##...##", "##...##", ".#####.", "..###.."),
    "Luck": (".##.##.", ".##.##.", "...#...", ".##.##.", ".##.##.", "...#..."),
}


def potion(kind, color, light):
    def draw():
        vox = {}
        for k in range(0, 12):
            edge = min(k, 11 - k)
            wide = 5 + min(edge, 2)
            for i in range(-wide, wide + 1):
                for j in range(-3, 4):
                    if abs(j) == 3 and abs(i) > wide - 2:
                        continue
                    vox[(i, j, k)] = light if k == 10 or (i <= -5 and k in (7, 8)) else color
        for k in range(12, 16):
            for i in range(-2, 3):
                for j in range(-2, 3):
                    if abs(i) + abs(j) < 4:
                        vox[(i, j, k)] = "#BFE0E6" if k < 15 else "#DEB062"
        for k in range(16, 19):
            for i in range(-1, 2):
                for j in range(-1, 2):
                    vox[(i, j, k)] = "#A5723E"
        for row, line in enumerate(SIGNS[kind]):
            for n, mark in enumerate(line):
                if mark == "#":
                    vox[(n - 3, -4, 8 - row)] = "#FFF3D2"
        blocks(vox)
    return draw


ICONS = [
    ("CoinsHandful", NAVY, FRONT, coins((-1.3, 0, 0, -8, 0), (1.35, .5, -.2, 14, 0), (0, -.9, -1.3, 0, -8))),
    ("CoinsBag", GREEN, FRONT, sack),
    ("CoinsChest", PURPLE, FRONT, coin_chest),
    ("ScrapTray", SEA, FRONT, scrap(("ScrapPile", 0, 0, 0, 1, 0))),
    ("ScrapCrate", RED, FRONT, scrap(("ScrapCrate", 0, 0, 0, 1, 0))),
    ("ScrapLoad", NAVY, FRONT, scrap(("ScrapCrate", -1.6, .4, 0, 1, 12), ("ScrapCrate", 1.9, .8, 0, 1, -8), ("ScrapPile", .2, -2.4, 0, .8, 0))),
    ("PotionStrength", NAVY, FRONT, potion("Strength", "#C43E34", "#EE7A66")),
    ("PotionHealth", GREEN, FRONT, potion("Health", "#D6689C", "#F3A3C6")),
    ("PotionCoins", PURPLE, FRONT, potion("Coins", "#E2AC3A", "#FFD97A")),
    ("PotionScrap", SAND, FRONT, potion("Scrap", "#4884BE", "#86B8E6")),
    ("PotionLuck", RED, FRONT, potion("Luck", "#4FA24D", "#8FD986")),
    ("MoreSpace", SAND, FRONT, more_space),
    ("Vip", NIGHT, SIDE, skin("Vip")),
    ("StandUp", GREEN, FRONT, stand_up),
    ("RepairLighthouse", SEA, FRONT, lambda: model("lobby/IslandD", "Lighthouse")),
    ("PackBeach", SAND, SIDE, pack("CompactSMG", None, "E", "Magazine", "Uncommon")),
    ("PackFisher", SEA, SIDE, pack("PumpShotgun", None, "D", "Barrel", "Uncommon")),
    ("PackSailor", NAVY, SIDE, pack("StormRifle", "Sailor", "C", "Foregrip", "Rare")),
    ("PackSkipper", GREEN, SIDE, pack("BattleRifle", "Skipper", "B", "RearGrip", "Rare")),
    ("PackHelmsman", PURPLE, SIDE, pack("ServiceRifle", "Helmsman", "A", "Barrel", "Epic")),
    ("PackCaptain", SAND, SIDE, pack("SniperRifle", "Captain", "S", "RearGrip", "Epic")),
    ("PackKeeper", NAVY, SIDE, pack("LightMachineGun", "Keeper", "SS", "Magazine", "Legendary", pet="PetOwl")),
    ("PackLegend", RED, SIDE, pack("Minigun", "Legend", "SSS", "Barrel", "Mythic", pet="PetDragon")),
    ("SkinNavy", SEA, SIDE, skin("Navy")), ("SkinForest", SAND, SIDE, skin("Forest")), ("SkinIce", NAVY, SIDE, skin("Ice")),
    ("SkinGhost", GREEN, SIDE, skin("Ghost")), ("SkinLava", RED, SIDE, skin("Lava")), ("SkinGold", PURPLE, SIDE, skin("Gold")),
    ("Beam", NIGHT, FRONT, lambda: model("lobby/IslandD", "LampNew")),
    ("PetCrab", SEA, FRONT, pet("PetCrab")), ("PetSeagull", NAVY, FRONT, pet("PetSeagull")), ("PetKraken", SEA, FRONT, pet("PetKraken")),
    ("Thanks50", NAVY, HEARTS, heart((0, 0, 1))),
    ("Thanks200", GREEN, HEARTS, heart((-.75, .3, 1), (1.15, -.55, .75))),
    ("Thanks500", PURPLE, HEARTS, heart((0, .5, 1.1), (-1.5, -.9, .75), (1.5, -.9, .75))),
]


# --- Drawing --------------------------------------------------------------------------------------------------
def backdrop(color, rays):
    y, x = np.mgrid[0:SIZE, 0:SIZE] + .5
    dx, dy = (x - SIZE / 2) / (SIZE / 2), (y - SIZE / 2) / (SIZE / 2)  # y goes up, like Blender's pixels
    r = np.hypot(dx, dy)
    base = np.array(rgb(color))
    light = np.clip(1.25 - np.hypot(dx * .9, dy - .25) * .75, .45, 1.25)
    if rays:
        angle = np.arctan2(dy + .05, dx) / (2 * math.pi) + .5
        which = (angle * 12).astype(int) % 12
        picture = np.empty((SIZE, SIZE, 3))
        for n in range(12):
            picture[which == n] = rgb(RAYS[n // 2]) if n % 2 == 0 else base
        picture *= np.clip(1.1 - r * .45, 0, 1)[..., None]
    else:
        picture = base * light[..., None]
    brass, dark = np.array(rgb("#DEB062")), np.array(rgb("#8E602C"))
    picture[(r > .93)] = brass
    picture[(r > .985) | ((r > .915) & (r < .93))] = dark
    picture[r > 1] = np.array(rgb("#16203A"))
    return np.clip(picture, 0, 1)


def shoot(name, color, view, scene, camera, sun):
    points = np.array([ob.matrix_world @ v.co for ob in scene.objects if ob.type == "MESH" for v in ob.data.vertices])
    turn, up = map(math.radians, view)
    away = Vector((math.sin(turn) * math.cos(up), -math.cos(turn) * math.cos(up), math.sin(up)))
    rotation = away.to_track_quat("Z", "Y")
    right, top = np.array(rotation @ Vector((1, 0, 0))), np.array(rotation @ Vector((0, 1, 0)))
    a, b = points @ right, points @ top
    middle = Vector(right * (a.min() + a.max()) / 2 + top * (b.min() + b.max()) / 2)
    reach = np.hypot(a - (a.min() + a.max()) / 2, b - (b.min() + b.max()) / 2).max() * 2
    camera.data.ortho_scale = reach / (.88 if view == SIDE else FILL + .08)
    camera.location = middle + away * 200
    camera.rotation_euler = rotation.to_euler()
    sun.rotation_euler = (rotation @ Matrix.Rotation(math.radians(-38), 4, "X").to_quaternion() @ Matrix.Rotation(math.radians(-32), 4, "Y").to_quaternion()).to_euler()
    path = os.path.join(OUT, name + ".png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(path)
    front = np.array(image.pixels[:]).reshape(SIZE, SIZE, 4)
    bpy.data.images.remove(image)
    solid = front[..., 3:]
    shade = np.roll(front[..., 3], (-10, 8), (0, 1))[..., None] * .3  # a soft shadow on the backdrop
    result = backdrop(color, name == "Beam") * (1 - shade) * (1 - solid) + front[..., :3] * solid
    done = bpy.data.images.new(name, SIZE, SIZE, alpha=False)
    done.pixels = np.dstack([result, np.ones((SIZE, SIZE))]).ravel()
    done.filepath_raw = path
    done.file_format = "PNG"
    done.save()
    bpy.data.images.remove(done)


def main():
    os.makedirs(OUT, exist_ok=True)
    scene = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    background = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    background.inputs[0].default_value = (.72, .78, .95, 1)
    background.inputs[1].default_value = .9
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.clip_end = 1000
    scene.collection.objects.link(sun)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x = scene.render.resolution_y = SIZE
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name, color, view, draw in ICONS:
        if wanted and name not in wanted:
            continue
        for ob in list(scene.objects):
            if ob.type == "MESH":
                bpy.data.objects.remove(ob)
        draw()
        bpy.context.view_layer.update()
        shoot(name, color, view, scene, camera, sun)
        print("#", name)


if __name__ == "__main__":
    main()
