# The enemies of Schrootexpeditie area 1, the abandoned suburb: Buurtbewoner (Walker), Straathond
# (Runner), Tuinman (Spitter), Vuilniszakman (Exploder), Agent (ShieldBearer) and Vuilnisman (Giant).
# Same rules as story_shapes_a1.py (front = -j, +i = the enemy's left, k up, joints in voxels);
# the colours come from voxel_kit.STORY_COLORS["ExpeditionA"].
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, disc, shield_cracks
from voxel_kit import box, ellipsoid, front_of, hang, mirror, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def skin(i, j, k):
    n = (i * 5 + j * 3 + k * 7) % 13
    return EX_SKIN_DARK if n == 0 else (EX_SKIN_LIGHT if n > 7 else EX_SKIN_MID)


# --- Walker: Buurtbewoner --------------------------------------------------------------------------
def resident():
    """A neighbour in a pink bathrobe and slippers, curlers still in, a coffee mug in one hand."""
    robe = lambda i, j, k: EX_ROBE_DARK if (i * 3 + k * 5) % 17 == 0 else (EX_ROBE_LIGHT if (i + k) % 6 < 2 else EX_ROBE_MID)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, skin)
    box(leg, 1, 6, -6, 2, 0, 2, EX_SLIPPER)
    box(leg, 3, 4, -7, -6, 2, 3, EX_SLIPPER_DARK)  # pompom
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, robe)
    box(torso, -8, 7, -5, 4, 8, 13, robe)  # the robe hangs over the knees
    for i in range(-8, 8):
        hang(torso, i, -5, 8, (i * 5) % 3, EX_ROBE_DARK)
    for k in range(20, 31):  # nightgown in the V of the robe
        half = (k - 18) // 3
        box(torso, -half - 1, half, -5, -5, k, k, EX_GOWN)
    box(torso, -8, 7, -5, 4, 17, 18, EX_ROBE_DARK)  # belt
    box(torso, 2, 4, -6, -6, 15, 18, EX_ROBE_DARK)
    box(torso, -6, -3, -5, -5, 12, 15, EX_ROBE_LIGHT)  # pocket
    for i, j, k in ((5, -4, 22), (6, -4, 23), (-6, -4, 26), (4, 3, 19), (-3, 3, 24)):  # stains and holes
        torso[(i, j, k)] = EX_COFFEE
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 40, skin)
    box(head, -4, 3, -7, -7, 31, 33, EX_MOUTH)
    for i in (-3, 0, 2):
        head[(i, -7, 33)] = EX_TOOTH
    box(head, -6, 5, -5, 5, 38, 41, EX_HAIR)
    box(head, -6, 5, 5, 5, 31, 41, EX_HAIR)
    for i in (-5, -2, 1, 4):  # curlers
        for j in (-4, -1, 2):
            box(head, i - 1, i, j, j + 1, 42, 43, EX_CURLER if (i + j) % 2 else EX_CURLER_PINK)
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 36, 37)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -12, 2, 25, 30, robe)
    box(left, 8, 10, -16, -13, 26, 28, skin)
    for i in (7, 9, 11):
        box(left, i, i, -20, -17, 26, 26, skin)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, robe)
    box(right, -11, -9, -4, 1, 15, 17, skin)
    disc(right, 2.6, 10, 15, lambda i, j, k: EX_MUG if k < 15 else EX_COFFEE, (-10, -6))  # the mug
    box(right, -13, -13, -7, -5, 11, 13, EX_MUG)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Runner: Straathond ----------------------------------------------------------------------------
