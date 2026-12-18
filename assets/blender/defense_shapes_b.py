# Defense maps, group B (Pool, Onderwater, Woestijn): per location a lighthouse, a bridge over the
# moat and a few props, laid over the blocks of tools/generate_defense_maps.py (see defense_shapes_a
# for the sizes the lighthouse and bridge must have). Own palette voxel_kit.STORY_COLORS["DefenseB"].
import math

import voxel_kit as kit
from defense_shapes_a import FINE, TOWER, angle_of, disc, lighthouse_frame, parts, plank_deck, polar, wave_bell
from island_shapes_a import wave
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)

BIG = 2.0  # backdrop pieces far away


def grounded(vox):
    lowest = min(k for (_, _, k) in vox)
    return {(i, j, k - lowest): c for (i, j, k), c in vox.items()}


# --- Pool ------------------------------------------------------------------------------------------
def snow(i, j, k):
    w = wave(i, j, k)
    return DB_SNOW_SHADE if w < -1.3 else DB_SNOW


def ice(i, j, k):
    w = wave(i, j, k, .7)
    return DB_ICE_LIGHT if w > 1.2 else (DB_ICE_DARK if w < -1.2 else DB_ICE)


def polar_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DB_RED_DARK if k in (13, 18, 35, 40) else DB_RED
    if k % 8 == 0 or int(a) % 30 < 2:
        return DB_WHITE_SHADE
    return DB_WHITE


def polar_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        polar_wall, lambda i, j, k: DB_RED_DARK if k == 61 else DB_STEEL,
        lambda i, j, k: DB_STEEL_DARK, lambda i, j, k: DB_STEEL_DARK,
        lambda i, j, k: snow(i, j, k) if k >= 72 else DB_RED,
        lambda i, k: DB_WOOD if k % 4 else DB_WOOD_DARK, None)
    for p in list(tower):  # snow on the ledges and frost at the foot
        i, j, k = p
        if k in (19, 41) and math.hypot(i + .5, j + .5) > 9.4 and (i, j, k + 1) not in tower:
            tower[p] = DB_SNOW
        elif k < 4 and wave(i, j, k) > .4:
            tower[p] = DB_ICE_LIGHT
    for n in range(14):  # icicles under the gallery
        x, y = polar(n * 360 / 14, 12.3)
        for k in range(57 - n % 3, 60):
            gallery[(math.floor(x), math.floor(y), k)] = DB_ICE_LIGHT
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def polar_bridge():
    p = plank_deck(lambda i, j, k: DB_WOOD if j % 3 else DB_WOOD_DARK, lambda i, j, k: DB_WOOD_DARK,
                   lambda i, j, k: DB_WOOD_DARK, lambda i, j, k: DB_WOOD, None, lambda i, j, k: DB_WOOD_DARK)
    deck = p["Deck"][0]
    for (i, j, k) in list(deck):  # snow on the deck edges
        if k == 3 and (i in (-10, 9) or wave(i, j, k) > 1.4):
            deck[(i, j, k)] = DB_SNOW
    return p


def igloo():
    body = {}
    for k in range(0, 15):
        r = math.sqrt(max(0, 15 ** 2 - k ** 2))
        disc(body, k, k, r, lambda i, j, kk: DB_SNOW_SHADE if (kk % 3 == 0 or int(angle_of(i, j)) % 30 < 4) else DB_SNOW, r - 1.5 if k < 12 else None)
    for k in range(0, 7):  # the tunnel to the door (front, -Y)
        for i in range(-4, 4):
            for j in range(-20, -12):
                if abs(i + .5) < 3.6 - max(0, k - 4) * 1.2:
                    body[(i, j, k)] = DB_SNOW if abs(i + .5) > 2 or k > 5 else DB_DOOR_DARK
    for p in [p for p in body if p[1] < -12 and abs(p[0] + .5) < 2 and p[2] < 5]:
        body[p] = DB_DOOR_DARK
    return parts(Body=body)


