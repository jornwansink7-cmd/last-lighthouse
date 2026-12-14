# The enemies of Story stages 4-5: the bay of shipwrecks and the ghost ship coast. See story_shapes_a1.py.
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, disc, shield_cracks
from voxel_kit import box, ellipsoid, front_of, hang, limb, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125


# --- Stage 4: Scheepswrakbaai --------------------------------------------------------------------
def drowned_sailor():
    """A sailor who went down with his lifebuoy still around his waist."""
    skin = lambda i, j, k: DEAD_LIGHT if (i * 3 + j * 5 + k * 2) % 7 else SHARK_LIGHT
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 1, 13, FOAM)  # bell-bottoms
    box(leg, 0, 7, -4, 3, 1, 5, lambda i, j, k: STRIPE if k == 1 or (i + k) % 5 == 0 else FOAM)
    box(leg, 1, 6, -6, 2, 0, 1, NAVY)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, lambda i, j, k: NAVY if k % 4 < 2 else FOAM)
    box(torso, -8, 7, 4, 4, 24, 30, NAVY)  # square collar at the back
    for n in range(6):
        box(torso, -7 + n, -6 + n, -5, -5, 30 - n, 30, NAVY)
        box(torso, 5 - n, 6 - n, -5, -5, 30 - n, 30, NAVY)
    box(torso, -1, 0, -6, -5, 22, 25, RED)  # knot
    box(torso, -3, 2, -6, -5, 19, 21, RED)
    for n in range(44):  # lifebuoy
        a = n * math.tau / 44
        c = RED if int(a / (math.tau / 8)) % 2 else FOAM
        ellipsoid(torso, (math.cos(a) * 11, -.5 + math.sin(a) * 8.4, 17 + math.cos(a) * 1.5), (2.7, 2.7, 2.7), lambda i, j, k, c=c: c)
    for a in (.4, 2, 3.5, 5.1):
        i, j = math.cos(a) * 11, -.5 + math.sin(a) * 8.4
        ellipsoid(torso, (i, j, 17 + math.cos(a) * 1.5), (3.1, 1.2, 3.1) if abs(math.cos(a)) < .7 else (1.2, 3.1, 3.1), lambda i, j, k: ROPE)
    hang(torso, 8, -8, 15, 9, WEED), hang(torso, -6, -9, 14, 6, WEED_LIGHT)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 41, skin)
    box(head, -3, 2, -7, -7, 32, 34, MOUTH)
    for i in (-3, -1, 2):
        head[(i, -7, 34)] = BONE
    head[(0, -7, 32)] = BONE
    box(head, -1, 0, -7, -7, 35, 37, DEAD_MID)
    box(head, -5, -2, -7, -7, 37, 39, DEEP_DARK), box(head, 1, 4, -7, -7, 37, 39, DEEP_DARK)
    for k, r, c in ((41, 6.6, NAVY), (42, 6.8, NAVY), (43, 7.4, FOAM), (44, 7.8, FOAM), (45, 7.4, FOAM), (46, 5.5, STRIPE)):  # cap
        disc(head, r, k, k, c, (1, 0))
    ellipsoid(head, (1, 0, 48), (2, 2, 1.6), lambda i, j, k: RED)
    for i, n in ((4, 9), (5, 6)):
        hang(head, i, 7, 42, n, NAVY)
    for n in range(5):  # starfish on the cheek
        a = math.pi / 2 + n * math.tau / 5
        for d in range(4):
            box(head, round(4 + math.cos(a) * d), round(4 + math.cos(a) * d), -8, -7, round(34 + math.sin(a) * d), round(34 + math.sin(a) * d), CORAL_LIGHT if d > 1 else CORAL_MID)
    hang(head, -6, -2, 41, 10, WEED), hang(head, -6, 1, 41, 7, WEED_LIGHT)
    eyes = eye_boxes((-4, -3, 2, 3), -8, -8, 37, 38)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    arm = {}
    box(arm, 7, 11, -3, 2, 25, 30, NAVY)
    box(arm, 7, 11, -8, 2, 25, 29, lambda i, j, k: NAVY if j % 4 < 2 else FOAM)
    box(arm, 8, 11, -15, -9, 25, 28, skin)
    for j, k in ((-12, 26), (-12, 27), (-13, 26), (-11, 26), (-12, 28)):  # tattoo
        arm[(12, j, k)] = NAVY
    for i in (7, 9, 11):
        box(arm, i, i, -20, -16, 26, 26, skin)
    hang(arm, 10, -10, 24, 6, WEED)
    both(parts, "Arm", arm, (9, 0, 28))
    return parts


