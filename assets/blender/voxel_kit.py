# Shared voxel tools for the enemy models (Last Lighthouse): one colour palette, voxel shapes and
# greedy meshing. Used by build_enemies.py. A "voxel dict" maps (i, j, k) -> colour index.
# Characters face -Y, feet on Z=0, their left side is +X. 1 Blender unit = 1 Roblox stud.
import math
import random

import bpy

PALETTE = [
    ("WATER_LIGHT", "#2FC6C2"), ("WATER_MID", "#1C93A6"), ("WATER_DARK", "#155E8E"), ("WATER_DEEP", "#0F305E"),
    ("FOAM", "#E6F7F4"), ("NAVY", "#273F73"), ("STRIPE", "#C5D0D4"), ("LEATHER", "#5C3B21"),
    ("WEED", "#2E7D3B"), ("BARNACLE", "#8F9893"), ("EYE", "#FFE23D"), ("DRIP", "#7BE6F2"),
    ("ICE_LIGHT", "#A5E3F0"), ("ICE_MID", "#6FBEDC"), ("ICE_DARK", "#3E86B5"), ("RED", "#C8433F"),
    ("SLIME_LIGHT", "#B4E04A"), ("SLIME_MID", "#7DBB35"), ("SLIME_DARK", "#45802B"), ("SLIME_DEEP", "#264F26"),
    ("RAY_LIGHT", "#8A7BD8"), ("RAY_MID", "#5A4FB0"), ("RAY_DARK", "#352F7A"), ("BELLY", "#D9D3F2"),
    ("CRAB_LIGHT", "#E0703A"), ("CRAB_MID", "#B54A2C"), ("CRAB_DARK", "#74291F"), ("IRON", "#4A5058"),
    ("IRON_DARK", "#2B2F36"), ("RUST", "#9A5430"), ("WOOD_LIGHT", "#A9793F"), ("WOOD_MID", "#7C5428"),
    ("WOOD_DARK", "#4E3319"), ("GREEN_GLOW", "#6EE678"), ("ORANGE_GLOW", "#FF8C28"), ("WEED_LIGHT", "#57A84A"),
    ("WEED_DARK", "#1B5230"), ("BONE", "#E9DFC0"), ("ROPE", "#C9A866"), ("MOUTH", "#151A2A"),
    ("PINK", "#D98BA8"), ("BRASS", "#D8A93A"),
    # block 3a: Neon, Volcano, Moon (only add colours at the end: imported meshes point at these cells)
    ("STEEL_LIGHT", "#9AA6B8"), ("STEEL_MID", "#66728A"), ("STEEL_DARK", "#3A4258"), ("STEEL_DEEP", "#20263A"),
    ("NEON_CYAN", "#27F0FF"), ("NEON_PINK", "#FF2BD6"), ("NEON_SHIRT", "#7A2FB0"),
    ("ZOMBIE_LIGHT", "#8FB573"), ("ZOMBIE_MID", "#648A55"), ("ZOMBIE_DARK", "#3E5B3C"),
    ("ROCK_LIGHT", "#6A5552"), ("ROCK_MID", "#453536"), ("ROCK_DARK", "#271C1F"), ("LAVA_GLOW", "#FF6A1E"),
    ("EMBER", "#C23A1C"), ("EMBER_CLOTH", "#5A2420"), ("ORANGE", "#F07A2A"),
    ("SUIT_LIGHT", "#E8ECF2"), ("SUIT_MID", "#B8C0CE"), ("SUIT_DARK", "#7C8698"),
    ("MOON_LIGHT", "#C9C6D6"), ("MOON_MID", "#9793AB"), ("MOON_DARK", "#625E78"),
    ("ALIEN_LIGHT", "#9BE36B"), ("ALIEN_MID", "#5BAA48"), ("ALIEN_DARK", "#2F6B3A"), ("ALIEN_GLOW", "#78FF78"),
    ("VISOR", "#E0982A"), ("VISOR_LIGHT", "#FFD77A"),
    ("POLICE", "#2456C8"), ("OBSIDIAN_LIGHT", "#5A4A78"), ("OBSIDIAN_MID", "#33284A"), ("OBSIDIAN_DARK", "#191226"),
    ("XENO_LIGHT", "#C79BE8"), ("XENO_MID", "#8656B4"), ("XENO_DARK", "#4C2C72"),
]
GLOWING = {"NEON_CYAN", "NEON_PINK", "LAVA_GLOW", "ALIEN_GLOW"}
COLORS = {name: i for i, (name, _) in enumerate(PALETTE)}
GRID = 16  # palette cells per row
CELL = 16  # pixels per cell: big cells keep the colours apart after Roblox compresses the texture

rng = random.Random(11)


def reseed(seed):
    rng.seed(seed)


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


# --- Colour functions (i, j, k) -> colour ------------------------------------------------------
def solid(c):
    return lambda i, j, k: c


def ramp(levels, jitter=0.18):
    """levels: [(top_k, colour), ...] from low to high; the borders are ragged."""
    def fn(i, j, k):
        kk = k + (rng.choice((-1, 1)) if rng.random() < jitter else 0)
        for top, c in levels:
            if kk < top:
                return c
        return levels[-1][1]
    return fn


