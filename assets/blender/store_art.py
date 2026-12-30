# Pictures for the game's page on Roblox, made from the game's own models: Icon (512x512) and five
# thumbnails (1920x1080) without text in <folder>; tools/store_text.py writes the words on them.
#   blender -b --factory-startup --python assets/blender/store_art.py -- <folder> [quick] [Name ...]
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import voxel_kit as kit  # noqa: E402
from product_icons import ASSETS, load, linear, material, rgb, TIERS  # noqa: E402

rng = random.Random(4)


def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


# --- Building blocks (x = right for the viewer, -y = towards the viewer, z = up; models look at -y) ----------
solid_materials = {}


def texture_of(path, palette):
    """The sets with the shared palette (Themes*) have no picture of their own."""
    if not os.path.exists(palette):
        palette = os.path.join(bpy.app.tempdir, "shared_palette.png")
        if not os.path.exists(palette):
            kit.save_palette(palette)
    return palette


def paint(color, glow=0.0):
    key = (color, glow)
    if key not in solid_materials:
        mat = bpy.data.materials.new("Paint")
        mat.use_nodes = True
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = linear(color)
        shader.inputs["Roughness"].default_value = .8
        shader.inputs["Emission Color"].default_value = linear(color)
        shader.inputs["Emission Strength"].default_value = glow
        solid_materials[key] = mat
    return solid_materials[key]


def put(path, role, at=(0, 0, 0), turn=0, scale=1.0, pose=None, skip=(), tier=None, grip=False, tilt=None):
    """A model with its feet at `at`; `pose` = part -> degrees (x, y, z) about its joint."""
    info, found, palette = load(path)
    palette = texture_of(path, palette)
    parts = info[role]["parts"]
    move = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ (tilt or Matrix()) @ Matrix.Scale(scale, 4)
    if grip:
        x, y, z = parts["Body"]["joint"]
        move = move @ Matrix.Translation((x, -z, -y))
    for part, mesh in found[role].items():
        if part in skip:
            continue
        ob = bpy.data.objects.new(role + part, mesh.copy())
        color = parts[part]["color"]
        ob.data.materials.clear()
        ob.data.materials.append(material(glow=(TIERS[tier] if tier else color)) if color else material(texture=palette))
        base = part[:-4] if part.endswith("Glow") else part
        local = Matrix()
        if pose and base in pose:
            jx, jy, jz = parts[base]["joint"]
            joint = Matrix.Translation((-jx, jz, jy))
            rx, ry, rz = (math.radians(a) for a in pose[base])
            local = joint @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ joint.inverted()
        ob.matrix_world = move @ local
        link(ob)


def cubes(items):
    """[(x, y, z, size or (sx, sy, sz), colour, glow)] as one mesh; x, y, z = the middle."""
    verts, faces, index, slots = [], [], [], {}
    for x, y, z, size, color, glow in items:
        sx, sy, sz = (size, size, size) if isinstance(size, (int, float)) else size
        slot = slots.setdefault((color, glow), len(slots))
        n = len(verts)
        verts += [(x + i * sx / 2, y + j * sy / 2, z + k * sz / 2) for k in (-1, 1) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        faces += [tuple(n + q for q in f) for f in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))]
        index += [slot] * 6
    mesh = bpy.data.meshes.new("Cubes")
    mesh.from_pydata(verts, [], faces)
    for color, glow in slots:
        mesh.materials.append(paint(color, glow))
    mesh.polygons.foreach_set("material_index", index)
    return link(bpy.data.objects.new("Cubes", mesh))


def ground(x0, x1, y0, y1, cell, shape, depth=8):
    """Columns; shape(x, y) -> (height, colour) or None."""
    items = []
    for i in range(int((x1 - x0) / cell)):
        for j in range(int((y1 - y0) / cell)):
            x, y = x0 + (i + .5) * cell, y0 + (j + .5) * cell
            here = shape(x, y)
            if here:
                items.append((x, y, here[0] - depth / 2, (cell, cell, depth), here[1], 0.0))
    cubes(items)


