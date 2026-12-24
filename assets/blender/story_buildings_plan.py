# Floor plans of the Story buildings you walk into, like outskirts_plan.py: the voxel models
# (story_map_shapes_e.py) and the blocks (building() in tools/generate_story_maps.py) are made from the
# same boxes. Adds itself to the shared PLANS and FURNITURE. Plain Python.
# Frame: x = right, y = up from the ground, z = towards the front (studs, multiples of 0.5).
from outskirts_plan import FLOOR, FURNITURE, PLANS, WALL, Plan, footprint  # noqa: F401 (used by the generator)

FURNITURE.update({  # (width, height, depth), the front looks at local +z
    "cot": (3, 2, 6.5), "stove": (2.5, 3.5, 2), "smalltable": (3, 2.5, 2.5), "nets": (3.5, 1.5, 3), "boatframe": (4, 3.5, 8),
    "mapdesk": (5, 3, 2.5), "scope": (1.5, 4.5, 1.5), "hammock": (2.5, 4, 7), "kegs": (4, 4.5, 2), "junk": (3, 1.5, 2.5), "weaponrack": (4, 5.5, 1),
    "shoprack": (3, 5.5, 6), "medshelf": (4, 6, 1), "postcounter": (8, 4, 1.5), "pigeonholes": (6, 6.5, 1), "mailbags": (3, 2, 3), "bench": (4, 2.5, 1.5),
    "oven": (5, 6, 3), "flour": (3, 2, 2.5),
})
WIN = (3.0, 6.0)
LAMP = (0, -1.4, 0)  # the lamp inside hangs here (y from the ceiling)


def door_lamp(plan):
    """Where the lamp beside the front door hangs (z from the wall)."""
    return plan.doors[0][1] - 3.5, 7.0, 0.9


