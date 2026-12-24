# Floor plans of the Story buildings you walk into, like outskirts_plan.py: the voxel models
# (story_map_shapes_e.py) and the blocks (building() in tools/generate_story_maps.py) are made from the
# same boxes. Adds itself to the shared PLANS and FURNITURE. Plain Python.
# Frame: x = right, y = up from the ground, z = towards the front (studs, multiples of 0.5).
from outskirts_plan import FLOOR, FURNITURE, PLANS, WALL, Plan, footprint  # noqa: F401 (used by the generator)

FURNITURE.update({  # (width, height, depth), the front looks at local +z
    "cot": (3, 2, 6.5), "stove": (2.5, 3.5, 2), "smalltable": (3, 2.5, 2.5), "nets": (3.5, 1.5, 3), "boatframe": (4, 3.5, 8),
    "mapdesk": (5, 3, 2.5), "scope": (1.5, 4.5, 1.5), "hammock": (2.5, 4, 7), "kegs": (4, 4.5, 2), "junk": (3, 1.5, 2.5), "weaponrack": (4, 5.5, 1),
})
WIN = (3.0, 6.0)
LAMP = (0, -1.4, 0)  # the lamp inside hangs here (y from the ceiling)
DOOR_LAMP = (-3.5, 7.0, 0.9)  # beside the front door (z from the wall)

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
}
PLANS.update(STORY)