def noise(x, y, size, seed=0):
    def at(i, j):
        return random.Random(i * 7919 + j * 104729 + seed).random()
    x, y = x / size, y / size
    i, j = math.floor(x), math.floor(y)
    u, v = x - i, y - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (at(i, j) * (1 - u) + at(i + 1, j) * u) * (1 - v) + (at(i, j + 1) * (1 - u) + at(i + 1, j + 1) * u) * v


def pick(x, y, colors, seed=0):
    return colors[random.Random(round(x * 31) * 7919 + round(y * 17) + seed).randrange(len(colors))]


SEA = ("#1F6E96", "#247BA3", "#1A6189", "#2D8BB2")


def sea(x0, x1, y0, y1, level=0, colors=SEA, cell=3, land=None):
    def shape(x, y):
        if land and land(x, y):
            return None
        wave = round(noise(x, y, 11, 5) * 3) * .35
        return level + wave, "#BFE6EE" if wave > .9 and noise(x, y, 4, 9) > .72 else pick(x, y, colors)
    ground(x0, x1, y0, y1, cell, shape, 3)


def ray(start, end, r0, r1, color, strength, alpha):
    """A see-through beam of light that fades towards its end."""
    start, end = Vector(start), Vector(end)
    axis = end - start
    turn = axis.to_track_quat("Z", "Y").to_matrix().to_4x4()
    verts, faces, n, rings = [], [], 24, 16
    for k in range(rings + 1):
        for a in range(n):
            t, w = k / rings, a / n * 2 * math.pi
            r = r0 + (r1 - r0) * t
            verts.append((math.cos(w) * r, math.sin(w) * r, t * axis.length))
    faces = [(k * n + a, k * n + (a + 1) % n, (k + 1) * n + (a + 1) % n, (k + 1) * n + a) for k in range(rings) for a in range(n)]
    mesh = bpy.data.meshes.new("Ray")
    mesh.from_pydata(verts, [], faces)
    fade = mesh.attributes.new("fade", "FLOAT", "POINT")
    fade.data.foreach_set("value", [(1 - k / rings) ** 1.3 for k in range(rings + 1) for _ in range(n)])
    mat = bpy.data.materials.new("Ray")
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    out, mix, clear, light, attribute, times = (tree.nodes.new("ShaderNode" + k) for k in ("OutputMaterial", "MixShader", "BsdfTransparent", "Emission", "Attribute", "Math"))
    light.inputs[0].default_value, light.inputs[1].default_value = linear(color), strength
    attribute.attribute_name = "fade"
    times.operation = "MULTIPLY"
    times.inputs[1].default_value = alpha
    tree.links.new(attribute.outputs["Fac"], times.inputs[0])
    tree.links.new(times.outputs[0], mix.inputs[0])
    tree.links.new(clear.outputs[0], mix.inputs[1])
    tree.links.new(light.outputs[0], mix.inputs[2])
    tree.links.new(mix.outputs[0], out.inputs[0])
    mat.surface_render_method = "BLENDED"
    mesh.materials.append(mat)
    ob = link(bpy.data.objects.new("Ray", mesh))
    ob.matrix_world = Matrix.Translation(start) @ turn
    ob.visible_shadow = False


def lamp(at, color, power, size=2.0):
    data = bpy.data.lights.new("Lamp", "POINT")
    data.energy, data.color, data.shadow_soft_size = power, linear(color)[:3], size
    ob = link(bpy.data.objects.new("Lamp", data))
    ob.location = at


def sun(color, power, up, turn):
    data = bpy.data.lights.new("Sun", "SUN")
    data.energy, data.color, data.angle = power, linear(color)[:3], .03
    ob = link(bpy.data.objects.new("Sun", data))
    ob.rotation_euler = (math.radians(90 - up), 0, math.radians(turn))


READY = {"RightArm": (-62, 0, 0), "LeftArm": (-82, 0, 40)}
ZOMBIE = {"RightArm": (-85, 0, 0), "LeftArm": (-70, 0, 0), "LeftLeg": (22, 0, 0), "RightLeg": (-22, 0, 0)}


