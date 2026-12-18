# Defense maps, group A (Neon, Vulkaan, Maan): per location a lighthouse, a bridge over the moat and
# a few props. They are laid over the blocks of tools/generate_defense_maps.py (the blocks stay for
# collisions; defense/client/DefenseMapModels puts the models there).
# Front is -Y (the door), Roblox x = -i. A model stands on its lowest voxel. Colours: own palette
# voxel_kit.STORY_COLORS["DefenseA"]; voxels in a *_GLOW colour become a separate <Part>Glow (Neon).
#
# Sizes must match the blocks (in studs):
#   lighthouse: tower radius 10 and 60 high from the hill top, gallery radius 13 on top of it, the
#               lamp room (the Roblox Lamp part of 14 wide and 8 high stays visible inside the
#               frame), roof from 70 studs. Voxel 1 stud.
#   bridge:     deck 10 wide, 20 long, its top BRIDGE_DEPTH studs above the model's feet. Voxel 0.5.
import math

import voxel_kit as kit
from island_shapes_a import wave
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)

TOWER = 1.0
FINE = 0.5
ORIGIN = (0, 0, 0)
BRIDGE_DEPTH = 2  # studs from the model's feet to the top of the deck (Config/DefenseMapModels)


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items() if vox}


def polar(angle, r):
    a = math.radians(angle)
    return math.cos(a) * r, math.sin(a) * r


def disc(vox, k0, k1, outer, fn, inner=None):
    for k in range(k0, k1 + 1):
        r = outer(k) if callable(outer) else outer
        hole = (inner(k) if callable(inner) else inner) if inner is not None else -1
        n = math.ceil(r) + 1
        for i in range(-n, n):
            for j in range(-n, n):
                d = math.hypot(i + .5, j + .5)
                if hole < d <= r:
                    vox[(i, j, k)] = fn(i, j, k)


def angle_of(i, j):
    return math.degrees(math.atan2(j + .5, i + .5)) % 360


# --- The shared lighthouse shape -------------------------------------------------------------------
# Tower k 0..59 (radius 10, hollow), gallery k 60..61 (radius 13) with a railing, lamp room frame
# k 62..69 (radius 7.5, open: the Lamp part shines through), roof k 70..75.

def lighthouse_frame(wall, gallery_c, rail_c, frame_c, roof_c, door_c, door_glow=None):
    tower, gallery, frame, roof = {}, {}, {}, {}
    disc(tower, 0, 59, 10, wall, 8.5)
    for i in range(-3, 3):  # the door (front, -Y): Map.Lighthouse.Door is 7 wide and 11 high
        for k in range(0, 11):
            for j in range(-11, -8):
                tower.pop((i, j, k), None)
            tower[(i, -9, k)] = door_c(i, k)
    if door_glow:
        for i in range(-4, 4):
            tower[(i, -10, 11)] = door_glow
        for k in range(0, 11):
            tower[(-4, -10, k)] = door_glow
            tower[(3, -10, k)] = door_glow
    disc(gallery, 60, 61, 13, gallery_c)
    for n in range(40):
        x, y = polar(n * 9, 12.5)
        box(gallery, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 62, 64, rail_c)
    for n in range(90):
        x, y = polar(n * 4, 12.5)
        gallery[(math.floor(x), math.floor(y), 65)] = rail_c(0, 0, 65)
    for n in range(8):
        x, y = polar(n * 45 + 22.5, 7.5)
        box(frame, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 62, 69, frame_c)
    disc(frame, 62, 62, 8, frame_c, 6.5)
    for k in range(70, 76):
        disc(roof, k, k, 9 - (k - 70) * 1.5 + .3, roof_c)
    box(roof, -1, 0, -1, 0, 76, 79, frame_c)
    return tower, gallery, frame, roof


# --- The wave bell ---------------------------------------------------------------------------------
# Over Map.WaveBell: the model's feet are at the foot of the Post; the bell hangs 3 studs to the side
# (-X in Blender = +X in Roblox), its middle 8.4 studs up. Voxel FINE. The part "Bell" (and BellGlow)
# follows the swinging Bell block (defense/client/DefenseMapModelsController).
def _fill(fn):
    return fn if callable(fn) else (lambda i, j, k: fn)


