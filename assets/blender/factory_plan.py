# Floor plans of the buildings in the Schrootexpeditie factory (area 2), like outskirts_plan.py: the voxel
# models (expedition_map_shapes_b.py) and the collision blocks (tools/expedition_factory.py) are made from
# the same boxes. Adds itself to the shared PLANS and FURNITURE. Plain Python.
#
# On top of a Plan: decks = boxes (x0, x1, y0, y1, z0, z1) to walk on (stairs, catwalk); high = loot up
# there (kind, x, y, z, turn); lamps = hanging lamps (x, z).
from outskirts_plan import FLOOR, FURNITURE, PLANS, Plan

FURNITURE.update({
    "press": (6, 9, 7), "lathe": (8, 4, 3), "belt": (4, 3, 22), "robot": (8, 8, 8), "rack": (4, 9, 14), "boiler": (8, 9, 14),
    "locker": (8, 7, 1.5), "workbench": (8, 3.5, 3), "office": (6, 3, 3), "drums": (4, 4, 4), "coal": (8, 3, 7),
})


def plan(*args, decks=(), high=(), lamps=(), **kwargs):
    p = Plan(*args, **kwargs)
    p.decks, p.high, p.lamps = list(decks), list(high), list(lamps)
    return p


CATWALK = 8.5  # top of the walkway in the assembly hall
STAIRS = [(-28 + n, -27 + n, FLOOR, FLOOR + (n + 1) * .5, -17, -12) for n in range(16)]