def keeper(who, gun, at, turn, tier="C", scale=1.0):
    """A player: one of the five survivors. The weapon points up: Roblox refuses pictures with a weapon aimed at someone."""
    put("story/StoryMapI", "Survivor" + who, at, turn, scale, pose=READY)
    spin = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(scale, 4)
    hand = spin @ Vector((-.95, -1.75, 2.75))
    put("weapons/Weapons", gun, hand, turn, scale * 1.35, tier=tier, grip=True, tilt=Matrix.Rotation(math.radians(-62), 4, "X"))


# --- The pictures ----------------------------------------------------------------------------------------------
def Icon():
    def rock(x, y):
        r = math.hypot(x, y * 1.1) + noise(x, y, 7) * 8
        if r > 34:
            return None
        h = 0 if r > 29 else 5 if r > 23 else 10 if r > 17 else 14
        return h + round(noise(x, y, 5, 3) * 2), pick(x, y, ("#58A34B", "#4C9343", "#66B052") if h >= 10 else ("#6C6680", "#5C5770", "#7B7590"))
    ground(-40, 40, -34, 34, 2, rock, 16)
    sea(-110, 110, -46, 160, -4, cell=4)
    put("lobby/IslandD", "Lighthouse", (0, 2, 14), -14)
    light = (0, 2, 14 + 53)
    ray(light, (120, -62, 96), 3, 34, "#FFE27A", 1.6, .75)
    ray(light, (-120, 70, 40), 3, 26, "#FFE27A", 1.3, .55)
    cubes([(0, 2, 14 + 53, 4.5, "#FFF6C8", 9.0)])
    lamp((0, -14, 70), "#FFD98A", 60000, 4)
    lamp((-26, -40, 30), "#8FB6FF", 60000, 6)
    for role, x, y, turn, s in (("ShadowGiant", -25, -32, 22, 1.35), ("ShadowGiant", 24, -30, -24, 1.35)):
        put("enemies/ThemesD", role, (x, y, 1), turn, s, pose={"RightArm": (-150, 0, 0), "LeftArm": (-150, 0, 0)})
    sun("#A9C2FF", 1.6, 42, -30)
    return dict(sky=("#0E1A44", "#3A55A8", "#7E86D8"), camera=(-6, -150, 30), look=(0, 0, 47), lens=70, ambient=("#5C78C8", .55), stars=.004)


def Defense():
    def street(x, y):
        return round(noise(x, y, 14) * 1.4) * .5, pick(x, y, ("#3A3458", "#423C64", "#332E4F", "#4A4470"))
    ground(-120, 120, -60, 120, 3, street, 6)
    for n, (role, x, y, t) in enumerate((("CityBlockA", -86, 112, 0), ("CityBlockB", -30, 126, 0), ("CityBlockC", 32, 126, 0), ("CityBlockD", 92, 110, 0))):
        put("defense/DefenseN", role, (x, y, -2), t)
    put("defense/DefenseG", "NeonHighrise", (62, 84, 0), 0)
    put("defense/DefenseA", "NeonTower", (-34, 34, 0), 18)
    light = (-34, 34, 63)
    ray(light, (96, -40, 34), 3, 26, "#FFF0A8", 1.5, .55)
    cubes([(-34, 34, 63, 5, "#FFF6C8", 8.0)])
    keeper("Bram", "StormRifle", (-13, -33, .6), 128, "A", 1.7)
    keeper("Mara", "LightMachineGun", (-23, -29, .6), 118, "SS", 1.7)
    crowd = [("NeonZombie", 9, -20, 1.75), ("NeonZombie", 17, -11, 1.7), ("PoliceRobot", 21, -25, 1.75), ("NeonSpitter", 31, -14, 1.7), ("NeonZombie", 29, 0, 1.7),
             ("RoboDog", 14, -30, 1.8), ("NeonZombie", 42, -6, 1.7), ("NeonZombie", 12, 3, 1.7), ("RepairRobot", 24, 9, 1.7), ("NeonZombie", 38, 10, 1.7)]
    for role, x, y, s in crowd:
        put("enemies/ThemesA", role, (x, y, .6), -52 + rng.uniform(-14, 14), s, pose=ZOMBIE)
    put("enemies/ThemesA", "NeonGiant", (47, 15, .6), -42, 1.55, pose={"RightArm": (-150, 0, 0), "LeftArm": (-60, 0, 0)})
    for x, y, z in ((2, 0, 21), (24, 2, 27), (40, -8, 22)):
        put("enemies/ThemesA", "NeonDrone", (x, y, z), -40, 1.7)
    for x, y, c in ((60, -20, "#FF3FB4"), (-60, -10, "#3FD8FF"), (20, 40, "#FF3FB4"), (10, -44, "#3FD8FF")):
        lamp((x, y, 24), c, 26000, 4)
    lamp((12, -44, 30), "#FFF0D0", 22000, 6)
    sun("#B9B4FF", 1.7, 45, -30)
    return dict(sky=("#120B32", "#3B1F6E", "#B23C9C"), camera=(3, -88, 15), look=(4, 0, 29), lens=25, ambient=("#7A6CD0", .6), stars=.0025, bloom=1.1)


