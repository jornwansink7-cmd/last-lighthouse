# Schrootexpeditie, set ExpMapA: the abandoned, overgrown suburb (tools/expedition_outskirts.py) and
# the scrap itself, which the other areas use too. Works like story_map_shapes_a.py: a model lies over
# the collision blocks of a marker in Map.Props (or over a part in Map.Loot). Buildings follow the
# boxes of outskirts_plan.py. A name ending in "Empty" is how something looks once it was searched.
# Own palette voxel_kit.STORY_COLORS["ExpMapA"]. Frame: x = right, y = up, z = towards the front (studs).
import math

import outskirts_plan as plans
import voxel_kit as kit
from defense_shapes_a import FINE, parts
from island_shapes_a import wave
from outskirts_plan import FLOOR, FURNITURE, PLANS, WALL
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)


# --- Colours ------------------------------------------------------------------------------------------
def boards(light, mid, dark):
    """Weatherboard: rows of two voxels, here and there a darker, stained patch."""
    return lambda i, j, k: dark if k % 3 == 0 or wave(i // 3, j // 3, k // 3) < -2 else (light if wave(i // 6, j // 6, k // 3) > 1 else mid)


def bricks(light, mid, dark):
    def fn(i, j, k):
        row = k // 2
        if (i + j + row % 2 * 3) % 6 == 0 or k % 6 == 0:
            return dark
        return light if wave((i + row * 3) // 6, (j + row * 3) // 6, row) > 1.2 else mid
    return fn


def patchy(light, mid, dark, size=1):
    return lambda i, j, k: light if wave(i // size, j // size, k // size) > 1.3 else (dark if wave(i // size + 7, j // size, k // size) < -1.5 else mid)


wood = patchy(OU_WOOD_LIGHT, OU_WOOD, OU_WOOD_DARK)
leaf = patchy(OU_LEAF_LIGHT, OU_LEAF, OU_LEAF_DARK)
ivy_fn = patchy(OU_IVY_LIGHT, OU_IVY, OU_IVY_DARK)
rust = patchy(OU_RUST_LIGHT, OU_RUST, OU_RUST_DARK)
concrete = patchy(OU_CONCRETE_LIGHT, OU_CONCRETE, OU_CONCRETE_DARK, 2)
metal = patchy(OU_METAL_LIGHT, OU_METAL, OU_METAL_DARK, 2)


def tiles(mid, dark):
    """Roof tiles with moss creeping over them."""
    return lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1.7 else (dark if (i + (j // 2) % 2) % 3 == 0 else mid)


# --- Helpers --------------------------------------------------------------------------------------------
class Put:
    """Boxes in the frame of a thing at (x, y, z) after quarter turns."""

    def __init__(self, g, vox, x=0, y=0, z=0, turn=0):
        self.g, self.vox, self.o, self.turn = g, vox, (x, y, z), turn

    def __call__(self, x0, x1, y0, y1, z0, z1, fn):
        a, b = plans.turned(x0, z0, self.turn), plans.turned(x1, z1, self.turn)
        ox, oy, oz = self.o
        self.g.box(self.vox, ox + min(a[0], b[0]), ox + max(a[0], b[0]), oy + y0, oy + y1, oz + min(a[1], b[1]), oz + max(a[1], b[1]), fn)


def ivy(vox, reach, height, seed=0, skip=None):
    """Ivy on the outside: grows from the ground, higher in some places. `reach` = (i, j) half sizes in
    voxels beyond which a wall is an outside wall; height in voxels."""
    ri, rj = reach
    for (i, j, k) in list(vox):
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (i + di, j + dj, k)
            if p in vox or (-ri <= p[0] < ri and -rj <= p[1] < rj):
                continue
            along = p[1] if di else p[0]
            side = seed + di * 3 + dj * 5
            top = height * (.45 + .3 * math.sin(along * .22 + side) + .25 * math.sin(along * .57 + side * 2))
            if k < top and wave(p[0] + seed, p[1], k) > -1.6 and not (skip and skip(*p)):
                vox[p] = ivy_fn(*p)


# --- Furniture ----------------------------------------------------------------------------------------
def furniture(put, kind):
    w, h, d = FURNITURE[kind]
    a, b = w / 2, d / 2
    if kind == "couch":
        put(-a, a, 0, 1.5, -b, b, OU_COUCH); put(-a, a, 1.5, h, -b, -b + 1, OU_COUCH_DARK)
        for s in (-1, 1): put(s * (a - .5) - .5, s * (a - .5) + .5, 0, 2, -b, b, OU_COUCH_DARK)
        put(.5, 2, 1.5, 2, -.5, .5, OU_CREAM)
    elif kind == "table":
        put(-a, a, 2, 2.5, -b, b, wood)
        for x in (-a, a - .5):
            for z in (-b, b - .5): put(x, x + .5, 0, 2, z, z + .5, OU_WOOD_DARK)
        put(-1, 0, 2.5, 3, -.5, .5, OU_CREAM)
    elif kind == "bed":
        put(-a, a, 0, 1, -b, b, OU_WOOD_DARK); put(-a, a, 1, 1.5, -b, b, OU_CREAM); put(-a, a, 1.5, 2, -b + 2, b, patchy(OU_BLUE_LIGHT, OU_BLUE, OU_BLUE_DARK, 2))
        put(-1.5, 1.5, 1.5, 2, -b + .5, -b + 1.5, OU_WHITE); put(-a, a, 0, 3.5, -b, -b + .5, OU_WOOD)
    elif kind == "cupboard":
        put(-a, a, 0, h, -b, b, wood); put(-.25, .25, .5, h - .5, b - .5, b, OU_WOOD_DARK)
        put(-1.5, -1, 3, 3.5, b, b + .5, OU_BRASS); put(1, 1.5, 3, 3.5, b, b + .5, OU_BRASS)
    elif kind == "counter":
        put(-a, a, 0, 2.5, -b, b, OU_WHITE_DIRTY); put(-a, a, 2.5, 3, -b, b, OU_CONCRETE_DARK)
        for x in (-2, 0, 2): put(x, x + .5, .5, 2, b - .5, b, OU_CONCRETE)
        put(-3, -1, 3, 3.5, -.5, .5, OU_METAL)
    elif kind == "tv":
        put(-a, a, 0, 1, -b, b, wood); put(-1.5, 1.5, 1, h, -b, .5, OU_BLACK); put(-1, 1, 1.5, h - .5, .25, .5, OU_GLASS)
    elif kind == "bookcase":
        put(-a, a, 0, h, -b, b, OU_WOOD_DARK)
        for n in range(4): put(-a + .5, a - .5, .5 + n * 1.5, 1.5 + n * 1.5, b - .5, b, lambda i, j, k: (OU_RED, OU_BLUE, OU_CREAM, OU_LEAF_DARK, OU_WOOD_DARK)[(i * 7 + k // 3 * 3) % 5])
    elif kind == "rubble":
        put(-a, a, 0, .5, -b, b, concrete); put(-2, 2, .5, 1, -2, 1.5, concrete); put(-1, 1.5, 1, 1.5, -1, 1, OU_BRICK)
        put(-a, a, .5, 1, .5, 1, OU_WOOD_DARK); put(1, 3, .5, 1, -2, -1, OU_ROOF_RED)
    elif kind == "bath":
        put(-a, a, .5, h, -b, b, OU_WHITE); put(-a + .5, a - .5, 1.5, h, -b + .5, b - .5, OU_WHITE_DIRTY); put(-a + .5, a - .5, 0, .5, -b + .5, b - .5, OU_METAL_DARK)
    elif kind == "piano":
        put(-a, a, 0, h, -b, b - 1, OU_WOOD_DARK); put(-a, a, 2, 2.5, -b, b, OU_WOOD_DARK); put(-a + .5, a - .5, 2.5, 3, b - 1, b - .5, lambda i, j, k: OU_BLACK if (i + j) % 3 == 0 else OU_WHITE)
    elif kind == "shelf":
        put(-.5, .5, 0, h, -b, b, OU_METAL_DARK)
        for n in range(4):
            y = n * 1.5
            put(-a, a, y, y + .5, -b, b, OU_METAL_LIGHT)
            if n < 3:
                for z in range(int(-b), int(b), 2):  # what is left on the shelves
                    for s in (-1, 1):
                        if wave(z * 3, n * 5, s * 4) > .2:
                            put(min(s * .5, s * 1.25), max(s * .5, s * 1.25), y + .5, y + 1.25, z, z + 1.5, (OU_RED, OU_YELLOW, OU_BLUE, OU_CREAM)[(z + n + s) % 4])
    elif kind == "checkout":
        put(-a, a, 0, 2.5, -b, b, OU_WHITE_DIRTY); put(-a + .5, a - .5, 2.5, 3, -b, 1, OU_BLACK); put(-1, 1, 2.5, 4, 1.5, 2.5, OU_METAL_DARK); put(-.5, .5, 3, 3.5, 2.5, 3, OU_GLASS)
    elif kind == "freezer":
        put(-a, a, 0, 3, -b, b, OU_WHITE); put(-a, a, 1, 1.5, b - .5, b, OU_BLUE); put(-a, a, 3, 3.5, -b, b, OU_METAL)
        for x in range(-7, 7, 2): put(x + .5, x + 2, 3, 3.5, -b + .5, b - .5, OU_GLASS)
        put(-a, a, 3.5, h, -b, -b + .5, OU_METAL)
    elif kind == "desk":
        put(-a, a, 0, 2.5, -b, b, wood); put(-a, a, 2.5, 3, -b, b, OU_WOOD_DARK); put(-.5, .5, 3, 4, -1, 0, OU_METAL_DARK)
    elif kind == "pallet":
        put(-a, a, 0, .5, -b, b, OU_WOOD_DARK); put(-a, .5, .5, 3, -b, b, OU_CARD); put(.5, a, .5, 2, -b, 0, OU_CARD_DARK)


# --- Houses ---------------------------------------------------------------------------------------------
def house(name, wall, roof, seed=0, trim=None):
    def build():
        p, g = PLANS[name], Grid(FINE)
        walls, top, inside = {}, {}, {}
        w, d, h, frame = p.w, p.d, p.h, trim or OU_WHITE
        iw, id_ = (w / 2 - .5) / g.v, (d / 2 - .5) / g.v

        def outer(i, j, k):  # plaster on the inside
            if -iw <= i < iw and -id_ <= j < id_:
                return OU_PLASTER_DARK if wave(i, j, k) < -1.5 else OU_PLASTER
            return OU_CONCRETE_DARK if k < 2 else wall(i, j, k)
        for b in p.outer(): g.box(walls, *b, outer)
        if p.ceiling != (-w / 2, w / 2):  # a broken edge where the roof came down
            for (i, j, k) in list(walls):
                if i * g.v > p.ceiling[1] and k * g.v > h - 1 - (wave(i // 2, j // 2, 0) + 2) * 1.1:
                    del walls[(i, j, k)]
        for b in p.inside(): g.box(inside, *b, patchy(OU_PLASTER, OU_PLASTER, OU_PLASTER_DARK))
        g.box(inside, -w / 2 + WALL, w / 2 - WALL, 0, FLOOR, -d / 2 + WALL, d / 2 - WALL, lambda i, j, k: OU_FLOOR_DARK if j % 3 == 0 else (OU_FLOOR_LIGHT if wave(i // 5, j // 3, 0) > 1 else OU_FLOOR))
        for kind, x, z, turn in p.furniture: furniture(Put(g, inside, x, FLOOR, z, turn), kind)

        def along(side, c):  # a frame with z pointing out of the wall
            x, z, t = {"F": (c, d / 2, 0), "B": (c, -d / 2, 180), "R": (w / 2, c, 90), "L": (-w / 2, c, 270)}[side]
            return Put(g, walls, x, 0, z, t)
        for n, (side, c, ww, y0, y1) in enumerate(p.windows):
            if y1 >= h: continue  # not a window any more
            a = along(side, c); r = ww / 2
            a(-r - .5, r + .5, y0 - .5, y0, -.5, .5, frame); a(-r - .5, r + .5, y1, y1 + .5, -.5, .5, frame)
            for s in (-1, 1): a(s * (r + .25) - .25, s * (r + .25) + .25, y0, y1, -.5, .5, frame)
            if (n + seed) % 3 == 0:  # boarded up, one board fell off
                a(-r - .5, r + .5, y0 + .5, y0 + 1.5, 0, .5, OU_WOOD); a(-r - .5, r + .5, y0 + 2, y0 + 3, 0, .5, OU_WOOD_LIGHT)
            else:  # shards in a broken frame
                a(-.25, .25, y0, y1, -.75, -.25, frame)
                a(-r, -r + 1, y0, y0 + 1, -.75, -.25, OU_GLASS_EDGE); a(r - .5, r, y1 - 1.5, y1, -.75, -.25, OU_GLASS_EDGE); a(-r, -r + .5, y0 + 1, y0 + 2, -.75, -.25, OU_GLASS_EDGE)
        for side, c, dw, y0, y1 in p.doors:
            a = along(side, c); r = dw / 2
            a(-r - .5, r + .5, y1, y1 + .5, -.5, .5, frame)
            for s in (-1, 1): a(s * (r + .25) - .25, s * (r + .25) + .25, 0, y1, -.5, .5, frame)
            a(-r, r, 0, .5, -1, 1, concrete)
            if side == "F":  # the door hangs open against the wall
                a(r + .5, r + 3.5, .5, 7, 0, .5, OU_DOOR); a(r + 1, r + 3, 4.5, 6, .25, .5, OU_DOOR_DARK); a(r + 1, r + 3, 1.5, 3.5, .25, .5, OU_DOOR_DARK)
        cx0, cx1 = p.ceiling
        ragged = cx1 < w / 2
        g.box(top, cx0 + WALL * .5, cx1 - (0 if ragged else WALL * .5), h, h + .5, -d / 2 + .5, d / 2 - .5, OU_PLASTER_DARK)
        base = h + p.upper
        if p.upper:
            g.box(top, -w / 2, w / 2, h, base, -d / 2, d / 2, wall)
            up = lambda side, c: Put(g, top, *{"F": (c, 0, d / 2, 0), "B": (c, 0, -d / 2, 180)}[side])
            g.box(top, -w / 2 - .5, w / 2 + .5, h, h + .5, -d / 2 - .5, d / 2 + .5, frame)
            for n, (side, c) in enumerate([(s, x * w / 4) for s in "FB" for x in (-1, 1)]):
                a = up(side, c)
                a(-2, 2, h + 2.5, h + 6.5, 0, .5, frame); a(-1.5, 1.5, h + 3, h + 6, -.5, .5, OU_GLASS if (n + seed) % 4 else OU_BLACK)
                a(-.25, .25, h + 3, h + 6, 0, .5, frame)
                if (n + seed) % 3 == 1: a(-2, 2, h + 4, h + 5, .5, 1, OU_WOOD)
        # a gabled roof, the ridge along x; ragged where it broke, with a few holes
        run, slope = d / 2 + 1, p.rise / (d / 2 + 1)
        x0, x1 = cx0 - 1, cx1 + (0 if ragged else 1)
        fn = roof
        for (i, j) in [(i, j) for i in g.rng(x0, x1 + (2 if ragged else 0)) for j in g.rng(-run, run)]:
            z = abs((j + .5) * g.v)
            y = base + slope * (run - z)
            if ragged and i * g.v > x1 - 2 + wave(i // 2, j // 2, 3): continue
            hole = wave(i // 2 + seed * 5, j // 2, 1) > 2.35
            for k in g.rng(max(base, y - 1), y + .01):
                if not hole: top[(i, j, k)] = OU_WOOD_DARK if k < math.floor(y / g.v) - 1 else fn(i, j, k)
            if hole and i % 4 == 0: top[(i, j, math.floor((y - .5) / g.v))] = OU_WOOD
        for s in (-1, 1):  # gables
            if ragged and s > 0: continue
            gx = -w / 2 if s < 0 else w / 2 - .5
            for j in g.rng(-d / 2, d / 2):
                y = base + slope * (run - abs((j + .5) * g.v)) - 1
                g.box(top, gx, gx + .5, base, y, -(j + 1) * g.v, -j * g.v, wall)
            a = Put(g, top, gx if s < 0 else gx + .5, 0, 0, 90 * s % 360)
            a(-1, 1, base + 1.5, base + 3.5, -.25, .25, OU_GLASS)
        g.box(top, x0, x1 - (2 if ragged else 0), base + p.rise - .5, base + p.rise + .5, -.5, .5, OU_ROOF_DARK)
        cx = -w / 2 + 3 if ragged else w / 2 - 4
        g.box(top, cx, cx + 2, base + 1, base + p.rise + 2.5, -4, -2, bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK))
        g.box(top, cx - .5, cx + 2.5, base + p.rise + 2.5, base + p.rise + 3, -4.5, -1.5, OU_CONCRETE_DARK)
        for s in (-1, 1):  # gutters
            zz = s * run
            g.box(top, x0, x1 - (2 if ragged else 0), base - .5, base, min(zz, zz + s * .5), max(zz, zz + s * .5), OU_METAL_DARK)
        if p.porch:
            z1 = d / 2 + p.porch
            g.box(walls, -w / 2, w / 2, 0, .5, d / 2, z1, lambda i, j, k: OU_WOOD_DARK if i % 3 == 0 else wood(i, j, k))
            for x in (-w / 2, -3.5, 1, w / 2 - .5): g.box(walls, x, x + .5, .5, 8.5, z1 - .5, z1, frame)
            for x, xx in ((-w / 2, -3.5), (7, w / 2)):  # the rail; a piece is missing
                g.box(walls, x, xx, 2.5, 3, z1 - .5, z1, frame)
                for n in range(int((xx - x))): g.box(walls, x + n, x + n + .5, .5, 2.5, z1 - .5, z1, frame if n % 3 else OU_WHITE_DIRTY)
            for n in range(int(p.porch * 2) + 2):
                g.box(top, -w / 2 - .5, w / 2 + .5, 9.5 - n * .1, 10 - n * .1, d / 2 + n * .5, d / 2 + n * .5 + .5, roof)
        ivy(walls, (w / 2 / g.v, d / 2 / g.v), h / g.v * 1.15, seed, skip=lambda i, j, k: p.porch and j < -d / 2 / g.v)
        if p.upper: ivy(top, (w / 2 / g.v, d / 2 / g.v), (h + 7) / g.v, seed)
        return parts(Walls=walls, Roof=top, Inside=inside)
    return build


def flat_building(name, wall, seed=0):
    """The supermarket and the shop of the gas station: big windows, a flat roof with weeds."""
    def build():
        p, g = PLANS[name], Grid(FINE)
        w, d, h = p.w, p.d, p.h
        walls, top, inside = {}, {}, {}
        iw, id_ = (w / 2 - .5) / g.v, (d / 2 - .5) / g.v
        g_outer = lambda i, j, k: (OU_PLASTER_DARK if wave(i // 2, j // 2, k // 2) < -1.8 else OU_PLASTER) if -iw <= i < iw and -id_ <= j < id_ else (OU_CONCRETE_DARK if k < 3 else wall(i, j, k))
        for b in p.outer(): g.box(walls, *b, g_outer)
        tile = lambda i, j, k: OU_CONCRETE_DARK if wave(i // 4, j // 4, 0) < -2 else (OU_TILE if (i // 4 + j // 4) % 2 else OU_TILE_DARK)
        g.box(inside, -w / 2 + WALL, w / 2 - WALL, 0, FLOOR, -d / 2 + WALL, d / 2 - WALL, tile)
        for kind, x, z, turn in p.furniture: furniture(Put(g, inside, x, FLOOR, z, turn), kind)
        for side, c, ww, y0, y1 in list(p.windows) + list(p.doors):
            if side not in "FR": continue
            a = Put(g, walls, *((c, 0, d / 2, 0) if side == "F" else (w / 2, 0, c, 90)))
            r = ww / 2
            a(-r, r, y1 - .5, y1, -1, 0, OU_METAL_DARK)
            for s in (-1, 1): a(s * (r - .25) - .25, s * (r - .25) + .25, y0, y1, -1, 0, OU_METAL_DARK)
            if y0 > 1:
                a(-r, r, y0 - .5, y0, -1, .5, OU_METAL)
                for x in range(int(-r) + 3, int(r), 3): a(x, x + .5, y0, y1, -.75, -.25, OU_METAL_DARK)
                a(-r + .5, -r + 2.5, y0, y0 + 1.5, -.75, -.25, OU_GLASS_EDGE); a(r - 2, r - .5, y0, y0 + 1, -.75, -.25, OU_GLASS_EDGE); a(-r + .5, -r + 1.5, y0 + 1.5, y0 + 3, -.75, -.25, OU_GLASS_EDGE)
                a(0, r, y0 + 2, y0 + 3, -.5, .5, OU_WOOD)
        g.box(top, -w / 2, w / 2, h, h + .5, -d / 2, d / 2, lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1.3 else concrete(i, j, k))
        for x0, x1, z0, z1 in ((-w / 2 - .5, w / 2 + .5, d / 2 - .5, d / 2 + .5), (-w / 2 - .5, w / 2 + .5, -d / 2 - .5, -d / 2 + .5), (-w / 2 - .5, -w / 2 + .5, -d / 2, d / 2), (w / 2 - .5, w / 2 + .5, -d / 2, d / 2)):
            g.box(top, x0, x1, h, h + 1.5, z0, z1, concrete)
        big = w > 30
        a = Put(g, top, 0, 0, d / 2)
        if big:  # the sign: letters like SUPER, one hangs loose
            a(-13, 13, h - 3.5, h + 2.5, .5, 1, OU_RED_DARK); a(-12.5, 12.5, h - 3, h + 2, 1, 1.5, patchy(OU_RED, OU_RED, OU_RED_DARK, 2))
            font = {"S": "111100111001111", "U": "101101101101111", "P": "111101111100100", "E": "111100111100111", "R": "110101110101101"}
            for n, ch in enumerate("SUPER"):
                x, drop = -11.5 + n * 4.75, -1 if n == 3 else 0
                for q, bit in enumerate(font[ch]):
                    if bit == "1": a(x + q % 3, x + q % 3 + 1, h + .5 - q // 3 + drop + .5, h + 1.5 - q // 3 + drop + .5 - .0, 1.5, 2, OU_CREAM if n != 1 else OU_WHITE_DIRTY)
            for x in (-16, -4, 9): g.box(top, x, x + 5, h + .5, h + 3, -8, -4, metal); g.box(top, x + 1, x + 4, h + 3, h + 3.5, -7, -5, OU_BLACK)
            for n in range(9): g.box(top, -21 + n * 5, -20 + n * 5, h + .5, h + 1.5 + n % 3 * .5, 5 - n % 4 * 3, 6 - n % 4 * 3, leaf)
            a(-22.5, 22.5, 9.5, 10, 0, 3, OU_RED)  # awning over the windows, torn
            for x in range(-22, 22, 4):
                if x % 3: a(x, x + 2, 9, 9.5, 2.5, 3, OU_CREAM)
        else:
            a(-9, 9, h - 1.5, h + 1, .5, 1, OU_YELLOW); a(-9, 9, h - 1, h - .5, 1, 1.25, OU_RED)
            g.box(top, 3, 6, h + .5, h + 2.5, -3, 0, metal)
        ivy(walls, (w / 2 / g.v, d / 2 / g.v), h / g.v * 1.05, seed)
        return parts(Walls=walls, Roof=top, Inside=inside)
    return build


# --- Landmarks -----------------------------------------------------------------------------------------
def gas_canopy():
    g, vox = Grid(FINE), {}
    for x in (-11, 10):
        for z in (-5, 4): g.box(vox, x, x + 1, 0, 11, z, z + 1, metal); g.box(vox, x - .5, x + 1.5, 0, 1, z - .5, z + 1.5, concrete)
    g.box(vox, -14, 14, 11, 12.5, -8, 8, lambda i, j, k: OU_MOSS if k > 23 and wave(i // 3, j // 3, 0) > 1 else (OU_RED if k == 23 else OU_WHITE_DIRTY))
    for n in range(8):  # vines hanging down
        x = -13 + n * 3.5
        g.box(vox, x, x + .5, 11 - (2 + n * 5 % 4), 11, 7.5 if n % 2 else -8, 8 if n % 2 else -7.5, ivy_fn)
    for x in (-5, 4):  # islands with a pump
        g.box(vox, x - 1, x + 2, 0, .5, -4, 4, concrete)
        g.box(vox, x - .5, x + 1.5, .5, 5, -1, 1, OU_RED); g.box(vox, x - .5, x + 1.5, 5, 5.5, -1, 1, OU_CREAM)
        g.box(vox, x, x + 1, 3, 4.5, 1, 1.25, OU_GLASS); g.box(vox, x, x + 1, 3, 4.5, -1.5, -1, OU_GLASS)
        g.box(vox, x + 1.5, x + 2, 1, 4, -.5, 0, OU_BLACK); g.box(vox, x + 1.5, x + 2.5, .5, 1, -.5, 1.5, OU_BLACK)
    return parts(Body=vox)


def disc(g, vox, r, y0, y1, fn, cx=0, cz=0, inner=-1):
    n = math.ceil(r / g.v)
    for i in range(-n, n):
        for j in range(-n, n):
            if inner < math.hypot((i + .5) * g.v, (j + .5) * g.v) <= r:
                g.box(vox, cx + i * g.v, cx + (i + 1) * g.v, y0, y1, cz + j * g.v, cz + (j + 1) * g.v, fn)


def water_tower():
    g, vox = Grid(1), {}
    for sx in (-1, 1):
        for sz in (-1, 1):
            for y in range(0, 28):
                r = 9 - y * .12
                g.box(vox, sx * r - .5, sx * r + .5, y, y + 1, sz * r - .5, sz * r + .5, rust)
            g.box(vox, sx * 9 - 1, sx * 9 + 1, 0, 1, sz * 9 - 1, sz * 9 + 1, OU_CONCRETE)
    for y in (9, 18):
        r = 9 - y * .12
        for s in (-1, 1): g.box(vox, -r, r, y, y + 1, s * r - .5, s * r + .5, OU_METAL_DARK); g.box(vox, s * r - .5, s * r + .5, y, y + 1, -r, r, OU_METAL_DARK)
    disc(g, vox, 1.5, 0, 28, metal)
    disc(g, vox, 11, 27, 28, OU_METAL_DARK)
    disc(g, vox, 11, 28, 30, OU_METAL_DARK, inner=10)
    paint = lambda i, j, k: OU_RED if 36 <= k < 39 else (rust(i, j, k) if wave(i // 2, j // 2, k // 3) > 1.5 or k < 31 else OU_WHITE_DIRTY)
    for y in range(28, 42): disc(g, vox, 9.5 if 29 < y < 41 else 8.5, y, y + 1, paint, inner=6)
    for n in range(9): disc(g, vox, 10 - n * 1.1, 42 + n * .6, 43 + n * .6, tiles(OU_ROOF_GREY, OU_ROOF_DARK))
    g.box(vox, -.5, .5, 47, 52, -.5, .5, OU_METAL_DARK)
    for y in range(0, 28, 2): g.box(vox, 1.5, 3, y, y + .9, 1, 2, OU_METAL)
    for n in range(14):
        a = n * .45
        g.box(vox, math.cos(a) * 9.5 - .5, math.cos(a) * 9.5 + .5, 28 - n * 5 % 7, 29, math.sin(a) * 9.5 - .5, math.sin(a) * 9.5 + .5, ivy_fn)
    return parts(Body=vox)


def billboard():
    """Fallen over: one post snapped, the board leans on the ground at one end."""
    g, vox = Grid(FINE), {}
    for i in range(48):  # along the board, 24 long, sinking to the right
        x = -12 + i * .5
        y = 9 - (x + 12) * .36
        for k in range(20):
            yy = y + k * .5
            if yy < 0: continue
            u, v = i, k
            c = OU_CREAM if 2 < u < 46 and 2 < v < 18 else OU_WOOD_DARK
            if c == OU_CREAM:
                if (u - 14) ** 2 + (v - 10) ** 2 < 30: c = OU_YELLOW
                elif 24 < u < 42 and v in (12, 13, 8, 9) and (u // 3) % 5: c = OU_RED
                elif v < 5: c = OU_LEAF
                if wave(u // 3, v // 3, 2) > 2: c = OU_WOOD
            g.box(vox, x, x + .5, yy, yy + .5, 0, .5, c)
            if v in (4, 14): g.box(vox, x, x + .5, yy, yy + .5, -.5, 0, OU_WOOD_DARK)
    g.box(vox, -9, -8, 0, 17, -1, 0, wood)
    g.box(vox, 5, 6, 0, 3, -1, 0, wood)
    for n in range(10): g.box(vox, 5 + n * .5, 6 + n * .5, 3 + n * .1, 3.5 + n * .1, -1.5 - n * .5, -.5 - n * .5, OU_WOOD_DARK)
    for n in range(10): g.box(vox, -11 + n * 2.2, -10 + n * 2.2, 0, 1 + n * 3 % 4 * .5, .5, 1, leaf)
    return parts(Body=vox)


def bus_stop():
    g, vox = Grid(FINE), {}
    g.box(vox, -5, 5, 0, .5, -2, 2, concrete)
    for x in (-5, 4.5): g.box(vox, x, x + .5, .5, 8, -2, -1.5, OU_METAL_DARK); g.box(vox, x, x + .5, .5, 8, 1.5, 2, OU_METAL_DARK)
    g.box(vox, -5.5, 5.5, 8, 8.5, -2.5, 2.5, lambda i, j, k: OU_MOSS if wave(i // 2, j // 2, 0) > .8 else OU_METAL)
    g.box(vox, -4.5, 4.5, 1.5, 2, -2, -1.5, OU_METAL_DARK); g.box(vox, -4.5, -1, 2, 8, -2, -1.75, OU_GLASS_EDGE); g.box(vox, 2, 4.5, 2, 4, -2, -1.75, OU_GLASS_EDGE)
    g.box(vox, -3.5, 2, 2, 2.5, -1.5, 0, wood)
    for x in (-3, 1): g.box(vox, x, x + .5, .5, 2, -1, -.5, OU_METAL_DARK)
    g.box(vox, 6, 6.5, 0, 9, 1, 1.5, OU_METAL_DARK); g.box(vox, 5.5, 7, 7, 9, 1, 1.5, OU_YELLOW); g.box(vox, 6, 6.5, 7.5, 8.5, 1.5, 1.75, OU_BLACK)
    for n in range(8): g.box(vox, -5.5 + n * .5, -5 + n * .5, 8 - n % 4, 8, -2.5, -2, ivy_fn)
    return parts(Body=vox)


# --- Scrap ------------------------------------------------------------------------------------------------
def scrap_pile():
    g, vox = Grid(SMALL), {}
    for r, y in ((1.9, 0), (1.5, .25), (1.1, .5), (.7, .75)): disc(g, vox, r, y, y + .25, lambda i, j, k: rust(i * 2, j * 2, k * 2) if (i + j) % 5 else OU_METAL_DARK)
    g.box(vox, -1.5, .75, .75, 1, -.25, 0, OU_METAL_LIGHT); g.box(vox, .5, 1.25, .25, 1.75, .25, .5, OU_METAL); g.box(vox, -.75, .25, 1, 1.5, .25, 1, OU_BLUE)
    disc(g, vox, .75, .5, 1, OU_BLACK, cx=-1, cz=-.75, inner=.35)  # a tyre
    for x, z in ((1.25, -.75), (-.5, 1.25), (.75, 1)): g.box(vox, x, x + .5, .25, .75, z, z + .5, OU_COPPER)
    g.box(vox, 0, .25, .75, 2.25, -.75, -.5, OU_RUST_LIGHT); g.box(vox, 0, 1, 2, 2.25, -.75, -.5, OU_RUST_LIGHT)
    return parts(Body=vox)


def scrap_pile_empty():
    g, vox = Grid(SMALL), {}
    disc(g, vox, 1.6, 0, .25, lambda i, j, k: OU_RUST_DARK if wave(i, j, 0) > -.6 else OU_MUD)
    for x, z in ((-1, .25), (.5, -1), (.75, .75)): g.box(vox, x, x + .5, .25, .5, z, z + .25, OU_METAL_DARK)
    return parts(Body=vox)


def crate(opened):
    def build():
        g, vox = Grid(SMALL), {}
        a = 1.25
        side = lambda i, j, k: OU_CRATE_DARK if k % 3 == 0 else (OU_CRATE_LIGHT if wave(i // 4, j // 4, k // 3) > 1 else OU_CRATE)
        g.box(vox, -a, a, 0, 2.25, -a, a, side)
        for x in (-a, a - .25):
            for z in (-a, a - .25): g.box(vox, x, x + .25, 0, 2.5, z, z + .25, OU_WOOD_DARK)
        for s in (-1, 1): g.box(vox, -a, a, 1, 1.25, s * a - (.0 if s < 0 else .0), s * a + .25 * s if s > 0 else -a + .25, OU_METAL_DARK) if s > 0 else g.box(vox, -a, a, 1, 1.25, -a - .25, -a, OU_METAL_DARK)
        if opened:
            for (i, j, k) in [p for p in vox if p[2] >= 2 and abs((p[0] + .5) * .25) < 1 and abs((p[1] + .5) * .25) < 1]: del vox[(i, j, k)]
            g.box(vox, -1, 1, .25, .5, -1, 1, OU_BLACK)
            for n in range(9): g.box(vox, -a, a, n * .25, n * .25 + .25, -a - .5 - n * .1, -a - .25 - n * .1, OU_CRATE)  # the lid leans behind it
        else:
            g.box(vox, -a, a, 2.25, 2.5, -a, a, lambda i, j, k: OU_WOOD_DARK if i % 4 == 0 else OU_CRATE_LIGHT)
            g.box(vox, -.75, .75, 1.25, 2, a, a + .25, OU_YELLOW); g.box(vox, -.5, 0, 1.5, 1.75, a, a + .5, OU_BLACK)
        return parts(Body=vox)
    return build


def safe(opened):
    def build():
        g, vox = Grid(SMALL), {}
        g.box(vox, -1.75, 1.75, .25, 4, -1.5, 1.25, lambda i, j, k: OU_SAFE_DARK if k % 15 == 1 or i in (-7, 6) else OU_SAFE)
        for x in (-1.5, 1): g.box(vox, x, x + .5, 0, .25, -1, 1, OU_BLACK)
        if opened:
            g.box(vox, -1.25, 1.25, .75, 3.5, 0, 1.25, OU_BLACK)
            for (i, j, k) in [p for p in vox if vox[p] == OU_BLACK and p[1] < -1 and p[2] > 2]: del vox[(i, j, k)]
            g.box(vox, -1.25, 1.25, 2, 2.25, 0, 1, OU_METAL)
            g.box(vox, 1.5, 1.75, .5, 3.75, 1.25, 4, OU_SAFE_DARK); g.box(vox, 1.75, 2, 1.5, 2.5, 2.25, 3.25, OU_METAL_LIGHT)
        else:
            g.box(vox, -1.5, 1.5, .5, 3.75, 1.25, 1.5, OU_SAFE_DARK)
            disc_z(g, vox, .6, 1.5, 1.75, OU_METAL_LIGHT, .4, 2.25); g.box(vox, .25, .5, 2, 2.5, 1.75, 2, OU_BLACK)
            g.box(vox, -1.25, -.75, 1.5, 2.75, 1.5, 1.75, OU_BRASS)
        return parts(Body=vox)
    return build


def disc_z(g, vox, r, z0, z1, fn, cx, cy):
    n = math.ceil(r / g.v)
    for i in range(-n, n):
        for k in range(-n, n):
            if math.hypot((i + .5) * g.v, (k + .5) * g.v) <= r: g.box(vox, cx + i * g.v, cx + (i + 1) * g.v, cy + k * g.v, cy + (k + 1) * g.v, z0, z1, fn)


def wheel(g, vox, x0, x1, z, flat=False):
    for k in range(-5, 5):
        for j in range(-5, 5):
            r = math.hypot((k + .5) * .25, (j + .5) * .25)
            if r <= 1.05 and not (flat and k < -2):
                y = 1 + k * .25 - (.5 if flat else 0)
                if y >= 0: g.box(vox, x0, x1, y, y + .25, z + j * .25, z + j * .25 + .25, OU_METAL if r < .5 else OU_BLACK)


def car(light, mid, dark, kind, opened):
    """5 x 11 studs, front at +z. kind: "car", "van" or "burnt"."""
    def build():
        g, vox = Grid(SMALL), {}
        body = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.6 else (dark if k < 5 else (light if wave(i // 5, j // 5, 0) > 1.4 else mid))
        burnt, van = kind == "burnt", kind == "van"
        g.box(vox, -2.5, 2.5, .75, 2.75, -5.5, 5.5, body)
        for z in (-3.5, 3.25):  # wheel arches
            for (i, j, k) in [p for p in vox if vox[p] not in (OU_BLACK, OU_METAL) and abs(p[0] + .5) > 7 and math.hypot(-(p[1] + .5) * .25 - z, (p[2] + .5) * .25 - 1) < 1.3]: del vox[(i, j, k)]
        for n, z in enumerate((-3.5, 3.25)):
            for s in (-1, 1): wheel(g, vox, *((-2.5, -2) if s < 0 else (2, 2.5)), z, flat=burnt or (n, s) == (0, 1))
        roof, back = (5.5, -5.5) if van else (4.25, -3.5)
        front = 3.5 if van else 1.75
        glass = OU_BLACK if burnt else OU_GLASS
        for n in range(int((roof - 2.75) * 4)):
            y, t = 2.75 + n * .25, n / ((roof - 2.75) * 4)
            zf, zb = front - t * 1.75, back + (0 if van else t * 1.25)
            half = 2.4 - t * .3
            side = (lambda i, j, k: body(i, j, k)) if van and y < 6 else None
            def shell(i, j, k, zf=zf, zb=zb, half=half, t=t):
                z, x = -(j + .5) * .25, (i + .5) * .25
                if t > .85: return body(i, j, k)
                pillar = abs(x) > half - .3 and (z > zf - .3 or z < zb + .3)
                if pillar: return dark
                if van and z < 0: return body(i, j, k)
                if abs(z - .0) < .2 and abs(x) > half - .3: return dark
                return glass
            g.box(vox, -half, half, y, y + .25, zb, zf, shell)
        g.box(vox, -2, 2, 1.5, 2.25, 5.5, 5.75, OU_METAL_DARK)
        for s in (-1, 1):
            g.box(vox, s * 1.75 - .5, s * 1.75 + .5, 1.75, 2.25, 5.5, 5.75, OU_BLACK if burnt or s > 0 else OU_WHITE)
            g.box(vox, s * 2 - .25, s * 2 + .25, 1.75, 2.5, -5.75, -5.5, OU_RED)
        g.box(vox, -2.5, 2.5, .75, 1.25, 5.5, 5.75, OU_METAL); g.box(vox, -2.5, 2.5, .75, 1.25, -5.75, -5.5, OU_METAL)
        if not van:  # weeds and moss took over
            g.box(vox, -2.25, -.5, 2.75, 3, 2.5, 5, lambda i, j, k: OU_MOSS if wave(i, j, 0) > -.4 else body(i, j, k))
        for n in range(9):
            s = -1 if n % 2 else 1
            x, z = s * 2.6, -5 + n * 1.2
            g.box(vox, x - .1, x + .15, 0, .75 + n * 3 % 4 * .3, z, z + .25, leaf)
        if burnt: g.box(vox, -1.5, 1.5, 4.25, 4.5, -2, 1, OU_RUST_DARK)
        if opened:  # bonnet up, boot open
            for n in range(9): g.box(vox, -2.25, 2.25, 2.75 + n * .25, 3 + n * .25, 2.25 + n * .1, 2.5 + n * .1, mid if not burnt else OU_BURNT)
            g.box(vox, -1.75, 1.75, 2.5, 2.75, 3, 5, OU_BLACK)
            if not van:
                for n in range(8): g.box(vox, -2.25, 2.25, 2.75 + n * .25, 3 + n * .25, -4 - n * .08, -3.75 - n * .08, mid if not burnt else OU_BURNT)
                g.box(vox, -1.75, 1.75, 2.5, 2.75, -5.25, -4.25, OU_BLACK)
            else:
                for s in (-1, 1): g.box(vox, s * 2.6 - .15, s * 2.6 + .15, 1, 5.25, -7.5, -5.5, mid)
                g.box(vox, -2, 2, 1.25, 5, -5.75, -5.25, OU_BLACK)
        return parts(Body=vox)
    return build


# --- Plants ----------------------------------------------------------------------------------------------
def blob(g, vox, x, y, z, r, fn, squash=.8):
    n = math.ceil(r / g.v) + 1
    for i in range(-n, n):
        for j in range(-n, n):
            for k in range(-n, n):
                px, pz, py = (i + .5) * g.v, (j + .5) * g.v, (k + .5) * g.v
                if math.hypot(px, pz, py / squash) + wave(i, j, k) * .18 * r / 3 <= r:
                    q = (math.floor(x / g.v) + i, math.floor(-z / g.v) + j, math.floor(y / g.v) + k)
                    if q[2] >= 0: vox[q] = fn(*q)


def branch(g, vox, a, b, r, fn):
    steps = max(2, int(math.dist(a, b) / g.v * 1.5))
    for n in range(steps + 1):
        t = n / steps
        x, y, z = (a[q] + (b[q] - a[q]) * t for q in range(3))
        rr = max(g.v / 2, r * (1 - t * .5))
        g.box(vox, x - rr, x + rr, y, y + g.v, z - rr, z + rr, fn)


bark = patchy(OU_BARK, OU_BARK, OU_BARK_DARK)


def tree(top, radius, dry=False):
    def build():
        g, trunk, leaves = Grid(FINE), {}, {}
        branch(g, trunk, (0, 0, 0), (.5, top * .75, 0), 1, bark)
        for a in range(5): g.box(trunk, math.cos(a * 1.26) * 1.2 - .5, math.cos(a * 1.26) * 1.2 + .5, 0, 1, math.sin(a * 1.26) * 1.2 - .5, math.sin(a * 1.26) * 1.2 + .5, bark)
        fn = patchy(OU_DRY_LIGHT, OU_DRY, OU_LEAF_DARK) if dry else leaf
        for n in range(4):
            a = n * 1.7 + .4
            tip = (math.cos(a) * radius * .7, top * .72 + n * .8, math.sin(a) * radius * .7)
            branch(g, trunk, (.3, top * .5 + n * .6, 0), tip, .6, bark)
            blob(g, leaves, *tip, radius * .55, fn)
        blob(g, leaves, .5, top * .92, 0, radius * .72, fn)
        for n in range(6):  # ivy round the trunk and hanging down
            a = n * 1.05
            g.box(leaves, math.cos(a) * 1.1 - .25, math.cos(a) * 1.1 + .25, 1 + n * .5, 4 + n, math.sin(a) * 1.1 - .25, math.sin(a) * 1.1 + .25, ivy_fn)
        return parts(Trunk=trunk, Leaves=leaves)
    return build


def tree_dead():
    g, vox = Grid(FINE), {}
    branch(g, vox, (0, 0, 0), (-.5, 12, .5), 1, bark)
    for a, y, l in ((.3, 6, 4), (2.2, 7.5, 5), (4.1, 9, 4), (5.4, 5, 3), (1.2, 10.5, 3)):
        mid = (math.cos(a) * l * .6, y + l * .5, math.sin(a) * l * .6)
        branch(g, vox, (-.2, y, 0), mid, .5, bark); branch(g, vox, mid, (math.cos(a + .5) * l, y + l, math.sin(a + .5) * l), .25, bark)
    for n in range(7): g.box(vox, math.cos(n) * 1.1 - .25, math.cos(n) * 1.1 + .25, 0, 2 + n * 3 % 5, math.sin(n) * 1.1 - .25, math.sin(n) * 1.1 + .25, ivy_fn)
    return parts(Body=vox)


def bush():
    g, vox = Grid(FINE), {}
    blob(g, vox, 0, 1, 0, 2.2, leaf); blob(g, vox, 1.7, .8, .7, 1.5, leaf); blob(g, vox, -1.6, .7, -.6, 1.6, ivy_fn)
    for x, z in ((.5, 1.5), (-1.5, .5), (1.5, -.5)): g.box(vox, x, x + .5, 2, 2.5, z, z + .5, OU_FLOWER)
    return parts(Body=vox)


def tall_grass():
    g, vox = Grid(SMALL), {}
    for n in range(26):
        a, r = n * 2.4, .35 * math.sqrt(n)
        x, z, h = math.cos(a) * r, math.sin(a) * r, 1 + (n * 7 % 9) * .22
        c = (OU_GRASS, OU_GRASS_LIGHT, OU_DRY_LIGHT, OU_GRASS_DARK)[n % 4]
        g.box(vox, x, x + .25, 0, h * .6, z, z + .25, c); lean = .25 if n % 3 else -.25
        g.box(vox, x + lean, x + lean + .25, h * .6, h, z, z + .25, c)
    return parts(Body=vox)


def hedge():
    g, vox = Grid(FINE), {}
    for i in g.rng(-4, 4):
        for j in g.rng(-1.25, 1.25):
            h = 3.2 + wave(i // 2, j // 2, 0) * .45
            for k in g.rng(0, h):
                if not (abs((j + .5) * .5) > 1 and wave(i, j, k) < -.8): vox[(i, j, k)] = leaf(i, j, k)
    return parts(Body=vox)


# --- Street things -----------------------------------------------------------------------------------
def fence(color, dark, picket):
    def build():
        g, vox = Grid(SMALL), {}
        for x in (-4, 3.5): g.box(vox, x, x + .5, 0, 3, -.25, .25, dark)
        for y in (.75, 2): g.box(vox, -4, 4, y, y + .25, -.25, 0, dark)
        step = 1 if picket else .75
        n, x = 0, -3.5
        while x < 3.5:
            n += 1
            if n not in (3, 8):  # missing boards
                h = 2.5 + (n * 5 % 3) * .25
                g.box(vox, x, x + .5, .25, h, 0, .25, lambda i, j, k, c=color if n % 4 else dark: c)
            x += step
        for n in range(6): g.box(vox, -3.5 + n * 1.3, -3 + n * 1.3, 0, .5 + n % 3 * .5, .25, .5, leaf)
        return parts(Body=vox)
    return build


def lamp_post(broken):
    def build():
        g, vox = Grid(SMALL), {}
        g.box(vox, -.75, .75, 0, .5, -.75, .75, concrete); g.box(vox, -.5, .5, .5, 1.5, -.5, .5, OU_METAL_DARK)
        if broken:
            for n in range(36): g.box(vox, -.25 + n * .06, .25 + n * .06, 1.5 + n * .25, 1.75 + n * .25, -.25 + (max(0, n - 20) * .12), .25 + (max(0, n - 20) * .12), OU_METAL_DARK)
            g.box(vox, 1.25, 2.5, 9.5, 10.25, 1.5, 3, OU_METAL); g.box(vox, 1.5, 2.25, 9.25, 9.5, 1.75, 2.75, OU_BLACK)
        else:
            g.box(vox, -.25, .25, 1.5, 12, -.25, .25, OU_METAL_DARK)
            g.box(vox, -.25, .25, 11.5, 12, 0, 3.5, OU_METAL_DARK); g.box(vox, -.75, .75, 11.5, 12.25, 2.25, 4.75, OU_METAL)
        for n in range(16): g.box(vox, math.cos(n) * .4 - .15, math.cos(n) * .4 + .15, n * .3, n * .3 + .75, math.sin(n) * .4 - .15, math.sin(n) * .4 + .15, ivy_fn)
        return parts(Body=vox)
    return build


def dumpster():
    g, vox = Grid(SMALL), {}
    body = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.6 else (OU_GREEN_DARK if i % 6 == 0 else OU_GREEN)
    g.box(vox, -2.5, 2.5, .5, 3.25, -1.5, 1.5, body); g.box(vox, -2.75, 2.75, 3, 3.25, -1.75, 1.75, OU_GREEN_DARK)
    g.box(vox, -2.5, 0, 3.25, 3.5, -1.5, 1.5, OU_BLACK)
    g.box(vox, .25, 2.25, 3.25, 3.75, -1, 1, OU_BAG); g.box(vox, .75, 1.75, 3.75, 4, -.5, .75, OU_BAG)
    for n in range(9): g.box(vox, 0, 2.5, 3.25 + n * .25, 3.5 + n * .25, -1.75, -1.5, OU_BLACK)
    for x in (-2.25, 1.75):
        for z in (-1.25, .75): g.box(vox, x, x + .5, 0, .5, z, z + .5, OU_BLACK)
    g.box(vox, 2.75, 4, 0, 1, .25, 1.5, OU_BAG); g.box(vox, 3, 3.75, 1, 1.25, .5, 1.25, OU_BAG)
    return parts(Body=vox)


def trash_bin():
    g, vox = Grid(SMALL), {}
    disc(g, vox, .9, 0, 2.25, lambda i, j, k: OU_METAL_DARK if k in (1, 7) else OU_METAL); disc(g, vox, 1, 2.25, 2.5, OU_METAL_LIGHT); g.box(vox, -.25, .25, 2.5, 2.75, -.25, .25, OU_BLACK)
    g.box(vox, 1, 1.75, 0, .5, 0, .75, OU_BAG)
    return parts(Body=vox)


def mailbox():
    g, vox = Grid(SMALL), {}
    g.box(vox, -.25, .25, 0, 3, -.25, .25, OU_WOOD_DARK); g.box(vox, -.5, .5, 3, 4, -1, 1, OU_BLUE); g.box(vox, -.25, .25, 4, 4.25, -1, 1, OU_BLUE)
    g.box(vox, -.5, .5, 3, 3.25, 1, 1.5, OU_BLUE_DARK); g.box(vox, .5, .75, 3.5, 4.5, -.25, 0, OU_RED); g.box(vox, -.25, .25, 3.25, 3.5, 1, 1.25, OU_WHITE)
    return parts(Body=vox)


def trolley():
    g, vox = Grid(SMALL), {}
    for x in (-.75, .5):
        for z in (-1, .75): g.box(vox, x, x + .25, 0, .25, z, z + .25, OU_BLACK)
    g.box(vox, -.75, .75, .25, .5, -1, 1, OU_METAL_DARK)
    for n in range(6):
        y, r = 1 + n * .25, 1 + n * .05
        for (x0, x1, z0, z1) in ((-.75, .75, -r, -r + .25), (-.75, .75, r - .25, r), (-.75, -.5, -r, r), (.5, .75, -r, r)):
            g.box(vox, x0, x1, y, y + .25, z0, z1, (lambda i, j, k: OU_METAL_LIGHT if (i + j) % 2 else OU_METAL) if n % 2 else OU_METAL)
    g.box(vox, -.75, .75, 1, 1.25, -1, 1, OU_METAL); g.box(vox, -.75, .75, 2.75, 3, -1.5, -1.25, OU_RED); g.box(vox, -.75, -.5, .5, 2.75, -1.25, -1, OU_METAL); g.box(vox, .5, .75, .5, 2.75, -1.25, -1, OU_METAL)
    return parts(Body=vox)


def road_block():
    g, vox = Grid(FINE), {}
    stripe = lambda i, j, k: OU_RED if (i + k) // 3 % 2 else OU_WHITE_DIRTY
    g.box(vox, -3, 3, 0, 1, -1, 1, concrete); g.box(vox, -3, 3, 1, 2.5, -.5, .5, lambda i, j, k: stripe(i, j, k) if k > 2 else concrete(i, j, k))
    g.box(vox, -2.5, -1, 1, 1.5, .5, 1, OU_MOSS); g.box(vox, 1.5, 2, 2.5, 3, -.5, .5, OU_LAMP_GLOW)
    return parts(Body=vox)


def swing():
    g, vox = Grid(FINE), {}
    for x in (-5, 4.5):
        for s in (-1, 1): branch(g, vox, (x + .25, 0, s * 3), (x + .25, 8, 0), .25, rust)
    g.box(vox, -5.5, 5.5, 8, 8.5, -.5, .5, rust)
    for x in (-3, -1, 1.5): g.box(vox, x, x + .5, 1.5 if x < 1 else 0, 8, 0, .5, OU_METAL)
    g.box(vox, -3, -.5, 1.5, 2, -.5, 1, OU_WOOD); g.box(vox, 1.5, 4, 0, .5, .5, 1.5, OU_WOOD)
    for n in range(8): g.box(vox, -5 + n * 1.3, -4.5 + n * 1.3, 0, .5 + n % 3 * .5, 1.5 - n % 4, 2 - n % 4, leaf)
    return parts(Body=vox)


def caravan():
    g, vox = Grid(FINE), {}
    skin = lambda i, j, k: OU_BLUE if k in (6, 7) else (OU_RUST if wave(i // 2, j // 2, k // 2) > 1.9 else (OU_WHITE_DIRTY if wave(i // 4, j // 4, 0) < 0 else OU_CREAM))
    for k in range(2, 16):
        cut = .5 if k in (2, 15) else 0
        g.box(vox, -7 + cut, 7 - cut, k * .5, k * .5 + .5, -3 + cut, 3 - cut, skin)
    g.box(vox, -6, 6, 8, 8.5, -2, 2, lambda i, j, k: OU_MOSS if wave(i // 2, j // 2, 0) > .3 else OU_CREAM)
    for x in (-5.5, 2): g.box(vox, x, x + 3, 4, 6.5, 2.5, 3.5, OU_WHITE); g.box(vox, x + .5, x + 2.5, 4.5, 6, 2.5, 3.5, OU_GLASS)
    g.box(vox, -1.5, 1.5, 1, 7, 2.5, 3.5, OU_WHITE); g.box(vox, -1, 1, 1, 6.5, 3, 3.5, OU_DOOR)
    for z in (-3, 2.5): g.box(vox, -1.5, 1.5, 0, 1, z, z + .5, OU_BLACK)
    g.box(vox, 7, 10, 1, 1.5, -.5, .5, OU_METAL_DARK); g.box(vox, 9, 9.5, 0, 1, -.5, .5, OU_METAL_DARK)
    ivy(vox, (14, 6), 12, 4)
    return parts(Body=vox)


# --- Quay ---------------------------------------------------------------------------------------------------
def rescue_boat():
    g, vox = Grid(FINE), {}
    z = -11.0
    while z < 11:
        half = 4.5 if z < 4 else max(.5, 4.5 * (1 - ((z - 4) / 7) ** 1.8))
        g.box(vox, -half, half, 0, 3, z, z + .5, lambda i, j, k: OU_RED_DARK if k < 2 else (OU_WHITE if k == 5 else patchy(OU_BLUE_LIGHT, OU_BLUE, OU_BLUE_DARK, 2)(i, j, k)))
        for s in (-1, 1): g.box(vox, s * (half - .25) - .25, s * (half - .25) + .25, 3, 4 + max(0, z - 5) * .2, z, z + .5, OU_WHITE)
        if half > 1: g.box(vox, -half + .5, half - .5, 2.5, 3, z, z + .5, lambda i, j, k: OU_WOOD_DARK if i % 3 == 0 else OU_WOOD_LIGHT)
        z += .5
    g.box(vox, -3, 3, 3, 8.5, -8, -2, OU_WHITE); g.box(vox, -3.5, 3.5, 8.5, 9, -8.5, -1.5, OU_RED); g.box(vox, -2.5, 2.5, 5.5, 7.5, -2, -1.75, OU_GLASS)
    for s in (-1, 1): g.box(vox, s * 3 - .25, s * 3 + .25, 5.5, 7.5, -6.5, -3.5, OU_GLASS)
    g.box(vox, -.25, .25, 9, 14, -5.5, -5, OU_METAL_DARK); g.box(vox, -.5, .5, 14, 15, -5.75, -4.75, OU_RED_GLOW)
    g.box(vox, -1, 1, 9, 10, -2.5, -1.5, OU_METAL_DARK); g.box(vox, -.75, .75, 9.25, 9.75, -1.5, -1, OU_LAMP_GLOW)
    for x, zz in ((-3, 1), (1.5, 0)): g.box(vox, x, x + 1.5, 3, 4.5, zz, zz + 1.5, OU_CRATE)
    for zz in (-6, 0): disc_x(g, vox, 1, 4.5, 5, zz)
    return parts(Body=vox)


def disc_x(g, vox, r, x0, x1, z):
    for k in range(-2, 2):
        for j in range(-2, 2):
            if math.hypot(k + .5, j + .5) < 2: g.box(vox, x0, x1, 1.5 + k * .5, 2 + k * .5, z + j * .5, z + j * .5 + .5, OU_BLACK)


def flare_post():
    g, vox = Grid(SMALL), {}
    g.box(vox, -1.5, 1.5, 0, 1, -1.5, 1.5, lambda i, j, k: OU_YELLOW if (i + j + k) // 3 % 2 else OU_BLACK); g.box(vox, -.5, .5, 1, 4.5, -.5, .5, OU_METAL_DARK)
    g.box(vox, -1, 1, 3, 4.5, .5, 1, OU_RED); g.box(vox, -.75, .75, 3.25, 4.25, 1, 1.25, OU_CREAM); g.box(vox, -.25, .25, 3.5, 4, 1.25, 1.5, OU_RED)
    g.box(vox, -.75, .75, 4.5, 4.75, -.75, .75, OU_METAL); g.box(vox, -.5, .5, 4.75, 5.75, -.5, .5, OU_RED_GLOW)
    return parts(Body=vox)


def bollard():
    g, vox = Grid(SMALL), {}
    disc(g, vox, 1, 0, .25, OU_METAL_DARK); disc(g, vox, .6, .25, 1.25, rust); disc(g, vox, .9, 1.25, 1.75, OU_METAL_DARK)
    return parts(Body=vox)


CREAM = boards(OU_CREAM, OU_SIDING, OU_SIDING_DARK)
SIDE_BLUE = boards(OU_BLUE_WALL_LIGHT, OU_BLUE_WALL, OU_BLUE_WALL_DARK)
SIDE_GREEN = boards(OU_GREEN_WALL_LIGHT, OU_GREEN_WALL, OU_GREEN_WALL_DARK)
RED_BRICK = bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK)
SAND_BRICK = bricks(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK)
RED_ROOF, GREY_ROOF, BROWN_ROOF = tiles(OU_ROOF_RED, OU_ROOF_RED_DARK), tiles(OU_ROOF_GREY, OU_ROOF_DARK), tiles(OU_ROOF_BROWN, OU_ROOF_BROWN_DARK)
BLUE_CAR, RED_CAR, BURNT_CAR = (OU_BLUE_LIGHT, OU_BLUE, OU_BLUE_DARK), (OU_VAN_LIGHT, OU_VAN, OU_VAN_DARK), (OU_RUST, OU_BURNT, OU_BLACK)

ROLES = [
    ("HouseBungalow", house("HouseBungalow", CREAM, RED_ROOF, 1), FINE), ("HouseBungalowB", house("HouseBungalow", SIDE_BLUE, GREY_ROOF, 2), FINE),
    ("HouseRuin", house("HouseRuin", SIDE_GREEN, BROWN_ROOF, 3), FINE), ("HouseTall", house("HouseTall", RED_BRICK, GREY_ROOF, 4), FINE),
    ("HousePorch", house("HousePorch", SIDE_GREEN, RED_ROOF, 5), FINE), ("HousePorchB", house("HousePorch", CREAM, BROWN_ROOF, 2), FINE),
    ("RowHouse", house("RowHouse", RED_BRICK, RED_ROOF, 1), FINE), ("RowHouseB", house("RowHouse", SAND_BRICK, GREY_ROOF, 6), FINE),
    ("Supermarket", flat_building("Supermarket", concrete, 2), FINE), ("GasShop", flat_building("GasShop", SAND_BRICK, 5), FINE),
    ("GasCanopy", gas_canopy, FINE), ("WaterTower", water_tower, 1), ("Billboard", billboard, FINE), ("BusStop", bus_stop, FINE),
    ("ScrapPile", scrap_pile, SMALL), ("ScrapPileEmpty", scrap_pile_empty, SMALL), ("ScrapCrate", crate(False), SMALL), ("ScrapCrateEmpty", crate(True), SMALL),
    ("ScrapSafe", safe(False), SMALL), ("ScrapSafeEmpty", safe(True), SMALL),
    ("CarBlue", car(*BLUE_CAR, "car", False), SMALL), ("CarBlueEmpty", car(*BLUE_CAR, "car", True), SMALL),
    ("CarVan", car(*RED_CAR, "van", False), SMALL), ("CarVanEmpty", car(*RED_CAR, "van", True), SMALL),
    ("CarBurnt", car(*BURNT_CAR, "burnt", False), SMALL), ("CarBurntEmpty", car(*BURNT_CAR, "burnt", True), SMALL),
    ("TreeBig", tree(17, 6.5), FINE), ("TreeDry", tree(13, 5, True), FINE), ("TreeDead", tree_dead, FINE), ("Bush", bush, FINE), ("TallGrass", tall_grass, SMALL), ("HedgeWild", hedge, FINE),
    ("FenceWood", fence(OU_WOOD, OU_WOOD_DARK, False), SMALL), ("FenceWhite", fence(OU_WHITE, OU_WHITE_DIRTY, True), SMALL),
    ("LampPost", lamp_post(False), SMALL), ("LampPostBroken", lamp_post(True), SMALL), ("Dumpster", dumpster, SMALL), ("TrashBin", trash_bin, SMALL),
    ("Mailbox", mailbox, SMALL), ("Trolley", trolley, SMALL), ("RoadBlock", road_block, FINE), ("Swing", swing, FINE), ("Caravan", caravan, FINE),
    ("RescueBoat", rescue_boat, FINE), ("FlarePost", flare_post, SMALL), ("Bollard", bollard, SMALL),
]