def wave_bell(post, arm, bell_c, lip, base=None, second_post=False, deco=None):
    frame, bell = {}, {}
    post, arm, bell_c, lip = _fill(post), _fill(arm), _fill(bell_c), _fill(lip)
    box(frame, -3, 2, -3, 2, 0, 1, _fill(base) if base else post)
    box(frame, -1, 0, -1, 0, 2, 22, post)
    if second_post:
        box(frame, -15, -10, -3, 2, 0, 1, _fill(base) if base else post)
        box(frame, -13, -12, -1, 0, 2, 22, post)
        box(frame, -14, 1, -1, 0, 21, 22, arm)
    else:
        box(frame, -8, 0, -1, 0, 21, 22, arm)
    for k in range(13, 21):
        r = 0 if k == 13 else (3.4 if k == 14 else (1.9 if k == 20 else 3.1 - (k - 15) * .2))
        for i in range(-10, -2):
            for j in range(-4, 4):
                d = math.hypot(i + .5 + 6, j + .5)
                if k == 13:
                    if d < 1:
                        bell[(i, j, k)] = bell_c(i, j, k)
                elif d <= r and (k > 15 or d > r - 1.2):
                    bell[(i, j, k)] = lip(i, j, k) if k == 14 else bell_c(i, j, k)
    box(bell, -7, -6, -1, 0, 21, 20 + 1, arm)
    if deco:
        deco(frame, bell)
    return parts(Frame=frame, Bell=bell)


# --- Neon ------------------------------------------------------------------------------------------
def neon_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DA_NEON_CYAN_GLOW if k in (13, 18, 35, 40) else DA_PLATE_LIGHT
    if int(a) % 30 < 2:
        return DA_PLATE_SEAM
    if k % 10 == 0:
        return DA_PLATE_SEAM
    return DA_PLATE if wave(i, j, k) > -1 else DA_PLATE_DARK


def neon_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        neon_wall,
        lambda i, j, k: DA_NEON_PINK_GLOW if k == 61 and math.hypot(i + .5, j + .5) > 12 else DA_PLATE_DARK,
        lambda i, j, k: DA_PLATE_LIGHT, lambda i, j, k: DA_PLATE_DARK,
        lambda i, j, k: DA_NEON_PINK_GLOW if k == 70 else DA_PLATE,
        lambda i, k: DA_DOOR if k % 4 else DA_PLATE_SEAM, DA_NEON_PINK_GLOW)
    for n, k in enumerate((25, 48)):  # windows
        for side in (90, 210, 330):
            x, y = polar(side, 9.6)
            box(tower, math.floor(x), math.floor(x), math.floor(y) - 1, math.floor(y) + 1, k, k + 3, DA_NEON_PINK_GLOW)
    for n in range(6):  # cables up the tower
        x, y = polar(n * 60 + 30, 10.3)
        box(tower, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 2, 58, DA_CABLE)
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def plank_deck(deck_c, edge_c, rail_c, post_c, rail_glow=None, arch_c=None):
    """A bridge 20 wide (voxels of 0.5: 10 studs), 40 long, deck top at k 3 (= BRIDGE_DEPTH studs)."""
    deck, rails, arch = {}, {}, {}
    box(deck, -10, 9, -20, 19, 2, 3, deck_c)
    box(deck, -10, 9, -20, 19, 2, 2, edge_c)
    for s in (-11, 10):
        box(rails, s, s, -20, 19, 4, 4, rail_c)
        box(rails, s, s, -20, 19, 6, 6, rail_glow or rail_c)
        for j in range(-20, 20, 6):
            box(rails, s, s, j, j + 1, 2, 7, post_c)
    for s in (-20, 18):  # end posts
        for i in (-12, 10):
            box(rails, i, i + 1, s, s + 1, 2, 9, post_c)
    if arch_c:
        for j in range(-14, 14):
            depth = round(2 - 2 * math.cos(j / 14 * math.pi / 2))
            box(arch, -8, 7, j, j, depth, 1, arch_c)
    return parts(Deck=deck, Rails=rails, Arch=arch)