def Island():
    spots = []

    def land(x, y):
        return math.hypot(x, y * 1.12) + noise(x, y, 16) * 16 < 88

    def shape(x, y):
        r = math.hypot(x, y * 1.12) + noise(x, y, 16) * 16
        if r >= 88:
            return None
        if r > 80:
            return -1.5, pick(x, y, ("#E8CC8C", "#DDBD79", "#F0D79C"))
        if r > 74:
            return -.5, pick(x, y, ("#E8CC8C", "#DDBD79"))
        if math.hypot(x, y) < 37 or (abs(x) < 6 and y < 0):
            return 0, pick(x, y, ("#C9BFA8", "#D6CDB6", "#BDB299"))
        return 0, pick(x, y, ("#5FB24C", "#54A443", "#6CBD57"))
    ground(-96, 96, -96, 96, 2, shape, 8)
    sea(-260, 260, -130, 330, -2.4, land=land, cell=4)
    put("lobby/IslandD", "Lighthouse", (0, 0, 0), 0, 1.15)
    light = (0, 0, 61)
    ray(light, (170, 60, 92), 3, 34, "#FFE9A0", 1.4, .5)
    ray(light, (-170, 90, 80), 3, 34, "#FFE9A0", 1.4, .42)
    cubes([(0, 0, 61, 5, "#FFF6C8", 8.0)])
    put("lobby/IslandE", "RingNew", (0, 0, .1), 0)
    for role, path, a, r, s in (("KeeperHouse", "IslandB", 205, 52, 1.1), ("Smithy", "Smithy", 340, 52, 1.1), ("TrophyHall", "IslandD", 158, 62, 1.1), ("WizardTower", "IslandH", 28, 60, 1.15),
                                ("Arsenal", "IslandC", 120, 60, 1.1), ("MarketStall", "IslandG", 312, 58, 1.1), ("PotionHut", "IslandK", 62, 66, 1.1), ("Workbench", "IslandA", 232, 56, 1.0)):
        w = math.radians(a)
        x, y = math.cos(w) * r, math.sin(w) * r
        spots.append((x, y))
        put("lobby/" + path, role, (x, y, 0), math.degrees(math.atan2(-y, -x)) + 90, s)
    put("lobby/IslandC", "RadioMast", (52, 60, 0), 0, 1.1)
    put("lobby/IslandC", "Campfire", (22, -44, 0), 0, 1.0)
    lamp((22, -44, 5), "#FF9A3C", 5000)
    spots += [(52, 60), (22, -44)]
    put("lobby/IslandA", "Harbor", (-10, -92, -2.4), 180)
    put("lobby/IslandA", "Motorboat", (-34, -96, -2.6), 60, 1.1)
    put("lobby/IslandB", "Sailboat", (50, -92, -2.6), 200, 1.15)
    put("lobby/IslandM", "ShopBoat", (22, -90, -3), 0, 1.0)
    for n in range(300):
        a, r = rng.uniform(0, 6.28), rng.uniform(40, 72)
        x, y = math.cos(a) * r, math.sin(a) * r
        if any(math.hypot(x - u, y - v) < 15 for u, v in spots) or (abs(x) < 10 and y < 0):
            continue
        k = n % 6
        if k == 0 and y > -20:
            spots.append((x, y))
            put("lobby/IslandA", "Tree" if n % 4 else "Pine", (x, y, 0), rng.uniform(0, 360), rng.uniform(.8, 1.1))
        elif k in (1, 2):
            put("lobby/IslandA", ("FlowersWarm", "FlowersCool")[k - 1], (x, y, 0), rng.uniform(0, 360), 1.2)
        elif k == 3:
            put("lobby/IslandA", "Bush", (x, y, 0), rng.uniform(0, 360))
    for a in range(20, 380, 40):
        w = math.radians(a)
        x, y = math.cos(w) * 35, math.sin(w) * 35
        put("lobby/IslandA", "LanternNew", (x, y, 0), 0, 1.1)
        lamp((x, y, 9), "#FFC46A", 1500, 1)
    put("story/StoryMapI", "SurvivorMara", (-4, -50, 0), 20, 1.4, pose={"RightArm": (-165, 0, 0)})
    put("story/StoryMapI", "SurvivorTobias", (3, -54, 0), -15, 1.4)
    put("lobby/IslandM", "PetSeagull", (9, -52, 0), -20, 2.2)
    sun("#FFC7A0", 2.6, 28, -52)
    lamp((-60, -120, 70), "#9FC0FF", 160000, 10)
    return dict(sky=("#2B3F92", "#8A6CC4", "#FFB27C"), camera=(-26, -204, 62), look=(2, -12, 37), lens=30, ambient=("#A6A8E8", .75), stars=.0012, bloom=.8)


