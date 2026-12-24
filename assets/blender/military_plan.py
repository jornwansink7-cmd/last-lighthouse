# Floor plans of the buildings in the Schrootexpeditie army base (area 3), like factory_plan.py: the voxel
# models (expedition_map_shapes_c.py) and the collision blocks (tools/expedition_military.py) are made from
# the same boxes. Adds itself to the shared PLANS and FURNITURE. Plain Python.
from factory_plan import plan
from outskirts_plan import FLOOR, FURNITURE, PLANS

FURNITURE.update({
    "bunk": (3.5, 5.5, 7), "specimen": (5, 9, 5), "cage": (9, 8, 8), "console": (10, 5, 3), "server": (3, 8, 6), "maptable": (7, 3, 5),
    "stretcher": (3, 2.5, 7), "ammo": (5, 4, 3), "jet": (18, 7, 24), "engine": (4, 4, 7), "seats": (1.5, 3, 12),
})
WIN = (3.5, 6.5)

MILITARY = {
    # inside the hill: entrance, the lab with specimen tanks, cages (left), servers (right), the vault (middle)
    "Lab": plan(64, 48, 12, [("F", 0, 14, 0, 10)], [],
        inner=[("x", 8, -31, -8, -20), ("x", 8, 8, 31, 20), ("x", -10, -31, -10, -20), ("x", -10, 10, 31, 20), ("x", -10, -10, 10, 0), ("z", -10, -23, -10, None), ("z", 9.5, -23, -10, None)],
        furniture=[("specimen", -10.5, 0, 0), ("specimen", 10.5, 0, 0), ("specimen", -25, 1, 0), ("specimen", 25, 1, 0), ("console", -20, 21.5, 180), ("console", 20, 21.5, 180),
                   ("cage", -26, -18.5, 0), ("cage", -14.5, -19, 0), ("server", 14, -19.5, 0), ("server", 20, -19.5, 0), ("server", 26, -19.5, 0), ("stretcher", -13, 16, 0), ("labtable", 13, 15, 90)],
        loot=[("Crate", -28, 12, 15), ("Crate", 28, 13, 0), ("Crate", -29, -6, 0), ("Crate", 29, -6, 20), ("Crate", 0, -21, 0), ("Crate", 29, -13, 10), ("Pile", 27, 18, 0), ("Pile", -28.5, -12.3, 0), ("Safe", -7, -20.5, 0), ("Safe", 7, -20.5, 0)],
        rooms=[(0, 16), (0, 3), (-20, 14), (20, 14), (-20, -6), (20, -6), (0, -6.5), (-20, -13), (20, -13), (0, -15)], rise=0,
        lamps=[(0, 16), (-18, 0), (18, 0), (0, -16)]),
    # a jet that never took off again
    "Hangar": plan(52, 40, 15, [("F", 0, 28, 0, 13), ("B", 16, 6, 0, 8), ("R", -8, 6, 0, 8)], [("L", 0, 24, 8, 12), ("B", -10, 24, 8, 12), ("R", 9, 14, 8, 12)],
        furniture=[("jet", -8, -4, 0), ("rack", 22.5, 9, 0), ("workbench", 6, -17.5, 0), ("engine", 9, 6, 0), ("drums", -22.5, 15, 0), ("ammo", -21, -17, 0)],
        loot=[("Crate", -22, 4, 10), ("Crate", 10, -12.5, 25), ("Crate", 23, -15, 0), ("Crate", -12, 15.5, 0), ("Pile", 14, 14, 0), ("Pile", -21, -12, 0), ("Wreck", 15, -1, 15)],
        rooms=[(0, 14), (5, 12), (5, 0), (16, -11), (22, -6), (-20, 10), (-20, -8), (4, -13)], rise=9, lamps=[(-8, 8), (14, 2)]),
    # bunks on both sides
    "Barracks": plan(32, 20, 9, [("F", -8, 4.5, 0, 7.5), ("B", 8, 4.5, 0, 7.5)], [("F", 2, 4, *WIN), ("F", 11, 4, *WIN), ("B", -11, 4, *WIN), ("B", -2, 4, *WIN), ("L", 0, 4, *WIN), ("R", 0, 4, *WIN)],
        furniture=[("bunk", -13, -5.5, 0), ("bunk", -8, -5.5, 0), ("bunk", -3, -5.5, 0), ("bunk", 3, 5.5, 180), ("bunk", 8, 5.5, 180), ("bunk", 13, 5.5, 180), ("cupboard", -14.2, 5, 90)],
        loot=[("Crate", 13, -6, 15), ("Crate", -2, 7, 0)], rooms=[(-8, 4), (-8, 0), (0, 0), (8, 0), (8, -5)], rise=5, lamps=[(0, 0)]),
    "Headquarters": plan(30, 18, 10, [("F", 0, 5, 0, 7.5), ("B", -10, 4, 0, 7.5)], [("F", -9, 6, *WIN), ("F", 9, 6, *WIN), ("B", 5, 8, *WIN), ("L", 0, 5, *WIN), ("R", 0, 5, *WIN)],
        inner=[("z", 4.5, -8, 8, 3)], furniture=[("maptable", -5, -4, 0), ("office", 10, -4, 0), ("bookcase", 7, 7, 180), ("console", -9.2, 6.5, 180), ("locker", 9, -7, 0)],
        loot=[("Crate", 1.5, -6, 10), ("Crate", 13, 5.5, 0), ("Pile", -12.5, 1, 0)], rooms=[(0, 3), (8, 2), (-10.5, -4), (-2, 1)], upper=9, rise=0, lamps=[(-4, 0)]),
    "Garage": plan(46, 22, 12, [("F", -14, 10, 0, 9.5), ("F", 0, 10, 0, 9.5), ("F", 14, 10, 0, 9.5), ("L", -4, 4.5, 0, 7.5)], [("B", -12, 12, 6, 9), ("B", 12, 12, 6, 9), ("R", 0, 10, 6, 9)],
        furniture=[("workbench", -5, -8.5, 0), ("workbench", 6, -8.5, 0), ("engine", 0, -3, 0), ("drums", 20, -8, 0), ("ammo", -19, -9, 0)],
        loot=[("Crate", -12, -8.5, 0), ("Crate", 13.5, -8, 20), ("Pile", 19.5, 5, 0), ("Wreck", -14, 1, 5)], rooms=[(-6, 6), (0, 5), (7, 3), (14, 4), (-20.5, -3), (-7, -5)], rise=0, lamps=[(-8, 3), (12, 3)]),
    "Tent": plan(14, 20, 7, [("F", 0, 5, 0, 6.5), ("B", 0, 5, 0, 6.5)], [], furniture=[("stretcher", -4.5, 3, 0), ("stretcher", 4.5, 4.5, 0), ("ammo", -4, -7.5, 0)],
        loot=[("Crate", 4.5, -5, 15)], rooms=[(0, 5), (0, -5)], rise=5, lamps=[(0, 0)]),
    "ControlTower": plan(16, 16, 10, [("F", 0, 5, 0, 7.5)], [("L", 0, 4, *WIN), ("R", 0, 4, *WIN)], furniture=[("server", -5, -4, 0), ("desk", 5.5, 0, 0)], loot=[("Crate", 1, -5, 10)], rooms=[(0, 3), (0, -1)], rise=0, lamps=[(0, 0)]),
    # the cargo plane broke in two; both halves are open where it tore
    "PlaneFront": plan(13, 38, 10, [("F", 0, 9, 0, 8.5)], [("L", 6, 2, 4, 6), ("L", -4, 2, 4, 6), ("R", 6, 2, 4, 6), ("R", -4, 2, 4, 6)], furniture=[("seats", -4.5, 5, 0), ("seats", 4.5, -2, 180)],
        loot=[("Crate", -2.5, -8, 10), ("Crate", 2.5, -13, 35)], rooms=[(0, 10), (0, 0), (2, -8)], rise=0, lamps=[(0, 0)]),
    "PlaneTail": plan(13, 26, 10, [("F", 0, 9, 0, 8.5)], [], furniture=[("seats", -4.5, 3, 0)], loot=[("Pile", 1.5, -7, 0)], rooms=[(0, 6), (0, -2)], rise=0),
}
FURNITURE["labtable"] = (8, 4, 3)
PLANS.update(MILITARY)
