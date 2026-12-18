# Defense maps, set F (block 2 of "Verdedigen groter en anders"): the places enemies come out of
# (one per theme), the cemetery gate, the jungle bridges and the narrow path over the Abyss. Own
# palette voxel_kit.STORY_COLORS["DefenseF"]. Front is -Y, Roblox x = -i, a model stands on its
# lowest voxel. Bridges follow defense_shapes_a: deck top BRIDGE_DEPTH (2) studs above the feet,
# 20 long; the narrow path is 5 wide.
import math

import voxel_kit as kit
from defense_shapes_a import FINE, angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)


def ring(vox, k0, k1, r_out, r_in, color):
    disc(vox, k0, k1, r_out, color, r_in)


def jagged(i, j, k, a, b):
    return a if wave(i, j, k) > 0 else b


# --- Spawn places -----------------------------------------------------------------------------------
def sewer_manhole():
    """An open manhole in the street: a dark shaft, a faint green glow, the cover lying beside it."""
    vox, glow = {}, {}
    ring(vox, 0, 1, 5, 3.2, lambda i, j, k: DF_IRON if (i + j) % 3 else DF_IRON_DARK)
    disc(vox, 0, 0, 3.2, lambda i, j, k: DF_HOLE)
    disc(glow, 1, 1, 2.2, lambda i, j, k: DF_SEWER_GLOW)
    for k in (2, 3):  # a ladder rung sticking out
        box(vox, -1, 0, 2, 2, k, k, DF_RUST)
    cover = {}
    disc(cover, 0, 1, 3.6, lambda i, j, k: DF_IRON_DARK if (i + j) % 2 else DF_IRON)
    for (i, j, k), c in cover.items():  # pushed off, lying beside the hole
        vox[(i + 9, j + 2, k)] = c
    vox.update(glow)
    return parts(Body=vox)


def lava_crack():
    """A jagged fissure in black rock, glowing lava deep inside."""
    vox = {}
    for j in range(-12, 12):
        w = 1.6 + 1.4 * math.cos(j / 12 * math.pi / 2) + math.sin(j * .9) * .6
        centre = math.sin(j * .35) * 2
        for i in range(-7, 7):
            d = abs(i + .5 - centre)
            if d <= w:
                vox[(i, j, 0)] = DF_LAVA_CORE_GLOW if d < w * .45 else DF_LAVA_GLOW
            elif d <= w + 2.5:
                h = 1 + (wave(i, j, 0) > 0)
                box(vox, i, i, j, j, 0, h, lambda a, b, c: DF_BASALT if c < 2 else DF_BASALT_DARK)
    return parts(Body=vox)


def crash_pod():
    """A landing capsule half in the dust, its hatch blown open."""
    vox = {}
    for k in range(0, 12):
        r = 4.2 - max(0, k - 7) * .55
        disc(vox, k, k, r, lambda i, j, kk: DF_METAL_DARK if kk % 4 == 0 else DF_METAL, r - 1.1 if 2 < k < 10 else None)
    for k in range(3, 9):  # the open hatch (a hole in the front)
        for i in range(-2, 2):
            vox.pop((i, -4, k), None)
            vox.pop((i, -5, k), None)
    for k in range(3, 9):
        box(vox, -6, -5, -6, -6, k, k, DF_METAL)  # the hatch door, hanging open
    disc(vox, 1, 1, 2.8, lambda i, j, k: DF_HATCH_GLOW)
    for n in range(10):  # scorched dust round it
        x, y = polar(n * 36 + 10, 5.5 + n % 3)
        box(vox, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 0, 0, DF_ROCK_DARK)
    box(vox, -1, 0, -1, 0, 12, 14, DF_METAL_DARK)
    return parts(Body=vox)


def ice_hole():
    """A hole broken through the ice from below: dark water, shards and cracks all round."""
    vox = {}
    disc(vox, 0, 0, 3.5, lambda i, j, k: DF_WATER_DARK)
    ring(vox, 0, 0, 6.5, 3.5, lambda i, j, k: DF_ICE if (i * 3 + j) % 4 else DF_ICE_LIGHT)
    for n in range(9):  # shards pushed up
        a = n * 40 + (n * 17) % 20
        x, y = polar(a, 4.3)
        h = 1 + n % 3
        box(vox, math.floor(x), math.floor(x) + (n % 2), math.floor(y), math.floor(y), 1, h, DF_ICE_LIGHT if n % 2 else DF_ICE)
    for n in range(6):  # cracks running out
        a = n * 60 + 15
        for s in range(6, 11):
            x, y = polar(a + s * 4, s)
            vox[(math.floor(x), math.floor(y), 0)] = DF_WATER_DARK
    for n in range(5):
        x, y = polar(n * 72 + 30, 8)
        vox[(math.floor(x), math.floor(y), 1)] = DF_SNOW
    return parts(Body=vox)