def Story():
    def shore(x):
        return -34 + noise(x, 0, 18) * 12 - x * .1 + max(0, -20 - x) * 3.2

    def land(x, y):
        return y > shore(x)

    def shape(x, y):
        if not land(x, y):
            return None
        d = min(y - shore(x), (x + 34) * 1.6 + 8)
        if d < 36:
            return -.6 if d < 5 else .3, pick(x, y, ("#E3C98F", "#D8BB7C", "#EDD6A2"))
        h = min(16, int((d - 36) / 11) * 2) + (0 if d < 60 else round(noise(x, y, 13) * 2))
        return .6 + h, pick(x, y, ("#4E9A50", "#458C47", "#5BA95C"))
    ground(-130, 130, -40, 130, 2, shape, 18)
    sea(-240, 200, -70, 260, -1.6, land=land, colors=("#1D7F92", "#238DA0", "#187184", "#33A0B0"), cell=3)
    put("story/StoryMapE", "FisherHouse", (24, 30, .6), 12, 1.25)
    put("story/StoryMapE", "HarbourMaster", (62, 52, 6.6), -12, 1.3)
    put("story/StoryMapE", "FisherHouseBlue", (-6, 50, 2.6), 14, 1.2)
    for x, y, r, s in ((-19, 22, "PalmTall", 1.6), (46, 18, "PalmBent", 1.6), (-12, 34, "PalmBent", 1.5), (4, 22, "PalmTall", 1.4), (86, 40, "PalmTall", 1.8)):
        put("story/StoryMapD", r, (x, y, .6 if y < 30 else 3), rng.uniform(0, 360), s)
    put("story/StoryMapD", "StoryLantern", (12, 9, .3), 0, 1.3)
    lamp((12, 6, 9), "#FFC46A", 5000)
    lamp((24, 16, 9), "#FFB45A", 6000)
    put("story/StoryMapA", "GhostShip", (-72, 74, -3), -62, 1.35)
    lamp((-60, 30, 30), "#5CF0B4", 90000, 6)
    put("story/StoryMapD", "StoryBoat", (-37, -12, -2), 118, 1.7)
    keeper("Bram", "PumpShotgun", (-13, -22, .3), 112, "D", 2.0)
    put("story/StoryMapI", "SurvivorNoor", (13, 0, .3), -28, 2.1, pose={"RightArm": (-165, 0, 12), "LeftArm": (-150, 0, -12)})
    for role, x, y, t, s in (("ZombieFisher", 31, -9, -60, 2.0), ("DrownedSailor", 40, 0, -55, 2.0), ("BeachCrab", 24, -17, -50, 2.0), ("SwampZombie", 49, -8, -62, 2.0), ("BeachCrab", 41, -17, -70, 1.7)):
        put("enemies/StoryA", role, (x, y, 0), t, s, pose=ZOMBIE)
    put("enemies/StoryA", "BoatCrabGiant", (62, 10, 0), -45, 1.15)
    for x, z in ((-20, 25), (18, 25)):
        put("enemies/StoryA", "Seagull", (x, 10, z), 20, 1.8)
    sun("#BFD0FF", 2.2, 40, 28)
    lamp((0, -56, 34), "#FFE2B8", 42000, 8)
    return dict(sky=("#0D2A50", "#2C6E93", "#8FD0C0"), camera=(3, -70, 14), look=(2, 0, 15), lens=29, ambient=("#7FB0D0", .65), stars=.002, moon=(.56, .68, .055))