def eel():
    """A moray eel that slithers over the beach with its jaws wide open."""
    def skin(i, j, k):
        if k > 3 and (j + abs(i + .5) * .5) % 7 < 2:  # clean yellow bands
            return EEL_LIGHT
        return SAND_LIGHT if k < 3 else (EEL_MID if k < 9 else EEL_DARK)

    def fin(vox, j0, j1, height):
        for j in range(j0, j1):
            column = [(k, i) for (i, b, k) in vox if b == j]
            if column:
                top = max(column)[0]
                i = sorted(i for k, i in column if k == top)[sum(k == top for k, i in column) // 2] - 1
                box(vox, i, i + 1, j, j, top, top + height - (j % 3 == 0), CLAW_DARK if j % 3 == 0 else CLAW_LIGHT)

    body = {}
    tube(body, [(0, -6, 8, 4.8), (2, 1, 6, 5), (1, 8, 5.4, 4.8)], skin)
    fin(body, -6, 9, 3)
    head = {}
    tube(head, [(0, -6, 9, 4.8), (0, -11, 13, 4.8), (0, -15, 15, 4.8)], skin)
    for n, j in enumerate(range(-28, -15)):  # jaws
        half = 2 + (n + 1) // 4
        box(head, -half, half - 1, j, j, 17 - n // 8, 19 + n // 5, lambda i, jj, k: skin(i, jj, k + 4))
        low = 6 + n // 2
        if n > 1:
            box(head, -half, half - 1, j, j, low, low + 1, lambda i, jj, k: EEL_MID if (i + jj) % 5 else EEL_LIGHT)
            box(head, -half + 1, half - 2, j, j, low + 2, low + 2, CORAL_MID)
        if n % 2 == 0:
            for i in (-half, half - 1):
                box(head, i, i, j, j, 15 - n // 8 + (n % 4 == 0) - 1, 16 - n // 8, BONE)
                if n > 1:
                    box(head, i, i, j, j, low + 2, low + 3 + (n % 4 == 0), BONE)
    box(head, -4, 3, -17, -15, 12, 16, PARKA_DARK)  # throat
    for i in (-2, 1):
        box(head, i, i, -29, -29, 13, 18, BONE)
    for s in (-1, 1):
        box(head, 4 if s > 0 else -5, 4 if s > 0 else -5, -22, -18, 22, 22, EEL_DARK)
    fin(head, -14, -6, 3)
    eyes = {}
    for i in (-6, 4):
        box(eyes, i, i + 1, -21, -19, 19, 21, EYE)
    for p in eyes:
        head.pop(p, None)
    tail = {}
    tube(tail, [(1, 8, 5.4, 4.6), (-2, 14, 4.8, 4.2), (-2, 20, 4.2, 3.6)], skin)
    fin(tail, 9, 21, 3)
    tip = {}
    tube(tip, [(-2, 20, 4.2, 3.4), (1, 27, 3.4, 2.4), (3, 33, 2.4, 1.2)], skin)
    fin(tip, 21, 34, 3)
    return {"Body": (body, (0, 0, 6)), "Head": (head, (0, -6, 9)), "Eyes": (eyes, (0, -6, 9)), "Tail": (tail, (1, 8, 5)), "TailTip": (tip, (-2, 20, 4))}


def anchor_bearer():
    """A diver in a copper helmet behind a torn hull plate with an anchor on it."""
    canvas = lambda i, j, k: CANVAS_DARK if k % 6 == 0 else (CANVAS_LIGHT if (i * 2 + j + k) % 7 else CANVAS_MID)
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 3, 13, canvas)
    box(leg, 1, 7, -6, 3, 0, 3, IRON)  # lead shoes
    box(leg, 1, 7, -7, -5, 0, 2, COPPER_MID)
    box(leg, 1, 7, -4, -4, 5, 5, LEATHER)
    both(parts, "Leg", leg, (4, 0, 14))
    torso = {}
    box(torso, -9, 8, -5, 4, 14, 28, canvas)
    box(torso, -9, 8, -6, 5, 15, 17, LEATHER)
    for i in (-8, -4, 2, 6):  # weights
        box(torso, i, i + 1, -8, -7, 14, 18, IRON)
    for k, r in ((27, 10), (28, 10), (29, 9), (30, 7.5)):  # copper collar
        disc(torso, r, k, k, COPPER_DARK if k == 27 else COPPER_MID)
    for n in range(8):
        a = n * math.tau / 8
        box(torso, round(math.cos(a) * 8.4 - .5), round(math.cos(a) * 8.4 - .5), round(math.sin(a) * 8.4 - .5), round(math.sin(a) * 8.4 - .5), 29, 30, BRASS)
    disc(torso, 3.4, 16, 28, IRON, (-4, 8)), disc(torso, 3.4, 16, 28, IRON, (4, 8))  # air tanks
    disc(torso, 2, 29, 30, BRASS, (-4, 8)), disc(torso, 2, 29, 30, BRASS, (4, 8))
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -1, 39), (8, 8, 8), lambda i, j, k: COPPER_LIGHT if k > 42 and i > -3 else (COPPER_DARK if (i + j * 3 + k * 2) % 11 == 0 else COPPER_MID))
    ring_y(head, (0, 40), 0, 4.4, -11, -8, DEEP_DARK)
    ring_y(head, (0, 40), 4.4, 5.8, -12, -8, BRASS)
    for n in range(8):
        a = n * math.tau / 8 + .4
        box(head, round(math.cos(a) * 5.1 - .5), round(math.cos(a) * 5.1 - .5), -13, -13, round(39.5 + math.sin(a) * 5.1), round(39.5 + math.sin(a) * 5.1), COPPER_DARK)
    for s in (-1, 1):  # side windows
        x = 7 if s > 0 else -9
        for j in range(-4, 3):
            for k in range(37, 44):
                d = math.hypot(j + .5, k - 40)
                if d < 3.6:
                    box(head, x, x + 1, j, j, k, k, BRASS if d > 2.3 else DEEP_MID)
    box(head, -2, 1, -2, 1, 46, 49, BRASS)
    tube(head, [(0, 6, 43, 1.4), (4, 10, 46, 1.4), (8, 10, 40, 1.3), (9, 9, 33, 1.2)], lambda i, j, k: IRON_DARK if (j + k) % 3 else RED)  # torn hose
    hang(head, -5, -6, 34, 5, WEED), hang(head, 5, 5, 34, 8, WEED_LIGHT)
    eyes = eye_boxes((-3, -2, 1, 2), -12, -12, 40, 41)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 10, 13, -3, 2, 27, 11, canvas, slope=.5)
    box(left, 9, 13, -4 + dj, 1 + dj, 13, 17, LEATHER)
    parts["LeftArm"] = (left, (11, 0, 27))
    right = {}
    box(right, -14, -11, -3, 2, 16, 27, canvas)
    box(right, -14, -10, -5, 1, 12, 16, LEATHER)
    tube(right, [(-12, 2, 14, 1.2), (-12, -20, 16, 1.2)], lambda i, j, k: WOOD_LIGHT if j % 4 else WOOD_DARK)  # shipwright's mallet
    box(right, -15, -10, -25, -19, 11, 22, lambda i, j, k: IRON_DARK if k in (11, 12, 21, 22) else WOOD_MID)
    parts["RightArm"] = (right, (-12, 0, 27))
    shield = {}
    for i in range(-12, 12):
        for k in range(1, 35):
            ragged = k > 32 - (i * 5) % 3 - (abs(i + .5) < 5) * 2 or k < 1 + (i * 7) % 3
            if ragged:
                continue
            c = RUST if (i * 3 + k * 5) % 23 < 4 else (IRON if (k // 8) % 2 else IRON_DARK)
            box(shield, i, i, -13, -11, k, k, c)
            if k % 8 == 0 and i % 3 == 0:
                shield[(i, -14, k)] = RUST
    anchor = lambda i, j, k: STEEL_LIGHT if (i + k) % 6 else SUIT_LIGHT
    box(shield, -2, 1, -16, -14, 7, 25, anchor)
    box(shield, -6, 5, -16, -14, 22, 24, anchor)
    for n in range(40):  # the arms
        a = math.radians(200 + n * 3.5)
        ellipsoid(shield, (math.cos(a) * 9, -14.5, 14 + math.sin(a) * 8.5), (1.8, 1.8, 1.8), anchor)
    for s in (-1, 1):  # flukes
        for n in range(5):
            x = 7 + n - 2
            box(shield, x if s > 0 else -x - 1, x if s > 0 else -x - 1, -16, -14, 11, 15 - abs(n - 2), anchor)
    ring_y(shield, (0, 28), 1.6, 3.4, -16, -14, anchor)
    hang(shield, -8, -14, 30, 11, WEED), hang(shield, 9, -14, 28, 7, WEED_LIGHT)
    for i, k in ((7, 5), (8, 5), (8, 6), (-9, 8), (-10, 9)):
        shield[(i, -14, k)] = BARNACLE
    parts["Shield"] = (shield, (0, -10, 17))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 17))
    return parts