STORY = {
    # stage 1: the fishing village
    "FisherHouse": Plan(16, 13, 9, [("F", 0, 5, 0, 7.5)], [("F", -5.5, 2, *WIN), ("L", -1, 3, *WIN), ("R", 3, 3, *WIN), ("B", -3.5, 3, *WIN)],
        furniture=[("cot", 5.5, -2, 0), ("stove", 2, -4.5, 0), ("smalltable", -5.5, 3.5, 0)], rooms=[(0, 3), (0, -1)], rise=5.5),
    "FisherHouseBlue": Plan(16, 13, 9, [("F", 0, 5, 0, 7.5)], [("F", -5.5, 2, *WIN), ("L", 2, 3, *WIN), ("R", -2, 3, *WIN), ("B", 4, 3, *WIN)],
        furniture=[("cot", -5.5, -2, 0), ("table", 4.5, 0.5, 90), ("nets", 5, 4, 0)], rooms=[(0, 3), (0, -1)], rise=5.5),
    # part of the roof came down
    "FisherHouseRuin": Plan(16, 13, 9, [("F", 0, 5, 0, 7.5)], [("F", -5.5, 2, *WIN), ("L", 0, 3, *WIN), ("B", -3, 4, *WIN), ("R", -1, 6, 3, 9)],
        furniture=[("stove", -5.5, -4.5, 0), ("junk", 5, 3.5, 0), ("smalltable", 4.5, -0.5, 0)], rooms=[(0, 3), (0, -1)], rise=5.5, ceiling=(-8, 3)),
    "NetShed": Plan(13, 12, 8.5, [("F", 0, 6, 0, 7.5)], [("L", 0, 3, *WIN), ("R", 0, 3, *WIN)],
        furniture=[("boatframe", -3.5, -0.5, 0), ("nets", 4, 3, 0)], rooms=[(1, 3), (1.5, -1)], rise=4.5),
    "HarbourMaster": Plan(20, 16, 10, [("F", 0, 5, 0, 7.5)], [("F", -7, 3, *WIN), ("F", 7.5, 2, *WIN), ("L", 0, 5, *WIN), ("R", 0, 4, *WIN), ("B", -6, 5, *WIN), ("B", 6, 4, *WIN)],
        inner=[("z", 3.5, -7, 7, 2)], furniture=[("mapdesk", -5, -1, 0), ("bookcase", -7, 6, 180), ("scope", -8, -5.5, 0), ("cot", 7.5, -3.5, 0)],
        rooms=[(0, 5), (0, 0), (-5, 3), (5.5, 2)], rise=6.5),
    # stage 8: the pirates' huts; the notes hang on the back wall, left (x -w/2 + 2.8)
    "PirateHut": Plan(14, 12, 8.5, [("F", 0, 5, 0, 7.5)], [("L", 0, 3, *WIN), ("R", 1, 3, *WIN)],
        furniture=[("hammock", 4.5, -1, 0), ("smalltable", -4.5, 0.5, 0), ("junk", 0.5, -4, 0)], rooms=[(0, 3), (0, -1)], rise=6),
    "PirateHutRum": Plan(14, 12, 8.5, [("F", 0, 5, 0, 7.5)], [("L", 1, 3, *WIN), ("R", -1, 3, *WIN)],
        furniture=[("kegs", 4, -4, 0), ("table", 4.5, 1.5, 90), ("weaponrack", -5.5, 1.5, 90)], rooms=[(0, 3), (0, -1)], rise=6),
    # stage 10: the town. Shops have a display window left of the door, most houses a closed floor on top
    "TownShop": Plan(16, 12, 10, [("F", 1.5, 5, 0, 7.5)], [("F", -4.5, 5, 2, 7), ("R", 2, 3, *WIN)],
        furniture=[("shoprack", -5, -1.5, 0), ("counter", 5.8, -1.2, 270)], rooms=[(1.5, 3), (0.5, -1)], upper=8, rise=5),
    "TownPharmacy": Plan(16, 12, 10, [("F", 1.5, 5, 0, 7.5)], [("F", -4.5, 5, 2, 7), ("L", 2.5, 3, *WIN)],
        furniture=[("counter", -3, 0, 0), ("medshelf", 0, -4.5, 0), ("medshelf", 6.5, 0, 270)], rooms=[(1.5, 3), (3, -1)], upper=8, rise=5),
    "TownPost": Plan(18, 14, 10.5, [("F", 2, 5, 0, 7.5)], [("F", -5, 6, 2, 7), ("L", 2, 4, *WIN), ("R", 3.5, 3, *WIN)],
        furniture=[("postcounter", -3.5, -1, 0), ("pigeonholes", -4, -5.5, 0), ("mailbags", 6, -4, 0), ("bench", 7.2, -0.5, 270)], rooms=[(2, 4), (3, 0)], upper=8, rise=5.5),
    "TownBakery": Plan(18, 14, 10, [("F", 2, 5, 0, 7.5)], [("F", -5, 6, 2, 7), ("R", 2.5, 3, *WIN)],
        furniture=[("oven", -5, -4.5, 0), ("counter", -3.5, 1, 0), ("table", 5.8, -0.5, 90), ("flour", 6.4, -4.6, 0)], rooms=[(2, 4), (2.5, -1.5)], upper=8, rise=5.5),
    "TownHomeA": Plan(16, 12, 10, [("F", 0, 5, 0, 7.5)], [("F", -5, 3, *WIN), ("L", 1, 3, *WIN), ("R", 2.5, 3, *WIN)],
        furniture=[("couch", -3.9, -3.7, 0), ("bookcase", 6.2, -2, 270), ("smalltable", -5.4, 2.6, 0)], rooms=[(0, 3), (0.5, -1)], upper=8, rise=5),
    "TownHomeB": Plan(16, 12, 10, [("F", 0, 5, 0, 7.5)], [("F", -5, 3, *WIN), ("L", 3, 3, *WIN), ("R", 0, 4, *WIN), ("B", 1, 3, 4, 7)],
        furniture=[("bed", -4.7, -1.4, 0), ("bookcase", 4.9, -4.2, 0), ("smalltable", 5.3, 1.8, 0)], rooms=[(0, 3), (0.5, -1)], upper=8, rise=5),
    # half the roof came down
    "TownHomeRuin": Plan(18, 12, 9.5, [("F", 1, 5, 0, 7.5)], [("F", -5.5, 3, *WIN), ("L", 0, 3, *WIN), ("R", 0, 6, 2.5, 9.5), ("B", 5, 4, 3, 9.5)],
        furniture=[("rubble", 5, -2, 0), ("stove", -6.5, -3.9, 0), ("couch", -4.9, 3.6, 180)], rooms=[(1, 3), (-1, -0.5)], rise=6, ceiling=(-9, 2)),
    "TownHomeD": Plan(16, 12, 9.5, [("F", 0, 5, 0, 7.5)], [("F", -5, 3, *WIN), ("L", -3, 3, *WIN), ("R", 0, 4, *WIN), ("B", 0, 2, *WIN)],
        furniture=[("piano", -4.3, -3.9, 0), ("table", 5, 0, 90), ("bookcase", -6.2, 1.5, 90)], rooms=[(0, 3), (0, -1)], rise=6),
}
PLANS.update(STORY)