def Boss():
    def flow(x, y):
        return abs(x * .55 + y - 14 + noise(x, y, 16) * 16) < 9

    def shape(x, y):
        if flow(x, y):
            return -1.2 + round(noise(x, y, 6) * 2) * .3, None
        return round(noise(x, y, 12) * 2.4) * .8, pick(x, y, ("#4B3A44", "#3F3039", "#574450", "#463640"))
    items, rock = [], []
    for i in range(-46, 46):
        for j in range(-24, 44):
            x, y = i * 3, j * 3
            h, c = shape(x, y)
            if c is None:
                rock.append((x, y, h - 2, (3, 3, 4), rng.choice(("#FF7A1E", "#FF9A2E", "#FF5A14", "#FFC03C")), 2.2))
            else:
                items.append((x, y, h - 4, (3, 3, 8), c, 0.0))
    cubes(items)
    cubes(rock)
    put("defense/DefenseG", "VolcanoPeak", (-78, 108, 0), 0, 1.5)
    put("defense/DefenseG", "VolcanoPeak", (104, 122, 0), 0, 1.2)
    put("defense/DefenseA", "VolcanoTower", (-46, 52, 0), 10, 1.0)
    ray((-46, 52, 63), (70, 0, 62), 3, 22, "#FFF0A8", 1.3, .45)
    cubes([(-46, 52, 63, 5, "#FFF6C8", 8.0)])
    put("enemies/BossA", "VolcanoDragon", (22, 14, 0), -24, 1.12, pose={"Head": (-8, 0, -8)})
    fire = []
    for n in range(150):
        t = rng.random()
        s = .8 + t * 3.0
        fire.append((9 - 29 * t + rng.uniform(-1, 1) * (1 + 5 * t), -14 - 14 * t + rng.uniform(-1, 1) * (1 + 3 * t), 35 - 25 * t + rng.uniform(-1, 1) * (1 + 5 * t), s * rng.uniform(.5, 1.1), rng.choice(("#FFE27A", "#FFB02E", "#FF7A1E", "#FF4A14")), 3.0))
    cubes(fire)
    lamp((-10, -26, 18), "#FF8A2A", 40000, 4)
    keeper("Mara", "ServiceRifle", (-29, -40, 1.4), 128, "B", 2.0)
    keeper("Tobias", "Minigun", (-17, -48, 1.4), 142, "SSS", 2.0)
    keeper("Ilse", "SniperRifle", (27, -43, 1.4), 205, "S", 2.0)
    cubes([(rng.uniform(-80, 80), rng.uniform(-30, 80), rng.uniform(4, 70), rng.uniform(.3, .9), rng.choice(("#FFB02E", "#FF7A1E")), 4.0) for _ in range(130)])
    lamp((20, -46, 40), "#FFD9B0", 60000, 8)
    lamp((-60, 0, 14), "#FF7A1E", 50000, 6)
    lamp((64, 10, 14), "#FF7A1E", 50000, 6)
    sun("#FFC0A0", 1.8, 42, -26)
    return dict(sky=("#2A0E1E", "#7A2320", "#F0762E"), camera=(-3, -100, 19), look=(0, 0, 28), lens=27, ambient=("#C07A70", .55), stars=0, bloom=1.0)