# --- Stage 5: Spookschipkust ---------------------------------------------------------------------
def ragged_tail(vox, k0, k1, radius, colors, seed=3):
    """The lower body of a ghost: narrows downwards and ends in shreds."""
    for k in range(k0, k1 + 1):
        t = (k - k0) / (k1 - k0)
        r = radius * (.45 + .55 * t)
        for i in range(-12, 12):
            for j in range(-12, 12):
                d = math.hypot(i + .5, (j + .5 - (1 - t) * 5) * 1.2)
                a = math.atan2(j + .5 - (1 - t) * 5, i + .5)
                cut = k0 + (math.sin(a * 5 + seed) + 1) * 4.5
                if r - 2.6 < d <= r and k >= cut or (d <= r and k > k0 + 10):
                    vox[(i, j, k)] = colors(i, j, k)


def ghost_sailor():
    """The ghost of a sailor in a tattered coat and a tricorne, with a cutlass and a glowing heart."""
    mist = ramp([(8, SPECTRE_DEEP), (14, SPECTRE_DARK), (99, SPECTRE_MID)], .4)
    torso = {}
    ragged_tail(torso, 1, 18, 6.5, mist)
    coat = lambda i, j, k: GHOST_COAT_DARK if k % 7 == 0 or (i * 3 + k) % 11 == 0 else GHOST_COAT
    box(torso, -7, 6, -4, 3, 15, 30, coat)
    for k in range(17, 30):  # open coat: ribs and the heart
        for i in range(-3, 3):
            torso.pop((i, -4, k), None)
            torso[(i, -3, k)] = SPECTRE_LIGHT if k % 3 == 0 else MOUTH
    for i, k in ((0, 25), (1, 25), (-1, 25), (0, 24), (1, 26), (-1, 26), (0, 26), (1, 24), (0, 23), (2, 25), (2, 26)):
        torso[(i, -5, k)] = SPECTRE_GLOW
    for s in (-1, 1):  # lapels with buttons, epaulettes
        x = 3 if s > 0 else -5
        box(torso, x, x + 1, -5, -5, 16, 30, BONE_MID)
        for k in (18, 22, 26):
            box(torso, x + (s > 0), x + (s > 0), -6, -6, k, k, BRASS)
        box(torso, 5 if s > 0 else -9, 8 if s > 0 else -6, -4, 3, 30, 31, BRASS)
    for i in range(-8, 8):  # coat tails
        hang(torso, i, 4, 22, 9 + (i * 5) % 7, GHOST_COAT if i % 3 else GHOST_COAT_DARK)
        if abs(i + .5) > 5:
            hang(torso, i, -4, 15, 4 + (i * 7) % 5, GHOST_COAT)
    parts = {"Torso": (torso, (0, 0, 16))}
    head = {}
    ellipsoid(head, (0, -1, 36), (5.5, 5.5, 5.8), lambda i, j, k: SPECTRE_LIGHT if (i + j * 3 + k) % 9 else SPECTRE_MID)
    front = front_of(head)
    for i in range(-5, 5):
        for k in range(36, 39):
            if (i, k) in front and i not in (-1, 0):
                head[(i, front[(i, k)], k)] = SPECTRE_DEEP
    for i in range(-3, 3):  # wailing mouth
        for k in range(30, 34):
            if (i, k) in front:
                head[(i, front[(i, k)], k)] = MOUTH if k < 33 else (SPECTRE_LIGHT if i % 2 else MOUTH)
    head[(-1, front[(-1, 35)], 35)] = head[(0, front[(0, 35)], 35)] = SPECTRE_DEEP
    disc(head, 5.6, 41, 44, GHOST_COAT_DARK, (0, 0))  # tricorne
    for n in range(60):
        a = n * math.tau / 60
        r = 8.4 + 2.6 * math.cos(3 * (a + math.pi / 2))
        for d in range(5, int(r) + 1):
            box(head, math.floor(math.cos(a) * d), math.floor(math.cos(a) * d), math.floor(math.sin(a) * d), math.floor(math.sin(a) * d), 41, 41, GHOST_COAT_DARK)
        i, j = math.floor(math.cos(a) * r), math.floor(math.sin(a) * r)
        up = 44 - int(round(1.5 * math.cos(3 * (a + math.pi / 2))))
        box(head, i, i, j, j, 41, up, GHOST_COAT)
        head[(i, j, up + 1)] = BRASS
    for i, n in ((-5, 7), (4, 8), (-3, 9), (2, 10), (0, 11)):  # pale hair
        hang(head, i, 4, 37, n, SPECTRE_MID)
    eyes = {}
    for i in (-4, -3, 2, 3):
        for k in (36, 37):
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 8, 11, -10, 2, 25, 29, coat)
    box(left, 7, 12, -13, -10, 24, 30, BONE_MID)
    box(left, 8, 11, -16, -14, 26, 28, SPECTRE_LIGHT)
    for i, n in ((7, 4), (9, 6), (11, 5), (12, 3)):
        box(left, i, i, -16 - n, -16, 26, 26, SPECTRE_LIGHT)
    hang(left, 9, -6, 24, 5, GHOST_COAT), hang(left, 11, -4, 24, 7, GHOST_COAT_DARK)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -9, -10, 2, 25, 29, coat)
    box(right, -13, -8, -13, -10, 24, 30, BONE_MID)
    box(right, -12, -9, -16, -14, 25, 29, SPECTRE_LIGHT)
    box(right, -13, -8, -18, -17, 24, 31, BRASS)  # cutlass, pointing up
    for n in range(24):
        j = -15 - int(round(5 * math.sin(n / 24 * math.pi * .55)))
        box(right, -11, -10, j - 1, j + (n < 20), 30 + n, 30 + n, STEEL_LIGHT)
        right[(-11, j - 2, 30 + n)] = right[(-10, j - 2, 30 + n)] = SUIT_LIGHT
    parts["RightArm"] = (right, (-9, 0, 28))
    return parts


