# The boss of Schrootexpeditie area 3: De Proefreus, a failed experiment, a giant mutated soldier in a
# torn hazmat suit. Same rules as boss_shapes_exp_a.py: voxels of 0.6 studs, glowing weak points Core
# (the mutated heart showing through the torn suit), LeftVent and RightVent (chemical canisters on his
# shoulders) and Eyes.
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from theme_shapes_a2 import disc
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


def test_giant():
    """De Proefreus: a cracked gas mask, a lumpy mutated body bursting out of a yellow lab suit."""
    flesh = mottle(PR_FLESH_DARK, PR_FLESH, PR_FLESH_LIGHT, 2.4)
    suit = lambda i, j, k: PR_SUIT_DARK if (i * 7 + j * 3 + k * 5) % 19 == 0 or k % 8 == 0 else PR_SUIT
    steel = lambda i, j, k: PR_STEEL_LIGHT if (i * 5 + j + k * 3) % 11 == 0 else (PR_STEEL_DARK if (i + j * 3 + k) % 7 == 0 else PR_STEEL)
    hazard = lambda i, j, k: PR_BLACK if ((i + k) // 2) % 2 else PR_SUIT

    def torn(base):
        """Suit with holes where mutated flesh bulges through."""
        def fn(i, j, k):
            n = math.sin(i / 2.2 + k / 3.1) + math.sin(j / 2.6 - k / 2.4 + 1.3)
            return flesh(i, j, k) if n > 1.05 else base(i, j, k)
        return fn

    parts = {}
    leg = {}
    tube(leg, [(9, 0, 25, 5.6), (10, -1, 13, 5.2), (10, -2, 4, 5)], torn(suit))
    loft(leg, [(0, 10, -3, 6, 8), (4, 10, -3, 6, 8)], lambda i, j, k: PR_BOOT, 4)
    box(leg, 5, 15, -12, -11, 0, 2, lambda i, j, k: PR_BONE)  # bone claws through the boot
    both(parts, "Leg", leg, (9, 0, 25))

    torso = {}
    loft(torso, [(24, 0, 0, 14, 9), (32, 0, -1, 17, 11), (42, 0, -1, 18, 11), (49, 0, 1, 15, 9)], torn(suit), 3)
    ellipsoid(torso, (9, 2, 44), (7, 7, 6), flesh)  # a lump on one shoulder
    for k in (24, 25):
        for (i, j, kk) in [p for p in torso if p[2] == k]:
            torso[(i, j, kk)] = hazard(i, j, kk)
    for i in range(-8, 8):  # the suit is torn open over the heart
        for k in range(31, 44):
            if math.hypot(i + .5, (k - 37.5) * .9) < 7.5:
                j = -12
                torso[(i, j, k)] = flesh(i, j, k)
                torso.pop((i, j - 1, k), None)
    for i, k in ((-7, 33), (-6, 42), (6, 32), (7, 41)):  # veins round the hole
        torso[(i, -13, k)] = PR_VEIN
    core = {}
    ellipsoid(core, (0, -13, 37), (4.4, 2, 4.4), lambda i, j, k: PR_CORE_GLOW)
    vent = {}
    ring_y(vent, (13, 49), 0, 3, -12, -10, lambda i, j, k: PR_VENT_GLOW)
    for s in (-1, 1):  # chemical canisters on the shoulders, tubes into his back
        i = 13 * s
        ring_y(torso, (i, 49), 3, 4.6, -12, -9, steel)
        tube(torso, [(i, -8, 49, 3.6), (i, 2, 50, 3.6), (i, 6, 46, 2.6)], steel)
        tube(torso, [(i, 6, 46, 1), (i // 2, 11, 36, 1), (0, 10, 30, 1)], lambda a, b, c: PR_TUBE)
    box(torso, -6, 5, 9, 11, 28, 42, steel)  # oxygen pack on the back
    box(torso, -4, 3, 12, 12, 30, 40, PR_BLACK)
    box(torso, -2, 1, 12, 12, 36, 37, PR_TAG)  # "proef 07"
    for (i, j, k) in ((-12, -8, 30), (-14, -6, 40), (11, -9, 28)):
        hang(torso, i, j, k, 4, PR_GOO)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 26))
    parts["Core"] = (core, (0, 0, 26))
    parts["LeftVent"] = (vent, (0, 0, 26))
    parts["RightVent"] = (mirror(vent), (0, 0, 26))

    head = {}
    loft(head, [(49, 0, -3, 6.4, 6), (55, 1, -3, 7.6, 6.8), (61, 2, -3, 6.6, 6)], flesh, 2.6)  # lopsided skull
    loft(head, [(58, 0, -4, 7.4, 6.6), (63, 0, -4, 5, 4.6)], lambda i, j, k: PR_SUIT, 3)  # hood
    box(head, -5, 4, -11, -9, 49, 55, PR_MASK)  # gas mask
    for s in (-1, 1):  # big round lenses, one cracked
        ring_y(head, (3 * s - (s < 0), 56), 2, 3, -11, -10, PR_STEEL_DARK)
    disc(head, 2.2, 47, 50, PR_MASK_FILTER, (0, -12))
    box(head, -1, 0, -14, -13, 47, 49, PR_STEEL_DARK)
    eyes = {}
    ring_y(eyes, (3, 56), 0, 2, -11, -11, lambda i, j, k: PR_EYE_GLOW)
    ring_y(eyes, (-4, 56), 0, 2, -11, -11, lambda i, j, k: PR_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -2, 49))
    parts["Eyes"] = (eyes, (0, -2, 49))

    left = {}  # a huge mutated arm with bone claws
    tube(left, [(19, 0, 45, 6.2), (24, -2, 34, 5.8), (26, -5, 25, 5.4)], flesh)
    ellipsoid(left, (19, 0, 47), (6, 6, 4), torn(suit))
    ellipsoid(left, (26, -6, 22), (6.4, 6.4, 5.6), flesh)  # fist
    for n, (di, dk) in enumerate(((-4, 0), (0, 2), (4, 0))):  # bone claws
        tube(left, [(26 + di, -10, 20 + dk, 1.3), (26 + di, -16, 17 + dk, 1), (26 + di, -19, 20 + dk, .7)], lambda i, j, k: PR_BONE)
    for (i, j, k) in ((23, -3, 38), (27, -4, 30), (21, 2, 42)):
        ellipsoid(left, (i, j, k), (2, 2, 2), lambda a, b, c: PR_PUSTULE_GLOW)  # glowing blisters
    parts["LeftArm"] = (left, (19, 0, 43))

    right = {}  # an arm grown into a lab sprayer, a canister on the wrist
    tube(right, [(-19, 0, 45, 5.6), (-23, -3, 36, 5), (-24, -6, 29, 4.6)], torn(suit))
    ellipsoid(right, (-19, 0, 47), (6, 6, 3.8), suit)
    tube(right, [(-24, -6, 29, 3.4), (-24, -14, 27, 2.6), (-24, -20, 27, 2.2)], steel)
    ring_y(right, (-24, 27), 1, 2.6, -22, -21, PR_BLACK)
    ring_y(right, (-24, 27), 0, 1, -22, -22, lambda i, j, k: PR_SPRAY_GLOW)
    tube(right, [(-28, -2, 30, 2.6), (-28, -9, 30, 2.6)], lambda i, j, k: PR_CANISTER)  # chemical canister
    box(right, -29, -27, -10, -9, 33, 33, PR_STEEL_DARK)
    parts["RightArm"] = (right, (-19, 0, 43))
    return parts


ROLES = [("TestGiant", test_giant, VOXEL)]