FACTORY = {
    # presses and lathes; the roof fell in on the right and a tree grows there
    "MachineHall": plan(64, 40, 16, [("F", -18, 12, 0, 11), ("F", 18, 10, 0, 11), ("B", 2, 8, 0, 9), ("L", 0, 10, 0, 11)],
        [("F", 0, 14, 6, 13), ("B", -18, 18, 8, 13.5), ("B", 20, 16, 4, 13), ("R", 0, 20, 5, 13)],
        furniture=[("press", -24, -11, 0), ("press", -12, -11, 0), ("press", 0, -9, 0), ("press", -24, 7, 0), ("lathe", -8, 5, 0), ("lathe", 4, 6, 0), ("workbench", -8, -17.5, 0),
                   ("rubble", 23, -10, 0), ("rubble", 26, 6, 90), ("drums", -28.5, -17, 0)],
        loot=[("Crate", -18, -11, 10), ("Crate", -6, -14, 30), ("Crate", 13, -16, 0), ("Crate", -29, 15, 20), ("Pile", 17, -3, 0), ("Pile", -2, 12, 0), ("Wreck", 7, 13, 60)],
        rooms=[(-18, 14), (18, 13), (-18, -2), (-4, -2), (12, 0), (3, -15), (28, 14), (18, -15)], rise=0, ceiling=(-32, 12), lamps=[(-22, 0), (-4, 0)]),
    # the railway runs in at the front; two conveyor belts and a walkway along the back
    "AssemblyHall": plan(60, 36, 17, [("F", 0, 14, 0, 12), ("L", 6, 10, 0, 10), ("R", 6, 8, 0, 9)],
        [("F", -19, 14, 7, 14), ("F", 19, 14, 7, 14), ("B", -15, 20, 10.5, 14.5), ("B", 15, 20, 10.5, 14.5)],
        furniture=[("belt", -15, -5, 90), ("belt", 18.5, -5, 90), ("robot", 0, -6, 0), ("robot", 25, 14 - .5, 0), ("drums", -26, 14.5, 0), ("rack", -8, 10, 0)],
        loot=[("Crate", -14.5, 15, 15), ("Crate", 12, 15, 0), ("Pile", -20, 13, 0), ("Pile", 8, -15, 0), ("Wreck", 18, 2, 80)],
        rooms=[(7, 12), (6, 0), (-18, 1), (26, 5), (-24, 8), (5.8, -9), (18, -8.8), (-28, 1)], rise=5,
        decks=STAIRS + [(-12, 29, CATWALK - .5, CATWALK, -17, -10.5), (-12, 29, CATWALK, CATWALK + 2.5, -11, -10.5)]
              + [(x, x + 1, FLOOR, CATWALK - .5, -11.5, -10.5) for x in (-11, 2, 15, 28)],
        high=[("Crate", 0, CATWALK, -15.2, 0), ("Crate", 14, CATWALK, -15.2, 5), ("Crate", 27, CATWALK, -14.8, 0)], lamps=[(-15, 6), (15, 6)]),
    # racks, and the vault with the best scrap at the back; the boss waits outside
    "Warehouse": plan(52, 36, 16, [("F", 0, 14, 0, 12), ("R", 8, 8, 0, 9)], [("F", -17, 10, 8, 13), ("F", 17, 10, 8, 13), ("L", 2, 16, 9, 13)],
        inner=[("x", -7, -12, 12, 0), ("z", -12, -17, -7, None), ("z", 11.5, -17, -7, None)],
        furniture=[("rack", -22, 2, 0), ("rack", -13, 4, 0), ("rack", 13, 4, 0), ("rack", 21, -6, 0), ("pallet", -20, -13, 0), ("drums", 17, -14.5, 0)],
        loot=[("Crate", -17.5, 3, 10), ("Crate", -22, 12.5, 0), ("Crate", 23, 14.5, 25), ("Pile", -16, -12, 0), ("Crate", 0, -15, 0), ("Safe", -8.5, -14, 0), ("Safe", 8.5, -14, 0)],
        rooms=[(0, 12), (0, 0), (-17.5, -4), (17, -2), (0, -11), (19, 8)], rise=6, lamps=[(0, 6), (0, -12)]),
    "BoilerHouse": plan(28, 24, 13, [("F", 5, 6, 0, 9), ("R", -5, 5, 0, 8)], [("F", -6, 6, 4, 10), ("B", -6, 6, 5, 10), ("B", 6, 6, 5, 10), ("L", 0, 10, 5, 10)],
        furniture=[("boiler", -7, -3, 0), ("coal", 5, -8, 0)], loot=[("Pile", 10, 5, 0), ("Crate", -10, 8, 20)], rooms=[(5, 7), (4, 0), (-3, 8)], rise=5.5, lamps=[(3, 2)]),
    "Office": plan(26, 16, 10, [("F", -4, 5, 0, 7.5), ("B", 8, 4, 0, 7.5)], [("F", 4, 6, 3, 7), ("F", 10, 3, 3, 7), ("F", -10, 3, 3, 7), ("B", -6, 8, 3, 7), ("L", 0, 5, 3, 7)],
        inner=[("z", 1.5, -7, 7, 2)], furniture=[("office", -8, -4, 0), ("bookcase", -2, -6, 0), ("locker", 6, 6, 180), ("office", 8, 1, 90), ("couch", -9, 3, 90)],
        loot=[("Crate", 4, -4.5, 0), ("Pile", -10.5, -1, 0)], rooms=[(-4, 3), (4.5, 1), (8, -4.5)], upper=9, rise=0),
    "Workshop": plan(28, 20, 12, [("F", -6, 11, 0, 9.5), ("R", 4, 4.5, 0, 7.5)], [("F", 8, 8, 3.5, 8), ("B", -6, 8, 4, 8), ("L", 0, 7, 4, 8)],
        furniture=[("workbench", 4, -8, 0), ("workbench", -6, -8, 0), ("locker", 13 - .8, -4, 270), ("drums", 6, 6.5, 0)],
        loot=[("Wreck", -8, 0, 8), ("Crate", 0, -4, 15), ("Crate", 11, 7.5, 0)], rooms=[(-2, 7), (2, 1), (9, 2)], rise=5, lamps=[(0, 0)]),
    "GateHouse": plan(10, 10, 9, [("F", -1.5, 4, 0, 7.5)], [("F", 3, 2, 3, 6.5), ("L", 0, 5, 3, 6.5), ("R", 0, 5, 3, 6.5)], furniture=[("desk", 3, 0, 0)], loot=[("Pile", -2, -2, 0)], rooms=[(-1.5, 2)], rise=0),
    # a sea container to walk into
    "ContainerOpen": plan(9, 20, 8.5, [("F", 0, 7, 0, 8)], [], loot=[("Crate", .5, -6.5, 12)], rooms=[(0, 4)], rise=0),
}
PLANS.update(FACTORY)