def planks(width, colors, axis=0):
    """Planks with dark seams along `axis` (0 = x, 1 = y, 2 = z)."""
    def fn(i, j, k):
        v = (i, j, k)[axis]
        if v % width == 0:
            return COLORS["WOOD_DARK"]
        return colors[(v // width) % len(colors)]
    return fn


# --- Shapes ------------------------------------------------------------------------------------
def box(vox, i0, i1, j0, j1, k0, k1, fn):
    if not callable(fn):
        fn = solid(fn)
    for k in range(k0, k1 + 1):
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                vox[(i, j, k)] = fn(i, j, k)


def ellipsoid(vox, center, radii, fn, keep=None):
    cx, cy, cz = center
    rx, ry, rz = radii
    for k in range(math.floor(cz - rz), math.ceil(cz + rz)):
        for j in range(math.floor(cy - ry), math.ceil(cy + ry)):
            for i in range(math.floor(cx - rx), math.ceil(cx + rx)):
                d = ((i + .5 - cx) / rx) ** 2 + ((j + .5 - cy) / ry) ** 2 + ((k + .5 - cz) / rz) ** 2
                if d <= 1 and (keep is None or keep(i, j, k)):
                    vox[(i, j, k)] = fn(i, j, k)


def limb(vox, i0, i1, j0, j1, top, length, fn, slope=0.0, side=0.0):
    """A limb going down from `top`; every step it shifts `slope` forwards (-Y) and `side` in X."""
    for n in range(length):
        dj, di = -int(round(n * slope)), int(round(n * side))
        box(vox, i0 + di, i1 + di, j0 + dj, j1 + dj, top - n, top - n, fn)
    return -int(round((length - 1) * slope)), int(round((length - 1) * side))


def hang(vox, i, j, k, length, c):
    for n in range(length):
        vox[(i, j, k - n)] = c


def paint(vox, points, c):
    """Recolours voxels that exist."""
    for p in points:
        if p in vox:
            vox[p] = c


def speckle(vox, c, chance, test=lambda i, j, k: True):
    for p in list(vox):
        if test(*p) and rng.random() < chance:
            vox[p] = c


def mirror(vox):
    """The same shape on the other side of the body."""
    return {(-i - 1, j, k): c for (i, j, k), c in vox.items()}


def front_of(vox):
    """(i, k) -> the front-most j."""
    front = {}
    for (i, j, k) in vox:
        front[(i, k)] = min(j, front.get((i, k), 999))
    return front


def cracks(vox, c, count, length, test=lambda i, j, k: True):
    """Thin random cracks over the surface."""
    around = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    surface = sorted(p for p in vox if test(*p) and any(tuple(p[n] + d[n] for n in range(3)) not in vox for d in around))
    inside = set(surface)
    for _ in range(count):
        if not surface:
            return
        p = rng.choice(surface)
        direction = rng.choice(around)
        for _ in range(length):
            vox[p] = c
            if rng.random() < .45:
                direction = rng.choice(around)
            q = tuple(p[n] + direction[n] for n in range(3))
            if q not in inside:
                options = [tuple(p[n] + d[n] for n in range(3)) for d in around]
                options = [o for o in options if o in inside and vox[o] != c]
                if not options:
                    break
                q = rng.choice(options)
            p = q


# --- Greedy meshing: merges same-coloured faces ---------------------------------------------------
DIRS = [(0, -1), (0, 1), (1, -1), (1, 1), (2, -1), (2, 1)]
CYCLIC = {(0, 1, 2), (1, 2, 0), (2, 0, 1)}


def greedy(vox):
    quads = []
    for d, s in DIRS:
        u, v = [x for x in range(3) if x != d]
        slices = {}
        for p, c in vox.items():
            n = list(p)
            n[d] += s
            if tuple(n) not in vox:
                slices.setdefault(p[d] + (1 if s > 0 else 0), {})[(p[u], p[v])] = c
        for w, mask in slices.items():
            done = set()
            for key in sorted(mask):
                if key in done:
                    continue
                c = mask[key]
                a0, b0 = key
                a1, b1 = a0, b0

                def free(a, b):
                    return mask.get((a, b)) == c and (a, b) not in done
                while free(a1 + 1, b0):
                    a1 += 1
                while all(free(a, b1 + 1) for a in range(a0, a1 + 1)):
                    b1 += 1
                done.update((a, b) for a in range(a0, a1 + 1) for b in range(b0, b1 + 1))
                corners = []
                for aa, bb in [(a0, b0), (a1 + 1, b0), (a1 + 1, b1 + 1), (a0, b1 + 1)]:
                    pt = [0, 0, 0]
                    pt[d], pt[u], pt[v] = w, aa, bb
                    corners.append(tuple(pt))
                if ((d, u, v) in CYCLIC) == (s < 0):
                    corners.reverse()
                quads.append((corners, c))
    return quads


def make_object(name, vox, joint, voxel, offset, mat, collection):
    """joint: pivot in voxels; offset: where the character's feet stand (studs)."""
    index, verts, faces, cols = {}, [], [], []
    for corners, c in greedy(vox):
        face = []
        for pt in corners:
            if pt not in index:
                index[pt] = len(verts)
                verts.append(tuple((pt[n] - joint[n]) * voxel for n in range(3)))
            face.append(index[pt])
        faces.append(face)
        cols.append(c)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="UVMap")
    for poly, c in zip(me.polygons, cols):
        x, y = c % GRID, c // GRID
        for li, (a, b) in zip(poly.loop_indices, [(.35, .35), (.65, .35), (.65, .65), (.35, .65)]):
            uv.data[li].uv = ((x + a) / GRID, (y + b) / GRID)
        poly.use_smooth = False
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = tuple(joint[n] * voxel + offset[n] for n in range(3))
    collection.objects.link(ob)
    return ob, len(faces) * 2


def save_palette(path, palette=PALETTE, name="Enemies_texture"):
    size = GRID * CELL
    rows = []
    for y in range(GRID):
        row = []
        for x in range(GRID):
            c = y * GRID + x
            row += [*(hex_rgb(palette[c][1]) if c < len(palette) else (0, 0, 0)), 1.0] * CELL
        rows.append(row)
    img = bpy.data.images.new(name, size, size, alpha=False)
    img.pixels = [v for row in rows for _ in range(CELL) for v in row]
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img