def Expedition():
    def shape(x, y):
        road = abs(x + 4 + math.sin(y / 34) * 9) < 12
        if road:
            line = abs(x + 4 + math.sin(y / 34) * 9) < 1 and int(y / 6) % 2 == 0
            return 0, "#D9C88A" if line else pick(x, y, ("#5B5F66", "#646870", "#53575E", "#5B5F66", "#557048"))
        return .5 + round(noise(x, y, 12) * 2) * .5, pick(x, y, ("#5E8C45", "#6A9A4E", "#527E3C", "#8A9A4C"))
    ground(-120, 120, -60, 170, 2, shape, 8)
    E = "expedition/ExpMapA"
    for role, x, y, t, s in (("HouseTall", -36, 6, 62, 1.2), ("HousePorch", -44, 46, 72, 1.2), ("RowHouse", -40, 84, 78, 1.2), ("HouseRuin", 37, 14, -66, 1.2), ("RowHouseB", 41, 56, -74, 1.2), ("HouseBungalow", 42, 94, -80, 1.2)):
        put(E, role, (x, y, .5), t, s)
    put(E, "WaterTower", (15, 124, .5), 20, 1.25)
    for role, x, y, t, s in (("TreeBig", -62, 24, 0, 1.6), ("TreeBig", 64, 38, 90, 1.6), ("TreeDry", -22, 62, 0, 1.4), ("TreeDead", 22, 38, 0, 1.4), ("TreeBig", -26, 118, 30, 1.6), ("TreeBig", 56, 120, 30, 1.7),
                             ("CarBurnt", 9, 6, 38, 1.6), ("CarVan", -12, 34, -28, 1.6), ("CarBlue", 8, 62, 14, 1.6), ("LampPostBroken", 14, -8, 180, 1.5), ("LampPost", -17, 18, 0, 1.6),
                             ("Mailbox", -19, -10, 0, 1.6), ("ScrapCrate", -24, -33, 20, 1.8), ("ScrapPile", 24, -26, 0, 2.0), ("Bush", 24, -10, 0, 1.6), ("Bush", -26, -18, 0, 1.6), ("TrashBin", 19, -14, 20, 1.7)):
        put(E, role, (x, y, .3), t, s)
    for _ in range(90):
        x, y = rng.uniform(-60, 60), rng.uniform(-34, 90)
        if abs(x + 4) > 15:
            put(E, "TallGrass", (x, y, .6), rng.uniform(0, 360), rng.uniform(1, 1.7))
    keeper("Ilse", "PumpShotgun", (-14, -40, .3), 150, "D", 2.0)
    keeper("Bram", "CompactSMG", (5, -44, .3), 178, "E", 2.0)
    for role, x, y, t, s in (("Resident", -7, -6, 8, 2.0), ("StrayDog", 2, -17, -6, 2.1), ("Resident", 1, 8, -10, 2.0), ("Gardener", -14, 10, 14, 2.0), ("RiotCop", -4, 22, 0, 2.0), ("BagMan", 13, -20, -25, 2.0), ("Resident", 5, 34, -12, 2.0)):
        put("enemies/ExpeditionA", role, (x, y, 0), t, s, pose=ZOMBIE)
    put("enemies/ExpeditionA", "BinGiant", (-2, 50, 0), 0, 1.5, pose={"RightArm": (-140, 0, 0)})
    ray((74, 150, 0), (62, 150, 88), .8, 2.5, "#FF5040", 3.0, .9)
    cubes([(62, 150, 88, 5, "#FF6A50", 9.0)])
    lamp((62, 130, 80), "#FF5040", 300000, 8)
    lamp((-17, 14, 17), "#FFC46A", 9000)
    lamp((4, -66, 34), "#FFE6C0", 60000, 8)
    sun("#FFD0A0", 2.4, 26, -60)
    return dict(sky=("#23405A", "#6F8C8C", "#F0B878"), camera=(-3, -72, 15), look=(-2, 0, 17), lens=27, ambient=("#A8B8B0", .7), stars=0, bloom=.8)