def ice_spike():
    vox = {}
    for n, (x, y, h, lean) in enumerate(((0, 0, 26, 0), (4, 2, 16, .2), (-3, 3, 12, -.25), (2, -3, 9, .15))):
        for k in range(h):
            r = 2.6 * (1 - k / h) + .3
            ox = x + lean * k
            for i in range(math.floor(ox - r) - 1, math.ceil(ox + r) + 1):
                for j in range(math.floor(y - r) - 1, math.ceil(y + r) + 1):
                    if math.hypot(i + .5 - ox, j + .5 - y) <= r:
                        vox[(i, j, k)] = ice(i, j, k)
    return parts(Body=vox)


def iceberg():
    vox = {}
    for n in range(5):
        a = n * 1.3
        ellipsoid(vox, (math.cos(a) * 6, math.sin(a) * 4, 6 + n * 2.5), (11 - n, 9 - n, 8 + n), ice)
    for p in list(vox):
        if p[2] > 4 and (p[0], p[1], p[2] + 1) not in vox and wave(*p) > -.5:
            vox[p] = DB_SNOW
    return parts(Body=grounded(vox))


def snow_pine():
    vox = {}
    box(vox, -1, 0, -1, 0, 0, 5, DB_WOOD_DARK)
    for layer, (k0, r) in enumerate(((4, 7), (10, 5.5), (15, 4), (19, 2.5))):
        for k in range(k0, k0 + 6):
            rr = r * (1 - (k - k0) / 6) + .5
            disc(vox, k, k, rr, lambda i, j, kk: DB_SNOW if (kk == k0 + 1 or wave(i, j, kk) > 1) else (DB_PINE if (i + j) % 3 else DB_PINE_DARK))
    vox[(0, 0, 25)] = DB_SNOW
    return parts(Body=vox)


# --- Onderwater ------------------------------------------------------------------------------------
def dome_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DB_BRASS if k in (13, 18, 35, 40) else DB_TEAL
    if int(a) % 45 < 3 or k % 10 == 0:
        return DB_RIVET
    if k % 10 == 5 and int(a) % 45 == 22:
        return DB_PORTHOLE_GLOW
    return DB_HULL if wave(i, j, k) > -1.2 else DB_HULL_DARK


def dome_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        dome_wall, lambda i, j, k: DB_BRASS if k == 61 else DB_HULL_DARK,
        lambda i, j, k: DB_BRASS, lambda i, j, k: DB_BRASS,
        lambda i, j, k: DB_TEAL if (k + int(angle_of(i, j)) // 20) % 2 else DB_BRASS,
        lambda i, k: DB_HULL_DARK if k % 3 else DB_RIVET, DB_PORTHOLE_GLOW)
    for n in range(7):  # seaweed and barnacles at the foot
        x, y = polar(n * 51 + 10, 10.4)
        for k in range(0, 4 + n % 4):
            tower[(math.floor(x), math.floor(y), k)] = DB_WEED if k % 2 else DB_WEED_DARK
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def dome_bridge():
    return plank_deck(lambda i, j, k: DB_GRATE if (i + j) % 2 else DB_HULL_DARK, lambda i, j, k: DB_HULL,
                      lambda i, j, k: DB_BRASS, lambda i, j, k: DB_HULL, lambda i, j, k: DB_PORTHOLE_GLOW,
                      lambda i, j, k: DB_HULL_DARK)


def coral(seed, main, tip):
    vox = {}
    box(vox, -3, 2, -3, 2, 0, 1, DB_REEF)
    for n in range(5):
        a = seed + n * 1.25
        x = y = 0.0
        for k in range(2, 10 + (n * 3) % 8):
            x += math.cos(a) * .45
            y += math.sin(a) * .45
            box(vox, math.floor(x), math.floor(x), math.floor(y), math.floor(y), k, k, main)
        vox[(math.floor(x), math.floor(y), k + 1)] = tip
    return parts(Body=vox)


def kelp():
    vox = {}
    for n, (x, y, h) in enumerate(((0, 0, 30), (3, 1, 24), (-2, 2, 20), (1, -3, 26))):
        for k in range(h):
            dx = round(math.sin(k / 4 + n) * 1.2)
            vox[(x + dx, y, k)] = DB_WEED if (k + n) % 5 else DB_WEED_DARK
            if k % 6 == 3:
                vox[(x + dx + 1, y, k)] = DB_WEED
    return parts(Body=vox)