def stray_dog():
    """A skinny stray with its ribs showing, a torn red collar and bared teeth."""
    def fur(i, j, k):
        n = (i * 5 + j * 3 + k * 7) % 11
        if k < 9 and n < 6:
            return EX_FUR_PALE
        return EX_FUR_DARK if n < 2 or k > 18 else (EX_FUR_LIGHT if n > 7 else EX_FUR_MID)

    body = {}
    ellipsoid(body, (0, 3, 13), (5, 9, 5), fur)
    ellipsoid(body, (0, -6, 14), (5.6, 5, 6), fur)  # chest
    for j in (-6, -3, 0, 3):  # ribs
        for (i, jj, k) in list(body):
            if jj == j and 9 < k < 16 and abs(i) > 3:
                body[(i, jj, k)] = EX_FUR_DARK
    for i, j in ((3, 5), (-4, -1), (2, -7)):  # bald, scabby patches
        for (a, b, k) in list(body):
            if abs(a - i) + abs(b - j) < 2 and k > 15:
                body[(a, b, k)] = EX_SCAB
    head = {}
    ellipsoid(head, (0, -13, 18), (4.2, 4.6, 4.2), fur)
    for n in range(6):  # snout
        half = 3 - n // 3
        box(head, -half, half - 1, -17 - n, -17 - n, 14, 18 - n // 3, EX_FUR_MID if n < 3 else EX_FUR_PALE)
    box(head, -1, 0, -23, -23, 17, 17, EX_NOSE)
    box(head, -2, 1, -22, -17, 13, 13, EX_MOUTH)
    for i in (-2, 1):
        box(head, i, i, -21, -21, 13, 14, EX_TOOTH)
        box(head, i, i, -18, -18, 13, 14, EX_TOOTH)
    for s in (-1, 1):  # ears, one torn
        for n in range(5):
            w = 2 - n // 2
            x = 3 if s > 0 else -4
            if not (s < 0 and n > 2):
                box(head, x - w + 1 if s > 0 else x, x + w - 1 if s > 0 else x + w - 1, -12, -11, 21 + n, 21 + n, EX_FUR_DARK)
    ring_y(head, (0, 14), 3, 4.6, -9, -8, EX_COLLAR)  # collar
    box(head, -1, 0, -11, -11, 9, 10, EX_TAG)
    eyes = {}
    for i in (-3, 2):
        eyes[(i, -17, 19)] = EYE
        eyes[(i, -17, 20)] = EYE
    parts = {"Body": (body, (0, 0, 11)), "Head": (head, (0, -9, 15)), "Eyes": (eyes, (0, -9, 15))}
    fore = {}
    tube(fore, [(4, -7, 11, 1.8), (4, -8, 6, 1.4), (4, -9, 1.5, 1.2)], fur)
    box(fore, 3, 5, -11, -8, 0, 1, EX_FUR_DARK)
    both(parts, "FrontLeg", fore, (4, -7, 11))
    hind = {}
    ellipsoid(hind, (4, 8, 11), (2.4, 3.6, 3.8), fur)
    tube(hind, [(4, 9, 8, 1.5), (4, 11, 4, 1.2), (4, 10, 1.5, 1.2)], fur)
    box(hind, 3, 5, 7, 10, 0, 1, EX_FUR_DARK)
    both(parts, "BackLeg", hind, (4, 8, 12))
    tail = {}
    tube(tail, [(0, 11, 16, 1.3), (0, 15, 19, 1), (0, 18, 18, .8)], lambda i, j, k: EX_FUR_DARK if (j + k) % 3 else EX_FUR_MID)
    parts["Tail"] = (tail, (0, 11, 16))
    return parts


# --- Spitter: Tuinman ------------------------------------------------------------------------------
def gardener():
    """A gardener in overalls and a straw hat; sprays poison from the tank on his back."""
    overall = lambda i, j, k: EX_OVERALL_DARK if (i + k) % 9 == 0 else EX_OVERALL
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, overall)
    box(leg, 1, 6, -6, 2, 0, 2, EX_BOOT)
    box(leg, 1, 6, -3, 2, 3, 4, EX_BOOT)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, lambda i, j, k: EX_SHIRT if k > 22 and abs(i + .5) > 3.5 else (EX_CHECK if (i + k) % 4 == 0 and k > 22 else overall(i, j, k)))
    box(torso, -4, 3, -5, -5, 18, 25, overall)  # bib with a pocket
    box(torso, -2, 1, -6, -6, 20, 22, EX_OVERALL_DARK)
    for i in (-4, 3):
        box(torso, i, i, -5, -5, 25, 30, EX_OVERALL_DARK)  # straps
        torso[(i, -6, 25)] = EX_TANK
    for j in range(4, 11):  # spray tank on his back
        for k in range(16, 31):
            for i in range(-6, 6):
                if math.hypot(i + .5, (j - 7) * 1.1) < 5.2:
                    torso[(i, j, k)] = EX_TANK if k not in (19, 27) else EX_TANK_DARK
    box(torso, -1, 0, 6, 7, 31, 33, EX_TANK_DARK)  # pump handle
    box(torso, -3, 2, 6, 7, 33, 33, EX_TANK_DARK)
    tube(torso, [(-5, 6, 18, 1), (-9, 3, 17, 1), (-10, 0, 19, 1)], lambda i, j, k: EX_HOSE if (j + k) % 3 else EX_HOSE_DARK)
    box(torso, -5, -2, 9, 11, 22, 24, EX_SPRAY_GLOW)  # warning sticker that glows a bit
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 39, skin)
    box(head, -3, 2, -7, -7, 31, 32, EX_MOUTH)
    box(head, -5, 4, -7, -6, 30, 31, EX_HAIR)  # stubble
    for k, r in ((40, 9.4), (41, 9), (42, 5.4), (43, 5.2), (44, 5), (45, 4.4)):  # straw hat
        disc(head, r, k, k, lambda i, j, kk: EX_STRAW_DARK if (i * 3 + j) % 5 == 0 or kk == 42 else EX_STRAW)
    for p in [p for p in head if p[2] == 40 and math.hypot(p[0] + .5, p[1] + .5) > 8 and (p[0] + p[1]) % 3 == 0]:
        head.pop(p)  # a frayed brim
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 35, 36)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -3, 2, 18, 30, lambda i, j, k: EX_SHIRT if k > 22 else EX_CHECK)
    box(left, 8, 10, -2, 1, 14, 17, EX_GLOVE)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    tube(right, [(-10, 0, 28, 2.2), (-11, -6, 26, 2), (-11, -10, 26, 1.8)], lambda i, j, k: EX_SHIRT)
    box(right, -12, -10, -13, -11, 25, 27, EX_GLOVE)
    box(right, -11, -11, -26, -12, 27, 27, EX_TANK_DARK)  # spray wand
    tube(right, [(-11, -12, 26, .8), (-10, -6, 22, .8), (-10, 0, 19, .8)], lambda i, j, k: EX_HOSE)
    box(right, -12, -10, -28, -27, 26, 28, EX_SPRAY_GLOW)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Exploder: Vuilniszakman -----------------------------------------------------------------------
