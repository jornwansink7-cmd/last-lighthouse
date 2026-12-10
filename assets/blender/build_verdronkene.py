# Build script for the "Verdronkene" voxel enemy (Last Lighthouse).
# Run inside Blender:  exec(open(r"<repo>/assets/blender/build_verdronkene.py").read())
#
# Grid: 1 voxel = 0.125 Blender units (1 unit = 1 Roblox stud). Total height 44 voxels = 5.5 units.
# Character faces -Y, feet on Z=0. Character's left side is +X.
import bpy
import math
import os
import random

VOX = 0.125
ROOT = r"C:/Users/Gebruiker/Nieuwe map/last-lighthouse"
PALETTE_PATH = ROOT + "/assets/models/enemies/Verdronkene_palette.png"

# --- Palette (max 12 colours, one column per colour in a 16x16 PNG) ---------------------------
PALETTE = [
    "#2FC6C2",  # 0 water light (turquoise)
    "#1C93A6",  # 1 water mid
    "#155E8E",  # 2 water dark
    "#0F305E",  # 3 water deep
    "#E6F7F4",  # 4 foam
    "#273F73",  # 5 faded navy (shirt stripe / cap)
    "#C5D0D4",  # 6 faded white stripe
    "#5C3B21",  # 7 belt leather
    "#2E7D3B",  # 8 seaweed
    "#8F9893",  # 9 barnacle
    "#FFE23D",  # 10 eye glow
    "#7BE6F2",  # 11 drip
]
(WATER_LIGHT, WATER_MID, WATER_DARK, WATER_DEEP, FOAM, NAVY, STRIPE,
 BELT, WEED, BARNACLE, EYE, DRIP) = range(12)

rng = random.Random(7)


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def water(k):
    """Water colour by height: turquoise at the top, deep blue at the feet (dithered)."""
    kk = k + (rng.randint(-2, 2) if rng.random() < 0.35 else 0)
    if kk < 5:
        return WATER_DEEP
    if kk < 14:
        return WATER_DARK
    if kk < 26:
        return WATER_MID
    return WATER_LIGHT


def box(vox, i0, i1, j0, j1, k0, k1, color_fn):
    """Fill an inclusive voxel box."""
    for i in range(i0, i1 + 1):
        for j in range(j0, j1 + 1):
            for k in range(k0, k1 + 1):
                vox[(i, j, k)] = color_fn(i, j, k)


