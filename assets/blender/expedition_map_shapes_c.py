# Schrootexpeditie, set ExpMapC: the overgrown army base (tools/expedition_military.py). Works like
# expedition_map_shapes_b.py (whose halls, containers and lamps it uses, as well as the plants and scrap of
# _a.py); buildings follow the boxes of military_plan.py. Own palette voxel_kit.STORY_COLORS["ExpMapC"],
# which starts with the colours of ExpMapB. Frame: x = right, y = up, z = towards the front (studs).
import math

import expedition_map_shapes_b as factory
import military_plan  # adds the buildings to PLANS
import voxel_kit as kit
from defense_shapes_a import FINE, parts
from expedition_map_shapes_a import Put, blob, bricks, concrete, disc, disc_z, ivy, ivy_fn, leaf, metal, patchy, rust, wheel, wood
from factory_plan import FURNITURE, PLANS
from island_shapes_a import wave
from outskirts_plan import FLOOR
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)
hall, letters, stripes = factory.hall, factory.letters, factory.stripes
factory.FONT.update({"L": "100100100100111", "H": "101101111101101", "Q": "111101101111001", "T": "111010010010010", "S": "111100111001111", "7": "111001010010010", "X": "101101010101101"})

olive = patchy(MI_OLIVE_LIGHT, MI_OLIVE, MI_OLIVE_DARK, 2)
camo = lambda i, j, k: MI_BROWN if wave(i // 3, j // 3, k // 3) > 1.1 else (MI_OLIVE_DARK if wave(i // 3 + 9, j // 3, k // 3) > 1 else MI_OLIVE)
desert = lambda i, j, k: MI_BROWN if wave(i // 3, j // 3, k // 3) > 1.3 else (OU_RUST if wave(i // 2 + 5, j // 2, k // 2) > 2 else MI_SAND)
plane = lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 1.9 else (MI_PLANE_DARK if j % 8 == 0 else (MI_PLANE_LIGHT if wave(i // 5, j // 8, k // 5) > 1 else MI_PLANE))
sandbag = lambda i, j, k: MI_SAND_DARK if (i + j + k // 2 * 3) % 6 == 0 or k % 2 == 1 and wave(i, j, k) > 1.4 else (MI_SAND_LIGHT if k % 2 else MI_SAND)
canvas = lambda i, j, k: MI_CANVAS_DARK if (i + j) % 8 == 0 else (OU_MOSS if wave(i // 3, j // 3, k // 3) > 2 else (MI_CANVAS_LIGHT if wave(i // 4, j // 4, k // 4) > 1 else MI_CANVAS))
OLIVE_BOARDS = lambda i, j, k: MI_OLIVE_DARK if k % 3 == 0 or wave(i // 3, j // 3, k // 3) < -2 else (MI_OLIVE_LIGHT if wave(i // 6, j // 6, k // 3) > 1 else MI_OLIVE)
SAND_BOARDS = lambda i, j, k: MI_SAND_DARK if k % 3 == 0 or wave(i // 3, j // 3, k // 3) < -2 else (MI_SAND_LIGHT if wave(i // 6, j // 6, k // 3) > 1 else MI_SAND)
lab_wall = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 3) > 2.3 else (FA_LOCO if k in (7, 8) else (MI_LAB_DARK if k % 8 == 0 or (i + j) % 12 == 0 else (MI_LAB_LIGHT if wave((i + j) // 12, 1, k // 8) > .8 else MI_LAB)))


def star(a, x, y, z0, z1, color=None):
    """A five by five army star."""
    for dy, row in enumerate(("00100", "11111", "01110", "01110", "11011")):
        for dx, bit in enumerate(row):
            if bit == "1": a(x + dx * .5 - 1.25, x + dx * .5 - .75, y - dy * .5, y - dy * .5 + .5, z0, z1, OU_WHITE_DIRTY if color is None else color)


# --- Things inside -----------------------------------------------------------------------------------------
factory_furniture = factory.furniture


def furniture(put, kind):
    if kind not in ("bunk", "specimen", "cage", "console", "server", "maptable", "stretcher", "ammo", "jet", "engine", "seats", "labtable"):
        return factory_furniture(put, kind)
    w, h, d = FURNITURE[kind]
    a, b = w / 2, d / 2
    if kind == "bunk":
        for x in (-a, a - .5):
            for z in (-b, b - .5): put(x, x + .5, 0, h, z, z + .5, MI_OLIVE_DARK)
        for y in (1, 4): put(-a, a, y, y + .5, -b, b, OU_METAL_DARK); put(-a + .5, a - .5, y + .5, y + 1, -b, b, lambda i, j, k, y=y: MI_CANVAS_LIGHT if (i + j) % 7 else MI_CANVAS); put(-a + .5, a - .5, y + 1, y + 1.5, -b + .5, -b + 2, OU_WHITE_DIRTY)
    elif kind == "specimen":
        put(-a, a, 0, 1.5, -b, b, OU_METAL_DARK); put(-a, a, 7.5, h, -b, b, OU_METAL_DARK); put(-a, a, 1, 1.5, b - .5, b, OU_YELLOW)
        put(-1.5, 1.5, 1.5, 7.5, -1.5, 1.5, MI_SPECIMEN_GLOW)
        for s in (-1, 1):
            for t in (-1, 1): put(s * 2 - .25, s * 2 + .25, 1.5, 7.5, t * 2 - .25, t * 2 + .25, OU_METAL)
        put(-1, 1, 2.5, 5, 1.5, 2, FA_LOCO_DARK); put(-.5, .5, 5, 6.5, 1.5, 2, FA_LOCO); put(-1.5, -1, 3.5, 5.5, 1.5, 2, FA_LOCO)  # what floats in it
    elif kind == "cage":
        put(-a, a, 0, .5, -b, b, OU_METAL_DARK); put(-a, a, h - .5, h, -b, b, OU_METAL_DARK)
        n = int(w * 2)
        for q in range(0, n + 1, 2):
            x = min(-a + q * .5, a - .5); put(x, x + .5, .5, h - .5, -b, -b + .5, OU_METAL)
            if not 6 < q < 12: put(x, x + .5, .5, h - .5, b - .5, b, OU_METAL)  # bent open
        for q in range(0, int(d * 2), 2): z = -b + q * .5; put(-a, -a + .5, .5, h - .5, z, z + .5, OU_METAL); put(a - .5, a, .5, h - .5, z, z + .5, OU_METAL)
        put(-a, a, 4, 4.5, -b, -b + .5, OU_METAL); put(-1.5, 0, .5, 1, -1, 1, OU_RED_DARK); put(1.5, 3, .5, 1, -2, 0, OU_DRY)
    elif kind == "console":
        put(-a, a, 0, 2.5, -b, b, MI_LAB_DARK); put(-a, a, 2.5, 3, -b, b - .5, OU_METAL_DARK); put(-a, a, 3, h, -b, -b + 1, OU_METAL_DARK)
        for n in range(3): x = -4 + n * 3; put(x, x + 2, 3.25, 4.75, -b + 1, -b + 1.25, MI_SCREEN_GLOW if n != 1 else OU_BLACK)
        for n in range(6): put(-4 + n * 1.5, -3.5 + n * 1.5, 3, 3.25, 0, .5, (OU_RED, OU_YELLOW, OU_METAL_LIGHT)[n % 3])
    elif kind == "server":
        put(-a, a, 0, h, -b, b, lambda i, j, k: OU_BLACK if k % 3 else OU_METAL_DARK)
        for n in range(7): put(-a - .0, -a + .25, 1 + n, 1.5 + n, -b + 1 + n * 3 % 4, -b + 1.5 + n * 3 % 4, MI_SCREEN_GLOW if n % 2 else OU_RED); put(a - .25, a, 1 + n, 1.5 + n, -b + 1 + n * 2 % 5 * .8, -b + 1.5 + n * 2 % 5 * .8, MI_SPECIMEN_GLOW)
    elif kind == "maptable":
        put(-a, a, 2, 2.5, -b, b, wood)
        for x in (-a, a - .5):
            for z in (-b, b - .5): put(x, x + .5, 0, 2, z, z + .5, OU_WOOD_DARK)
        put(-a + .5, a - .5, 2.5, 2.75, -b + .5, b - .5, lambda i, j, k: FA_PANE if wave(i // 2, j // 2, 0) > 1 else (MI_OLIVE_LIGHT if wave(i // 2, j // 2, 1) > .5 else MI_SAND_LIGHT))
        put(-1, -.5, 2.75, 3, 0, .5, OU_RED); put(1.5, 2, 2.75, 3, -1, -.5, OU_RED)
    elif kind == "stretcher":
        put(-a, a, 1.5, 2, -b, b, MI_CANVAS); put(-a, -a + .5, 1.5, 2, -b, b, OU_WOOD_DARK); put(a - .5, a, 1.5, 2, -b, b, OU_WOOD_DARK)
        for z in (-b + 1, b - 1.5): put(-a, a, 0, 1.5, z, z + .5, OU_METAL_DARK)
        put(-1, 1, 2, h, -b + .5, -b + 1.5, OU_WHITE); put(-.5, .5, 2, 2.25, 0, 2, OU_RED_DARK)
    elif kind == "ammo":
        for n, (x, y, z) in enumerate(((-2.5, 0, -1.5), (0, 0, -1.25), (-1.5, 2, -1.5))):
            put(x, x + 2.5, y, y + 2, z, z + 2.5, olive); put(x, x + 2.5, y + 1.5, y + 2, z, z + 2.5, MI_OLIVE_DARK); put(x + 1, x + 1.5, y + 1, y + 1.5, z + 2.5, z + 2.75, OU_YELLOW)
    elif kind == "jet":  # nose at the front
        for n in range(48):
            z = -12 + n * .5; r = 1.75 if n < 30 else max(.4, 1.75 - (n - 30) * .078)
            disc_z(put.g, put.vox, r, put.o[2] + z, put.o[2] + z + .5, plane if n > 2 else OU_BLACK, put.o[0], put.o[1] + 3)
        for n in range(16): put(-a + n * .5, -a + n * .5 + .5, 2.5, 3, -7, -5 + n * .5, plane); put(a - .5 - n * .5, a - n * .5, 2.5, 3, -7, -5 + n * .5, plane)
        put(-1, 1, 4.5, 5.5, 2, 6, OU_GLASS); put(-.25, .25, 4.5, 7, -12, -8.5, MI_PLANE_DARK); put(-4, 4, 3, 3.5, -12, -9.5, plane); star(put, -5.5, 3, -4, -3.5)
        for x, z in ((-2.5, -4), (2, -4), (-.25, 6)): put(x, x + .5, 0, 2, z, z + .5, OU_BLACK)
        for s in (-1, 1): put(s * 5 - .5, s * 5 + .5, 1.5, 2.5, -7, -1, OU_WHITE_DIRTY); put(s * 5 - .5, s * 5 + .5, 1.5, 2.5, -1, 0, OU_RED)
    elif kind == "engine":
        put(-a + .5, a - .5, 0, 1, -b + .5, b - .5, OU_YELLOW)
        for n in range(14): disc_z(put.g, put.vox, 1.75 if n % 4 else 1.5, put.o[2] - b + n * .5, put.o[2] - b + n * .5 + .5, OU_BLACK if n > 11 else (rust if n % 5 == 0 else metal), put.o[0], put.o[1] + 2.5)
    elif kind == "seats":
        put(-a, a, 1, 1.5, -b, b, MI_CANVAS); put(-a, -a + .5, 1.5, h, -b, b, lambda i, j, k: OU_RED_DARK if j % 4 == 0 else MI_CANVAS_DARK)
        for z in range(int(-b), int(b), 4): put(-a, a, 0, 1, z, z + .5, OU_METAL_DARK)
    elif kind == "labtable":
        put(-a, a, 2.5, 3, -b, b, MI_LAB_LIGHT); put(-a, -a + 2, 0, 2.5, -b, b, MI_LAB_DARK); put(a - 2, a, 0, 2.5, -b, b, MI_LAB_DARK)
        put(-3, -2.5, 3, h, -1, -.5, MI_SPECIMEN_GLOW); put(-2, -1.5, 3, 3.5, 0, .5, OU_RED); put(1, 2, 3, h, -.5, .5, OU_METAL_DARK); put(-.5, .5, 3, 3.25, -1, .5, OU_WHITE)


factory.furniture = furniture  # hall() looks it up there


# --- Buildings ------------------------------------------------------------------------------------------------
def lab_roof(g, top, inside, p):
    """The ceiling, and the concrete front that sticks out of the hill, with its blast doors."""
    w, d, h = p.w, p.d, p.h
    g.box(inside, -w / 2, w / 2, h, h + .5, -d / 2, d / 2, lambda i, j, k: MI_LAB_DARK if i % 12 == 0 or j % 12 == 0 else OU_CONCRETE)
    for x in (-24, -8, 7, 23): g.box(inside, x, x + 1, h - 1, h, -d / 2 + 1, d / 2 - 1, OU_METAL_DARK)
    for x in (-14, 15): g.box(inside, x - 1, x + 1, h - 2.5, h - .5, -9, d / 2 - 1, lambda i, j, k: OU_METAL if j % 8 else OU_METAL_DARK)
    a = Put(g, top, 0, 0, d / 2)
    slab = patchy(OU_CONCRETE_LIGHT, OU_CONCRETE, OU_CONCRETE_DARK, 4)
    a(-34, 34, h, 18, -1.5, 1, slab); a(-35, 35, 18, 19, -2, 1.5, slab)
    for x in (-34, -22, 20, 32): a(x, x + 2, 0, 18, 0, 2.5, slab)
    for s in (-1, 1):  # the doors stand open
        a(s * 7.75 - .75, s * 7.75 + .75, 0, 11, 0, 3, stripes); a(s * 13 - 4.5, s * 13 + 4.5, .5, 10.5, 1, 2, lambda i, j, k: OU_RUST if wave(i // 3, 0, k // 3) > 1.6 else (OU_METAL_DARK if k % 5 == 0 or i % 8 == 0 else OU_METAL)); a(s * 13 - 1, s * 13 + 1, 4.5, 6.5, 2, 2.5, OU_YELLOW)
    a(-8.5, 8.5, 10.5, 11.5, 0, 3, stripes)
    a(-9, 9, 11.5, 17.5, 1, 1.5, OU_RED_DARK); letters(a, "LAB7", -7.5, 12, 1, 1.5, 2, OU_CREAM)
    for n in range(26):
        x = -33 + n * 2.6
        if abs(x) > 9.5: a(x, x + 1, 18 - 1 - n * 7 % 9, 19.5, 1.5 if n % 3 else 1, 2, ivy_fn)


def arch_roof(g, top, inside, p):
    """A round hangar roof of bent sheets, some gone."""
    w, d, h = p.w, p.d, p.h
    r = p.rise
    for i in g.rng(-w / 2 - .5, w / 2 + .5):
        x = (i + .5) * g.v
        y = h + r * math.sqrt(max(0, 1 - (x / (w / 2 + 1)) ** 2))
        x2 = abs(x) + .5; y2 = h + r * math.sqrt(max(0, 1 - (x2 / (w / 2 + 1)) ** 2))
        lo, hi = math.floor(min(y, y2) / g.v) - 1, math.floor(y / g.v)
        for j in g.rng(-d / 2 - 1, d / 2 + 1):
            if wave(i // 6 + 3, j // 6, 2) > 2.3 and j % 12: continue
            for k in range(lo, hi + 1): top[(i, j, k)] = OU_MOSS if wave(i // 4, j // 4, 0) > 1.7 else (OU_RUST if wave(i // 3, j // 5, 2) > 1.6 else (MI_OLIVE_DARK if j % 6 == 0 else MI_OLIVE))
        for z in (d / 2 - .5, -d / 2): g.box(top, i * g.v, i * g.v + g.v, h, max(h, y - .5), z, z + .5, lambda i, j, k: MI_PLANE_DARK if i % 6 == 0 else (OU_RUST if wave(i // 3, 1, k // 3) > 1.6 else MI_PLANE))
    a = Put(g, top, 0, 0, d / 2); star(a, 0, h + 6, .5, 1); a(-14, 14, h - 1.5, h, .5, 1, stripes)


def tower_top(g, top, inside, p):
    """The shaft and the glass cabin of the control tower."""
    h = p.h
    g.box(top, -8.5, 8.5, h, h + 1, -8.5, 8.5, concrete)
    g.box(top, -5.5, 5.5, h + 1, 28, -5.5, 5.5, lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 2 else (OU_RED if k // 10 % 2 else OU_WHITE_DIRTY))
    for y in (15, 21): Put(g, top, 0, 0, 5.5)(-1.5, 1.5, y, y + 3, 0, .5, OU_BLACK)
    g.box(top, -8, 8, 28, 29, -8, 8, OU_METAL_DARK)
    for x0, x1, z0, z1 in ((-7, 7, 6.5, 7), (-7, 7, -7, -6.5), (-7, -6.5, -7, 7), (6.5, 7, -7, 7)):
        g.box(top, x0, x1, 29, 31, z0, z1, MI_OLIVE); g.box(top, x0, x1, 31, 35, z0, z1, lambda i, j, k: OU_METAL_DARK if (i + j) % 7 == 0 else (FA_PANE_DARK if wave((i + j) // 7, 2, 0) < .6 else FA_PANE))
    for q in ((6.5, 7, 31, 33, 2, 4), (-3, -1, 32, 34, 6.5, 7)):  # broken panes
        for key in [k for k in top if q[0] <= k[0] * .5 < q[1] and q[2] <= k[2] * .5 < q[3] and q[4] <= -(k[1] + 1) * .5 < q[5]]: del top[key]
    g.box(top, -8, 8, 35, 36, -8, 8, OU_ROOF_DARK); g.box(top, -5, 5, 36, 37, -5, 5, OU_ROOF_GREY)
    for s in (-1, 1): g.box(top, -8.5, 8.5, 31, 31.5, s * 8.25 - .25, s * 8.25 + .25, OU_YELLOW); g.box(top, s * 8.25 - .25, s * 8.25 + .25, 31, 31.5, -8.5, 8.5, OU_YELLOW)
    for x, y in ((3, 45), (-3, 41)): g.box(top, x, x + .5, 37, y, 0, .5, OU_METAL)
    g.box(top, 2.5, 4, 45, 46, -.5, 1, OU_RED_GLOW)
    for n in range(20): t = n * .8; x, z = 5.5 * math.cos(t), 5.5 * math.sin(t); g.box(top, max(-6, min(5.5, x * 1.4)), max(-6, min(5.5, x * 1.4)) + .5, h + 1, h + 4 + n * 5 % 11, max(-6, min(5.5, z * 1.4)), max(-6, min(5.5, z * 1.4)) + .5, ivy_fn)


def hq_sign(g, top, p):
    a = Put(g, top, 0, 0, p.d / 2); a(-5, 5, 8.5, 12, .5, 1, MI_OLIVE_DARK); letters(a, "HQ", -2, 9, .5, 1, 1.5, OU_CREAM); star(a, -3.75, 11, 1, 1.5); star(a, 4, 11, 1, 1.5)
    g.box(top, -10, -4, 19.5, 22, -5, -1, metal)


def garage_sign(g, top, p):
    a = Put(g, top, 0, 0, p.d / 2)
    for ch, x in zip("73X", (-14, 0, 14)): a(x - 1.5, x + 1.5, 9.5, 12.5, .5, 1, OU_YELLOW); letters(a, ch, x - .75, 9.75, .5, 1, 1.5, OU_BLACK)


def tent_sign(g, top, p):
    a = Put(g, top, 0, 0, p.d / 2 + .5); a(-1.5, 1.5, 7.5, 10.5, 0, .5, OU_WHITE); a(-.5, .5, 7.5, 10.5, .5, .75, OU_RED); a(-1.5, 1.5, 8.5, 9.5, .5, .75, OU_RED)


def fuselage(name, tail):
    """Half a cargo plane on its belly, torn open at the front."""
    def build():
        p, g = PLANS[name], Grid(FINE)
        hull, inside = {}, {}
        d = p.d
        for j in g.rng(-d / 2, d / 2):
            z = -(j + .5) * g.v
            back = z + d / 2  # studs from the closed end
            s = min(1, .55 + back * (.03 if tail else .09)) if back < (15 if tail else 5) else 1
            lift = (1 - s) * (5 if tail else 1.5)
            for i in g.rng(-7, 7):
                for k in range(0, 23):
                    x, y = (i + .5) * g.v, (k + .5) * g.v
                    q = math.hypot(x / 6.75, (y - 4.75 - lift) / 6)
                    edge = d / 2 - z < 1.5 + wave(i // 2, k // 2, 3) * .9 + 1
                    if q > s or edge and z > 0: continue
                    if back < 1 or q > s - .13:
                        if not tail and back < 5 and y > 6 and abs(x) < 5: hull[(i, j, k)] = OU_GLASS if i % 5 else MI_PLANE_DARK
                        else: hull[(i, j, k)] = OU_RED_DARK if 8 <= k <= 9 else plane(i, j, k)
                    elif back > 1 and k == 0: inside[(i, j, k)] = OU_METAL if (i // 2 + j // 2) % 2 else OU_METAL_DARK
        for side, c, ww, y0, y1 in p.windows:
            for q in [q for q in hull if y0 <= q[2] * .5 < y1 and abs(-(q[1] + .5) * .5 - c) < ww / 2 and (q[0] > 0) == (side == "R") and abs(q[0]) > 9]: hull[q] = OU_GLASS
        for z in range(int(-d / 2) + 4, int(d / 2) - 2, 5):  # ribs
            for s in (-1, 1): g.box(inside, s * 5.75 - .25, s * 5.75 + .25, 1.5, 8, z, z + .5, MI_PLANE_DARK)
        for kind, x, z, turn in p.furniture: furniture(Put(g, inside, x, FLOOR, z, turn), kind)
        if tail:
            for n in range(26): g.box(hull, -.5, .5, 9, 10 + n * .5, -d / 2 + n * .12, -d / 2 + 9 - n * .16, OU_RED_DARK if n > 19 else plane)
            for n in range(16): g.box(hull, -7 - n * .5, -6.5 - n * .5, 8, 8.5, -d / 2 + n * .2, -d / 2 + 6, plane); g.box(hull, 6.5 + n * .5, 7 + n * .5, 8, 8.5, -d / 2 + n * .2, -d / 2 + 6, plane)
            for s in (-1, 1): g.box(hull, s * 5 - .5, s * 5 + .5, 7.5, 8.5, -d / 2, -d / 2 + 6, plane)
        else:
            for n in range(20): g.box(hull, 6 + n * .5, 6.5 + n * .5, 8.5, 9.5, -4 + n * .1, 5 - n * .1 + wave(n, 0, 0) * .4, plane)  # a stump of the wing
            for x in (-3, 1.5): g.box(hull, x, x + 1.5, 10, 11, -2 + x, 1 + x, ivy_fn)
            a = Put(g, hull, -6.75, 0, 8, 270); star(a, 0, 7, .0, .5)
        ivy(hull, (12, d), 13, 4 if tail else 1)
        return parts(Body=hull, Inside=inside)
    return build


def tent():
    old, factory.sheet_roof = factory.sheet_roof, canvas
    try: return hall("Tent", canvas, "gable", 2, base=canvas, sign=tent_sign)()
    finally: factory.sheet_roof = old


# --- Wrecks ------------------------------------------------------------------------------------------------------
def tank_wreck(opened):
    def build():
        g, vox = Grid(FINE), {}
        for s in (-1, 1):
            g.box(vox, s * 3.5 - 1, s * 3.5 + 1, .5, 3, -6.5, 6.5, lambda i, j, k: OU_BLACK if j % 2 else OU_METAL_DARK); g.box(vox, s * 3.5 - 1, s * 3.5 + 1, 0, .5, -5.5, 5.5, OU_BLACK)
            for z in (-5, -2.5, 0, 2.5, 5): g.box(vox, s * 4.5 - .25, s * 4.5 + .25, 1, 2, z - .5, z + .5, OU_METAL)
        g.box(vox, -2.5, 2.5, 1, 3.5, -6.5, 6, camo); g.box(vox, -4.5, 4.5, 3, 4, -6.5, 5.5, camo); g.box(vox, -3, 3, 4, 6.5, -4, 2.5, camo); g.box(vox, -2.5, 2.5, 4.5, 6, 2.5, 3.5, MI_OLIVE_DARK)
        for n in range(16): g.box(vox, -.5, .5, 5 - n * .1, 6 - n * .1, 3.5 + n * .5, 4 + n * .5, OU_BLACK if n > 13 else MI_OLIVE_DARK)
        g.box(vox, 1, 2.5, 6.5, 7, -2, -.5, MI_OLIVE_DARK); g.box(vox, -4, -2, 4, 5, -6, -4.5, MI_CANVAS); star(Put(g, vox, 3, 0, 0, 90), 0, 6, 0, .5)
        if opened: g.box(vox, -2, 0, 6.5, 7, -2.5, -.5, OU_BLACK); g.box(vox, -2, 0, 7, 9, -3, -2.5, MI_OLIVE_DARK); g.box(vox, 2, 4, 4, 4.5, 3, 5, OU_BLACK)
        else: g.box(vox, -2, 0, 6.5, 7, -2.5, -.5, MI_OLIVE_LIGHT); g.box(vox, 2, 4, 4, 5.5, 3, 5, olive)
        for n in range(9): g.box(vox, (-1) ** n * 4.75 - .25, (-1) ** n * 4.75 + .25, 0, 1 + n * 5 % 7 * .5, -6 + n * 1.4, -5.5 + n * 1.4, leaf)
        return parts(Body=vox)
    return build


def jeep_wreck(opened):
    def build():
        g, vox = Grid(SMALL), {}
        for z in (3, -3):
            for s in (-1, 1): wheel(g, vox, *((-2.5, -1.75) if s < 0 else (1.75, 2.5)), z, flat=(s, z) == (-1, 3))
        g.box(vox, -1.75, 1.75, 1, 1.75, -4.75, 4.75, OU_BLACK); g.box(vox, -2.25, 2.25, 1.75, 3, -4.75, 1.5, olive); g.box(vox, -1.75, 1.75, 3, 3.25, -4.25, 1.25, OU_BLACK)
        g.box(vox, -2, 2, 1.75, 3.5, 1.5, 4.75, olive)
        if opened: g.box(vox, -1.75, 1.75, 3.25, 3.5, 2, 4.5, OU_BLACK); [g.box(vox, -2, 2, 3.5 + n * .25, 3.75 + n * .25, 1.5 + n * .1, 1.75 + n * .1, olive) for n in range(9)]
        else: g.box(vox, -1.75, 1.75, 3.5, 3.75, 1.75, 4.5, MI_OLIVE_LIGHT); g.box(vox, -1.75, 1.5, 3, 4.5, -4.5, -2.75, lambda i, j, k: MI_OLIVE_DARK if i % 5 == 0 else MI_BROWN)
        for x in (-2, 1.75): g.box(vox, x, x + .25, 3.5, 5.25, 1.25, 1.5, OU_METAL_DARK); g.box(vox, x, x + .25, 3, 6, -2.5, -2.25, OU_METAL_DARK)
        g.box(vox, -2, 2, 5.25, 5.5, 1.25, 1.5, OU_METAL_DARK); g.box(vox, .25, 1.75, 3.75, 5, 1.25, 1.5, OU_GLASS); g.box(vox, -2, 2, 6, 6.25, -2.5, -2.25, OU_METAL_DARK)
        for x in (-1.5, .5): g.box(vox, x, x + 1, 2.5, 3.25, -1.25, 0, MI_CANVAS_DARK); g.box(vox, x, x + 1, 3.25, 4.5, -1.5, -1.25, MI_CANVAS_DARK)
        for n in range(5): g.box(vox, -1 + n * .5, -.75 + n * .5, 2, 3.25, 4.75, 5, OU_BLACK)
        for s in (-1, 1): g.box(vox, s * 1.625 - .25, s * 1.625 + .25, 2.5, 3, 4.75, 5, OU_WHITE)
        disc_z(g, vox, 1, -5.25, -4.75, OU_BLACK, 0, 2.75)
        for n in range(8): g.box(vox, (-1) ** n * 2.4 - .1, (-1) ** n * 2.4 + .15, 0, .75 + n % 3 * .5, -4 + n, -3.75 + n, leaf)
        return parts(Body=vox)
    return build


def army_truck(opened):
    def build():
        g, vox = Grid(SMALL), {}
        for z in (5, -2.75, -5.25):
            for s in (-1, 1): wheel(g, vox, *((-3, -2.25) if s < 0 else (2.25, 3)), z, flat=(s, z) == (-1, 5))
        g.box(vox, -1.5, 1.5, 1, 1.75, -7.5, 7, OU_BLACK); g.box(vox, -2.75, 2.75, 1.75, 4, 4.5, 7.5, camo); g.box(vox, -3, 3, 1.75, 4.25, 1.75, 4.75, camo); g.box(vox, -3, 3, 4.25, 6.75, 1.75, 4.25, lambda i, j, k: camo(i, j, k) if k > 24 or j > -10 or abs(i + .5) > 11 and j < -15 else OU_GLASS)
        g.box(vox, -3, 3, 1, 1.75, 7.25, 7.75, OU_METAL_DARK); g.box(vox, -1.5, 1.5, 2, 3.5, 7.5, 7.75, lambda i, j, k: OU_BLACK if i % 2 else OU_METAL_DARK)
        for s in (-1, 1): g.box(vox, s * 2.125 - .375, s * 2.125 + .375, 2.25, 3, 7.5, 7.75, OU_WHITE)
        g.box(vox, -3, 3, 1.75, 3.25, -7.5, 1.5, camo)
        for z in (-7.5, -4.5, -1.5, 1.25):
            for s in (-1, 1): g.box(vox, s * 2.875 - .125, s * 2.875 + .125, 3.25, 6.5, z, z + .25, OU_METAL_DARK)
            g.box(vox, -3, 3, 6.5, 6.75, z, z + .25, OU_METAL_DARK)
        for i in g.rng(-3, 3):  # the cover, torn open when searched
            for j in g.rng(-1.5, 7.5):
                if opened and wave(i // 4, j // 4, 1) > -.3: continue
                vox[(i, j, 27)] = canvas(i, j, 0)
        if not opened:
            for s in (-1, 1): g.box(vox, s * 2.875 - .125, s * 2.875 + .125, 3.25, 6.75, -7.5, 1.5, canvas)
            g.box(vox, -2, 1.5, 3.25, 5.25, -7.25, -5, olive)
        else: g.box(vox, -2.75, 2.75, 3, 3.25, -7.25, 1.25, OU_BLACK)
        for n in range(8): g.box(vox, (-1) ** n * 3 - .1, (-1) ** n * 3 + .15, 0, .75 + n % 3 * .5, -7 + n * 1.8, -6.75 + n * 1.8, leaf)
        return parts(Body=vox)
    return build


def plane_wing():
    """The wing that broke off, with two engines, flat on the ground (along x)."""
    g, vox = Grid(FINE), {}
    for n in range(72):
        x = -18 + n * .5; y = .5 + max(0, (n - 30) * .06); d = 5 - n * .035
        g.box(vox, x, x + .5, y, y + 1.5 - n * .008, -d, d * .7, plane)
    for x in (-8, 5):
        for n in range(16): disc_z(g, vox, 1.9 if 1 < n < 13 else 1.5, 1 + n * .5, 1.5 + n * .5, OU_BLACK if n == 15 else metal, x, 2)
        g.box(vox, x - .25, x + .25, 0, 5.5, 9, 9.5, OU_BLACK); g.box(vox, x - 3, x + 3, 2, 2.5, 9, 9.5, OU_YELLOW)
    for n in range(20): g.box(vox, -17 + n * 1.7, -16.5 + n * 1.7, 0, 1 + n * 7 % 5 * .5, 3.5 - n % 3, 4 - n % 3, ivy_fn)
    return parts(Body=vox)


def heli_wreck():
    """Lies tilted on its pad, one blade in the ground."""
    g, vox = Grid(FINE), {}
    def tilt(x): return x * .15
    for j in g.rng(-16, 6):
        z = -(j + .5) * .5
        r = min(3.25, 1 + (8 - z) * .5) if z > -4 else max(.75, 3.25 - (-4 - z) * .55)
        for i in g.rng(-4, 4):
            for k in range(0, 18):
                x, y = (i + .5) * .5, (k + .5) * .5
                cy = 4 if z > -4 else 4 + min(2, (-4 - z) * .3)
                if math.hypot(x, y - cy - tilt(x)) <= r and not (y < 1): vox[(i, j, k)] = OU_GLASS if z > 3.5 and y > 3.5 else (OU_BLACK if -2 < z < 2 and 2.5 < y < 6 and x > 2 else camo(i, j, k))
    for z in range(-16, -6): g.box(vox, -.75, .75, 5.5, 7, z, z + 1, camo)
    g.box(vox, -.25, .25, 6, 10, -17, -14.5, MI_OLIVE_DARK); g.box(vox, .5, 1, 5, 11, -16.5, -16, OU_BLACK); g.box(vox, -3, 3, 6.5, 7, -14.5, -13, MI_OLIVE_DARK)
    g.box(vox, -1, 1, 7, 8.5, -2, 1, OU_METAL_DARK); g.box(vox, -.25, .25, 8.5, 9.5, -.75, -.25, OU_BLACK)
    for n in range(24): g.box(vox, 0 + n * .5, .5 + n * .5, 9 - n * .37, 9.5 - n * .37, -1, 0, OU_BLACK); g.box(vox, -.5 - n * .4, -n * .4, 9 + n * .06, 9.5 + n * .06, -1 - n * .1, 0 - n * .1, OU_BLACK)
    for n in range(14): g.box(vox, -1 - n * .1, 0, 9, 9.5, .0 + n * .5, .5 + n * .5, OU_BLACK)
    for s in (-1, 1): g.box(vox, s * 3 - .25, s * 3 + .25, 0, .5, -4, 5, OU_METAL_DARK); [g.box(vox, s * 2.75 - .25, s * 2.75 + .25, .5, 2, z, z + .5, OU_METAL_DARK) for z in (-3, 3)]
    star(Put(g, vox, -3.25, 0, -1, 270), 0, 5.5, 0, .5)
    ivy(vox, (6, 12), 8, 2)
    return parts(Body=vox)


# --- Landmark and yard things ------------------------------------------------------------------------------------
def radar_dish():
    g, vox = Grid(1), {}
    disc(g, vox, 6, 0, 2, concrete); g.box(vox, -3, 3, 2, 12, -3, 3, lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.6 else (MI_OLIVE_DARK if k % 5 == 0 else MI_OLIVE)); g.box(vox, -1, 1, 2, 6, 3, 4, OU_BLACK)
    disc(g, vox, 5, 12, 14, OU_METAL_DARK)
    for s in (-1, 1): g.box(vox, s * 6 - 1, s * 6 + 1, 14, 22, -2, 1, MI_PLANE_DARK)
    for i in range(-13, 13):  # a bowl that looks up to the front
        for q in range(-13, 13):
            r = math.hypot(i + .5, q + .5)
            if r > 13 or wave(i // 2, q // 2, 0) > 2.3 and r > 5: continue
            depth = r * r / 26
            y, z = 21 + q * .8 + depth * .55, 0 - q * .55 + depth * .8
            for t in (0, 1): vox[(i, -math.floor(z - t) - 1, math.floor(y - t * .6))] = OU_RUST if wave(i // 2, q // 2, 3) > 1.8 else (MI_LAB_DARK if i % 5 == 0 or q % 5 == 0 else MI_LAB_LIGHT)
    for n in range(12): g.box(vox, -.5, .5, 21 + n * .6, 22 + n * .6, n, n + 1, OU_METAL_DARK)
    g.box(vox, -1, 1, 27, 30, 11, 13, OU_RED); g.box(vox, 0, 1, 30, 31, 12, 13, OU_RED_GLOW)
    for n in range(10): t = n * .63; g.box(vox, 3.4 * math.cos(t) - .5, 3.4 * math.cos(t) + .5, 2, 5 + n * 5 % 7, 3.4 * math.sin(t) - .5, 3.4 * math.sin(t) + .5, ivy_fn)
    return parts(Body=vox)


def watch_tower(broken):
    def build():
        g, vox = Grid(FINE), {}
        top = 16
        for sx in (-1, 1):
            for sz in (-1, 1): g.box(vox, sx * 3.5 - .5, sx * 3.5 + .5, 0, top if not (broken and sx > 0 and sz > 0) else 9, sz * 3.5 - .5, sz * 3.5 + .5, wood)
            for n in range(24): g.box(vox, sx * 3.5 - .25, sx * 3.5 + .25, 2 + n * .5, 2.5 + n * .5, -3 + n * .25, -2.5 + n * .25, OU_WOOD_DARK); g.box(vox, -3 + n * .25, -2.5 + n * .25, 2 + n * .5, 2.5 + n * .5, sx * 3.5 - .25, sx * 3.5 + .25, OU_WOOD_DARK)
        g.box(vox, -5, 5 if not broken else 1.5, top, top + .5, -5, 5, wood)
        for x0, x1, z0, z1 in ((-5, 5, 4.5, 5), (-5, 5, -5, -4.5), (-5, -4.5, -5, 5), (4.5, 5, -5, 5)):
            if broken and (x0 > 0 or z0 > 0): continue
            g.box(vox, x0, x1, top + .5, top + 3.5, z0, z1, OLIVE_BOARDS)
        for x, z in ((-5, -5), (-5, 4.5), (4.5, -5), (4.5, 4.5)):
            if not (broken and x > 0): g.box(vox, x, x + .5, top + 3.5, top + 7.5, z, z + .5, OU_WOOD_DARK)
        for n in range(6):
            if not broken: g.box(vox, -6 + n, 6 - n, top + 7.5 + n * .5, top + 8 + n * .5, -6 + n, 6 - n, lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1.3 else MI_OLIVE_DARK)
        for y in range(0, 32): g.box(vox, -1, 1, y * .5, y * .5 + .25, 4, 4.5, OU_METAL) if y % 2 else None
        for x in (-1.25, .75): g.box(vox, x, x + .5, 0, top + .5, 4, 4.5, OU_WOOD_DARK)
        if broken: [g.box(vox, 2 + n * .4, 5 + n * .4, n * .4, n * .4 + .5, 3, 7, wood) for n in range(8)]
        else: g.box(vox, -1, 1, top + 4, top + 6, 4.5, 6, OU_BLACK)
        for n in range(16): x, z = (-1) ** n * 3.5, (-1) ** (n // 2) * 3.5; g.box(vox, x + math.cos(n) * .7 - .25, x + math.cos(n) * .7 + .25, 0, 3 + n * 5 % 9, z + math.sin(n) * .7 - .25, z + math.sin(n) * .7 + .25, ivy_fn)
        return parts(Body=vox)
    return build


def sandbags():
    """Twelve studs of sandbag wall, a gap in the top row."""
    g, vox = Grid(FINE), {}
    for i in g.rng(-6, 6):
        bow = round((i * .5) ** 2 / 30 * 2) / 2
        for k in range(7):
            if k > 4 and -4 < i < 3: continue
            t = 1.5 - k // 2 * .25
            g.box(vox, i * .5, i * .5 + .5, k * .5, k * .5 + .5, -t + bow, t + bow, sandbag)
    for n in range(6): g.box(vox, -5 + n * 2, -4.5 + n * 2, 0, 1 + n * 3 % 4 * .5, 2 + n % 2 * .5, 2.5 + n % 2 * .5, leaf)
    return parts(Body=vox)


def hedgehog():
    g, vox = Grid(SMALL), {}
    for n in range(-14, 14):
        t = n * .19
        for x, y, z in ((t, 2.25 + t * .8, 0), (0, 2.25 + t * .8, t), (t * .7, 2.25 - t * .8, -t * .7)): g.box(vox, x - .25, x + .25, max(0, y - .25), max(.25, y + .25), z - .25, z + .25, rust)
    return parts(Body=vox)


def razor_wire():
    """Ten studs of coiled wire between posts."""
    g, vox = Grid(SMALL), {}
    for x in (-5, 4.75): g.box(vox, x, x + .25, 0, 3.5, 0, .25, OU_WOOD_DARK)
    for n in range(150): t = n * .25; x = -5 + n / 15; g.box(vox, x, x + .2, 1.6 + 1.4 * math.sin(t), 1.8 + 1.4 * math.sin(t), 1.3 * math.cos(t), 1.3 * math.cos(t) + .2, OU_METAL if n % 4 else OU_RUST)
    return parts(Body=vox)


def missile_launcher():
    """A launcher on a trailer, two missiles left."""
    g, vox = Grid(FINE), {}
    for z in (-4, -1.5):
        for s in (-1, 1): disc_x_wheel(g, vox, s * 3, z)
    g.box(vox, -2.5, 2.5, 2, 3, -7, 6, camo); g.box(vox, -.5, .5, 2, 2.5, 6, 9, OU_METAL_DARK); g.box(vox, -1.5, 1.5, 3, 6, -4, -1, MI_OLIVE_DARK)
    for m, x in enumerate((-1.75, 1.75)):
        for n in range(24):
            y, z = 5 + n * .33, -7 + n * .55; r = .9 if n < 19 else max(.25, .9 - (n - 19) * .18)
            disc_z(g, vox, r, z, z + .75, OU_RED if n > 18 else (OU_WHITE_DIRTY if n % 7 else MI_OLIVE_DARK), x, y)
        g.box(vox, x - 1.5, x + 1.5, 5, 5.5, -7, -5.5, OU_RED_DARK)
    for n in range(24): g.box(vox, -.5, .5, 4 + n * .33, 4.75 + n * .33, -7 + n * .55, -6.4 + n * .55, OU_METAL_DARK)
    ivy(vox, (5, 14), 9, 3)
    return parts(Body=vox)


def disc_x_wheel(g, vox, x, z):
    from expedition_map_shapes_a import disc_x
    disc_x(g, vox, 1.5, x - .5, x + .5, z)


def generator():
    g, vox = Grid(SMALL), {}
    g.box(vox, -3, 3, 0, .5, -1.75, 1.75, OU_METAL_DARK); g.box(vox, -3, 3, .5, 4, -1.5, 1.5, lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 1.6 else MI_OLIVE); g.box(vox, -2.5, 0, 1, 3, 1.5, 1.75, lambda i, j, k: OU_BLACK if k % 2 else MI_OLIVE_DARK)
    g.box(vox, 1, 2.5, 2, 3.5, 1.5, 1.75, OU_CREAM); g.box(vox, 1.25, 1.5, 2.25, 2.5, 1.75, 2, OU_RED); g.box(vox, 2, 2.5, 4, 5.5, -.5, 0, OU_BLACK); g.box(vox, -3, 3, 4, 4.25, -1.75, 1.75, MI_OLIVE_DARK)
    for n in range(7): g.box(vox, -3 + n, -2.75 + n, 0, 1 + n % 3 * .5, 1.75, 2, leaf)
    return parts(Body=vox)


def ammo_stack():
    g, vox = Grid(SMALL), {}
    for n, (x, y, z, t) in enumerate(((-3, 0, -1.5, 0), (0, 0, -1.25, 0), (-1.5, 1.5, -1.25, 0), (.5, 1.5, -1.5, 0))):
        g.box(vox, x, x + 2.75, y, y + 1.5, z, z + 2.5, lambda i, j, k: MI_OLIVE_DARK if i % 5 == 0 or k % 6 == 5 else (MI_OLIVE_LIGHT if wave(i // 3, j // 3, k // 3) > 1 else MI_OLIVE)); g.box(vox, x + 1, x + 1.75, y + .75, y + 1.25, z + 2.5, z + 2.75, OU_YELLOW)
    for n in range(3): g.box(vox, 1 + n * .6, 1.4 + n * .6, 0, .4, 1.75, 3.25, OU_YELLOW); g.box(vox, 1 + n * .6, 1.4 + n * .6, 0, .4, 3.25, 3.75, OU_RED)
    return parts(Body=vox)


def flag_pole():
    g, vox = Grid(SMALL), {}
    disc(g, vox, 2, 0, .75, concrete); g.box(vox, -.25, .25, .75, 24, -.25, .25, OU_METAL)
    for n in range(22):
        y = 19 + math.sin(n * .5) * .4
        for k in range(16):
            if n > 14 and wave(n // 2, k // 2, 0) > .2: continue
            g.box(vox, .25 + n * .25, .5 + n * .25, y + k * .25, y + .25 + k * .25, math.sin(n * .5) * .4 - .1, math.sin(n * .5) * .4 + .15, OU_CREAM if 5 < k < 10 and 5 < n < 12 else MI_OLIVE)
    return parts(Body=vox)


def camo_net():
    """A net on poles, open on all sides."""
    g, vox = Grid(FINE), {}
    for x in (-8, 7.5):
        for z in (-6, 5.5): g.box(vox, x, x + .5, 0, 8, z, z + .5, OU_WOOD_DARK)
    g.box(vox, -.25, .25, 0, 10, -.25, .25, OU_WOOD_DARK)
    for i in g.rng(-9, 9):
        for j in g.rng(-7, 7):
            if wave(i // 2, j // 2, 4) > 1.5 or (i + j) % 7 == 0 and (i - j) % 3: continue
            r = max(abs(i) / 18, abs(j) / 14)
            k = math.floor((10 - r * 2.5 + math.sin(i * .35) * math.sin(j * .4) * .5) / .5)
            vox[(i, j, k)] = MI_BROWN if wave(i // 3, j // 3, 0) > .9 else (MI_OLIVE_DARK if wave(i // 3, j // 3, 7) > .6 else MI_OLIVE)
    return parts(Body=vox)


def mine_sign():
    g, vox = Grid(SMALL), {}
    g.box(vox, -.125, .125, 0, 5, -.25, 0, OU_WOOD_DARK); g.box(vox, -1.5, 1.5, 3, 5.25, 0, .25, OU_RED); g.box(vox, -.75, .75, 4, 5, .25, .5, OU_WHITE); g.box(vox, -.5, .5, 3.5, 4, .25, .5, OU_WHITE)
    for s in (-1, 1): g.box(vox, s * .375 - .125, s * .375 + .125, 4.25, 4.5, .5, .75, OU_BLACK)
    for n in range(5): g.box(vox, -.75 + n * .3, -.5 + n * .3, 0, .5 + n % 3 * .4, .0, .25, leaf)
    return parts(Body=vox)


def army_gate():
    """Concrete posts, a guard's barrier that is broken off, and the sign."""
    g, vox = Grid(FINE), {}
    for s in (-1, 1): g.box(vox, s * 11 - 2, s * 11 + 2, 0, 12, -2, 2, concrete); g.box(vox, s * 11 - 2, s * 11 + 2, 2, 4, 2, 2.5, stripes); star(Put(g, vox, s * 11, 0, 2), 0, 9.5, 0, .5)
    g.box(vox, -11, 11, 12, 18, -.5, .5, MI_OLIVE_DARK); letters(Put(g, vox), "BASIS", -9.5, 12.5, 1, .5, 1, OU_CREAM)
    for x in range(-9, 0): g.box(vox, x, x + 1, 3 + (x + 9) * .25, 3.5 + (x + 9) * .25, 2.5, 3, OU_RED if x % 2 else OU_WHITE)
    for x in range(1, 8): g.box(vox, x, x + 1, 0, .5, 3 + x * .5, 3.5 + x * .5, OU_RED if x % 2 else OU_WHITE)
    ivy(vox, (26, 4), 15, 2, skip=lambda i, j, k: abs(i) < 17)
    return parts(Body=vox)


def lab_vent():
    """An air shaft of the lab, on top of the hill."""
    g, vox = Grid(FINE), {}
    g.box(vox, -2, 2, 0, 1, -2, 2, concrete); g.box(vox, -1.5, 1.5, 1, 3.5, -1.5, 1.5, lambda i, j, k: OU_BLACK if k % 2 else OU_METAL); g.box(vox, -2.5, 2.5, 3.5, 4, -2.5, 2.5, rust); g.box(vox, -1, 1, 4, 4.5, -1, 1, OU_METAL_DARK)
    for n in range(8): g.box(vox, 2 * math.cos(n) - .25, 2 * math.cos(n) + .25, 0, 1 + n % 3, 2 * math.sin(n) - .25, 2 * math.sin(n) + .25, leaf)
    return parts(Body=vox)


ROLES = [
    ("Lab", hall("Lab", lab_wall, lab_roof, 1), FINE), ("Hangar", hall("Hangar", factory.panel(MI_PLANE_LIGHT, MI_PLANE, MI_PLANE_DARK), arch_roof, 2), FINE),
    ("Barracks", hall("Barracks", OLIVE_BOARDS, "gable", 3), FINE), ("BarracksB", hall("Barracks", SAND_BOARDS, "gable", 5), FINE), ("Headquarters", hall("Headquarters", factory.SAND_BRICK, "flat", 4, sign=hq_sign), FINE),
    ("Garage", hall("Garage", factory.panel(MI_OLIVE_LIGHT, MI_OLIVE, MI_OLIVE_DARK), "flat", 6, sign=garage_sign), FINE), ("Tent", tent, FINE), ("ControlTower", hall("ControlTower", concrete, tower_top, 3), FINE),
    ("PlaneFront", fuselage("PlaneFront", False), FINE), ("PlaneTail", fuselage("PlaneTail", True), FINE), ("PlaneWing", plane_wing, FINE), ("HeliWreck", heli_wreck, FINE), ("RadarDish", radar_dish, 1), ("WatchTower", watch_tower(False), FINE), ("WatchTowerBroken", watch_tower(True), FINE),
    ("TankWreck", tank_wreck(False), FINE), ("TankWreckEmpty", tank_wreck(True), FINE), ("JeepWreck", jeep_wreck(False), SMALL), ("JeepWreckEmpty", jeep_wreck(True), SMALL), ("ArmyTruck", army_truck(False), SMALL), ("ArmyTruckEmpty", army_truck(True), SMALL),
    ("Sandbags", sandbags, FINE), ("Hedgehog", hedgehog, SMALL), ("RazorWire", razor_wire, SMALL), ("MissileLauncher", missile_launcher, FINE), ("Generator", generator, SMALL), ("AmmoStack", ammo_stack, SMALL),
    ("FlagPole", flag_pole, SMALL), ("CamoNet", camo_net, FINE), ("MineSign", mine_sign, SMALL), ("ArmyGate", army_gate, FINE), ("LabVent", lab_vent, FINE),
]
