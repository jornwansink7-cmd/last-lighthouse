# The lobby: the ghost of an old fisherman who sits on a crate by the door of the lighthouse. You talk
# to him to restore the island (lobby/client/GhostFisher, UpgradeMenuController).
# Same colours as the smithy (set Smithy), so its texture fits. Front is -Y, Roblox x = -i, floor on Z=0.
import math

import voxel_kit as kit
from boss_shapes_b1 import carve, loft
from voxel_kit import box, ellipsoid, tube

globals().update(kit.COLORS)

FISHER = 0.14


def spirit(i, j, k):
    if math.sin(i * .5 + k * .35) + math.sin(j * .6 - k * .4) > 1:
        return SM_SPIRIT_LIGHT
    return SM_SPIRIT_DARK if math.sin(i * .4 - k * .5 + 2) + math.sin(j * .5) > 1.1 else SM_SPIRIT


def coat(i, j, k):
    """His oilskin coat, ghostly: dark with lighter seams."""
    if k % 7 == 0:
        return SM_SPIRIT
    return SM_SPIRIT_DEEP if (i * 3 + k) % 11 == 0 else SM_SPIRIT_DARK


def skin(i, j, k):
    return SM_SPIRIT_LIGHT if (i * 3 + j * 5 + k) % 7 else SM_SPIRIT


def crate():
    vox = {}
    plank = lambda i, j, k: SM_TIMBER_DARK if k % 4 == 0 else (SM_TIMBER if (i + j) % 9 else SM_TIMBER_LIGHT)
    box(vox, -9, 8, -7, 6, 0, 15, plank)
    for i in (-9, 8):  # corner posts and iron bands
        for j in (-7, 6):
            box(vox, i, i, j, j, 0, 15, SM_TIMBER_DARK)
    for k in (3, 12):
        for (i, j) in [(i, j) for i in range(-9, 9) for j in range(-7, 7) if i in (-9, 8) or j in (-7, 6)]:
            vox[(i, j, k)] = SM_IRON_DARK
    for n, (i, j) in enumerate(((-6, -8), (3, -8), (-2, 7))):  # a coil of rope and a lantern beside it
        vox[(i, j, 1)] = SM_LEATHER
    ellipsoid(vox, (13, -2, 1.5), (3.4, 3.4, 1.6), lambda i, j, k: SM_LEATHER if (i + j) % 3 else SM_LEATHER_DARK,
              keep=lambda i, j, k: math.hypot(i + .5 - 13, j + .5 + 2) > 1.6)
    box(vox, -14, -12, -3, -1, 0, 4, SM_IRON_DARK)
    box(vox, -14, -12, -3, -1, 5, 5, SM_BRASS)
    box(vox, -13, -13, -2, -2, 1, 3, SM_EMBER_GLOW)  # a lantern that still burns
    return vox