def stripe(k):
    return NAVY if (k // 2) % 2 == 0 else STRIPE


def hang(vox, start, length, color, sway=None):
    """Add a hanging strand of voxels below `start` (inclusive start)."""
    i, j, k = start
    for n in range(length):
        if sway and n in sway:
            i += sway[n]
        vox[(i, j, k - n)] = color


def lowest(vox, i, j):
    ks = [k for (a, b, k) in vox if a == i and b == j]
    return min(ks) if ks else None


def highest(vox, i, j):
    ks = [k for (a, b, k) in vox if a == i and b == j]
    return max(ks) if ks else None


# --- Body parts ------------------------------------------------------------------------------
def build_torso():
    t = {}
    box(t, -8, 7, -4, 3, 14, 29, lambda i, j, k: water(k))
    # Torn striped shirt: ragged bottom edge per column.
    for i in range(-8, 8):
        for j in range(-4, 4):
            tear = 17 + int(round(1.6 * math.sin(i * 1.3 + j * 0.9))) + rng.randint(0, 1)
            for k in range(tear, 30):
                t[(i, j, k)] = stripe(k)
    # Holes in the shirt showing water underneath.
    holes = [(3.5, -4, 22.5), (-5.5, -4, 25.5), (-2.5, 3, 23.5)]
    for (ci, cj, ck) in holes:
        for p in list(t):
            if (p[0] + 0.5 - ci) ** 2 + (p[1] + 0.5 - cj) ** 2 + (p[2] + 0.5 - ck) ** 2 < 2.6:
                t[p] = water(p[2])
    # Torn V-neck.
    for i in range(-3, 3):
        for k in range(26, 30):
            if abs(i + 0.5) < (k - 25):
                t[(i, -4, k)] = WATER_LIGHT
    # Broken belt with a gap and a dangling end in front.
    for (i, j, k) in list(t):
        if k in (14, 15) and not (2 <= i <= 4 and j == -4):
            t[(i, j, k)] = BELT
    for p in [(4, -5, 15), (4, -5, 14), (4, -5, 13), (4, -5, 12), (5, -5, 11), (5, -5, 10)]:
        t[p] = BELT
    # Foam on the exposed shoulder edges.
    for j in range(-4, 4):
        for i in (-8, 7):
            if rng.random() < 0.6:
                t[(i, j, 29)] = FOAM
    return t


EYE_COLS = (-5, -4, -3, 2, 3, 4)  # two eyes, 3x2 voxels each


def build_head():
    h = {}
    box(h, -7, 6, -7, 4, 30, 41,
        lambda i, j, k: WATER_MID if rng.random() < 0.07 else WATER_LIGHT)
    # Dark eye sockets with an angry slanted brow; the eyes themselves are a separate object.
    for i in range(-6, 6):
        for k in range(35, 39):
            if i in (-6, -1, 0, 5) or k in (35, 38):
                if -6 <= i <= -1 or 0 <= i <= 5:
                    h[(i, -7, k)] = WATER_DEEP
    for i in (-6, -5, 4, 5):
        h[(i, -7, 39)] = WATER_DEEP
    for i in EYE_COLS:
        for k in (36, 37):
            del h[(i, -7, k)]
    # Mouth: dark jagged slot.
    for i in range(-3, 3):
        h[(i, -7, 32)] = WATER_DEEP
        if i in (-2, 0, 1):
            h[(i, -7, 33)] = WATER_DEEP
    h[(-3, -7, 31)] = WATER_DEEP
    h[(2, -7, 31)] = WATER_DEEP
    # Foam on the top rim of the head (outside the cap) and on the upper sides.
    for (i, j, k) in list(h):
        if k == 41 and (i in (-7, 6) or j in (-7, 4)) and rng.random() < 0.7:
            h[(i, j, k)] = FOAM
        elif k == 40 and (i in (-7, 6)) and rng.random() < 0.35:
            h[(i, j, k)] = FOAM
    for (i, j) in [(-7, -7), (6, -3), (-7, 2), (6, 4), (0, 4)]:
        h[(i, j, 42)] = FOAM
    # Faded sailor cap with a dark brim and a torn hole.
    box(h, -6, 5, -6, 3, 42, 43, lambda i, j, k: NAVY)
    for (i, j) in [(3, 0), (4, 0), (4, 1)]:
        del h[(i, j, 43)]
        h[(i, j, 42)] = FOAM
    box(h, -5, 4, -8, -7, 42, 42, lambda i, j, k: WATER_DEEP)
    # Seaweed strands on the head.
    hang(h, (-8, -2, 41), 6, WEED, sway={4: 0})
    hang(h, (-8, -1, 36), 4, WEED)
    hang(h, (7, 2, 41), 8, WEED, sway={5: 0})
    hang(h, (-3, 5, 42), 9, WEED)
    hang(h, (-2, 5, 38), 3, WEED)
    return h


def build_eyes():
    e = {}
    for i in EYE_COLS:
        for k in (36, 37):
            e[(i, -7, k)] = EYE
    return e


def build_leg(side):
    leg = {}
    i0 = 0 if side > 0 else -6
    box(leg, i0, i0 + 5, -3, 2, 0, 13, lambda i, j, k: water(k))
    # Ragged remains of navy sailor trousers on the upper leg.
    for (i, j, k) in list(leg):
        edge = 9 + int(round(1.5 * math.sin(i * 2.1 + j * 1.3 + side)))
        if k >= edge:
            leg[(i, j, k)] = NAVY
    # Foam splashing around the feet.
    for (i, j, k) in list(leg):
        outer = i in (i0, i0 + 5) or j in (-3, 2)
        if k == 0 and outer and rng.random() < 0.6:
            leg[(i, j, k)] = FOAM
        elif k == 1 and outer and rng.random() < 0.2:
            leg[(i, j, k)] = FOAM
    return leg


ARM_ANGLE = math.radians(35)
ARM_LEN = 16
ARM_HALF = 3
SHOULDER_Z = 27


def arm_frame(q):
    """Return (t along arm, x, w across arm) for a point relative to the shoulder pivot."""
    sa, ca = math.sin(ARM_ANGLE), math.cos(ARM_ANGLE)
    t = q[1] * (-sa) + q[2] * (-ca)
    w = q[1] * (-ca) + q[2] * sa
    return t, q[0], w


def build_arm(side):
    px = 11 * side
    a = {}
    tvals = {}
    for i in range(px - 5, px + 5):
        for j in range(-18, 6):
            for k in range(6, 33):
                q = (i + 0.5 - px, j + 0.5, k + 0.5 - SHOULDER_Z)
                t, x, w = arm_frame(q)
                # Hands are one voxel wider on every side than the arm (big blocky fists).
                half = ARM_HALF + 1 if t > ARM_LEN - 4 else ARM_HALF
                if 0 <= t < ARM_LEN and abs(x) < half and abs(w) < half:
                    tvals[(i, j, k)] = t
                    sleeve_end = 5.5 if side > 0 else 3.5
                    sleeve_end += 0.8 * math.sin(i * 1.7 + k)
                    if t < sleeve_end:
                        a[(i, j, k)] = NAVY if int(t / 1.5) % 2 == 0 else STRIPE
                    elif t > ARM_LEN - 3:
                        a[(i, j, k)] = FOAM if rng.random() < 0.55 else WATER_LIGHT
                    else:
                        a[(i, j, k)] = water(k)
    cols = {(i, j) for (i, j, k) in a}
    # Shoulder top: foam on the right shoulder, barnacles + foam on the left shoulder.
    for (i, j) in cols:
        k = highest(a, i, j)
        if tvals[(i, j, k)] < 4:
            if side > 0 and rng.random() < 0.35:
                a[(i, j, k)] = BARNACLE
                if rng.random() < 0.5:
                    a[(i, j, k + 1)] = BARNACLE
            elif rng.random() < 0.6:
                a[(i, j, k)] = FOAM
                if side < 0 and rng.random() < 0.3:
                    a[(i, j, k + 1)] = FOAM
    # Seaweed hanging from the forearm.
    strands = [(px - 2, 9), (px + 1, 5), (px + 2, 7)] if side > 0 else [(px - 1, 7), (px + 2, 10)]
    for (i, length) in strands:
        # pick the column at mid-forearm
        cand = [(j, k) for (ii, j, k), t in tvals.items() if ii == i and 8 <= t <= 10]
        j = min(cand)[0] + 2
        k = lowest(a, i, j)
        if k is None:
            continue
        a[(i, j, k)] = WEED
        hang(a, (i, j, k - 1), length, WEED)
    return a, tvals


def hand_drips(arm, tvals, side, drips):
    px = 11 * side
    hand = [p for p, t in tvals.items() if t > ARM_LEN - 2.5]
    for (di, gaps) in [(px - 1, (2, 5)), (px + 1, (3,))]:
        js = [j for (i, j, k) in hand if i == di]
        if not js:
            continue
        j = sorted(js)[len(js) // 2]
        k = lowest(arm, di, j)
        for g in gaps:
            drips[(di, j, k - g)] = DRIP


# --- Greedy meshing --------------------------------------------------------------------------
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
            if tuple(n) in vox:
                continue  # inner face, skip
            w = p[d] + (1 if s > 0 else 0)
            slices.setdefault(w, {})[(p[u], p[v])] = c
        for w, mask in slices.items():
            done = set()
            for key in sorted(mask):
                if key in done:
                    continue
                c = mask[key]
                a0, b0 = key
                a1 = a0
                while (a1 + 1, b0) in mask and (a1 + 1, b0) not in done and mask[(a1 + 1, b0)] == c:
                    a1 += 1
                b1 = b0
                while all((a, b1 + 1) in mask and (a, b1 + 1) not in done and mask[(a, b1 + 1)] == c
                          for a in range(a0, a1 + 1)):
                    b1 += 1
                for a in range(a0, a1 + 1):
                    for b in range(b0, b1 + 1):
                        done.add((a, b))
                corners = []
                for (aa, bb) in [(a0, b0), (a1 + 1, b0), (a1 + 1, b1 + 1), (a0, b1 + 1)]:
                    pt = [0, 0, 0]
                    pt[d], pt[u], pt[v] = w, aa, bb
                    corners.append(tuple(pt))
                cyclic = (d, u, v) in CYCLIC
                if (cyclic and s < 0) or (not cyclic and s > 0):
                    corners.reverse()
                quads.append((corners, c))
    return quads


def make_object(name, vox, pivot, mat, coll):
    quads = greedy(vox)
    index, verts, faces, cols = {}, [], [], []
    for corners, c in quads:
        idx = []
        for pt in corners:
            if pt not in index:
                index[pt] = len(verts)
                verts.append(tuple((pt[n] - pivot[n]) * VOX for n in range(3)))
            idx.append(index[pt])
        faces.append(idx)
        cols.append(c)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    assert len(me.polygons) == len(faces)
    uv = me.uv_layers.new(name="UVMap")
    for poly, c in zip(me.polygons, cols):
        u0, u1 = (c + 0.3) / 16, (c + 0.7) / 16
        for li, co in zip(poly.loop_indices, [(u0, 0.3), (u1, 0.3), (u1, 0.7), (u0, 0.7)]):
            uv.data[li].uv = co
        poly.use_smooth = False
    me.materials.append(mat)
    me.update()
    ob = bpy.data.objects.new(name, me)
    ob.location = tuple(p * VOX for p in pivot)
    coll.objects.link(ob)
    return ob, len(faces) * 2


# --- Scene -----------------------------------------------------------------------------------
def clear_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras):
        for block in list(coll):
            if block.users == 0:
                coll.remove(block)
    for img in list(bpy.data.images):
        if img.name.startswith("Verdronkene"):
            bpy.data.images.remove(img)


def make_palette():
    img = bpy.data.images.new("Verdronkene_palette", 16, 16, alpha=False)
    px = []
    for _y in range(16):
        for x in range(16):
            r, g, b = hex_rgb(PALETTE[x]) if x < len(PALETTE) else (0.0, 0.0, 0.0)
            px += [r, g, b, 1.0]
    img.pixels = px
    os.makedirs(os.path.dirname(PALETTE_PATH), exist_ok=True)
    img.filepath_raw = PALETTE_PATH
    img.file_format = "PNG"
    img.save()
    return img


def make_material(img):
    mat = bpy.data.materials.new("Verdronkene")
    try:
        mat.use_nodes = True
    except Exception:
        pass
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    tex.location = (-400, 200)
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    for sock in bsdf.inputs:
        if sock.identifier == "Roughness":
            sock.default_value = 0.35
    return mat


def make_glow_material(base):
    """Same palette texture, plus emission. Preview only: in Roblox Eyes/Drips become Neon."""
    mat = base.copy()
    mat.name = "Verdronkene_Glow"
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = next(n for n in nt.nodes if n.type == "TEX_IMAGE")
    for sock in bsdf.inputs:
        if sock.identifier == "Emission Color":
            nt.links.new(tex.outputs[0], sock)
        elif sock.identifier == "Emission Strength":
            sock.default_value = 1.2
    return mat


def setup_world():
    scn = bpy.context.scene
    world = scn.world or bpy.data.worlds.new("World")
    scn.world = world
    try:
        world.use_nodes = True
    except Exception:
        pass
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.008, 0.02, 0.06, 1.0)
    bg.inputs[1].default_value = 1.0
    moon = bpy.data.lights.new("MoonLight", "SUN")
    moon.energy = 4.5
    moon.color = (0.75, 0.85, 1.0)
    ob = bpy.data.objects.new("MoonLight", moon)
    ob.rotation_euler = (math.radians(50), 0, math.radians(-30))
    scn.collection.objects.link(ob)
    fill = bpy.data.lights.new("FillLight", "SUN")
    fill.energy = 2.0
    fill.color = (0.4, 0.7, 1.0)
    ob2 = bpy.data.objects.new("FillLight", fill)
    ob2.rotation_euler = (math.radians(70), 0, math.radians(150))
    scn.collection.objects.link(ob2)