def bag_man():
    """A zombie wrapped in bin bags, swollen with rot; the glowing knot on top is the fuse."""
    def bag(i, j, k):
        n = (i * 7 + j * 3 + k * 5) % 17
        return EX_BAG_SHINE if n == 0 else (EX_BAG_LIGHT if n < 5 else EX_BAG)

    body = {}
    ellipsoid(body, (0, 0, 15), (10, 9, 10), bag)
    ellipsoid(body, (6, 3, 22), (5, 5, 5), lambda i, j, k: EX_BAG_GREEN if (i + k) % 7 else EX_BAG_LIGHT)
    ellipsoid(body, (-6, 4, 9), (5, 5, 4.4), bag)
    ellipsoid(body, (0, -2, 26), (6.2, 6, 6), bag)  # the bag over the head
    front = front_of(body)
    for i in range(-4, 4):  # a hole torn in the bag, the face shows
        for k in range(24, 30):
            if math.hypot(i + .5, k - 26.5) < 3.6:
                j = front.get((i, k))
                if j is not None:
                    body[(i, j, k)] = EX_GASKIN if (i + k) % 5 else EX_SKIN_DARK
    for i in (-2, 1):
        body[(i, front[(i, 25)], 25)] = EX_MOUTH
    for x, z, c in ((7, 13, EX_TRASH), (8, 12, EX_TRASH), (-8, 18, EX_CAN), (-8, 19, EX_CAN), (3, 7, EX_TRASH_RED), (4, 7, EX_TRASH_RED)):
        j = front.get((x, z))
        if j is not None:
            body[(x, j - 1, z)] = c
    for (i, j, k) in list(body):  # flies and drips
        if (i * 13 + j * 7 + k * 11) % 97 == 0:
            body[(i, j - 1, k + 1)] = EX_FLY
    for i, j, n in ((-5, -6, 4), (4, -6, 3), (-2, 5, 5)):
        hang(body, i, j, 6, n, EX_ROT)
    eyes = {}
    for i in (-2, 1):
        j = front[(i, 27)]
        eyes[(i, j - 1, 27)] = EYE
    fuse = {}
    tube(fuse, [(0, -1, 32, 1.8), (0, -1, 34, 1.4), (1, -1, 37, .9), (-1, 0, 38, .8)], lambda i, j, k: EX_ROT_GLOW)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8)), "Fuse": (fuse, (0, -1, 31))}
    leg = {}
    box(leg, 2, 6, -2, 2, 2, 8, lambda i, j, k: EX_GASKIN if k > 5 else EX_BAG)
    box(leg, 1, 7, -5, 2, 0, 2, EX_BOOT)
    both(parts, "Leg", leg, (4, 0, 8))
    arm = {}
    tube(arm, [(9, 0, 19, 2.4), (13, -3, 15, 2.2), (13, -8, 13, 2)], lambda i, j, k: EX_GASKIN if k < 16 else bag(i, j, k))
    for i in (11, 13, 15):
        box(arm, i, i, -12, -10, 12, 13, EX_GASKIN)
    both(parts, "Arm", arm, (9, 0, 19))
    return parts


