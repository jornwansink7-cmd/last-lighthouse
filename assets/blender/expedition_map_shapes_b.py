# Schrootexpeditie, set ExpMapB: the overgrown factory (tools/expedition_factory.py). Works like
# expedition_map_shapes_a.py (whose helpers, plants and scrap it uses); buildings follow the boxes of
# factory_plan.py. Own palette voxel_kit.STORY_COLORS["ExpMapB"], which starts with the colours of ExpMapA.
# Frame: x = right, y = up, z = towards the front (studs).
import math

import voxel_kit as kit
from defense_shapes_a import FINE, parts
from expedition_map_shapes_a import (Put, blob, bark, branch, bricks, concrete, disc, disc_x, disc_z, furniture as home_furniture, ivy, ivy_fn, leaf, metal, patchy, rust, tiles, wheel, wood)
from factory_plan import CATWALK, FLOOR, FURNITURE, PLANS
from island_shapes_a import wave
from outskirts_plan import WALL
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)


# --- Colours ------------------------------------------------------------------------------------------
def panel(light, mid, dark):
    """Steel sheets: a seam every three studs, rust that comes up from the ground."""
    def fn(i, j, k):
        if k < 3 + wave((i + j) // 2, 0, 5) * 1.6 or wave(i // 3, j // 3, k // 4) > 2.1:
            return OU_RUST if wave(i // 2, j // 2, k // 2) > -.8 else OU_RUST_DARK
        if (i + j) % 6 == 0:
            return dark
        return light if wave((i + j) // 6, 3, k // 8) > 1 else mid
    return fn


stripes = lambda i, j, k: OU_YELLOW if (i + j + k) // 3 % 2 else OU_BLACK
BLUE_PANEL = panel(FA_PANEL_LIGHT, FA_PANEL, FA_PANEL_DARK)
TAN_PANEL = panel(FA_TAN_LIGHT, FA_TAN, FA_TAN_DARK)
TEAL_PANEL = panel(FA_TEAL_LIGHT, FA_TEAL, FA_TEAL_DARK)
RED_BRICK = bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK)
SAND_BRICK = bricks(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK)
crane = patchy(FA_CRANE_LIGHT, FA_CRANE, FA_CRANE_DARK, 3)
coal = patchy(FA_COAL_LIGHT, FA_COAL, OU_BLACK)
sheet_roof = lambda i, j, k: OU_MOSS if wave(i // 4, j // 4, 0) > 1.7 else (OU_RUST if wave(i // 3, j // 5, 2) > 1.7 else (OU_ROOF_DARK if i % 6 == 0 else OU_ROOF_GREY))
floor_fn = lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 2.1 else (OU_CONCRETE_DARK if i % 16 == 0 or j % 16 == 0 or wave(i // 4, j // 4, 1) < -2 else OU_CONCRETE)


def panes(i, j, k):
    """Small factory windows: an iron grid, most panes grey, some gone."""
    a = i + j
    return OU_METAL_DARK if a % 4 == 0 or k % 4 == 0 else (OU_BLACK if wave(a // 4, 1, k // 4) > 1 else (FA_PANE_DARK if wave(a // 4, 5, k // 4) < 0 else FA_PANE))


# --- Machines ------------------------------------------------------------------------------------------
def furniture(put, kind):
    if kind not in ("press", "lathe", "belt", "robot", "rack", "boiler", "locker", "workbench", "office", "drums", "coal"):
        return home_furniture(put, kind)
    w, h, d = FURNITURE[kind]
    a, b = w / 2, d / 2
    if kind == "press":
        put(-a, a, 0, 2.5, -b, b, TEAL_PANEL); put(-a, a, 6.5, h, -b, b - 1, TEAL_PANEL)
        for s in (-1, 1): put(s * 2.5 - .5, s * 2.5 + .5, 2.5, 6.5, -b, b - 1, FA_TEAL_DARK)
        put(-1.5, 1.5, 4, 6.5, -2, 1.5, OU_METAL); put(-2, 2, 3.5, 4, -2.5, 2, OU_METAL_LIGHT); put(-2, 2, 2.5, 3, -2.5, 2, OU_METAL_DARK)
        put(-a, a, 2, 2.5, b - .5, b, stripes); put(1.5, 2.5, 3, 4.5, b - 1, b - .5, OU_RED); put(-1, 1, 7.5, 8.5, b - 1, b - .5, OU_CREAM)
    elif kind == "lathe":
        put(-a, a, 0, 2, -1, 1, FA_TEAL_DARK); put(-a, -1.5, 2, h, -b, b, TEAL_PANEL); put(-1.5, .5, 2.5, 3.5, -.5, .5, OU_METAL_LIGHT); put(2, 3.5, 2, 3.5, -1, 1, OU_METAL)
        put(-a, a, 2, 2.5, -1, 1, OU_METAL_DARK); put(-3, -2.5, 2.5, 3, b - .5, b, OU_RED); put(.5, 2, 2.5, 3, -.25, .25, OU_RUST_LIGHT)
    elif kind == "belt":
        put(-a, a, 2, 2.5, -b, b, OU_METAL_DARK); put(-a + .5, a - .5, 2.5, 3, -b, b, lambda i, j, k: OU_BLACK if (i + j) % 5 else OU_ROOF_DARK)
        for s in (-1, 1): put(s * (a - .25) - .25, s * (a - .25) + .25, 2, h, -b, b, FA_CRANE_DARK)
        for z in range(int(-b) + 1, int(b), 5): put(-a, -a + .5, 0, 2, z, z + .5, OU_METAL_DARK); put(a - .5, a, 0, 2, z, z + .5, OU_METAL_DARK)
        for n, z in enumerate((-8, -3.5, 2, 7)): put(-1, 1, 3, 4 + n % 2 * .5, z, z + 2, OU_CARD if n % 3 else OU_RUST)
    elif kind == "robot":
        put(-a, a, 0, 1, -b, b, lambda i, j, k: stripes(i, j, k)); put(-2, 2, 1, 3, -2, 2, FA_CRANE_DARK); put(-1, 1, 3, 7, -1, 1, crane); put(-1.5, 1.5, 6.5, h, -1.5, 1.5, crane)
        put(-.5, .5, 7, h, 1.5, 3.5, FA_CRANE); put(-.5, .5, 4.5, 7, 2.5, 3.5, OU_METAL_DARK); put(-1, 1, 4, 4.5, 2, 4, OU_METAL)
    elif kind == "rack":
        for z in (-b, -.25, b - .5):
            for s in (-1, 1): put(s * (a - .25) - .25, s * (a - .25) + .25, 0, h, z, z + .5, FA_CRANE_DARK)
        for n, y in enumerate((.5, 3.5, 6.5)):
            put(-a, a, y, y + .5, -b, b, OU_WOOD_DARK)
            for m, z in enumerate((-6, -3, .5, 3.5)):
                if wave(n * 4, m * 3, int(a)) > -.6: put(-1.5, 1.5, y + .5, y + 1.5 + (n + m) % 3 * .5, z, z + 2.5, (OU_CARD, OU_CARD_DARK, OU_CRATE, OU_BLUE_DARK)[(n * 3 + m) % 4])
    elif kind == "boiler":
        for k in range(16):  # a drum on its side
            y = .5 + k * .5
            half = math.sqrt(max(.3, 16 - (y + .25 - 4.5) ** 2))
            put(-half, half, y, y + .5, -b, b, lambda i, j, k: OU_METAL_DARK if j % 9 == 0 else rust(i // 2, j // 2, k // 2))
        for z in (-5, 4): put(-3, 3, 0, 1.5, z, z + 1.5, concrete)
        put(-1.5, 1.5, 2, 5, b - .25, b, OU_METAL_DARK); put(-1, 1, 2.5, 3.5, b - .25, b, FA_FIRE_GLOW); put(-1, 0, 6, 7, b - .25, b, OU_CREAM); put(-1, 1, 8, h, -3, 0, OU_METAL_DARK)
    elif kind == "locker":
        put(-a, a, 0, h, -b, b, lambda i, j, k: FA_PANEL_DARK if (i + j) % 4 == 0 else FA_PANEL)
        put(-1.5, .5, .5, 6.5, b - .5, b, OU_BLACK)
    elif kind == "workbench":
        put(-a, a, 2.5, 3, -b, b, wood)
        for x in (-a, a - .5): put(x, x + .5, 0, 2.5, -b, b, OU_METAL_DARK)
        put(-3, -1.5, 3, 3.5, -.5, .5, OU_RED); put(1, 2, 3, h, -.5, .5, OU_METAL); put(-a, a, .5, 1, -b, b, OU_WOOD_DARK); put(-.5, 0, 3, 3.5, 0, 1, OU_METAL_LIGHT)
    elif kind == "office":
        put(-a, a, 2, 2.5, -b, b, wood); put(-a, -a + 1.5, 0, 2, -b, b, OU_WOOD_DARK); put(a - .5, a, 0, 2, -b, b, OU_WOOD_DARK)
        put(-1, 1, 2.5, h + 1, -1, 0, OU_SIDING_DARK); put(-.5, .5, 3, 3.5, 0, .25, OU_GLASS); put(1.5, 2.5, 2.5, 3, -.5, .5, OU_WHITE)
    elif kind == "drums":
        for n, (x, z) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
            c = (FA_TOXIC_DARK, OU_BLUE, OU_RUST, OU_YELLOW)[n]
            for t in (0, 90): put(x - (.9 if t else .5), x + (.9 if t else .5), 0, h if n < 3 else 3, z - (.5 if t else .9), z + (.5 if t else .9), lambda i, j, k, c=c: OU_METAL_DARK if k % 3 == 1 else c)
    elif kind == "coal":
        for n in range(6): put(-a + n * .6, a - n * .6, n * .5, n * .5 + .5, -b + n * .5, b - n * .5, coal)


# --- Halls ------------------------------------------------------------------------------------------------
def hall(name, wall, roof="gable", seed=0, base=concrete, skylights=False, sign=None):
    def build():
        p, g = PLANS[name], Grid(FINE)
        w, d, h = p.w, p.d, p.h
        walls, top, inside = {}, {}, {}
        iw, id_ = (w / 2 - .5) / g.v, (d / 2 - .5) / g.v
        def skin(i, j, k):
            if -iw <= i < iw and -id_ <= j < id_: return OU_CONCRETE_LIGHT if k > 7 else OU_CONCRETE_DARK
            return base(i, j, k) if k < 3 else wall(i, j, k)
        for b in p.outer(): g.box(walls, *b, skin)
        ragged = p.ceiling[1] < w / 2
        if ragged:
            for (i, j, k) in list(walls):
                if i * g.v > p.ceiling[1] and k * g.v > h - 1 - (wave(i // 3, j // 3, 0) + 2) * 1.5: del walls[(i, j, k)]
        for b in p.inside(): g.box(inside, *b, lambda i, j, k: OU_SAFE_DARK if (i + j) % 8 == 0 or k % 8 == 0 else OU_SAFE)
        g.box(inside, -w / 2 + WALL, w / 2 - WALL, 0, FLOOR, -d / 2 + WALL, d / 2 - WALL, floor_fn)
        for kind, x, z, turn in p.furniture: furniture(Put(g, inside, x, FLOOR, z, turn), kind)
        side_at = lambda side, c: {"F": (c, 0, d / 2, 0), "B": (c, 0, -d / 2, 180), "R": (w / 2, 0, c, 90), "L": (-w / 2, 0, c, 270)}[side]
        for n, (side, c, ww, y0, y1) in enumerate(p.windows):
            a, r = Put(g, walls, *side_at(side, c)), ww / 2
            def pane(i, j, k):
                return panes(i, j, k)
            a(-r, r, y0, y1, -.75, -.5, pane)
            for (i, j, k) in [q for q, col in list(walls.items()) if col == OU_BLACK and k_between(q[2], y0, y1, g.v)]: del walls[(i, j, k)]  # broken panes are holes
            a(-r, r, y0 - .5, y0, -.5, .5, OU_METAL_DARK)
            if (n + seed) % 3 == 0: a(-r + 1, 0, y0 + 1, y0 + 2, 0, .5, OU_WOOD); a(-r, 1, y0 + 2.5, y0 + 3.5, 0, .5, OU_WOOD_LIGHT)
        for n, (side, c, dw, y0, y1) in enumerate(p.doors):
            a, r = Put(g, walls, *side_at(side, c)), dw / 2
            big = dw > 6
            for s in (-1, 1): a(s * (r + .25) - .25, s * (r + .25) + .25, 0, y1, -.5, .5, stripes if big else OU_METAL_DARK)
            a(-r - .5, r + .5, y1, y1 + .5, -.5, .5, OU_METAL_DARK); a(-r, r, 0, .5, -1, 1, concrete)
            if big: a(-r, r, y1 - 1.5, y1, -.5, 0, lambda i, j, k: OU_METAL_DARK if k % 2 else OU_METAL); a(-r, r, y1 + .5, y1 + 1.5, 0, 1, OU_METAL_DARK)  # rolled up shutter
            elif side == "F": a(r + .5, r + 4, .5, 7, 0, .5, FA_LOCO); a(r + 1, r + 3.5, 4.5, 6, .25, .5, FA_LOCO_DARK)
        for x0, x1, y0, y1, z0, z1 in p.decks:
            thin = y1 - y0 < .6 or x1 - x0 < 1.1
            rail = y1 - y0 > 2 and z1 - z0 < .6
            if rail:  # posts and two bars
                for y in (y0 + 1, y1 - .5): g.box(inside, x0, x1, y, y + .5, z0, z1, OU_YELLOW)
                for n in range(int(x1 - x0) // 4 + 1): g.box(inside, x0 + n * 4, x0 + n * 4 + .5, y0, y1, z0, z1, FA_CRANE_DARK)
            elif x1 - x0 <= 1 and z1 - z0 > 2: g.box(inside, x0, x1, y1 - .5, y1, z0, z1, lambda i, j, k: OU_YELLOW if i % 2 == 0 else OU_METAL_DARK); g.box(inside, x0, x1, max(FLOOR, y1 - 1.5), y1 - .5, z1 - .5, z1, FA_CRANE_DARK); g.box(inside, x0, x1, max(FLOOR, y1 - 1.5), y1 - .5, z0, z0 + .5, FA_CRANE_DARK)
            else: g.box(inside, x0, x1, y0, y1, z0, z1, (lambda i, j, k: OU_METAL if (i + j) % 2 else OU_METAL_DARK) if thin else OU_METAL_DARK)
        for x, z in p.lamps:  # hanging lamps (the light itself is a part of the map)
            g.box(inside, x - .25, x + .25, h - 2, h, z - .25, z + .25, OU_BLACK); g.box(inside, x - 1.5, x + 1.5, h - 2.5, h - 2, z - 1.5, z + 1.5, FA_LOCO_DARK)
        # beams under the roof
        x0, x1 = p.ceiling
        for z in range(int(-d / 2) + 5, int(d / 2) - 2, 8): g.box(inside, x0 + 1, (x1 + 4 if ragged else x1 - 1), h - 1, h - .5, z, z + .5, rust)
        y = h
        if p.upper:
            y = h + p.upper
            g.box(top, -w / 2, w / 2, h, y, -d / 2, d / 2, wall); g.box(top, -w / 2 - .5, w / 2 + .5, h, h + .5, -d / 2 - .5, d / 2 + .5, OU_CONCRETE)
            for side in "FB":
                for n, c in enumerate((-9, -3, 3, 9)):
                    a = Put(g, top, *side_at(side, c)); a(-2, 2, h + 2.5, h + 6.5, 0, .5, OU_CONCRETE_LIGHT); a(-1.5, 1.5, h + 3, h + 6, 0, .75, OU_BLACK if (n + seed) % 3 == 0 else OU_GLASS); a(-.25, .25, h + 3, h + 6, .5, 1, OU_CONCRETE_LIGHT)
        if roof == "flat":
            g.box(top, x0, x1, y, y + .5, -d / 2, d / 2, lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1.3 else concrete(i, j, k))
            for a0, a1, b0, b1 in ((x0 - .5, x1 + .5, d / 2 - .5, d / 2 + .5), (x0 - .5, x1 + .5, -d / 2 - .5, -d / 2 + .5), (x0 - .5, x0 + .5, -d / 2, d / 2), (x1 - .5, x1 + .5, -d / 2, d / 2)): g.box(top, a0, a1, y, y + 1, b0, b1, concrete)
            for n in range(6): blob(g, top, x0 + 2 + n * (x1 - x0 - 4) / 5, y + .7, (-1) ** n * d / 4, .9, leaf)
        elif callable(roof): roof(g, top, inside, p)
        elif roof == "saw":  # north lights: every tooth climbs and drops with a glass face
            tooth = 11
            for i in g.rng(x0, x1 + 3):
                x = (i + .5) * g.v
                t = ((x - x0) % tooth) / tooth
                yy = h + t * 6
                glass = t > 1 - 1.01 / tooth / 2 * 1.2
                for j in g.rng(-d / 2 - .5, d / 2 + .5):
                    if ragged and x > x1 - 1 + wave(i // 3, j // 3, 3) * 1.6: continue
                    ky = math.floor(yy / g.v)
                    for k in range(ky - 1, ky + 1): top[(i, j, k)] = sheet_roof(i, j, k)
                    if glass:
                        for k in range(int(h / g.v) + 1, ky - 1): top[(i, j, k)] = OU_METAL_DARK if j % 6 == 0 or k % 6 == 0 else (FA_PANE_DARK if wave(1, j // 6, k // 6) < .3 else FA_PANE)
                    elif abs((j + .5) * g.v) > d / 2 - 1:
                        for k in range(int(h / g.v), ky - 1): top[(i, j, k)] = wall(i, j, k)
        elif roof == "gable":
            run, slope = d / 2 + 1, p.rise / (d / 2 + 1)
            for i in g.rng(x0 - 1, x1 + 1):
                for j in g.rng(-run, run):
                    z = abs((j + .5) * g.v); yy = y + slope * (run - z)
                    hole = wave(i // 4 + seed * 5, j // 4, 1) > 2.45
                    k = math.floor(yy / g.v)
                    if hole:
                        if i % 8 == 0: top[(i, j, k - 1)] = OU_METAL_DARK
                        continue
                    light = skylights and i // 12 % 3 == 1 and d / 8 < z < d / 3
                    top[(i, j, k)] = (OU_METAL_DARK if i % 4 == 0 or j % 6 == 0 else FA_PANE) if light else sheet_roof(i, j, k)
                    top[(i, j, k - 1)] = OU_ROOF_DARK
            for s in (-1, 1):
                gx = x0 if s < 0 else x1 - .5
                for j in g.rng(-d / 2, d / 2):
                    yy = y + slope * (run - abs((j + .5) * g.v)) - .5
                    g.box(top, gx, gx + .5, y, yy, -(j + 1) * g.v, -j * g.v, wall)
                a = Put(g, top, gx if s < 0 else gx + .5, 0, 0, 90 * s % 360)
                a(-1.5, 1.5, y + 1, y + 3, 0, .5, OU_METAL_DARK); a(-1, 1, y + 1.5, y + 2.5, 0, .75, OU_BLACK)  # a fan
            g.box(top, x0, x1, y + p.rise - .5, y + p.rise + .5, -.5, .5, OU_ROOF_DARK)
            for n in range(int(w // 18)):  # vents on the ridge
                x = -w / 2 + 9 + n * 18; g.box(top, x - 1.5, x + 1.5, y + p.rise, y + p.rise + 1.5, -1.5, 1.5, metal); g.box(top, x - 2, x + 2, y + p.rise + 1.5, y + p.rise + 2, -2, 2, OU_RUST)
        if sign: sign(g, top, p)
        ivy(walls, (w / 2 / g.v, d / 2 / g.v), h / g.v * .95, seed)
        if ragged:  # the tree that broke through
            blob(g, inside, 23, 1.2, -10, 4, patchy(OU_GRASS_LIGHT, OU_GRASS, OU_GRASS_DARK), .25)
            branch(g, inside, (24, 0, -8), (22.5, 17, -6), 1, bark)
            for q in ((20, 18, -9), (26, 19, -4), (23, 22, -7), (19, 16, -2)): branch(g, inside, (23, 11, -7), q, .5, bark); blob(g, top, *q, 4.2, leaf)
        return parts(Walls=walls, Roof=top, Inside=inside)
    return build


def k_between(k, y0, y1, v):
    return y0 / v <= k < y1 / v


FONT = {"F": "111100111100100", "A": "010101111101101", "B": "110101110101110", "R": "110101110101101", "I": "111010010010111", "E": "111100111100111", "K": "101110100110101", "3": "111001111001111", "N": "110101101101101", "O": "111101101101111"}


def letters(a, text, x, y, size, z0, z1, color, loose=None):
    for n, ch in enumerate(text):
        drop = -size * .8 if n == loose else 0
        for q, bit in enumerate(FONT[ch]):
            if bit == "1": a(x + (n * 4 + q % 3) * size, x + (n * 4 + q % 3 + 1) * size, y + (4 - q // 3) * size + drop, y + (5 - q // 3) * size + drop, z0, z1, color)


def assembly_sign(g, top, p):
    a = Put(g, top, 0, 0, p.d / 2)
    a(-15, 15, 17, 24, 0, .5, OU_METAL_DARK)
    for x in (-13, 12): a(x, x + 1, 17, 25, -1.5, -.5, rust)
    letters(a, "FABRIEK", -13.5, 18, 1, .5, 1, OU_CREAM, loose=4)


def warehouse_sign(g, top, p):
    a = Put(g, top, 0, 0, p.d / 2)
    a(-4, 4, 12.5, 16, 0, .5, OU_YELLOW); letters(a, "3", -1, 13, .5, .5, 1, OU_BLACK)


def office_sign(g, top, p):
    a = Put(g, top, 0, 0, p.d / 2); a(-12, -2, 8, 9.5, .5, 1, FA_LOCO); a(-11.5, -2.5, 8.5, 9, 1, 1.25, OU_CREAM)


# --- Containers and trains ----------------------------------------------------------------------------------
def container(light, mid, dark, opened=False):
    def build():
        g, vox = Grid(FINE), {}
        def side(i, j, k):
            if k in (0, 16) or abs(i + .5) > 8 and abs(j + .5) > 19: return dark
            if wave(i // 3, j // 3, k // 3) > 2: return OU_RUST
            s = i if abs(j + .5) > 19 else j
            return dark if s % 3 == 0 else (light if wave(s // 9, 0, 0) > 1 else mid)
        if opened:
            for b in PLANS["ContainerOpen"].outer(): g.box(vox, *b, lambda i, j, k: side(i, j, k) if abs(i + .5) > 8 or abs(j + .5) > 19 else OU_RUST_DARK)
            g.box(vox, -4.5, 4.5, 8.5, 9, -10, 10, lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1.4 else side(i, 1, 5)); g.box(vox, -3.5, 3.5, 0, .5, -9, 10, wood)
            for s in (-1, 1): g.box(vox, s * 4.5 - .25 + s * .25, s * 4.5 + .25 + s * .25, .5, 8, 10, 13.5, lambda i, j, k: dark if j % 3 == 0 else mid)
        else:
            g.box(vox, -4.5, 4.5, 0, 8.5, -10, 10, lambda i, j, k: OU_MOSS if k == 16 and wave(i // 3, j // 3, 0) > 1.4 else side(i, j, k))
            for x in (-2, -.75, .5, 1.75): g.box(vox, x, x + .25, .5, 8, 10, 10.25, OU_METAL_LIGHT)
            g.box(vox, -.25, .25, .5, 8, 10, 10.1, OU_BLACK)
        ivy(vox, (9, 20), 8, int(mid) % 7)
        return parts(Body=vox)
    return build


def bogie(g, vox, z):
    g.box(vox, -2.5, 2.5, 1, 2, z - 2.5, z + 2.5, OU_BLACK)
    for s in (-1, 1):
        for q in (-1.5, 1.5): disc_x(g, vox, 1, s * 2.5 - .25, s * 2.5 + .25, z + q)


def freight_wagon():
    """A goods wagon, one sliding door half open."""
    g, vox = Grid(FINE), {}
    for z in (-6, 6): bogie(g, vox, z)
    g.box(vox, -4, 4, 2, 3, -10, 10, OU_METAL_DARK)
    body = lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 1.7 else (OU_BRICK_DARK if (i + j) % 4 == 0 else (OU_BRICK_LIGHT if wave((i + j) // 4, 1, 0) > 1.2 else OU_BRICK))
    g.box(vox, -4, 4, 3, 10.5, -10, 10, body); g.box(vox, -3.5, 3.5, 10.5, 11, -10, 10, lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1 else OU_ROOF_GREY); g.box(vox, -2, 2, 11, 11.5, -10, 10, OU_ROOF_DARK)
    for s in (-1, 1):
        g.box(vox, s * 4 - .25, s * 4 + .25, 3.5, 9.5, -2.5, 2.5, OU_BLACK); g.box(vox, s * 4.25 - .25, s * 4.25 + .25, 3.5, 9.5, 0, 5, OU_RUST_DARK); g.box(vox, s * 4.25 - .25, s * 4.25 + .25, 9.5, 10, -6, 6, OU_METAL)
        g.box(vox, s * 2 - .5, s * 2 + .5, 2, 3, 10, 11, OU_BLACK); g.box(vox, s * 2 - .5, s * 2 + .5, 2, 3, -11, -10, OU_BLACK)
    ivy(vox, (8, 20), 13, 3)
    return parts(Body=vox)


def tank_wagon():
    g, vox = Grid(FINE), {}
    for z in (-6, 6): bogie(g, vox, z)
    g.box(vox, -3.5, 3.5, 2, 3, -10, 10, OU_METAL_DARK)
    paint = lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 1.5 else (OU_RED if 10 <= k < 12 else (FA_SILO_DARK if j % 10 == 0 else FA_SILO))
    for z in range(-18, 18): disc_z(g, vox, 3.5 if abs(z + .5) < 16 else 3, z * .5, z * .5 + .5, paint, 0, 6.5)
    disc(g, vox, 1.25, 10, 11, OU_METAL_DARK); g.box(vox, 3.5, 4, 3, 9.5, .5, 1, OU_METAL); g.box(vox, 3.5, 4, 3, 9.5, -1, -.5, OU_METAL)
    for y in range(3, 10): g.box(vox, 3.5, 4, y, y + .5, -1, 1, OU_METAL)
    g.box(vox, -1.5, 1.5, 5, 8, 9, 9.25, OU_YELLOW)
    for s in (-1, 1): g.box(vox, s * 2 - .5, s * 2 + .5, 2, 3, 10, 11, OU_BLACK)
    return parts(Body=vox)


def shunt_loco():
    """The little engine that pulled the wagons in; its nose is at the front."""
    g, vox = Grid(FINE), {}
    for z in (-5, 4.5): bogie(g, vox, z)
    paint = lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 1.6 else (OU_YELLOW if k in (9, 10) else (FA_LOCO_LIGHT if wave(i // 6, j // 6, 0) > 1 else FA_LOCO))
    g.box(vox, -4, 4, 2, 3.5, -9, 9, OU_METAL_DARK)
    g.box(vox, -3, 3, 3.5, 8, -1, 8.5, paint); g.box(vox, -3.5, 3.5, 3.5, 11, -8, -1, paint); g.box(vox, -4, 4, 11, 11.5, -8.5, -.5, OU_ROOF_DARK)
    for s in (-1, 1): g.box(vox, s * 3.5 - .25, s * 3.5 + .25, 7.5, 10, -7, -2, OU_GLASS); g.box(vox, s * 2 - .5, s * 2 + .5, 4, 5, 8.5, 8.75, FA_PANE); g.box(vox, s * 2 - .5, s * 2 + .5, 2, 3, 9, 10, OU_BLACK)
    g.box(vox, -3, -.5, 8, 10, -1, -.75, OU_GLASS); g.box(vox, .5, 3, 8, 10, -1, -.75, OU_GLASS)
    for y in range(5): g.box(vox, -2, 2, 4.5 + y * .75, 4.75 + y * .75, 8.5, 8.75, OU_BLACK)
    g.box(vox, -4, 4, 1, 3, 8.5, 9, stripes); g.box(vox, -.75, .75, 8, 10, 3, 4.5, OU_BLACK); g.box(vox, 1, 2.5, 8, 9, 5, 7.5, OU_METAL_DARK)
    ivy(vox, (8, 18), 15, 1)
    return parts(Body=vox)


def rails():
    """Eight studs of track."""
    g, vox = Grid(SMALL), {}
    for z in (-3.5, -1.5, .5, 2.5):
        g.box(vox, -3.5, 3.5, 0, .25, z, z + 1, lambda i, j, k: OU_WOOD if wave(i // 4, j // 4, 1) > .5 else OU_WOOD_DARK)
    for s in (-1, 1): g.box(vox, s * 2.375 - .125, s * 2.375 + .125, .25, .5, -4, 4, lambda i, j, k: OU_RUST_LIGHT if wave(0, j // 4, 0) > .8 else OU_RUST)
    for x, z in ((-1, -2.5), (.5, 1.75), (3, -.25), (-3.5, 2)): g.box(vox, x, x + .25, 0, .75, z, z + .25, leaf); g.box(vox, x + .25, x + .5, 0, .5, z, z + .25, OU_DRY_LIGHT)
    return parts(Body=vox)


def rail_buffer():
    g, vox = Grid(FINE), {}
    for s in (-1, 1): g.box(vox, s * 2.5 - .5, s * 2.5 + .5, 0, 3.5, -1, 0, rust); g.box(vox, s * 2.5 - .5, s * 2.5 + .5, 0, 1.5, -2.5, -1, rust); g.box(vox, s * 2.5 - .75, s * 2.5 + .75, 2, 3, 0, 1, OU_BLACK)
    g.box(vox, -4, 4, 2, 3.5, -.5, .5, lambda i, j, k: OU_RED if i // 3 % 2 else OU_WHITE_DIRTY)
    return parts(Body=vox)


# --- Landmarks ----------------------------------------------------------------------------------------------
def chimney():
    g, vox = Grid(1), {}
    disc(g, vox, 7, 0, 3, lambda i, j, k: OU_CONCRETE_DARK if k == 2 else OU_CONCRETE)
    for y in range(3, 74):
        r = 6 - y * .033
        c = (lambda i, j, k: OU_RED if (k - 56) // 5 % 2 else OU_WHITE_DIRTY) if y >= 56 else (lambda i, j, k: OU_BRICK_DARK if k % 12 == 0 or wave(i, j, k // 2) < -1.6 else (OU_BRICK_LIGHT if wave(i // 2, j // 2, k // 4) > 1.2 else OU_BRICK))
        if y > 70: c = OU_BLACK
        n = math.ceil(r)
        for i in range(-n, n):
            for j in range(-n, n):
                q = math.hypot(i + .5, j + .5)
                broken = y > 66 and i > 0 and y > 72 - i * 1.2 + wave(i, j, 0) * .6
                if q <= r and q > r - 2 and not broken: vox[(i, j, y)] = c(i, j, y) if callable(c) else c
    for y in range(4, 68, 2): g.box(vox, 5.5 - y * .033, 7 - y * .033, y, y + 1, -1, 1, OU_METAL_DARK)
    for y in (24, 46): disc(g, vox, 6.8 - y * .033, y, y + 1, rust, inner=5 - y * .033)
    for a in range(24):
        t = a * .26 + 1
        g.box(vox, math.cos(t) * 5.6 - .5, math.cos(t) * 5.6 + .5, 0, 12 + 9 * math.sin(a * .9), math.sin(t) * 5.6 - .5, math.sin(t) * 5.6 + .5, ivy_fn)
    return parts(Body=vox)


def harbour_crane():
    """Four legs to drive between, a cabin and a long arm over the water (towards the front)."""
    g, vox = Grid(1), {}
    for sx in (-1, 1):
        for sz in (-1, 1): g.box(vox, sx * 9 - 1, sx * 9 + 1, 0, 24, sz * 8 - 1, sz * 8 + 1, crane); g.box(vox, sx * 9 - 2, sx * 9 + 2, 0, 2, sz * 8 - 2, sz * 8 + 2, OU_BLACK)
        for n in range(16): g.box(vox, sx * 9 - .5, sx * 9 + .5, 6 + n, 7 + n, -7 + n * .9, -6 + n * .9, FA_CRANE_DARK)
        g.box(vox, sx * 9 - 1, sx * 9 + 1, 12, 13, -8, 8, FA_CRANE_DARK)
    g.box(vox, -11, 11, 23, 25, -10, 10, lambda i, j, k: FA_CRANE_DARK if k == 23 else crane(i, j, k)); disc(g, vox, 5, 25, 27, OU_METAL_DARK)
    g.box(vox, -5, 5, 27, 35, -11, 3, lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.8 else (FA_CRANE_DARK if (i + j) % 5 == 0 else crane(i, j, k)))
    g.box(vox, 1, 5, 28, 32, 3, 6, OU_GLASS); g.box(vox, 0, 6, 32, 33, 2, 7, FA_CRANE_DARK); g.box(vox, -5, 5, 27, 31, -14, -11, OU_CONCRETE_DARK)
    for n in range(46):  # the arm: two beams with braces
        z, y = 1 + n, 33 + n * .5
        for x in (-3, 2): g.box(vox, x, x + 1, y, y + 1, z, z + 1, crane); g.box(vox, x, x + 1, y + 4 - n * .06, y + 5 - n * .06, z, z + 1, crane)
        if n % 4 == 0: g.box(vox, -3, 3, y, y + 1, z, z + 1, FA_CRANE_DARK); g.box(vox, -3, -2, y, y + 4 - n * .06, z, z + 1, FA_CRANE_DARK); g.box(vox, 2, 3, y, y + 4 - n * .06, z, z + 1, FA_CRANE_DARK)
    g.box(vox, 0, 1, 16, 56, 45, 46, OU_BLACK); g.box(vox, -1, 2, 13, 16, 44, 47, OU_YELLOW); g.box(vox, 0, 1, 11, 13, 45, 46, OU_METAL_DARK); g.box(vox, 0, 3, 10, 11, 45, 46, OU_METAL_DARK)
    for n in range(12):
        a, x, z = n * 1.3, (-1) ** n * 9, (-1) ** (n // 2) * 8
        g.box(vox, x + math.cos(a) * 1.4 - .5, x + math.cos(a) * 1.4 + .5, 0, 4 + n * 5 % 9, z + math.sin(a) * 1.4 - .5, z + math.sin(a) * 1.4 + .5, ivy_fn)
    g.box(vox, -1, 1, 58, 60, 45, 47, OU_RED_GLOW)
    return parts(Body=vox)


def silos():
    """Three silos on legs side by side, a walkway on top; one leaks."""
    g, vox = Grid(1), {}
    skin = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 3) > 1.6 else (FA_SILO_DARK if k % 6 == 0 else FA_SILO)
    for n, x in enumerate((-13, 0, 13)):
        for sx in (-1, 1):
            for sz in (-1, 1): g.box(vox, x + sx * 4 - .5, x + sx * 4 + .5, 0, 9, sz * 4 - .5, sz * 4 + .5, rust)
        for y in range(4): disc(g, vox, 1.5 + y * 1.1, 5 + y, 6 + y, OU_METAL_DARK, cx=x)
        for y in range(9, 36): disc(g, vox, 6, y, y + 1, skin, cx=x, inner=3)
        for y in range(4): disc(g, vox, 6 - y * 1.3, 36 + y, 37 + y, lambda i, j, k: OU_MOSS if wave(i // 2, j // 2, 0) > 1 else FA_SILO_DARK, cx=x)
    g.box(vox, -14, 14, 39, 40, -1, 1, OU_METAL_DARK)
    for z in (-2, 1): g.box(vox, -14, 14, 42, 43, z, z + 1, OU_YELLOW); [g.box(vox, x, x + 1, 39, 43, z, z + 1, FA_CRANE_DARK) for x in range(-14, 14, 4)]
    for y in range(0, 40): g.box(vox, 19, 20, y, y + 1, -1, 0, OU_METAL_DARK); g.box(vox, 19, 20, y, y + 1, 1, 2, OU_METAL_DARK); g.box(vox, 19, 20, y, y + 1, -1, 2, OU_METAL) if y % 2 else None
    for y in range(9, 28): g.box(vox, -1, 1 if y % 5 else 2, y, y + 1, 5, 6.5, FA_TOXIC if y % 3 else FA_TOXIC_GLOW)
    disc(g, vox, 3, 0, 1, FA_TOXIC_GLOW, cz=5)
    for n in range(12): a = n * .55; g.box(vox, -13 + math.cos(a) * 6, -12 + math.cos(a) * 6, 12, 18 + n * 7 % 11, math.sin(a) * 6, 1 + math.sin(a) * 6, ivy_fn)
    return parts(Body=vox)


def gas_tank():
    g, vox = Grid(FINE), {}
    for z in (-5, 4): g.box(vox, -3.5, 3.5, 0, 3, z, z + 1.5, concrete)
    paint = lambda i, j, k: OU_RUST if wave(i // 3, j // 3, k // 3) > 1.4 else (OU_RED if abs(j) < 2 else (OU_METAL if j % 8 == 0 else OU_WHITE_DIRTY))
    for z in range(-17, 17): disc_z(g, vox, 4 if abs(z + .5) < 15 else 3.3, z * .5, z * .5 + .5, paint, 0, 6)
    disc(g, vox, 1, 9.5, 11, OU_METAL_DARK); g.box(vox, -.5, .5, 10, 10.5, 0, 6, OU_YELLOW); g.box(vox, -.5, .5, 0, 10.5, 9, 9.5, OU_YELLOW); g.box(vox, -.5, .5, 10, 10.5, 6, 9.5, OU_YELLOW); g.box(vox, -1, 1, 4, 5.5, 9.5, 10, OU_RED)
    ivy(vox, (8, 18), 9, 5)
    return parts(Body=vox)


def pipe_rack():
    """Pipes on posts, 24 long (along z); you walk under them."""
    g, vox = Grid(FINE), {}
    for z in (-11, -.5, 10):
        for s in (-1, 1): g.box(vox, s * 3 - .5, s * 3 + .5, 0, 10, z, z + 1, rust)
        g.box(vox, -3.5, 3.5, 9, 10, z, z + 1, OU_METAL_DARK)
    for x, r, c in ((-2, 1, OU_METAL), (.25, .8, OU_YELLOW), (2.2, .9, FA_TOXIC_DARK)):
        for z in range(-24, 24):
            if c == OU_YELLOW and 6 < z < 12: continue
            disc_z(g, vox, r + (.25 if z % 12 == 0 else 0), z * .5, z * .5 + .5, lambda i, j, k, c=c: OU_RUST if wave(i // 2, j // 3, k // 2) > 1.7 else c, x, 11)
    for n in range(12): x = -3 + n * 5 % 7; g.box(vox, x, x + .5, 10 - 2 - n * 3 % 5, 10, -11 + n * 1.9, -10.5 + n * 1.9, ivy_fn)
    return parts(Body=vox)


def conveyor():
    """A long belt on stilts climbing to the front, 28 long: from the coal heap up to the silos."""
    g, vox = Grid(FINE), {}
    for n in range(56):
        z, y = -14 + n * .5, 1 + n * .25
        g.box(vox, -1.5, 1.5, y, y + .5, z, z + .5, OU_BLACK if n % 6 else OU_METAL_DARK)
        for s in (-1, 1): g.box(vox, s * 1.75 - .25, s * 1.75 + .25, y - .5, y + 1, z, z + .5, crane)
        if n % 7 == 3: g.box(vox, -1, 1, y + .5, y + 1, z, z + 1, coal)
    for z in (-6, 3, 12):
        for s in (-1, 1): g.box(vox, s * 1.75 - .25, s * 1.75 + .25, 0, 1 + (z + 14) * .5, z, z + .5, rust)
    g.box(vox, -2.5, 2.5, 14, 18, 12, 14.5, TEAL_PANEL)
    return parts(Body=vox)


# --- Smaller things ---------------------------------------------------------------------------------------------
def coal_heap():
    g, vox = Grid(FINE), {}
    blob(g, vox, 0, 0, 0, 7, coal, .75); blob(g, vox, 5, 0, 3, 4.5, coal, .7); blob(g, vox, -5, 0, -3, 4, coal, .6)
    for n in range(7): g.box(vox, math.cos(n) * 7 - .5, math.cos(n) * 7 + .5, 0, 1 + n % 3 * .5, math.sin(n) * 6.5 - .5, math.sin(n) * 6.5 + .5, leaf)
    return parts(Body=vox)


def forklift(opened):
    def build():
        g, vox = Grid(SMALL), {}
        for z, r in ((1.75, 0), (-2.5, 0)):
            for s in (-1, 1): wheel(g, vox, *((-2, -1.25) if s < 0 else (1.25, 2)), z, flat=(s, z > 0) == (1, True))
        body = patchy(FA_CRANE_LIGHT, FA_CRANE, OU_RUST, 3)
        g.box(vox, -1.25, 1.25, .75, 1.5, -3.25, 2.5, OU_BLACK); g.box(vox, -1.75, 1.75, 1.75, 3.25, -3.75, -1.25, body); g.box(vox, -1.75, 1.75, 1.25, 2, -1.25, 2.25, body)
        g.box(vox, -1, 1, 2, 2.5, -1.25, .5, OU_BLACK); g.box(vox, -1, 1, 2.5, 4, -1.5, -1.25, OU_BLACK)
        for x in (-1.75, 1.5):
            for z in (-1.75, 1.5): g.box(vox, x, x + .25, 2, 6, z, z + .25, OU_METAL_DARK)
        g.box(vox, -1.75, 1.75, 6, 6.25, -1.75, 1.75, lambda i, j, k: OU_BLACK if j % 2 else OU_METAL_DARK)
        for s in (-1, 1): g.box(vox, s * 1.125 - .125, s * 1.125 + .125, .5, 6.75, 2.5, 3, OU_METAL_DARK); g.box(vox, s * .75 - .25, s * .75 + .25, .25, .5, 3, 5.75, OU_METAL)
        g.box(vox, -1.5, 1.5, .5, 1.75, 3, 3.25, OU_METAL_DARK); g.box(vox, -.75, .75, 2, 2.25, 1, 1.25, OU_BLACK); g.box(vox, -.5, .5, 2.25, 3.25, 1.5, 1.75, OU_BLACK)
        for n in range(6): g.box(vox, (-1) ** n * 1.9 - .1, (-1) ** n * 1.9 + .15, 0, .75 + n % 3 * .5, -3 + n, -2.75 + n, leaf)
        if opened:
            g.box(vox, -1.5, 1.5, 2.5, 3.25, -3.5, -1.5, OU_BLACK)
            for n in range(9): g.box(vox, -1.75, 1.75, 3.25 + n * .25, 3.5 + n * .25, -4 - n * .1, -3.75 - n * .1, body)
        else: g.box(vox, -1.25, 1.25, .75, 3.25, 3.25, 5.5, lambda i, j, k: OU_CARD_DARK if k % 5 == 0 else OU_CARD)
        return parts(Body=vox)
    return build


def truck(opened):
    """A flatbed lorry, 15 long, nose at the front."""
    def build():
        g, vox = Grid(SMALL), {}
        paint = patchy(OU_BLUE_LIGHT, OU_BLUE, OU_RUST, 3)
        for z in (5, -2.75, -5.25):
            for s in (-1, 1): wheel(g, vox, *((-3, -2.25) if s < 0 else (2.25, 3)), z, flat=(s, z) == (1, 5))
        g.box(vox, -1.5, 1.5, 1, 1.75, -7.5, 7, OU_BLACK)
        g.box(vox, -3, 3, 1.75, 4, 2.25, 7.5, paint); g.box(vox, -3, 3, 4, 7, 2.25, 6.5, lambda i, j, k: paint(i, j, k) if k > 25 or (abs(i + .5) > 11 and j in range(-26, -24)) or j > -11 else OU_GLASS)
        g.box(vox, -3, 3, 1, 1.75, 7.25, 7.75, OU_METAL); g.box(vox, -1.5, 1.5, 2.25, 3.5, 7.5, 7.75, lambda i, j, k: OU_BLACK if k % 2 else OU_METAL_DARK)
        for s in (-1, 1): g.box(vox, s * 2.25 - .5, s * 2.25 + .5, 2.25, 3, 7.5, 7.75, OU_WHITE if s < 0 else OU_BLACK)
        g.box(vox, -3, 3, 1.75, 2.25, -7.5, 2, lambda i, j, k: OU_WOOD_DARK if i % 4 == 0 else OU_WOOD)
        for s in (-1, 1): g.box(vox, s * 2.875 - .125, s * 2.875 + .125, 2.25, 3.25, -7.5, 2 if s < 0 else -1, OU_WOOD_DARK)
        if opened:
            for n in range(8): g.box(vox, -2.75, 2.75, 4 + n * .25, 4.25 + n * .25, 7 + n * .1, 7.25 + n * .1, OU_BLUE)
            g.box(vox, -2, 2, 2.25, 2.5, -6, -4.5, OU_RUST_DARK)
        else:
            for n, (x, z, h) in enumerate(((-2.25, -6.5, 2), (.25, -6, 1.5), (-1.5, -2.5, 2.25), (.75, -1.5, 1.25))): g.box(vox, x, x + 2, 2.25, 2.25 + h, z, z + 2.5, (OU_CRATE, OU_RUST, OU_CARD, OU_METAL_DARK)[n])
        g.box(vox, -2, 1, 7, 7.25, 3, 6, OU_MOSS)
        for n in range(8): g.box(vox, (-1) ** n * 3 - .1, (-1) ** n * 3 + .15, 0, .75 + n % 3 * .5, -7 + n * 1.8, -6.75 + n * 1.8, leaf)
        return parts(Body=vox)
    return build


def toxic_barrels():
    g, vox = Grid(SMALL), {}
    for n, (x, z) in enumerate(((-1.5, -1), (.75, -1.5), (-.25, .75))):
        c = (OU_YELLOW, FA_TOXIC_DARK, OU_YELLOW)[n]
        disc(g, vox, 1, 0, 3, lambda i, j, k, c=c: OU_METAL_DARK if k in (0, 4, 8, 11) else (OU_RUST if wave(i // 2, j // 2, k // 2) > 1.6 else c), cx=x, cz=z)
        disc(g, vox, .75, 2.75, 3, FA_TOXIC_GLOW if n == 1 else OU_METAL_DARK, cx=x, cz=z)
    for z in range(8): disc_z(g, vox, 1, .5 + z * .375, .875 + z * .375, OU_METAL_DARK if z in (0, 3, 7) else FA_TOXIC_DARK, 2.5, 1)
    disc(g, vox, 1.5, 0, .25, FA_TOXIC_GLOW, cx=2.25, cz=4)
    return parts(Body=vox)


def toxic_pipe():
    """An outfall that sticks out over the canal (towards the front); it still drips."""
    g, vox = Grid(FINE), {}
    g.box(vox, -3.5, 3.5, 0, 6, -2, 0, concrete)
    for z in range(-4, 8):
        for i in range(-5, 5):
            for k in range(-5, 5):
                r = math.hypot(i + .5, k + .5) * .5
                if 1.4 < r <= 2.2 or (z < 0 and r <= 2.2): g.box(vox, i * .5, i * .5 + .5, 3 + k * .5, 3.5 + k * .5, z * .5, z * .5 + .5, OU_RUST_DARK if z % 5 == 0 else rust(i, z, k))
    g.box(vox, -1.5, 1.5, 1.5, 2, 0, 4, FA_TOXIC_GLOW); g.box(vox, -1, 1, 0, 2, 4, 4.5, FA_TOXIC_GLOW)
    for n in range(7): g.box(vox, -3.5 + n, -3 + n, 6 - n * 3 % 5, 6, 0, .5, ivy_fn)
    return parts(Body=vox)


def fence_chain():
    """Ten studs of wire fence with weeds; a corner is torn."""
    g, vox = Grid(SMALL), {}
    for x in (-5, -.25, 4.5): g.box(vox, x, x + .5, 0, 8, -.25, .25, OU_METAL_DARK)
    for y in (.5, 7.25): g.box(vox, -5, 5, y, y + .25, -.125, .125, OU_METAL)
    for i in range(-19, 18):
        for k in range(3, 29):
            if (i + k) % 9 == 0 or (i - k) % 9 == 0:
                if not (i > 6 and k < 14 - (18 - i)): vox[(i, 0, k)] = OU_METAL
    for n in range(3): g.box(vox, -5, 5, 8 + n * .5, 8.25 + n * .5, .25 + n * .25, .5 + n * .25, lambda i, j, k: OU_RUST if i % 4 else OU_METAL_LIGHT)
    for n in range(14): x = -4.8 + n * .7; g.box(vox, x, x + .5, 0, 1 + n * 5 % 7 * .7, .25, .5, ivy_fn if n % 3 else OU_DRY)
    return parts(Body=vox)


def factory_gate():
    """Two brick posts and the sign over the road; one wing of the gate lies on the ground."""
    g, vox = Grid(FINE), {}
    for s in (-1, 1): g.box(vox, s * 11 - 1.5, s * 11 + 1.5, 0, 11, -1.5, 1.5, RED_BRICK); g.box(vox, s * 11 - 2, s * 11 + 2, 11, 12, -2, 2, concrete)
    g.box(vox, -9.5, 9.5, 11, 11.5, -.5, .5, OU_METAL_DARK); g.box(vox, -9.5, 9.5, 14.5, 15, -.5, .5, OU_METAL_DARK); g.box(vox, -11, 11, 12, 12.5, -.5, .5, OU_METAL_DARK)
    letters(Put(g, vox), "FABRIEK", -7, 12, .5, -.5, .5, OU_CREAM)
    for n in range(9): g.box(vox, -9.5 + n * .25, -9 + n * .25, .5, 7.5, .5 + n, 1 + n, OU_METAL_DARK)
    g.box(vox, -9.5, -9, 7.5, 8, 0, 8, OU_METAL_DARK)
    for x in range(8): g.box(vox, 2 + x, 2.5 + x, 0, .5, 2, 9, OU_METAL_DARK)
    ivy(vox, (25, 3), 16, 2, skip=lambda i, j, k: abs(i) < 17)
    return parts(Body=vox)


def flood_light(broken):
    def build():
        g, vox = Grid(SMALL), {}
        g.box(vox, -1, 1, 0, 1, -1, 1, concrete)
        for y in range(4, 60 if not broken else 44):
            for x, z in ((-.5, -.5), (.25, -.5), (-.5, .25), (.25, .25)): g.box(vox, x, x + .25, y * .25, y * .25 + .25, z, z + .25, OU_METAL_DARK)
            if y % 4 == 0: g.box(vox, -.5, .5, y * .25, y * .25 + .25, -.5, .5, OU_METAL)
        if broken:
            for n in range(14): g.box(vox, -.5, .5, 11 - n * .2, 11.25 - n * .2, n * .25, n * .25 + .5, OU_METAL_DARK)
            g.box(vox, -2, 2, 6.5, 7.75, 3.25, 4.25, OU_BLACK)
        else:
            g.box(vox, -2.25, 2.25, 14.75, 15, -.5, .75, OU_METAL_DARK)
            for x in (-2.25, .25): g.box(vox, x, x + 2, 13.5, 14.75, 0, 1, OU_BLACK)
        for n in range(16): g.box(vox, math.cos(n) * .7 - .15, math.cos(n) * .7 + .15, n * .35, n * .35 + .75, math.sin(n) * .7 - .15, math.sin(n) * .7 + .15, ivy_fn)
        return parts(Body=vox)
    return build


def cable_spool():
    g, vox = Grid(SMALL), {}
    disc(g, vox, 2.5, 0, .5, lambda i, j, k: OU_WOOD_DARK if i % 4 == 0 else OU_WOOD_LIGHT); disc(g, vox, 1.4, .5, 2.75, lambda i, j, k: OU_BLACK if k % 2 else FA_COAL_LIGHT); disc(g, vox, 2.5, 2.75, 3.25, lambda i, j, k: OU_WOOD_DARK if i % 4 == 0 else (OU_MOSS if wave(i // 2, j // 2, 0) > 1.2 else OU_WOOD)); disc(g, vox, .5, 3.25, 3.5, OU_METAL_DARK)
    return parts(Body=vox)


def pallet_stack():
    g, vox = Grid(SMALL), {}
    for n in range(6):
        y, dx = n * .75, (n * 7 % 3 - 1) * .25
        for z in (-2, -.25, 1.5): g.box(vox, -2 + dx, 2 + dx, y, y + .5, z, z + .5, OU_WOOD_DARK)
        for x in range(5): g.box(vox, -2 + x * .85 + dx, -1.4 + x * .85 + dx, y + .5, y + .75, -2, 2, OU_WOOD if (x + n) % 3 else OU_WOOD_LIGHT)
    for n in range(5): g.box(vox, 2 + n * .1, 2.5 + n * .1, 0, 1.5 - n * .2, -1.5 + n * .75, -1.25 + n * .75, leaf)
    return parts(Body=vox)


def bridge_rail():
    """Twelve studs of railing beside a crossing."""
    g, vox = Grid(SMALL), {}
    for x in (-6, -2.25, 1.75, 5.5): g.box(vox, x, x + .5, 0, 3.5, -.25, .25, OU_METAL_DARK)
    g.box(vox, -6, 6, 3, 3.5, -.25, .25, lambda i, j, k: OU_YELLOW if (i + k) // 4 % 2 else OU_BLACK); g.box(vox, -6, 6, 1.5, 1.75, -.125, .125, OU_YELLOW); g.box(vox, -6, 6, 0, .5, -.5, .5, concrete)
    for n in range(8): x = -5.5 + n * 1.5; g.box(vox, x, x + .5, .5, 1.25 + n * 3 % 4 * .5, .25, .5, ivy_fn)
    return parts(Body=vox)


ROLES = [
    ("MachineHall", hall("MachineHall", RED_BRICK, "saw", 1), FINE), ("AssemblyHall", hall("AssemblyHall", BLUE_PANEL, "gable", 2, skylights=True, sign=assembly_sign), FINE),
    ("Warehouse", hall("Warehouse", TAN_PANEL, "gable", 3, sign=warehouse_sign), FINE), ("BoilerHouse", hall("BoilerHouse", RED_BRICK, "gable", 4), FINE),
    ("Office", hall("Office", SAND_BRICK, "flat", 5, sign=office_sign), FINE), ("Workshop", hall("Workshop", TEAL_PANEL, "gable", 6, skylights=True), FINE), ("GateHouse", hall("GateHouse", SAND_BRICK, "flat", 2), FINE),
    ("ContainerOpen", container(OU_GREEN, OU_GREEN, OU_GREEN_DARK, True), FINE), ("ContainerOpenB", container(OU_VAN_LIGHT, OU_VAN, OU_VAN_DARK, True), FINE),
    ("ContainerRed", container(OU_BRICK_LIGHT, OU_RED, OU_RED_DARK), FINE), ("ContainerBlue", container(OU_BLUE_LIGHT, OU_BLUE, OU_BLUE_DARK), FINE), ("ContainerGrey", container(FA_PANEL_LIGHT, FA_PANEL, FA_PANEL_DARK), FINE),
    ("Chimney", chimney, 1), ("HarbourCrane", harbour_crane, 1), ("Silos", silos, 1), ("GasTank", gas_tank, FINE), ("PipeRack", pipe_rack, FINE), ("Conveyor", conveyor, FINE), ("CoalHeap", coal_heap, FINE),
    ("FreightWagon", freight_wagon, FINE), ("TankWagon", tank_wagon, FINE), ("ShuntLoco", shunt_loco, FINE), ("Rails", rails, SMALL), ("RailBuffer", rail_buffer, FINE),
    ("ForkliftWreck", forklift(False), SMALL), ("ForkliftWreckEmpty", forklift(True), SMALL), ("TruckWreck", truck(False), SMALL), ("TruckWreckEmpty", truck(True), SMALL),
    ("ToxicBarrels", toxic_barrels, SMALL), ("ToxicPipe", toxic_pipe, FINE), ("FenceChain", fence_chain, SMALL), ("FactoryGate", factory_gate, FINE), ("FloodLight", flood_light(False), SMALL), ("FloodLightBroken", flood_light(True), SMALL),
    ("CableSpool", cable_spool, SMALL), ("PalletStack", pallet_stack, SMALL), ("BridgeRail", bridge_rail, SMALL),
]