def ghost_gunner():
    """A stout ghost gunner with a blunderbuss, a powder keg on his back and a wooden leg."""
    mist = lambda i, j, k: SPECTRE_LIGHT if (i + j * 3 + k) % 9 else SPECTRE_MID
    cloth = lambda i, j, k: SPECTRE_LIGHT if (i + 20) % 6 < 3 else SPECTRE_DARK
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 4, 12, ramp([(6, SPECTRE_DEEP), (9, SPECTRE_DARK), (99, GHOST_COAT)], .4))
    for i in range(1, 8):  # fades into shreds
        for j in (-3, 3):
            hang(leg, i, j, 3, (i * 3 + j) % 4, SPECTRE_DEEP)
    parts["LeftLeg"] = (leg, (4, 0, 12))
    peg = {}
    box(peg, -8, -2, -3, 3, 8, 12, GHOST_COAT)
    box(peg, -7, -3, -2, 2, 6, 8, LEATHER)
    disc(peg, 1.6, 0, 6, lambda i, j, k: WOOD_LIGHT if k % 3 else WOOD_MID, (-5, 0))
    parts["RightLeg"] = (peg, (-5, 0, 12))
    torso = {}
    ellipsoid(torso, (0, 0, 20), (10, 8, 10), cloth)
    for (i, j, k) in list(torso):  # waistcoat
        if abs(i + .5) > 4.5 or j > 0:
            torso[(i, j, k)] = GHOST_COAT if (i + k) % 7 else GHOST_COAT_DARK
    for n in range(40):  # belt and bandolier
        a = n * math.tau / 40
        ellipsoid(torso, (math.cos(a) * 9.2, math.sin(a) * 7.6, 15), (1.2, 1.2, 1.6), lambda i, j, k: LEATHER)
        if math.sin(a) < .2:
            ellipsoid(torso, (math.cos(a) * 9, math.sin(a) * 8, 21 + math.cos(a) * 7), (1.1, 1.1, 1.4), lambda i, j, k: LEATHER)
    box(torso, -2, 1, -10, -8, 13, 17, BRASS)
    for i, k in ((-5, 18), (-2, 20), (1, 22), (4, 25)):  # cartridges
        box(torso, i, i, -10, -9, k, k + 2, BRASS)
    for k in range(13, 29):  # powder keg
        r = 5.4 + math.sin((k - 13) / 15 * math.pi) * 1.2
        disc(torso, r, k, k, IRON if k in (15, 16, 25, 26) else (lambda i, j, kk: WOOD_MID if (i + j) % 4 else WOOD_DARK), (0, 11))
    tube(torso, [(0, 11, 29, .9), (2, 11, 33, .8), (4, 12, 34, .8)], lambda i, j, k: ROPE)
    ellipsoid(torso, (5, 12, 35), (1.5, 1.5, 1.5), lambda i, j, k: SPECTRE_GLOW)
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    ellipsoid(head, (0, -2, 35), (6.5, 6.3, 6.5), mist)
    front = front_of(head)
    for n, i in enumerate(range(-6, 6)):  # braided beard
        box(head, i, i, -8, -5, 29 - (0, 1, 3, 5, 4, 7, 7, 4, 5, 3, 1, 0)[n], 31, SPECTRE_DARK if n % 3 else SPECTRE_DEEP)
    for i in range(-3, 3):
        head[(i, -9, 31)] = MOUTH
        head[(i, -9, 32)] = SPECTRE_LIGHT if i % 2 else MOUTH
    disc(head, 6.8, 38, 39, RED, (0, -2)), disc(head, 6.2, 40, 41, RED, (0, -2)), disc(head, 4.5, 42, 42, RED, (0, -2))  # bandana
    for i, j in ((-4, -7), (0, -8), (4, -6), (-6, -2), (6, 0)):
        for p in ((i, j, 39), (i, j - 1, 39)):
            if p in head:
                head[p] = FOAM
    box(head, 6, 8, 2, 3, 36, 39, RED), hang(head, 8, 3, 36, 6, RED), hang(head, 7, 4, 36, 4, PARKA_DARK)
    for i in range(1, 5):  # eye patch
        for k in (34, 35, 36, 37):
            head[(i, front.get((i, k), -8) - 1, k)] = IRON_DARK
    for p in ((-7, -2, 31), (-7, -2, 30), (-8, -2, 30)):
        head[p] = BRASS
    eyes = {}
    for i in (-4, -3, -2):
        for k in (34, 35, 36):
            head[(i, front[(i, k)], k)] = SPECTRE_DEEP
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    parts["Head"] = (head, (0, 0, 29))
    parts["Eyes"] = (eyes, (0, 0, 29))
    left = {}
    tube(left, [(10, 0, 25, 2.6), (12, -6, 20, 2.4), (5, -15, 20, 2.1)], cloth)
    ellipsoid(left, (2, -17, 20), (2.6, 2.6, 2.6), mist)
    parts["LeftArm"] = (left, (10, 0, 25))
    right = {}
    tube(right, [(-10, 0, 25, 2.6), (-13, -2, 19, 2.4), (-8, -9, 19, 2.1)], cloth)
    ellipsoid(right, (-6, -11, 19), (2.6, 2.6, 2.6), mist)
    tube(right, [(-9, -4, 18, 2), (-5, -12, 21, 1.6)], lambda i, j, k: WOOD_MID if (i + j) % 4 else WOOD_DARK)  # blunderbuss
    for n in range(17):
        j = -13 - n
        r = 1.8 if n < 9 else 1.8 + (n - 8) * .45
        ring_y(right, (-4, 22), 0 if n < 12 else r - 1.7, r, j, j, BRASS if n in (0, 1, 8, 15, 16) else COPPER_MID)
    ring_y(right, (-4, 22), 0, 3, -25, -24, SPECTRE_GLOW)
    box(right, -5, -4, -14, -12, 24, 26, IRON)
    parts["RightArm"] = (right, (-10, 0, 25))
    return parts


ROLES = [
    ("DrownedSailor", drowned_sailor, VOXEL), ("Eel", eel, VOXEL), ("AnchorBearer", anchor_bearer, VOXEL),
    ("GhostSailor", ghost_sailor, VOXEL), ("GhostGunner", ghost_gunner, VOXEL),
]