# --- ShieldBearer: Agent ---------------------------------------------------------------------------
def riot_cop():
    """A police officer in riot gear, helmet visor cracked, behind a big see-through shield."""
    uni = lambda i, j, k: EX_UNIFORM_DARK if (i + k) % 11 == 0 else EX_UNIFORM
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, uni)
    box(leg, 1, 6, -6, 2, 0, 3, EX_BOOT)
    box(leg, 1, 6, -4, -4, 7, 10, EX_VEST)  # knee pad
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, uni)
    box(torso, -8, 7, -5, 4, 18, 29, EX_VEST)  # vest
    box(torso, -8, 7, -6, -6, 23, 24, EX_POLICE_WHITE)
    box(torso, 2, 4, -6, -6, 26, 28, EX_BADGE)
    box(torso, -8, 7, -5, 4, 14, 15, EX_VEST)  # belt
    box(torso, 5, 7, -6, -4, 13, 15, EX_VEST)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 38, skin)
    box(head, -3, 2, -7, -7, 31, 32, EX_MOUTH)
    for k in range(36, 45):  # helmet
        disc(head, 6.4 if k < 43 else 5, k, k, EX_HELMET, (0, -1))
    for i in range(-6, 6):  # visor, pushed up and cracked
        for k in range(38, 43):
            head[(i, -8, k)] = EX_VISOR if (i * 3 + k) % 7 else EX_VISOR_LIGHT
    box(head, -6, 5, -7, 5, 35, 35, EX_HELMET)
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 35, 36)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -8, 2, 24, 30, uni)
    box(left, 8, 10, -11, -9, 24, 27, EX_GLOVE)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, uni)
    box(right, -11, -9, -2, 1, 15, 17, EX_GLOVE)
    box(right, -11, -10, -2, -1, 3, 16, EX_BATON)  # baton
    parts["RightArm"] = (right, (-10, 0, 28))
    shield = {}
    for i in range(-12, 12):
        for k in range(1, 36):
            if (i in (-12, 11)) or k in (1, 35):
                c = EX_SHIELD_DARK
            elif 11 < k < 15:
                c = EX_POLICE_WHITE if (i + 13) % 4 else EX_SHIELD_DARK  # "POLITIE" band
            elif 24 < k < 33 and -8 < i < 7:
                c = EX_SHIELD_LIGHT  # window
            else:
                c = EX_SHIELD if (i * 5 + k * 3) % 19 else EX_SHIELD_LIGHT
            box(shield, i, i, -14, -13, k, k, c)
    for i, k in ((-6, 9), (-5, 8), (4, 20), (5, 21), (6, 21), (-9, 27)):  # dents and scratches
        shield[(i, -15, k)] = EX_SHIELD_DARK
    parts["Shield"] = (shield, (0, -10, 17))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 17))
    return parts