def neon_bridge():
    return plank_deck(lambda i, j, k: DA_PLATE_LIGHT if j % 4 else DA_PLATE_SEAM, lambda i, j, k: DA_PLATE_DARK,
                      lambda i, j, k: DA_PLATE_DARK, lambda i, j, k: DA_PLATE,
                      lambda i, j, k: DA_NEON_CYAN_GLOW, lambda i, j, k: DA_PLATE_DARK)


def neon_crates():
    vox = {}
    for (i, j, k, s, c) in ((-6, -4, 0, 6, DA_CRATE), (1, -3, 0, 5, DA_CRATE_DARK), (-4, -3, 6, 5, DA_CRATE)):
        box(vox, i, i + s - 1, j, j + s - 1, k, k + s - 1, lambda a, b, cc: DA_PLATE_SEAM if (a in (i, i + s - 1) or cc in (k, k + s - 1)) else c)
        box(vox, i + 1, i + s - 2, j - 1, j - 1, k + s // 2, k + s // 2, DA_NEON_CYAN_GLOW)
    return parts(Body=vox)


def neon_sign():
    """A broken neon billboard on two legs."""
    body = {}
    for i in (-9, 8):
        box(body, i, i + 1, 0, 1, 0, 15, DA_PLATE_DARK)
    box(body, -12, 11, 0, 1, 16, 27, DA_PLATE)
    box(body, -11, 10, -1, -1, 17, 26, DA_SCREEN)
    for n, (i0, i1, k0, k1) in enumerate(((-9, -7, 19, 24), (-6, -4, 19, 24), (-3, -1, 19, 24), (2, 4, 19, 24), (6, 8, 19, 24))):
        if n != 3:
            box(body, i0, i1, -2, -2, k0, k1, DA_NEON_PINK_GLOW if n % 2 else DA_NEON_CYAN_GLOW)
    return parts(Body=body)


# --- Vulkaan ---------------------------------------------------------------------------------------
def basalt(i, j, k):
    w = wave(i, j, k)
    return DA_BASALT_LIGHT if w > 1.3 else (DA_BASALT_DARK if w < -1.2 else DA_BASALT)


def volcano_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DA_EMBER if (int(a) // 12 + k) % 2 else DA_EMBER_DARK
    row = k // 3
    if k % 3 == 0 or int(a + (row % 2) * 9) % 18 < 2:
        return DA_MORTAR
    crack = math.sin(a / 9 + k / 7) + math.sin(a / 17 - k / 5 + 1)
    if crack > 1.85:
        return DA_LAVA_GLOW
    return basalt(i, j, k)


def volcano_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        volcano_wall, lambda i, j, k: DA_BASALT_DARK if k == 61 else basalt(i, j, k),
        lambda i, j, k: DA_IRON, lambda i, j, k: DA_IRON,
        lambda i, j, k: DA_EMBER_DARK if (i + j + k) % 3 else DA_BASALT_DARK,
        lambda i, k: DA_IRON if k % 5 == 0 else DA_DOOR_WOOD, DA_LAVA_GLOW)
    base = {}
    disc(base, 0, 2, 12, basalt)  # a heavy stone foot
    tower.update({p: c for p, c in base.items() if p not in tower and math.hypot(p[0] + .5, p[1] + .5) > 8.5})
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def volcano_bridge():
    return plank_deck(lambda i, j, k: DA_BASALT_LIGHT if (i // 3 + j // 4) % 2 else DA_BASALT, lambda i, j, k: DA_BASALT_DARK,
                      lambda i, j, k: DA_BASALT_DARK, lambda i, j, k: DA_BASALT,
                      None, lambda i, j, k: basalt(i, j, k))


def lava_rock(seed, size):
    vox = {}
    for n in range(4):
        a = seed * 1.7 + n * 1.9
        ellipsoid(vox, (math.cos(a) * size * .35, math.sin(a) * size * .3, size * .45 - n * .6),
                  (size * .6, size * .5, size * .7 - n), basalt)
    for p in list(vox):
        i, j, k = p
        if math.sin(i * .7 + seed) + math.sin(j * .9 + k * .5) > 1.7:
            vox[p] = DA_LAVA_GLOW
    lowest = min(k for (_, _, k) in vox)
    return parts(Body={(i, j, k - lowest): c for (i, j, k), c in vox.items()})


def obsidian():
    vox = {}
    for n, (x, y, h, tilt) in enumerate(((0, 0, 22, 0), (4, 2, 14, .25), (-4, 1, 12, -.3), (1, -4, 10, .2))):
        for k in range(h):
            r = 2.4 * (1 - k / h) + .3
            ox, oy = x + tilt * k, y
            for i in range(math.floor(ox - r) - 1, math.ceil(ox + r) + 1):
                for j in range(math.floor(oy - r) - 1, math.ceil(oy + r) + 1):
                    if abs(i + .5 - ox) + abs(j + .5 - oy) <= r:
                        vox[(i, j, k)] = DA_OBSIDIAN_LIGHT if (i + k) % 5 == 0 else DA_OBSIDIAN
    return parts(Body=vox)


# --- Maan ------------------------------------------------------------------------------------------
def moon_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DA_PANEL_GREY if k not in (13, 18, 35, 40) else DA_PANEL_DARK
    if int(a) % 24 < 2 or k % 6 == 0:
        return DA_PANEL_SEAM
    return DA_PANEL_WHITE if wave(i, j, k) > -1.4 else DA_PANEL_DUST


def moon_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        moon_wall, lambda i, j, k: DA_PANEL_GREY if k == 61 else DA_PANEL_WHITE,
        lambda i, j, k: DA_PANEL_DARK, lambda i, j, k: DA_PANEL_DARK,
        lambda i, j, k: DA_PANEL_WHITE if k < 73 else DA_PANEL_GREY,
        lambda i, k: DA_PANEL_DARK if k % 4 else DA_PANEL_SEAM, DA_ALIEN_GREEN_GLOW)
    for side in (60, 300):  # solar panels on arms
        x, y = polar(side, 10)
        sx = 1 if x > 0 else -1
        box(tower, math.floor(x), math.floor(x) + sx * 3, math.floor(y), math.floor(y), 44, 44, DA_PANEL_DARK)
        box(tower, math.floor(x) + sx * 3, math.floor(x) + sx * 8, math.floor(y) - 3, math.floor(y) + 3, 44, 44,
            lambda i, j, k: DA_SOLAR if (i + j) % 3 else DA_PANEL_SEAM)
    for k in range(80, 88):  # antenna with a blinking light
        roof[(0, 0, k)] = DA_PANEL_GREY
    roof[(0, 0, 88)] = DA_SIGNAL_GLOW
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def moon_bridge():
    return plank_deck(lambda i, j, k: DA_GRATING if (i + j) % 2 else DA_PANEL_DARK, lambda i, j, k: DA_PANEL_GREY,
                      lambda i, j, k: DA_PANEL_GREY, lambda i, j, k: DA_PANEL_WHITE,
                      lambda i, j, k: DA_ALIEN_GREEN_GLOW, lambda i, j, k: DA_PANEL_DARK)


def moon_dome():
    """A habitat: a glass dome on a white ring, a door and a light."""
    ring, glass = {}, {}
    disc(ring, 0, 3, 18, lambda i, j, k: DA_PANEL_SEAM if k == 3 else DA_PANEL_WHITE, 16)
    for k in range(4, 21):
        r = math.sqrt(max(0, 17 ** 2 - (k - 3) ** 2))
        disc(glass, k, k, r, lambda i, j, kk: DA_PANEL_GREY if int(angle_of(i, j)) % 45 < 3 else DA_GLASS, r - 1.3)
    box(ring, -3, 2, -19, -17, 0, 7, DA_PANEL_WHITE)
    box(ring, -2, 1, -20, -20, 0, 6, DA_PANEL_DARK)
    ring[(0, -20, 7)] = DA_ALIEN_GREEN_GLOW
    return parts(Ring=ring, Glass=glass)


def moon_dish():
    body = {}
    box(body, -3, 2, -3, 2, 0, 1, DA_PANEL_GREY)
    box(body, -1, 0, -1, 0, 2, 13, DA_PANEL_DARK)
    for k in range(13, 20):  # tilted dish
        r = 3 + (k - 13) * 1.1
        for i in range(-10, 10):
            for j in range(-10, 10):
                d = math.hypot(i + .5, j + .5 - (k - 13) * .8)
                if r - 1.2 < d <= r:
                    body[(i, j, k)] = DA_PANEL_WHITE
    box(body, 0, 0, -1, 0, 14, 20, DA_PANEL_GREY)
    body[(0, 0, 21)] = DA_SIGNAL_GLOW
    return parts(Body=body)


def moon_rock(seed, size):
    vox = {}
    dust = lambda i, j, k: DA_MOONROCK_LIGHT if wave(i, j, k) > .8 else (DA_MOONROCK_DARK if wave(i, j, k) < -1 else DA_MOONROCK)
    for n in range(3):
        a = seed * 2.1 + n * 2.3
        ellipsoid(vox, (math.cos(a) * size * .3, math.sin(a) * size * .3, size * .3), (size * .55, size * .45, size * .45 - n * .5), dust)
    lowest = min(k for (_, _, k) in vox)
    return parts(Body={(i, j, k - lowest): c for (i, j, k), c in vox.items()})


def rover():
    body = {}
    box(body, -6, 5, -9, 8, 4, 7, DA_PANEL_WHITE)
    box(body, -5, 4, -9, -6, 8, 11, DA_PANEL_GREY)
    box(body, -4, 3, -10, -10, 9, 10, DA_GLASS)
    for i in (-8, 7):
        for j in (-7, 5):
            box(body, i, i + 1, j, j + 3, 0, 3, DA_TYRE)
    box(body, -6, 5, 6, 8, 8, 8, lambda i, j, k: DA_SOLAR if (i + j) % 3 else DA_PANEL_SEAM)
    box(body, 4, 4, 2, 2, 8, 14, DA_PANEL_GREY)
    body[(4, 2, 15)] = DA_SIGNAL_GLOW
    return parts(Body=body)


def neon_bell():
    def deco(frame, bell):
        for k in (6, 12, 18):
            box(frame, -1, 0, -2, -2, k, k + 1, DA_NEON_PINK_GLOW)
    return wave_bell(DA_PLATE_DARK, DA_PLATE, DA_PLATE_LIGHT, DA_NEON_CYAN_GLOW, DA_PLATE_SEAM, deco=deco)


def volcano_bell():
    return wave_bell(basalt, DA_IRON, DA_IRON, DA_LAVA_GLOW, DA_BASALT_DARK, second_post=True)


def moon_bell():
    def deco(frame, bell):
        box(frame, -1, 0, -1, 0, 23, 28, DA_PANEL_GREY)
        frame[(0, 0, 29)] = DA_SIGNAL_GLOW
        box(frame, 1, 4, -2, 1, 10, 10, lambda i, j, k: DA_SOLAR if (i + j) % 2 else DA_PANEL_SEAM)
    return wave_bell(DA_PANEL_WHITE, DA_PANEL_GREY, DA_PANEL_GREY, DA_ALIEN_GREEN_GLOW, DA_PANEL_DARK, deco=deco)


ROLES = [
    ("NeonBell", neon_bell, FINE), ("VolcanoBell", volcano_bell, FINE), ("MoonBell", moon_bell, FINE),
    ("NeonTower", neon_tower, TOWER), ("NeonBridge", neon_bridge, FINE), ("NeonCrates", neon_crates, FINE), ("NeonSign", neon_sign, FINE),
    ("VolcanoTower", volcano_tower, TOWER), ("VolcanoBridge", volcano_bridge, FINE),
    ("LavaRock", lambda: lava_rock(1, 12), FINE), ("LavaRockB", lambda: lava_rock(4, 8), FINE), ("Obsidian", obsidian, FINE),
    ("MoonTower", moon_tower, TOWER), ("MoonBridge", moon_bridge, FINE), ("MoonDome", moon_dome, FINE),
    ("MoonDish", moon_dish, FINE), ("MoonRock", lambda: moon_rock(2, 10), FINE), ("Rover", rover, FINE),
]