def build():
    clear_scene()
    scn = bpy.context.scene
    coll = bpy.data.collections.get("Verdronkene") or bpy.data.collections.new("Verdronkene")
    if coll.name not in scn.collection.children:
        scn.collection.children.link(coll)
    setup_world()
    img = make_palette()
    mat = make_material(img)
    glow = make_glow_material(mat)

    drips = {(-1, -7, 28): DRIP, (1, -6, 27): DRIP, (-1, -7, 25): DRIP}
    left_arm, lt = build_arm(+1)
    right_arm, rt = build_arm(-1)
    hand_drips(left_arm, lt, +1, drips)
    hand_drips(right_arm, rt, -1, drips)

    parts = [
        ("Torso", build_torso(), (0, 0, 14)),
        ("Head", build_head(), (0, 0, 30)),
        ("LeftArm", left_arm, (11, 0, SHOULDER_Z)),
        ("RightArm", right_arm, (-11, 0, SHOULDER_Z)),
        ("LeftLeg", build_leg(+1), (3, 0, 14)),
        ("RightLeg", build_leg(-1), (-3, 0, 14)),
        ("Eyes", build_eyes(), (0, 0, 30)),
        ("Drips", drips, (0, 0, 0)),
    ]
    report = []
    for name, vox, pivot in parts:
        ob, tris = make_object(name, vox, pivot, glow if name in ("Eyes", "Drips") else mat, coll)
        report.append((name, len(vox), tris))
    return report


if __name__ == "__main__" or True:
    for row in build():
        print("%-9s voxels=%5d tris=%5d" % row)