def bubble_vent():
    """A dark vent in the sea floor ringed by rock, bubbles rising from it."""
    vox = {}
    for k in range(0, 3):
        ring(vox, k, k, 5.5 - k * .7, 2.6, lambda i, j, kk: DF_ROCK if wave(i, j, kk) > 0 else DF_ROCK_DARK)
    disc(vox, 0, 0, 2.6, lambda i, j, k: DF_HOLE)
    for n, (i, j, k) in enumerate(((0, 0, 4), (1, -1, 7), (-1, 1, 10), (0, 1, 13), (1, 0, 16))):
        r = .8 + (n % 2) * .5
        ellipsoid(vox, (i + .5, j + .5, k + .5), (r, r, r), lambda a, b, c: DF_BUBBLE)
    return parts(Body=vox)


def sand_swirl():
    """A whirl of quicksand: rings of light and dark sand, sinking to the middle."""
    vox = {}
    for i in range(-10, 10):
        for j in range(-10, 10):
            x, y = i + .5, j + .5
            r = math.hypot(x, y)
            if r > 9.5:
                continue
            a = angle_of(x, y)
            band = int((r * 1.1 + a / 40)) % 3
            k = 0 if r < 3 else 1 if r < 6.5 else 2
            vox[(i, j, k)] = (DF_SAND_DARK, DF_SAND, DF_SAND_LIGHT)[band]
            if k > 0:
                box(vox, i, i, j, j, 0, k - 1, DF_SAND_DARK)
    disc(vox, 0, 0, 1.4, lambda i, j, k: DF_DIRT_DARK)
    return parts(Body=vox)


def open_grave():
    """A grave somebody clawed open from below: the hole, a heap of earth, a broken lid and a cross."""
    vox, glow = {}, {}
    box(vox, -4, 3, -7, 6, 0, 0, DF_HOLE)
    for i in (-5, 4):
        box(vox, i, i, -8, 7, 0, 1, DF_DIRT)
    for j in (-8, 7):
        box(vox, -5, 4, j, j, 0, 1, DF_DIRT)
    for i in range(-11, -5):  # the heap of earth beside it
        for j in range(-6, 6):
            h = round(3 - abs(i + 8) * .6 - abs(j) * .25)
            if h >= 0:
                box(vox, i, i, j, j, 0, h, lambda a, b, c: DF_DIRT_DARK if (a + b + c) % 3 == 0 else DF_DIRT)
    box(vox, 6, 9, -5, 4, 1, 1, DF_WOOD_DARK)  # the broken lid
    box(vox, 6, 8, 5, 6, 1, 1, DF_WOOD)
    box(vox, -1, 0, 8, 9, 0, 10, DF_STONE_DARK)  # the cross at its head
    box(vox, -3, 2, 8, 9, 7, 8, DF_STONE_DARK)
    glow[(3, 9, 1)] = DF_CANDLE_GLOW
    vox.update(glow)
    return parts(Body=vox)


def jungle_bush():
    """A thick bush pushed apart in the middle (something came through)."""
    vox = {}
    for n, (x, y, z, r) in enumerate(((-4, 1, 3, 4), (4, 0, 3, 4.2), (-2, 3, 6, 3.5), (3, 2, 6, 3.2), (0, 4, 3, 3.5), (-6, -1, 2, 2.6), (6, -1, 2, 2.6))):
        ellipsoid(vox, (x, y, z), (r, r, r), lambda i, j, k: DF_LEAF_LIGHT if wave(i, j, k) > 1 else (DF_LEAF_DARK if wave(i, j, k) < -1 else DF_LEAF))
    for p in [p for p in vox if abs(p[0] + .5) < 1.6 and p[1] < 2 and p[2] < 6]:  # the gap in front
        del vox[p]
    for n in range(4):  # flowers
        x, y = polar(n * 90 + 30, 4)
        vox[(math.floor(x), math.floor(y), 7)] = DF_FLOWER
    box(vox, -1, 0, 3, 4, 0, 1, DF_BARK)
    vox = {p: c for p, c in vox.items() if p[2] >= 0}
    return parts(Body=vox)


def void_rift():
    """A jagged tear in the air, purple light spilling out (enemies fall out of it)."""
    vox, glow = {}, {}
    for k in range(0, 26):
        t = k / 25
        w = 3.2 * math.sin(t * math.pi) + .6
        centre = math.sin(k * .45) * 1.5
        for i in range(-6, 6):
            d = abs(i + .5 - centre)
            if d <= w:
                glow[(i, 0, k)] = DF_RIFT_CORE_GLOW if d < w * .35 else DF_RIFT_GLOW
            elif d <= w + 1:
                vox[(i, 0, k)] = DF_VOID_DARK
    for n in range(8):  # splinters floating round it
        x, z = polar(n * 45 + 20, 7.5)
        vox[(round(x), (n % 3) - 1, round(z) + 13)] = DF_VOID if n % 2 else DF_RIFT_GLOW
    vox.update(glow)
    return parts(Body=vox)


