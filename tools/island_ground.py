# The shape of the lobby island's ground: a round, ragged coast with a sloping beach, and low bumps in
# the grass where nothing stands. Plain Python (no Blender): tools/generate_lobby.py builds the ground
# blocks from it. Roblox coordinates: +x east, +z north, the grass is at y 0, the sea surface at y -3.
import math

CELL = 2  # studs: the ground is built from columns of this width
STEP = 0.5  # studs: heights are rounded to this, so the ground has small terraces
REACH = 140  # studs from the middle: everything outside is sea
SEA = -3.0
BEACH_TOP, BEACH_BOTTOM = -0.5, -4.0


def grass_edge(a):
    """Distance from the middle to the edge of the grass, for compass angle a (radians, 0 = +z)."""
    c, s = abs(math.cos(a)), abs(math.sin(a))
    square = 97 / (c ** 5 + s ** 5) ** .2  # a square with round corners
    return square + 4 * math.sin(3 * a + .7) + 3 * math.sin(7 * a + 2.1) + 1.5 * math.sin(13 * a + .3)


def beach_width(a):
    return 17 + 5 * math.sin(4 * a + 1.3) + 3 * math.sin(9 * a + .4)


def seg(px, pz, x0, z0, x1, z1):
    dx, dz = x1 - x0, z1 - z0
    t = max(0, min(1, ((px - x0) * dx + (pz - z0) * dz) / (dx * dx + dz * dz)))
    return math.hypot(px - x0 - t * dx, pz - z0 - t * dz)


# Where the grass stays flat (things stand there): the square and the buildings around it, the hill and
# the cliff (their own blocks), the lanes, the spawn and the harbour, and a few loose blocks
FLAT_ROUND = [(0, 0, 66), (60, 60, 34), (30, -80, 6), (-80, 0, 7)]
FLAT_LANES = [(0, -40, 0, -100, 9), (27, 27, 60, 30, 7), (27, -27, 75, -44, 8)]
FLAT_RECTS = [(50, -95, 100, -36)]  # cliff (x0, z0, x1, z1)
HARBOUR = (-52, -116, 22, -86)  # the beach stays at y -1 here (boathouse, pier)


def flatness(x, z):
    """0 where the ground must be flat, up to 1 where it may have bumps."""
    d = min([math.hypot(x - cx, z - cz) - r for cx, cz, r in FLAT_ROUND] +
            [seg(x, z, x0, z0, x1, z1) - w for x0, z0, x1, z1, w in FLAT_LANES])
    for x0, z0, x1, z1 in FLAT_RECTS + [HARBOUR]:
        d = min(d, max(x0 - x, x - x1, z0 - z, z - z1))
    return max(0.0, min(1.0, d / 10))


def bumps(x, z):
    n = (math.sin(x * .071 + 1.3) * math.sin(z * .063 + 2.2) + .6 * math.sin(x * .13 - z * .11 + .5)
         + .4 * math.sin(x * .029 + z * .041 + 4.1))
    return max(0.0, n * 1.4 - .35)


def snap(h):
    return round(h / STEP) * STEP


def ground(x, z):
    """('grass' | 'sand' | None, height of the top) for the column at (x, z)."""
    a = math.atan2(x, z)
    d = math.hypot(x, z)
    edge = grass_edge(a)
    x0, z0, x1, z1 = HARBOUR
    if x0 <= x <= x1 and z0 <= z <= z1 and (d > edge - 4 or z < -92):
        return "sand", -1.0 if z > -108 else snap(-1 - (-108 - z) / 8 * 2.5)
    if d < edge:
        fade = max(0.0, min(1.0, (edge - d) / 8))  # flat near the beach
        return "grass", snap(min(2.0, bumps(x, z) * flatness(x, z) * fade))
    t = (d - edge) / beach_width(a)
    if t < 1:
        bar = .7 if .45 < t < .7 and math.sin(a * 5 + 1) > .6 else 0  # a sandbar here and there
        return "sand", snap(BEACH_TOP + (BEACH_BOTTOM - BEACH_TOP) * t ** 1.3 + bar)
    return None, None


def cells():
    """All columns: (x, z, kind, top), x and z the middle of the column."""
    n = int(REACH / CELL)
    for i in range(-n, n):
        for j in range(-n, n):
            x, z = (i + .5) * CELL, (j + .5) * CELL
            kind, top = ground(x, z)
            if kind:
                yield i, j, kind, top


def rectangles():
    """The columns merged into as few blocks as possible: (kind, top, i0, j0, i1, j1) in cells."""
    grid = {(i, j): (kind, top) for i, j, kind, top in cells()}
    done = set()
    for (i, j) in sorted(grid):
        if (i, j) in done:
            continue
        key = grid[(i, j)]
        w = 1
        while (i + w, j) in grid and grid[(i + w, j)] == key and (i + w, j) not in done:
            w += 1
        h = 1
        while all((i + a, j + h) in grid and grid[(i + a, j + h)] == key and (i + a, j + h) not in done for a in range(w)):
            h += 1
        for a in range(w):
            for b in range(h):
                done.add((i + a, j + b))
        yield key[0], key[1], i, j, i + w - 1, j + h - 1