def clam():
    shell, pearl = {}, {}
    ellipsoid(shell, (0, 0, 2), (9, 7, 3), lambda i, j, k: DB_SHELL if (i // 2) % 2 else DB_SHELL_DARK)
    for (i, j, k) in list(shell):  # the lid stands open
        if k >= 2:
            del shell[(i, j, k)]
    for j in range(0, 8):
        for i in range(-8, 8):
            k = 3 + j
            if abs(i + .5) < 9 * math.sqrt(max(0, 1 - (j / 7.5) ** 2)):
                shell[(i, j + 1, k)] = DB_SHELL if (i // 2) % 2 else DB_SHELL_DARK
    ellipsoid(pearl, (0, -1, 3.5), (2, 2, 2), lambda i, j, k: DB_PEARL_GLOW)
    return parts(Body=grounded({**shell, **pearl}))


# --- Woestijn --------------------------------------------------------------------------------------
def sandstone(i, j, k):
    if k % 3 == 0:
        return DB_SANDSTONE_DARK
    w = wave(i, j, k)
    return DB_SANDSTONE_LIGHT if w > 1.3 else DB_SANDSTONE


def desert_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        if k in (13, 18, 35, 40):
            return DB_GOLD
        return DB_LAPIS if (int(a) // 15 + k) % 2 else DB_TURQUOISE
    row = k // 3
    if k % 3 == 0 or int(a + (row % 2) * 10) % 20 < 2:
        return DB_SANDSTONE_DARK
    return DB_SANDSTONE_LIGHT if wave(i, j, k) > 1.4 else DB_SANDSTONE


def desert_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        desert_wall, lambda i, j, k: DB_GOLD if k == 61 else sandstone(i, j, k),
        lambda i, j, k: DB_SANDSTONE_DARK, lambda i, j, k: DB_GOLD,
        lambda i, j, k: DB_GOLD if k >= 74 else DB_LAPIS,
        lambda i, k: DB_DOOR_WOOD if k % 4 else DB_GOLD, None)
    for k in range(0, 11):  # door frame of carved stone
        for i in (-4, 3):
            tower[(i, -10, k)] = DB_SANDSTONE_DARK
    for i in range(-5, 5):
        tower[(i, -10, 11)] = DB_GOLD
    disc(tower, 0, 2, 12, sandstone, 8.5)
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def desert_bridge():
    return plank_deck(lambda i, j, k: DB_SANDSTONE_LIGHT if (i // 4 + j // 4) % 2 else DB_SANDSTONE,
                      lambda i, j, k: DB_SANDSTONE_DARK, lambda i, j, k: DB_SANDSTONE_DARK,
                      lambda i, j, k: DB_SANDSTONE, lambda i, j, k: DB_GOLD, sandstone)


def obelisk():
    vox, tip = {}, {}
    box(vox, -6, 5, -6, 5, 0, 2, DB_SANDSTONE_DARK)
    for k in range(3, 38):
        s = 3.6 - k * .045
        box(vox, -round(s), round(s) - 1, -round(s), round(s) - 1, k, k,
            lambda i, j, kk: DB_GLYPH if (j == -round(s) and kk % 4 == 1 and i % 2 == 0) else sandstone(i, j, kk))
    for k in range(38, 42):
        s = 2 - (k - 38) * .5
        box(tip, -max(1, round(s)), max(1, round(s)) - 1, -max(1, round(s)), max(1, round(s)) - 1, k, k, DB_GOLD_GLOW)
    vox.update(tip)
    return parts(Body=vox)


def palm():
    vox = {}
    x = 0.0
    for k in range(26):
        x += .12
        box(vox, math.floor(x) - 1, math.floor(x), -1, 0, k, k, DB_TRUNK if k % 3 else DB_TRUNK_DARK)
    top = (math.floor(x), 0, 26)
    for n in range(7):
        a = math.radians(n * 360 / 7)
        for s in range(12):
            px, py = top[0] + math.cos(a) * s, math.sin(a) * s
            pz = top[2] + 1 - (s * s) / 22
            box(vox, math.floor(px), math.floor(px), math.floor(py), math.floor(py), math.floor(pz), math.floor(pz) + (1 if s < 6 else 0),
                DB_PALM if s % 4 else DB_PALM_DARK)
    ellipsoid(vox, (top[0], 0, 25.5), (2, 2, 1.5), lambda i, j, k: DB_TRUNK_DARK)
    return parts(Body=vox)


def column():
    """A broken column with a fallen drum beside it."""
    vox = {}
    box(vox, -5, 4, -5, 4, 0, 1, DB_SANDSTONE_DARK)
    for k in range(2, 22):
        disc(vox, k, k, 3.6, lambda i, j, kk: DB_SANDSTONE_DARK if int(angle_of(i, j)) % 40 < 8 else sandstone(i, j, kk))
    for p in [p for p in vox if p[2] > 17 + (p[0] + p[1]) * .6]:
        del vox[p]
    for j in range(6, 14):  # fallen drum
        for i in range(-12, -5):
            for k in range(0, 7):
                if math.hypot(i + 8.5, k - 3) <= 3.6:
                    vox[(i, j, k)] = sandstone(i, j, k)
    return parts(Body=vox)


def pyramid():
    vox, cap = {}, {}
    for k in range(30):
        s = 30 - k
        box(vox, -s, s - 1, -s, s - 1, k, k, lambda i, j, kk: DB_SANDSTONE_DARK if kk % 2 == 0 else (DB_SANDSTONE_LIGHT if wave(i, j, kk) > 1.3 else DB_SANDSTONE))
    for k in range(30, 33):
        s = 33 - k
        box(cap, -s, s - 1, -s, s - 1, k, k, DB_GOLD_GLOW)
    vox.update(cap)
    return parts(Body=vox)


def polar_bell():
    def deco(frame, bell):
        box(frame, -9, 1, -2, 1, 23, 23, DB_SNOW)
        for i in (-8, -4, -1):
            frame[(i, 0, 20)] = DB_ICE_LIGHT
    return wave_bell(DB_WOOD, DB_STEEL_DARK, DB_STEEL, DB_STEEL_DARK, DB_SNOW, deco=deco)


def dome_bell():
    def deco(frame, bell):
        for k in range(4, 20, 3):
            frame[(-2, 0, k)] = DB_RIVET
    return wave_bell(DB_HULL, DB_BRASS, DB_BRASS, DB_GOLD, DB_HULL_DARK, deco=deco)


def desert_bell():
    def deco(frame, bell):
        box(frame, -14, 1, -1, 0, 23, 23, DB_LAPIS)
    return wave_bell(sandstone, DB_GOLD, DB_GOLD, DB_SANDSTONE_DARK, DB_SANDSTONE_DARK, second_post=True, deco=deco)


ROLES = [
    ("PolarBell", polar_bell, FINE), ("DomeBell", dome_bell, FINE), ("DesertBell", desert_bell, FINE),
    ("PolarTower", polar_tower, TOWER), ("PolarBridge", polar_bridge, FINE), ("Igloo", igloo, FINE),
    ("IceSpike", ice_spike, FINE), ("Iceberg", iceberg, BIG), ("SnowPine", snow_pine, FINE),
    ("DomeTower", dome_tower, TOWER), ("DomeBridge", dome_bridge, FINE), ("Coral", lambda: coral(0.3, DB_CORAL_PINK, DB_CORAL_GLOW), FINE),
    ("CoralB", lambda: coral(2.1, DB_CORAL_ORANGE, DB_SEA_GLOW), FINE), ("Kelp", kelp, FINE), ("Clam", clam, FINE),
    ("DesertTower", desert_tower, TOWER), ("DesertBridge", desert_bridge, FINE), ("Obelisk", obelisk, FINE),
    ("Palm", palm, FINE), ("Column", column, FINE), ("Pyramid", pyramid, BIG),
]