# --- Gate and bridges -------------------------------------------------------------------------------
def grave_gate():
    """The gate of the cemetery fence: two stone pillars with a lantern, iron doors swung open
    inward. The gap between the pillars is 10 studs (20 voxels)."""
    vox, glow = {}, {}
    for s in (-1, 1):
        i0 = 10 if s > 0 else -14
        box(vox, i0, i0 + 3, -2, 1, 0, 15, lambda i, j, k: DF_STONE_DARK if k % 5 == 0 else DF_STONE)
        box(vox, i0 - 1, i0 + 4, -3, 2, 16, 16, DF_STONE_DARK)
        box(glow, i0 + 1, i0 + 2, -1, 0, 17, 18, DF_CANDLE_GLOW)
        box(vox, i0 + 1, i0 + 2, -1, 0, 19, 19, DF_IRON_DARK)
        # a door swung open to the inside (+Y)
        hinge = i0 + 3 if s < 0 else i0 - 1
        for n in range(0, 9):
            i = hinge - s * round(n * .45)
            j = 2 + n
            box(vox, i, i, j, j, 1, 12, DF_IRON if n % 2 else DF_IRON_DARK)
            if n % 2 == 0:
                vox[(i, j, 13)] = DF_IRON_DARK
        box(vox, i0, i0 + 3, -2, 1, 0, 0, DF_STONE_DARK)
    for i in range(-10, 10):  # the arch over the gap
        k = 20 + round(2 * math.cos(i / 10 * math.pi / 2))
        box(vox, i, i, -1, 0, k, k, DF_IRON_DARK)
    vox.update(glow)
    return parts(Body=vox)


def log_bridge():
    """Three logs lashed together over the river (10 wide, 20 long, top 2 studs up)."""
    vox = {}
    for n, ci in enumerate((-7, 0, 7)):
        for j in range(-20, 20):
            for i in range(ci - 3, ci + 3):
                for k in range(0, 4):
                    if math.hypot(i + .5 - ci, k + .5 - 1.5) <= 3.1:
                        ring_c = (j + n) % 9 == 0
                        vox[(i, j, k)] = DF_WOOD_LIGHT if k == 3 and not ring_c else (DF_BARK if not ring_c else DF_WOOD_DARK)
    for j in (-16, 0, 16):  # rope lashings
        box(vox, -10, 9, j, j, 3, 3, DF_ROPE)
    for (i, j) in ((-11, -12), (10, 7)):  # branch stubs
        box(vox, i, i, j, j + 1, 2, 4, DF_BARK)
    vox.update({(i, j, k): DF_MOSS for (i, j, k) in list(vox) if k == 3 and (i * 7 + j * 3) % 11 == 0})
    return parts(Body=vox)


def rope_bridge():
    """Planks on ropes between four posts (10 wide, 20 long, deck top 2 studs up)."""
    vox, ropes = {}, {}
    for j in range(-20, 20):
        if j % 3 == 2:
            continue
        box(vox, -9, 8, j, j, 2, 3, DF_WOOD if (j // 3) % 2 else DF_WOOD_LIGHT)
    for s in (-10, 9):
        box(vox, s, s, -20, 19, 2, 2, DF_ROPE)
        for j in range(-20, 20):  # hand rope, sagging a little
            k = 9 - round(2 * math.cos(j / 20 * math.pi / 2))
            ropes[(s, j, k)] = DF_ROPE
        for j in range(-20, 20, 4):
            box(ropes, s, s, j, j, 3, 9 - round(2 * math.cos(j / 20 * math.pi / 2)), DF_ROPE)
    for j in (-21, 20):
        for i in (-11, 10):
            box(vox, i, i + 1, j, j, 0, 11, DF_WOOD_DARK)
    return parts(Body=vox, Ropes=ropes)


def void_path():
    """A narrow path of black stone over the void (5 wide, 20 long, top 2 studs up), glowing runes
    and a jagged underside."""
    vox, glow = {}, {}
    for j in range(-20, 20):
        for i in range(-5, 5):
            vox[(i, j, 3)] = DF_VOID if (i + j) % 5 else DF_VOID_DARK
            vox[(i, j, 2)] = DF_VOID_DARK
        depth = round(2 * math.cos(j / 20 * math.pi / 2) + (j * 7 % 3))
        for i in range(-3, 3):
            box(vox, i, i, j, j, 2 - min(2, depth), 1, DF_VOID_DARK)
    for j in range(-16, 17, 8):
        glow[(-5, j, 3)] = DF_RIFT_GLOW
        glow[(4, j + 4, 3)] = DF_RIFT_GLOW
    vox.update(glow)
    for p in [(i, j, k) for (i, j, k) in list(vox) if k == 3 and abs(i) == 5 and j % 7 == 3]:
        del vox[p]
    return parts(Body=vox)


ROLES = [
    ("SewerManhole", sewer_manhole, FINE), ("LavaCrack", lava_crack, FINE), ("CrashPod", crash_pod, FINE),
    ("IceHole", ice_hole, FINE), ("BubbleVent", bubble_vent, FINE), ("SandSwirl", sand_swirl, FINE),
    ("OpenGrave", open_grave, FINE), ("JungleBush", jungle_bush, FINE), ("VoidRift", void_rift, FINE),
    ("GraveGate", grave_gate, FINE), ("LogBridge", log_bridge, FINE), ("RopeBridge", rope_bridge, FINE),
    ("VoidPath", void_path, FINE),
]