# --- Giant: Vuilnisman -----------------------------------------------------------------------------
def bin_giant():
    """A huge refuse collector in a high-vis suit, a whole container strapped to his back."""
    hivis = lambda i, j, k: EX_REFLECT if k in (20, 27) else (EX_HIVIS_DARK if (i + k) % 7 == 0 else EX_HIVIS)
    parts = {}
    leg = {}
    box(leg, 2, 8, -3, 3, 3, 14, lambda i, j, k: EX_REFLECT if k == 8 else EX_HIVIS_DARK)
    box(leg, 1, 9, -7, 4, 0, 3, EX_BOOT)
    both(parts, "Leg", leg, (5, 0, 15))
    torso = {}
    box(torso, -10, 9, -5, 5, 15, 32, hivis)
    box(torso, -11, 10, -6, 6, 15, 16, EX_VEST)
    for j in range(6, 16):  # container on his back
        for k in range(12, 36):
            for i in range(-11, 11):
                edge = i in (-11, 10) or j in (6, 15) or k in (12, 35)
                if edge or (j == 15):
                    torso[(i, j, k)] = EX_DUMP_DARK if (k % 6 == 0 or edge and (i + k) % 3 == 0) else EX_DUMP_GREEN
    box(torso, -11, 10, 6, 16, 36, 37, EX_DUMP_LID)
    box(torso, -11, 10, 5, 5, 34, 36, EX_DUMP_LID)
    for i in (-10, 9):  # wheels
        ring_y(torso, (i, 11), 0, 1.6, 16, 17, EX_TIRE)
    for i in (-7, 6):  # straps
        box(torso, i, i + 1, -6, -6, 15, 32, EX_VEST)
    for (i, j, k) in ((-6, 7, 38), (-5, 8, 38), (3, 10, 38), (4, 9, 39), (0, 12, 38)):  # rubbish sticking out
        torso[(i, j, k)] = EX_TRASH if (i + j) % 2 else EX_BAG
    parts["Torso"] = (torso, (0, 0, 15))
    head = {}
    box(head, -5, 4, -7, 3, 33, 41, skin)
    box(head, -4, 3, -8, -8, 33, 35, EX_MOUTH)
    for i in (-3, -1, 1, 2):
        head[(i, -8, 35)] = EX_TOOTH
    box(head, -6, 5, -8, 4, 41, 43, EX_HIVIS)  # cap
    box(head, -5, 4, -11, -9, 41, 41, EX_HIVIS_DARK)
    eyes = eye_boxes((-4, -3, 2, 3), -8, -8, 38, 38)
    parts["Head"] = (head, (0, -2, 33))
    parts["Eyes"] = (eyes, (0, -2, 33))
    arm = {}
    box(arm, 10, 15, -4, 3, 19, 32, hivis)
    box(arm, 10, 16, -5, 4, 12, 18, EX_GLOVE)  # big gloves
    both(parts, "Arm", arm, (13, 0, 30))
    return parts


ROLES = [
    ("Resident", resident, VOXEL), ("StrayDog", stray_dog, VOXEL), ("Gardener", gardener, VOXEL),
    ("BagMan", bag_man, VOXEL), ("RiotCop", riot_cop, VOXEL), ("BinGiant", bin_giant, BIG),
]
