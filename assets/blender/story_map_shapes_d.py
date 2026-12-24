# Story maps, set StoryMapD: what almost every stage shares: the boat, lanterns, piers, palm trees and
# the cupboards, chests, drawers, crates and barrels you search. They are laid by the CFrameValues that
# dress() in tools/generate_story_maps.py puts in a block model (see StoryMapModelsController). Sizes
# follow those blocks. A part named Lid or Door turns along with the block of that name.
# Own palette voxel_kit.STORY_COLORS["StoryMapD"]. Frame: x = right, y = up, z = towards the front (studs).
import math

import voxel_kit as kit
from defense_shapes_a import FINE, parts
from island_shapes_a import wave
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)


def mix(light, mid, dark, hi=1.3, lo=-1.5):
    return lambda i, j, k: light if wave(i, j, k) > hi else (dark if wave(i + 5, j, k) < lo else mid)


def boards(width, light, mid, dark, axis=0, seam=None):
    """Boards of `width` voxels side by side along `axis`, a dark seam between them."""
    def fn(i, j, k):
        v = (i, j, k)[axis]
        if v % width == 0:
            return dark if seam is None else seam
        n = wave(v // width * 3, (j if axis == 0 else i) // 7, 0)
        return light if n > 1 else (dark if n < -2 else mid)
    return fn


WOOD = mix(MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK)
GREY = mix(MS_GREY_LIGHT, MS_GREY, MS_GREY_DARK)
IRON = mix(MS_RUST, MS_IRON, MS_IRON_DARK, 1.6)


# --- Things you search -------------------------------------------------------------------------------
def cupboard(light, mid, dark, trim):
    def build():
        g, body, door = Grid(SMALL), {}, {}
        side, front = boards(4, light, mid, dark, 1), boards(3, light, mid, dark, 0)
        g.box(body, -1.5, 1.5, .25, 4.75, -.75, -.5, MS_INSIDE)
        for s in (-1, 1):
            x = -1.5 if s < 0 else 1.25
            g.box(body, x, x + .25, .25, 4.75, -.75, .75, side)
            for z in (-.75, .5): g.box(body, x, x + .25, 0, .25, z, z + .25, trim)
        for y in (.25, 1.75, 3.25): g.box(body, -1.25, 1.25, y, y + .25, -.5, .5, MS_WOOD_DARK)
        g.box(body, -1.5, 1.5, 4.5, 4.75, -.75, .75, mid)
        g.box(body, -1.75, 1.75, 4.75, 5, -.75, 1.0, trim)          # cornice
        g.box(body, -1.25, 1.25, 5, 5.25, -.75, .25, lambda i, j, k: MS_MOSS if wave(i, j, 0) > .6 else trim)
        # what is left on the shelves
        g.box(body, -1, -.75, 2, 2.75, -.25, 0, MS_BOTTLE); g.box(body, -.25, 0, 2, 2.5, 0, .25, MS_BOTTLE); g.box(body, .5, 1, 2, 2.25, -.25, .25, MS_CREAM)
        g.box(body, -1, -.25, 3.5, 4, -.5, -.25, MS_RED); g.box(body, -.25, .25, 3.5, 4.25, -.5, -.25, MS_BLUE); g.box(body, .75, 1, 3.5, 3.75, 0, .25, MS_BRASS)
        g.box(body, -.75, .75, .5, 1, -.5, .25, MS_CLOTH); g.box(body, -.75, 0, 1, 1.25, -.5, .25, MS_CREAM)
        g.box(door, -1.25, 1.25, .5, 4.5, .75, 1, front)
        for y in (.5, 2.25, 4.25): g.box(door, -1.25, 1.25, y, y + .25, .75, 1, trim)
        for x in (-1.25, 1.0): g.box(door, x, x + .25, .5, 4.5, .75, 1, trim)
        g.box(door, -1, -.75, 2.5, 3, 1, 1.25, MS_BRASS)
        for y in (1, 3.75): g.box(door, .75, 1.25, y, y + .25, 1, 1.25, MS_IRON)
        g.box(door, -.25, .5, 1.25, 1.5, 1, 1.25, MS_GREY)          # a board nailed over a crack
        return parts(Body=body, Door=door)
    return build


def chest():
    g, body, lid = Grid(SMALL), {}, {}
    front, side = boards(3, MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK, 2), boards(3, MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK, 2)
    g.box(body, -1.5, 1.5, 0, 1.5, -1, 1, front)
    for (i, j, k) in list(body):                                       # hollow
        if -5 <= i < 5 and -3 <= j < 3 and k >= 1: del body[(i, j, k)]
    g.box(body, -1.25, 1.25, .25, .75, -.75, .75, lambda i, j, k: MS_CLOTH if wave(i, j, 0) > 0 else MS_CLOTH_DARK)
    g.box(body, .25, .75, .75, 1, -.25, .25, MS_BRASS); g.box(body, -1, -.25, .75, 1, 0, .5, MS_CREAM)
    for s in (-1, 1):
        x = -1.75 if s < 0 else 1.5
        g.box(body, x, x + .25, .75, 1, -.5, .5, MS_ROPE)              # rope handles
        for z in (-1, .75): g.box(body, s * 1.5 - (.25 if s > 0 else 0), s * 1.5 + (0 if s > 0 else .25), 0, 1.5, z, z + .25, MS_IRON)
    g.box(body, -.25, .25, .75, 1.5, 1, 1.25, MS_BRASS)
    g.box(lid, -1.5, 1.5, 1.5, 2, -1, 1, boards(3, MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK, 1)); g.box(lid, -1.5, 1.5, 2, 2.25, -.75, .75, boards(3, MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK, 1))
    for (i, j, k) in list(lid):
        if -5 <= i < 5 and -3 <= j < 3 and k < 7: del lid[(i, j, k)]
    for x in (-1.25, 0, 1):
        q = x if x else -.125
        g.box(lid, q, q + .25, 1.5, 2, .75, 1.25, MS_IRON); g.box(lid, q, q + .25, 2, 2.5, -.75, .75, IRON); g.box(lid, q, q + .25, 2, 2.25, -1, 1, MS_IRON)
    g.box(lid, -.25, .25, 1.5, 1.75, 1, 1.25, MS_BRASS)
    return parts(Body=body, Lid=lid)


def drawer():
    g, body, door = Grid(SMALL), {}, {}
    g.box(body, -1.5, 1.5, .25, 2.5, -.75, .75, boards(3, MS_TEAL_LIGHT, MS_TEAL, MS_TEAL_DARK, 2))
    for (i, j, k) in list(body):
        if -5 <= i < 5 and j < 2 and k in (2, 3, 4, 6, 7, 8): del body[(i, j, k)]
    for (i, j, k) in list(body):                                       # open at the front: the back wall inside is dark
        if j == 2 and -5 <= i < 5 and 2 <= k <= 8: body[(i, j, k)] = MS_INSIDE
    for x in (-1.5, 1.25):
        for z in (-.75, .5): g.box(body, x, x + .25, 0, .25, z, z + .25, MS_WOOD_DARK)
    g.box(body, -1.75, 1.75, 2.5, 2.75, -.75, 1, boards(4, MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK, 1, MS_WOOD))
    g.box(body, -1.25, -.75, 2.75, 3, -.5, 0, MS_CREAM); g.box(body, -1, -.75, 3, 3.5, -.25, 0, MS_CREAM); g.box(body, .5, 1.25, 2.75, 3, -.5, .25, MS_RED)
    g.box(body, -1, 0, .5, .75, -.25, .5, MS_CLOTH); g.box(body, .25, 1, 1.5, 1.75, -.25, .5, MS_CREAM)
    g.box(door, -1.25, 1.25, .5, 2.25, .75, 1, mix(MS_TEAL_LIGHT, MS_TEAL, MS_TEAL_DARK))
    g.box(door, -1.25, 1.25, 1.25, 1.5, .75, 1, MS_TEAL_DARK)          # the seam between two drawers
    for y in (.75, 1.75):
        for x in (-.75, .5): g.box(door, x, x + .25, y, y + .25, 1, 1.25, MS_BRASS)
    return parts(Body=body, Door=door)


def crate():
    g, body, lid = Grid(SMALL), {}, {}
    g.box(body, -1.25, 1.25, 0, 2, -1.25, 1.25, boards(3, MS_CRATE_LIGHT, MS_CRATE, MS_CRATE_DARK, 2))
    for (i, j, k) in list(body):
        if -4 <= i < 4 and -4 <= j < 4 and k >= 2: del body[(i, j, k)]
    g.box(body, -1, 1, .5, 1.25, -1, 1, mix(MS_STRAW_LIGHT, MS_STRAW, MS_STRAW_DARK, .8, -.8))
    g.box(body, 0, .5, 1.25, 1.75, -.5, 0, MS_BOTTLE)
    for x in (-1.25, 1):
        for z in (-1.25, 1): g.box(body, x, x + .25, 0, 2, z, z + .25, MS_CRATE_DARK)
    for n in range(8):                                                # a cross board on the sides
        for z in (-1.5, 1.25): g.box(body, -1 + n * .25, -.75 + n * .25, n * .25, n * .25 + .25, z, z + .25, MS_CRATE_LIGHT)
        for x in (-1.5, 1.25): g.box(body, x, x + .25, n * .25, n * .25 + .25, -1 + n * .25, -.75 + n * .25, MS_CRATE_LIGHT)
    g.box(lid, -1.25, 1.25, 2, 2.25, -1.25, 1.25, boards(3, MS_CRATE_LIGHT, MS_CRATE, MS_CRATE_DARK))
    for z in (-1, .75): g.box(lid, -1.25, 1.25, 2.25, 2.5, z, z + .25, MS_CRATE_DARK)
    return parts(Body=body, Lid=lid)


def barrel():
    g, body, lid = Grid(SMALL), {}, {}
    def ring(vox, y, r, fn, inner=-1.0):
        for i in range(-6, 6):
            for j in range(-6, 6):
                q = math.hypot(i + .5, j + .5) * .25
                if inner < q <= r: g.box(vox, i * .25, i * .25 + .25, y, y + .25, j * .25, j * .25 + .25, fn)
    staves = lambda i, j, k: MS_WOOD_DARK if int(math.degrees(math.atan2(j + .5, i + .5)) // 15) % 2 else (MS_WOOD_LIGHT if wave(i, j, 0) > 1 else MS_WOOD)
    for n in range(12):
        r = 1.05 + .22 * math.sin(math.pi * (n + .5) / 12)
        hoop = n in (1, 4, 7, 10)
        ring(body, n * .25, r + (.08 if hoop else 0), IRON if hoop else staves, r - .3 if n > 7 else -1)
    ring(body, 2.0, .9, MS_WATER)
    ring(lid, 3, 1.1, boards(2, MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK))
    g.box(lid, -.75, .75, 3.25, 3.5, -.25, .25, MS_WOOD_DARK)
    return parts(Body=body, Lid=lid)


# --- Lantern: a crooked post with a cage; the glowing cube inside stays a block (the theme colours it) --
def lantern():
    g, vox = Grid(SMALL), {}
    g.box(vox, -.75, .75, 0, .5, -.75, .75, mix(MS_STONE_LIGHT, MS_STONE, MS_STONE_DARK)); g.box(vox, -.5, .5, .5, .75, -.5, .5, MS_STONE_DARK)
    g.box(vox, -.25, .25, .75, 5.5, -.25, .25, lambda i, j, k: MS_MOSS if k < 10 and wave(i * 3, j * 3, k) > 1.2 else (MS_WOOD_DARK if wave(i, j, k // 2) < -.8 else MS_WOOD))
    for y in (2, 4.5): g.box(vox, -.5, .5, y, y + .25, -.5, .5, MS_IRON)
    for n in range(3):                                                # struts under the cage
        for s in (-1, 1):
            g.box(vox, s * (.375 + n * .25) - .125, s * (.375 + n * .25) + .125, 4.75 + n * .25, 5 + n * .25, -.25, .25, MS_IRON)
    g.box(vox, -1, 1, 5.5, 5.75, -1, 1, MS_IRON)
    for x in (-1, .75):
        for z in (-1, .75): g.box(vox, x, x + .25, 5.75, 7.5, z, z + .25, MS_IRON_DARK)
    for n in range(4): g.box(vox, -1.25 + n * .25, 1.25 - n * .25, 7.5 + n * .25, 7.75 + n * .25, -1.25 + n * .25, 1.25 - n * .25, MS_IRON if n % 2 else MS_RUST)
    g.box(vox, -.25, .25, 8.5, 8.75, -.25, .25, MS_IRON_DARK)
    return parts(Body=vox)


# --- The pier: pieces of 4 studs; the deck lies on y 0..1, piles go down 5 studs -------------------------
def pier(piles, broken):
    def build():
        g, vox = Grid(FINE), {}
        for n in range(4):
            z = -2 + n
            color = (MS_GREY_LIGHT, MS_GREY, MS_WOOD_PALE, MS_GREY)[(n + broken * 2) % 4]
            left, right = -4 + (.5 if (n + broken) % 3 == 0 else 0), 4 - (.5 if (n + broken) % 4 == 1 else 0)
            g.box(vox, left, right, .5, 1, z, z + 1, lambda i, j, k, c=color: MS_GREY_DARK if j % 2 == 0 and i % 5 == 0 else (MS_MOSS if wave(i, j, 0) > 2.1 else c))
            if broken and n == 1: 
                for x in range(1, 3): vox.pop((int(x / .5), int(-z / .5) - 1, 1), None)
            if n < 3: g.box(vox, left, right, .5, 1, z + .5, z + 1, lambda i, j, k: MS_GREY_DARK)   # the gap between two planks
        for x in (-3, 2.5): g.box(vox, x, x + .5, 0, .5, -2, 2, MS_WOOD_DARK)
        if piles:
            for s in (-1, 1):
                x = -4 if s < 0 else 3
                g.box(vox, x, x + 1, -5, 2, -.5, .5, lambda i, j, k: MS_ALGAE if k < -3 and wave(i, j, k) > -.5 else (MS_BARNACLE if k < 0 and wave(i * 3, j, k) > 1.6 else GREY(i, j, k)))
                g.box(vox, x, x + 1, 2, 2.5, -.5, .5, MS_WOOD_DARK)
                g.box(vox, x - (.5 if s < 0 else 0), x + 1 + (.5 if s > 0 else 0), 1, 1.5, -.5, .5, MS_ROPE)
        low = min(k for _, _, k in vox)
        return parts(Body={(i, j, k - low): c for (i, j, k), c in vox.items()})
    return build


# --- Palm trees: the trunk bends towards the back (PALMS in the generator puts the blocks along it) -----
def bend(t, lean):
    return lean * t ** 1.7


def palm(height, lean, fronds, seed):
    def build():
        g, vox = Grid(FINE), {}
        k = 0
        while k * .5 < height:
            t = k * .5 / height
            z, r = -bend(t, lean), .75 - .25 * t + (.25 if k < 2 else 0)
            z = round(z * 2) / 2
            g.box(vox, -r, r, k * .5, k * .5 + .5, z - r, z + r, MS_BARK_DARK if k % 3 == 0 else (MS_BARK_LIGHT if k % 3 == 1 else MS_BARK))
            k += 1
        cz = round(-lean * 2) / 2
        leaf = mix(MS_LEAF_LIGHT, MS_LEAF, MS_LEAF_DARK, .9, -1)
        g.box(vox, -1, 1, height - .5, height + .5, cz - 1, cz + 1, MS_LEAF_DARK)
        for n in range(fronds):
            a = math.radians(n * 360 / fronds + seed * 17)
            length, dead = 5.5 + (n * 7 + seed) % 3 * .5, n == seed % fronds
            step = 0
            while step * .4 < length:
                d = step * .4; t = d / length
                y = height + .5 + 1.4 * math.sin(t * 2.2) - (3.6 if not dead else 5) * t * t
                w = (.5 if t < .15 else 1.25 * (1 - abs(t - .45)) if t < .92 else .4)
                x, z = math.sin(a) * d, cz + math.cos(a) * d
                m = 0
                while m <= w + .01:                                    # leaflets left and right of the rib, hanging a little
                    for s in (-1, 1):
                        px, pz = x + math.cos(a) * m * s, z - math.sin(a) * m * s
                        if m > .3 and step % 3 == 0 and t > .2: continue
                        i, j, kk = math.floor(px / .5), math.floor(-pz / .5), round((y - m * .35) / .5)
                        vox[(i, j, kk)] = (MS_STRAW if dead else MS_LEAF_LIGHT) if m == 0 else (MS_STRAW_DARK if dead else leaf(i, j, kk))
                    m += .4
                step += 1
        for (x, z) in ((.5, .5), (-1, .5), (0, -1)): g.box(vox, x, x + .5, height - 1, height - .5, cz + z, cz + z + .5, MS_COCONUT)
        return parts(Body=vox)
    return build


# --- Your own boat: a small fishing boat, kept in good shape; the lantern in the mast stays a block -------
def story_boat():
    g, vox = Grid(FINE), {}
    planks = boards(3, MS_HULL_LIGHT, MS_HULL, MS_HULL_DARK, 2, MS_HULL_DARK)
    def half(z):                                                    # half width of the hull at z (bow = +z)
        if z > 2: return 3 * math.sqrt(max(0, 1 - ((z - 2) / 5.6) ** 2))
        return 3 - (.5 if z < -6 else 0)
    for n in range(-14, 15):
        z = n / 2; w = max(.5, round(half(z + .25) * 2) / 2)
        for k in range(6):
            y = k / 2; ww = max(.5, w - (1 if k == 0 else .5 if k == 1 else 0))
            if n >= 14 and k < 3: continue
            fn = MS_RED if k < 2 else (MS_CREAM if k == 4 else MS_WOOD_DARK if k == 5 else planks)
            if k < 4: g.box(vox, -ww, ww, y, y + .5, z, z + .5, fn)
            else:
                for s in (-1, 1): g.box(vox, s * ww - (.5 if s > 0 else 0), s * ww + (0 if s > 0 else .5), y, y + .5, z, z + .5, fn)
    for (i, j, k) in list(vox):                                       # the deck
        if k == 3 and (i, j, k + 1) not in vox: vox[(i, j, k)] = MS_WOOD_LIGHT if i % 3 else MS_WOOD
    for x in range(-5, 5): g.box(vox, x / 2, x / 2 + .5, 2, 3, -7, -6.5, MS_CREAM if x % 4 else MS_WOOD_DARK)   # the stern
    g.box(vox, -2.5, 2.5, 2, 2.5, -.75, .75, MS_WOOD); g.box(vox, -2.5, 2.5, 2.5, 3, -.5, .5, MS_WOOD_LIGHT)
    g.box(vox, -.5, .5, 2, 9.5, 3.5, 4.5, lambda i, j, k: MS_WOOD_DARK if k % 5 == 0 else MS_WOOD)     # mast
    g.box(vox, -.5, .5, 4, 4.5, -4, 3.5, MS_WOOD_DARK)                  # boom with the furled sail
    g.box(vox, -.5, .5, 4.5, 5.5, -3.5, 3.5, lambda i, j, k: MS_ROPE if j % 4 == 0 else (MS_SAIL if k % 2 else MS_CREAM))
    for z in (-2.5, .5): g.box(vox, -1, 1, 4.5, 5, z, z + 1.5, MS_SAIL)
    for x in (-1, .5):                                                 # the cage round the lantern
        for z in (3, 4.5): g.box(vox, x, x + .5, 9.5, 11, z, z + .5, MS_IRON)
    g.box(vox, -1, 1, 9, 9.5, 3, 5, MS_IRON); g.box(vox, -1, 1, 11, 11.5, 3, 5, MS_RED); g.box(vox, -.5, .5, 11.5, 12, 3.5, 4.5, MS_RED)
    for n in range(13):                                                # stays from the mast to the bow and the stern
        g.box(vox, 0, .5, 9 - n * .5, 9.5 - n * .5, 4.5 + n * .2, 5 + n * .2, MS_ROPE)
        g.box(vox, 0, .5, 9 - n * .5, 9.5 - n * .5, 3 - n * .78, 3.5 - n * .78, MS_ROPE)
    for s in (-1, 1):                                                  # life buoys on the sides
        for a in range(8):
            y, z = 1.75 + math.sin(a * math.pi / 4) * .9, -3 + math.cos(a * math.pi / 4) * .9
            x = 3 if s > 0 else -3.5
            g.box(vox, x, x + .5, y - .25, y + .25, z - .25, z + .25, MS_RED if a % 2 else MS_CREAM)
    g.box(vox, 1, 2.5, 2, 3, -5.5, -4, boards(3, MS_CRATE_LIGHT, MS_CRATE, MS_CRATE_DARK, 2)); g.box(vox, -2.5, -1, 2, 2.5, -5.5, -3.5, MS_NET); g.box(vox, -2, -1.5, 2.5, 3, -5, -4, MS_NET)
    g.box(vox, 0, .5, 0, 3.5, -7.5, -7, MS_WOOD_DARK)                   # the rudder
    return parts(Body=vox)


ROLES = [
    ("Cupboard", cupboard(MS_WOOD_LIGHT, MS_WOOD, MS_WOOD_DARK, MS_WOOD_DARK), SMALL), ("CupboardBlue", cupboard(MS_BLUE_LIGHT, MS_BLUE, MS_BLUE_DARK, MS_GREY), SMALL),
    ("Chest", chest, SMALL), ("Drawer", drawer, SMALL), ("Crate", crate, SMALL), ("Barrel", barrel, SMALL),
    ("StoryLantern", lantern, SMALL), ("PierPiles", pier(True, 0), FINE), ("PierDeck", pier(False, 1), FINE),
    ("PalmTall", palm(13, 3.5, 8, 1), FINE), ("PalmBent", palm(11, 5.5, 7, 3), FINE), ("StoryBoat", story_boat, FINE),
]