# --- Rendering ---------------------------------------------------------------------------------------------------
def blur(image, radius):
    h, w = image.shape[:2]
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.rfftfreq(w)[None]
    keep = np.exp(-2 * (math.pi * radius) ** 2 * (fx ** 2 + fy ** 2))
    return np.stack([np.fft.irfft2(np.fft.rfft2(image[..., c]) * keep, (h, w)) for c in range(3)], -1)


def sky(size, colors, stars, moon):
    w, h = size
    y = np.linspace(0, 1, h)[:, None]  # 0 = bottom
    top, middle, low = (np.array(rgb(c)) for c in colors)
    t = np.clip((y - .25) / .75, 0, 1)
    out = np.where(t < .45, low + (middle - low) * (t / .45), middle + (top - middle) * ((t - .45) / .55))
    out = np.repeat(out[:, None, :], w, 1)
    cell = max(2, h // 260)
    spots = np.random.default_rng(3).random((h // cell + 1, w // cell + 1)) < stars
    spots = np.kron(spots, np.ones((cell, cell)))[:h, :w] * np.clip((y - .45) * 3, 0, 1)
    out += spots[..., None] * .85
    if moon:
        mx, my, r = moon
        block = max(3, int(h * r / 9))
        yy, xx = np.mgrid[0:h, 0:w] // block * block
        inside = np.hypot(xx - mx * w, yy - my * h) < r * h
        shade = np.where(((xx // block) * 7 + (yy // block) * 5) % 11 < 2, .86, 1)
        out = np.where(inside[..., None], np.array(rgb("#F4EFD8")) * shade[..., None], out)
    return np.clip(out, 0, 1)


def shoot(name, look, folder, size):
    scene = bpy.context.scene
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    back = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    back.inputs[0].default_value, back.inputs[1].default_value = linear(look["ambient"][0]), look["ambient"][1]
    camera = link(bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera")))
    camera.location = look["camera"]
    camera.rotation_euler = (Vector(look["look"]) - Vector(look["camera"])).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens, camera.data.clip_end = look["lens"], 2000
    scene.camera = camera
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    path = os.path.join(folder, name + ".png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(path)
    w, h = size
    front = np.array(image.pixels[:]).reshape(h, w, 4)
    bpy.data.images.remove(image)
    cover = front[..., 3:]
    done = sky(size, look["sky"], look.get("stars", 0), look.get("moon")) * (1 - cover) + front[..., :3] * cover
    bright = np.clip(done - .72, 0, 1) * look.get("bloom", 1.0)
    done = 1 - (1 - np.clip(done, 0, 1)) * (1 - np.clip(blur(bright, h * .008) * .8 + blur(bright, h * .03) * .9, 0, 1))
    grey = done.mean(-1, keepdims=True)
    done = np.clip(grey + (done - grey) * 1.12, 0, 1)
    out = bpy.data.images.new(name, w, h, alpha=False)
    out.pixels = np.dstack([done, np.ones((h, w))]).ravel()
    out.filepath_raw, out.file_format = path, "PNG"
    out.save()
    bpy.data.images.remove(out)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    folder, quick = args[0], "quick" in args
    names = [a for a in args[1:] if a != "quick"]
    os.makedirs(folder, exist_ok=True)
    for make in (Icon, Defense, Island, Story, Boss, Expedition):
        if names and make.__name__ not in names:
            continue
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob)
        rng.seed(4)
        look = make()
        size = (512, 512) if make is Icon else (960, 540) if quick else (1920, 1080)
        shoot(make.__name__, look, folder, size)
        print("#", make.__name__)


main()