def fisher():
    torso = {}
    # sitting on the crate (top at k 16): hips, then the body leaning forward a little
    loft(torso, [(16, 0, 1, 7, 5.6), (22, 0, .6, 7.8, 5.6), (30, 0, 0, 8.6, 5.8), (35, 0, .4, 8.2, 5.2), (37, 0, .6, 5, 3.6)], coat, 2.4)
    for k in range(17, 35):  # buttons and the front seam
        torso[(0, -6, k)] = SM_BRASS if k % 5 == 0 else SM_SPIRIT_DEEP
    for s in (-1, 1):  # the legs: thighs forward over the edge, shins down, big boots
        i = 3.6 * s
        tube(torso, [(i, 0, 17.5, 3), (i, -9, 17, 2.8)], coat)
        tube(torso, [(i, -9, 17, 2.6), (i, -10, 4, 2.4)], coat)
        box(torso, round(i) - 3, round(i) + 2, -14, -7, 0, 3, SM_LEATHER_DARK)
        box(torso, round(i) - 3, round(i) + 2, -14, -7, 4, 4, SM_LEATHER)
    for (i, j, k) in ((6, -3, 11), (-6, -2, 9), (2, 4, 13)):  # his ghostly tail: wisps under the crate
        tube(torso, [(i, j, k, 1.3), (i * 1.3, j + 2, k - 6, .6)], spirit)
    head = {}
    ellipsoid(head, (0, -.5, 42), (5, 4.8, 5.2), skin)
    for s in (-1, 1):  # eye sockets, brows
        i0 = 1 if s > 0 else -3
        box(head, i0, i0 + 1, -5, -4, 42, 43, SM_SPIRIT_DEEP)
        tube(head, [(1 * s, -5.4, 44.5, .9), (3.8 * s, -4.8, 45, .9)], lambda i, j, k: SM_BEARD)
    ellipsoid(head, (0, -5.6, 41), (1.4, 1.6, 1.5), lambda i, j, k: SM_SPIRIT)  # nose
    for n, i in enumerate(range(-5, 6)):  # a short, wide sea beard
        length = 6 - abs(i) * .5 + n % 2
        tube(head, [(i, -3.6 + abs(i) * .3, 39.5, 1.4), (i * .9, -5.6 + abs(i) * .25, 39.5 - length, 1.1)],
             (lambda i, j, k: SM_BEARD) if n % 3 else (lambda i, j, k: SM_BEARD_DARK))
    # the sou'wester: a round crown and a brim that is long at the back
    hat = lambda i, j, k: SM_CLOTH_DARK if (i + k) % 6 == 0 else SM_CLOTH
    loft(head, [(45, 0, .2, 5.6, 5.4), (49, 0, .4, 4.8, 4.6), (50, 0, .4, 3, 3)], hat)
    for i in range(-8, 8):
        for j in range(-8, 12):
            r = 7.4 if j < 0 else 7.4 + j * .35
            if math.hypot(i + .5, (j + .5) * (7.4 / r)) < 7.4 and not math.hypot(i + .5, j - .1) < 4.6:
                head[(i, j, 45 - (1 if j > 6 else 0))] = SM_CLOTH_DARK if (i * j) % 7 == 0 else SM_CLOTH
    tube(head, [(-5, 0, 45, .7), (-5.5, -1.5, 39, .6)], lambda i, j, k: SM_LEATHER_DARK)  # chin strap
    tube(head, [(5, 0, 45, .7), (5.5, -1.5, 39, .6)], lambda i, j, k: SM_LEATHER_DARK)
    eyes = {}
    for i0 in (1, -2):
        box(eyes, i0, i0, -6, -5, 42, 43, SM_SPIRIT_GLOW)
    carve(head, eyes)
    for s in (-1, 1):  # a big moustache that curls up at the ends (no pipe: no tobacco in this game)
        tube(head, [(.8 * s - .3, -6.6, 39.4, 1), (3.4 * s - .3, -6.2, 38.6, 1), (5.4 * s - .3, -5, 39.6, .7)],
             lambda i, j, k: SM_BEARD_DARK if (i + k) % 4 == 0 else SM_BEARD)
    # right arm (Roblox left of him): holds the fishing rod over his knee
    right = {}
    tube(right, [(-8.6, 0, 34, 3), (-10, -3, 27, 2.6), (-7, -8, 23, 2.4)], coat)
    ellipsoid(right, (-6, -10, 22.5), (2.2, 2.2, 2.2), skin)
    tube(right, [(-6, -6, 20, 1), (-6, -12, 24, 1), (-8, -30, 36, 1), (-9, -42, 42, .9)], lambda i, j, k: SM_TIMBER_LIGHT)
    box(right, -7, -5, -16, -14, 25, 26, SM_IRON)  # the reel
    tube(right, [(-9, -42, 42, .8), (-9.4, -44, 26, .8)], lambda i, j, k: SM_SPIRIT_LIGHT)  # the line, down to the ground
    # left arm: resting on his knee
    left = {}
    tube(left, [(8.6, 0, 34, 3), (9.6, -3, 27, 2.6), (6, -8, 22, 2.4)], coat)
    ellipsoid(left, (4.6, -10, 21), (2.2, 2.2, 2.2), skin)
    carve(torso, right, left)
    carve(torso, head)
    return {"Torso": (torso, (0, 0, 16)), "Head": (head, (0, 0, 38)), "Eyes": (eyes, (0, 0, 38)),
            "LeftArm": (left, (8.6, 0, 34)), "RightArm": (right, (-8.6, 0, 34)), "Crate": (crate(), (0, 0, 0))}


ROLES = [("GhostFisher", fisher, FISHER)]
