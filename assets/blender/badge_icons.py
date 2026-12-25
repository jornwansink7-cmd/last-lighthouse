# Pictures for the Roblox badges (Config/Titles.badges): voxel medals of 512x512 in assets/badges.
#   blender -b --factory-startup --python assets/blender/badge_icons.py
# Roblox shows a badge as a circle, so everything stays inside the brass ring.
import math
import os

import bpy

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "badges")
R = 32  # voxels: outside of the ring

NAVY, NIGHT, BRASS, BRASS_DARK = "#24365C", "#1B2947", "#DEB062", "#A8763A"
CREAM, RED, RED_DARK, GOLD, GOLD_DARK = "#F0E7D0", "#C0392E", "#8C2A28", "#FFD23F", "#D99A1E"
WOOD, WOOD_DARK, SAND, SEA, FOAM = "#8A5A34", "#5E3B22", "#E8CC8C", "#2F7FA8", "#BFE6EE"
GREEN, GREEN_DARK, STEEL, STEEL_DARK, BONE, BLACK = "#4FA04A", "#2F7038", "#A9B2C0", "#6A7384", "#EFE5CC", "#14161E"


class Medal:
    def __init__(self, sky=NAVY):
        self.v = {}  # (x, y) -> (height, colour)
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                r = math.hypot(x, y)
                if r <= R - 4:
                    self.v[(x, y)] = (1, sky if (x * 7 + y * 13) % 11 else NIGHT)
                elif r <= R:
                    self.v[(x, y)] = (4, BRASS_DARK if r > R - 1 or r < R - 3 else BRASS)

    def put(self, x, y, h, c):
        x, y = round(x), round(y)
        if math.hypot(x, y) <= R - 4.5:
            self.v[(x, y)] = (h, c)

    def fill(self, x0, x1, y0, y1, h, c):
        for x in range(math.floor(x0), math.ceil(x1) + 1):
            for y in range(math.floor(y0), math.ceil(y1) + 1):
                colour = c(x, y) if callable(c) else c
                if colour and x0 <= x <= x1 and y0 <= y <= y1:
                    self.put(x, y, h, colour)

    def disc(self, cx, cy, r, h, c, inner=-1):
        self.fill(cx - r, cx + r, cy - r, cy + r, h,
                  lambda x, y: (c(x, y) if callable(c) else c) if inner < math.hypot(x - cx, y - cy) <= r else None)

    def poly(self, points, h, c):
        xs, ys = [p[0] for p in points], [p[1] for p in points]

        def inside(x, y):
            hit = False
            for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
                if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
                    hit = not hit
            return hit
        self.fill(min(xs), max(xs), min(ys), max(ys), h, lambda x, y: (c(x, y) if callable(c) else c) if inside(x, y + .01) else None)

    def line(self, x0, y0, x1, y1, w, h, c):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for s in range(n + 1):
            self.disc(x0 + (x1 - x0) * s / n, y0 + (y1 - y0) * s / n, w, h, c)

    def sea(self, top=-14):
        self.fill(-R, R, -R, top, 2, lambda x, y: FOAM if abs(y - (top - 2 - 5 * ((top - y) // 5)) - math.sin(x * .7 + y // 5)) < .6 else SEA)

    def stars(self, *points):
        for x, y in points:
            self.put(x, y, 2, CREAM)


def tower(m, cx, base, height, w, body=(CREAM, RED), roof=RED_DARK, lamp=GOLD):
    m.fill(cx - w - 1, cx + w + 1, base, base + 1, 4, STEEL_DARK)
    top = base + height
    m.fill(cx - w, cx + w, base + 2, top, 5,
           lambda x, y: body[((y - base) // 4) % 2] if abs(x - cx) <= w - (y - base) / height * w * .35 else None)
    m.fill(cx - 1, cx + 1, base + 2, base + 5, 6, WOOD_DARK)
    m.fill(cx - w, cx + w, top, top + 1, 6, STEEL_DARK)
    m.fill(cx - w * .5, cx + w * .5, top + 2, top + 5, 6, lamp)
    m.poly([(cx - w * .8, top + 6), (cx + w * .8, top + 6), (cx, top + 10)], 6, roof)


def skull(m, cy=0, s=1.0, h=4):
    for side in (-1, 1):
        m.line(side * 8 * s, cy + 7 * s, side * 15 * s, cy + 12 * s, 2.6 * s, h, RED)
        m.line(side * 15 * s, cy + 12 * s, side * 15 * s, cy + 19 * s, 1.8 * s, h, RED_DARK)
    m.disc(0, cy + 2 * s, 11 * s, h + 1, BONE)
    m.fill(-6 * s, 6 * s, cy - 13 * s, cy - 5 * s, h + 1, BONE)
    for side in (-1, 1):
        m.disc(side * 4.6 * s, cy + 1 * s, 3 * s, h, BLACK)
        m.put(side * 4.6 * s, cy + 1 * s, h + 2, GOLD)
    m.poly([(-1.8 * s, cy - 5 * s), (1.8 * s, cy - 5 * s), (0, cy - 1.5 * s)], h, BLACK)
    for x in (-4, 0, 4):
        m.fill(x * s, x * s, cy - 13 * s, cy - 9 * s, h, BLACK)


def welcome():
    m = Medal()
    m.stars((-16, 14), (-9, 21), (15, 17), (19, 6))
    m.disc(-13, 8, 4, 2, CREAM)
    m.sea(-10)
    m.fill(-19, 19, -16, -7, 4, lambda x, y: SAND if (x / 19) ** 2 + ((y + 16) / 9) ** 2 <= 1 else None)
    m.line(2, -10, 6, 8, 1.4, 5, WOOD)
    for x, y in ((-7, 9), (-3, 16), (9, 18), (17, 12), (16, 4)):
        m.line(6, 9, x, y, 1.6, 6, GREEN)
        m.line(x, y, x + (-1.5 if x < 6 else 1.5), y - 4, 1, 6, GREEN_DARK)
    m.disc(5, 7, 1.6, 7, WOOD_DARK)
    return m


def first_trip():
    m = Medal()
    m.stars((-18, 10), (-8, 20), (2, 14), (20, 4), (-14, 2))
    m.disc(12, 13, 6, 2, CREAM)
    m.disc(15, 15, 5, 1, NAVY)
    m.sea(-9)
    m.poly([(-19, -3), (19, -3), (12, -13), (-12, -13)], 5, lambda x, y: WOOD if y % 4 else WOOD_DARK)
    m.fill(-20, 20, -3, -1, 6, SAND)
    m.line(-4, 4, -17, -16, .9, 7, BRASS_DARK)
    m.line(-15, -13, -18, -18, 1.6, 7, BRASS)
    m.line(13, 0, 13, 6, .8, 6, STEEL_DARK)
    m.fill(11, 15, 5, 9, 7, GOLD)
    return m


def first_lighthouse():
    m = Medal()
    m.poly([(0, 11), (30, 21), (30, 4)], 2, GOLD)
    m.poly([(0, 11), (-30, 21), (-30, 4)], 2, GOLD)
    m.sea(-15)
    m.fill(-13, 13, -21, -13, 3, lambda x, y: STEEL_DARK if (x / 13) ** 2 + ((y + 21) / 9) ** 2 <= 1 else None)
    tower(m, 0, -14, 23, 7)
    return m


def first_boss():
    m = Medal("#3A2338")
    skull(m, -2, 1.05)
    return m


def escaped():
    m = Medal()
    m.stars((-18, 8), (17, 16), (20, 2))
    m.sea(-12)
    m.poly([(-16, -8), (17, -8), (12, -16), (-11, -16)], 5, lambda x, y: WOOD if y % 3 else WOOD_DARK)
    m.line(0, -8, 0, 23, 1, 5, WOOD_DARK)
    m.poly([(-2, 21), (-2, -5), (-17, -5)], 4, CREAM)
    m.poly([(2, 21), (2, -5), (18, -5)], 4, CREAM)
    for n in range(8):  # a cogwheel on the sail
        a = n * math.pi / 4
        m.disc(7.5 + math.cos(a) * 5, 1 + math.sin(a) * 5, 1.3, 6, STEEL_DARK)
    m.disc(7.5, 1, 4.4, 6, STEEL, 1.8)
    return m


def seven_days():
    m = Medal()
    colours = [CREAM, SEA, RED, CREAM, SEA, RED, CREAM, GOLD]
    for n in range(8):
        a = math.radians(n * 45 + 22.5)
        m.line(math.sin(a) * 18, math.cos(a) * 18, math.sin(a) * 25, math.cos(a) * 25, 1.5, 4, WOOD)

    def paint(x, y):
        a = (math.degrees(math.atan2(x, y)) + 22.5) % 360
        return WOOD_DARK if min(a % 45, 45 - a % 45) * math.hypot(x, y) < 40 else colours[int(a // 45)]
    m.disc(0, 0, 21, 6, WOOD)
    m.disc(0, 0, 18, 5, paint)
    m.disc(0, 0, 8, 7, BRASS)
    m.disc(0, 0, 6.6, 6, NAVY)
    m.fill(-3, 3, 2, 4, 8, CREAM)  # a seven
    m.line(2, 2, -1, -4, .9, 8, CREAM)
    m.poly([(-4, 27), (4, 27), (0, 19)], 8, GOLD)
    return m


def rescuer():
    m = Medal()
    m.sea(-4)
    m.disc(0, 0, 22, 6, lambda x, y: RED if (math.degrees(math.atan2(y, x)) + 22.5) % 90 < 45 else CREAM, 11)
    for n in range(4):
        a = math.radians(45 + n * 90)
        m.disc(math.cos(a) * 16.5, math.sin(a) * 16.5, 1.6, 8, BRASS_DARK)
    m.disc(-3.5, 2, 4.2, 5, RED)  # a heart in the middle
    m.disc(3.5, 2, 4.2, 5, RED)
    m.poly([(-7.6, 1), (7.6, 1), (0, -8)], 5, RED)
    return m


def wreath(m):
    for side in (-1, 1):
        for n in range(8):
            a = math.radians(-80 + n * 19)
            x, y = side * math.cos(a) * 21, math.sin(a) * 21
            m.line(x, y, x + side * 2.2, y + 3.4, 1.5, 4, GOLD if n % 2 else GOLD_DARK)


def lighthouse_hero():
    m = Medal()
    m.poly([(0, 9), (22, 15), (22, 2)], 2, "#6E6A4A")
    m.poly([(0, 9), (-22, 15), (-22, 2)], 2, "#6E6A4A")
    wreath(m)
    tower(m, 0, -16, 23, 6)
    return m


def boss_hunter():
    m = Medal("#3A2338")
    for side in (-1, 1):  # two crossed swords behind the skull
        m.line(-side * 17, -17, side * 17, 17, 1.7, 3, STEEL)
        m.line(-side * 19, -19, -side * 15, -15, 1.6, 4, WOOD_DARK)
        m.line(-side * 17, -10, -side * 10, -17, 1.4, 4, BRASS)
    skull(m, -1, .8, 5)
    m.poly([(-7, 13), (-7, 21), (-3.5, 17), (0, 23), (3.5, 17), (7, 21), (7, 13)], 8, GOLD)
    return m


def last_keeper():
    m = Medal()
    for n in range(12):
        a = math.radians(n * 30 + 15)
        m.poly([(0, 10), (math.cos(a - .1) * 40, 10 + math.sin(a - .1) * 40), (math.cos(a + .1) * 40, 10 + math.sin(a + .1) * 40)], 2, "#8E7A3E")
    m.fill(-16, 16, -25, -14, 3, lambda x, y: GREEN if (x / 16) ** 2 + ((y + 25) / 11) ** 2 <= 1 else None)
    tower(m, 0, -16, 24, 7, (GOLD, GOLD_DARK), RED, CREAM)
    for x, y in ((-11, -16), (11, -17), (-14, -19), (14, -20)):
        m.put(x, y, 4, RED)
        m.put(x + 1, y, 4, CREAM)
    return m


ICONS = [("01_welkom", welcome), ("02_eerste_tocht", first_trip), ("03_eerste_vuurtoren", first_lighthouse), ("04_eerste_baas", first_boss),
         ("05_ontsnapt", escaped), ("06_zeven_dagen", seven_days), ("07_redder", rescuer), ("08_vuurtorenheld", lighthouse_hero),
         ("09_bazenjager", boss_hunter), ("10_laatste_wachter", last_keeper)]


def linear(hex_colour):
    rgb = [int(hex_colour[n:n + 2], 16) / 255 for n in (1, 3, 5)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in rgb) + (1,)


materials = {}


def material(colour):
    if colour not in materials:
        mat = bpy.data.materials.new(colour)
        mat.use_nodes = True
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = linear(colour)
        shader.inputs["Roughness"].default_value = .75
        materials[colour] = mat
    return materials[colour]


def build(medal):
    verts, faces, index, slots = [], [], [], {}
    for (x, y), (h, colour) in medal.v.items():
        slot = slots.setdefault(colour, len(slots))
        n, a = len(verts), .5
        verts += [(x + i * a, y + j * a, z) for z in (0, h) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        faces += [tuple(n + q for q in f) for f in ((4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))]
        index += [slot] * 5
    mesh = bpy.data.meshes.new("Medal")
    mesh.from_pydata(verts, [], faces)
    for colour in slots:
        mesh.materials.append(material(colour))
    mesh.polygons.foreach_set("material_index", index)
    return bpy.data.objects.new("Medal", mesh)


def main():
    os.makedirs(OUT, exist_ok=True)
    scene = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.55, .6, .75, 1)
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(38), math.radians(-28), 0)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = R * 2 + 3
    camera.location = (0, 0, 100)
    scene.collection.objects.link(sun)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    for name, draw in ICONS:
        ob = build(draw())
        scene.collection.objects.link(ob)
        scene.render.filepath = os.path.join(OUT, name + ".png")
        bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(ob)
        print("#", name)


main()
