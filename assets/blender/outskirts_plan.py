# Floor plans of the buildings in the Schrootexpeditie suburb. One source for both sides: the voxel
# models (expedition_map_shapes_a.py) and the collision blocks (tools/expedition_outskirts.py) are made
# from the same boxes, so walls, doors and windows always match. Plain Python, no imports.
#
# Frame: x = right, y = up from the ground, z = towards the front (studs, multiples of 0.5).
WALL = 1.0  # thickness of the outer walls
FLOOR = 0.5  # top of the floor

# Furniture: (width, height, depth), its front looks at local +z.
FURNITURE = {
    "couch": (6, 2.5, 2.5), "table": (4, 2.5, 2.5), "bed": (4.5, 2, 7), "cupboard": (5, 6.5, 1.5), "counter": (7, 3, 2),
    "tv": (4, 4, 1.5), "bookcase": (4, 7, 1.5), "rubble": (6, 1.5, 5), "bath": (3, 2, 5.5), "piano": (5, 4.5, 2),
    "shelf": (3, 6, 16), "checkout": (3, 3, 6), "freezer": (14, 4, 3), "desk": (2, 3, 6), "pallet": (4, 3, 4),
}


def turned(x, z, turn):
    """Quarter turns, the same way round as Frame in tools/generate_story_maps.py."""
    return {0: (x, z), 90: (z, -x), 180: (-x, -z), 270: (-z, x)}[turn % 360]


def footprint(kind, x, z, turn):
    w, h, d = FURNITURE[kind]
    if turn % 180:
        w, d = d, w
    return (x - w / 2, x + w / 2, FLOOR, FLOOR + h, z - d / 2, z + d / 2)


class Plan:
    """doors/windows: (side, centre along the wall, width, bottom, top); side F, B (along x), L, R (along z).
    inner: inside walls (axis, fixed, from, to, door centre or None). furniture: (kind, x, z, turn).
    loot: (kind, x, z, turn). rooms: (x, z) walking points inside. upper: height of a closed floor on top."""

    def __init__(self, w, d, h, doors, windows, inner=(), furniture=(), loot=(), rooms=(), upper=0.0, rise=6.0, ceiling=None, porch=0.0):
        self.w, self.d, self.h, self.doors, self.windows = w, d, h, doors, windows
        self.inner, self.furniture, self.loot, self.rooms = inner, furniture, loot, rooms
        self.upper, self.rise, self.porch = upper, rise, porch
        self.ceiling = ceiling or (-w / 2, w / 2)  # x range that still has a ceiling and a roof

    def outer(self):
        """Boxes of the outer walls round the doors and windows."""
        w, d, out = self.w, self.d, []
        for side in "FBLR":
            along = w / 2 if side in "FB" else d / 2 - WALL
            cuts = sorted((c, cw, y0, y1) for s, c, cw, y0, y1 in list(self.doors) + list(self.windows) if s == side)
            pieces, at = [], -along
            for c, cw, y0, y1 in cuts:
                pieces.append((at, c - cw / 2, 0, self.h))
                pieces += [(c - cw / 2, c + cw / 2, 0, y0), (c - cw / 2, c + cw / 2, y1, self.h)]
                at = c + cw / 2
            pieces.append((at, along, 0, self.h))
            for a, b, y0, y1 in pieces:
                if b - a > .01 and y1 - y0 > .01:
                    if side == "F": out.append((a, b, y0, y1, d / 2 - WALL, d / 2))
                    if side == "B": out.append((a, b, y0, y1, -d / 2, -d / 2 + WALL))
                    if side == "L": out.append((-w / 2, -w / 2 + WALL, y0, y1, a, b))
                    if side == "R": out.append((w / 2 - WALL, w / 2, y0, y1, a, b))
        return out

    def inside(self):
        """Boxes of the inner walls: 0.5 thick, a 4 wide door of 7.5 high."""
        out = []
        for axis, fixed, a, b, door in self.inner:
            spans = [(a, b, 0, self.h)] if door is None else [(a, door - 2, 0, self.h), (door + 2, b, 0, self.h), (door - 2, door + 2, 7.5, self.h)]
            for p, q, y0, y1 in spans:
                if q - p > .01 and y1 - y0 > .01:
                    out.append((p, q, y0, y1, fixed, fixed + .5) if axis == "x" else (fixed, fixed + .5, y0, y1, p, q))
        return out


WIN = (3.0, 6.5)
PLANS = {
    # one floor, two rooms and a kitchen, a gabled roof
    "HouseBungalow": Plan(22, 16, 9.5, [("F", -3, 4.5, 0, 7.5), ("B", 6, 4, 0, 7.5)],
        [("F", -8, 3, *WIN), ("F", 5, 5, *WIN), ("B", -5, 5, *WIN), ("L", 0, 4, *WIN), ("R", -2, 4, *WIN)],
        inner=[("z", 0.5, -7, 7, 3)], furniture=[("couch", -6.5, -5.5, 0), ("tv", -6.5, 4, 180), ("bed", 8, -2, 0), ("cupboard", 3.5, -6, 0)],
        loot=[("Crate", 7.5, 4.5, 20), ("Pile", -8, -1.5, 0)], rooms=[(-3, 2), (4, 0)]),
    # the right half of the roof came down
    "HouseRuin": Plan(24, 18, 9.5, [("F", 3, 4.5, 0, 7.5)],
        [("F", -7, 5, *WIN), ("F", 9, 3, *WIN), ("B", -6, 4, *WIN), ("B", 6, 6, 3, 9.5), ("L", 1, 4, *WIN), ("R", 0, 6, 2.5, 9.5)],
        inner=[("z", -1.5, -8, 8, 3)], furniture=[("bed", -8.5, -4, 0), ("bookcase", -4.5, 7, 180), ("rubble", 6, -3.5, 0), ("counter", 7, -7, 0)],
        loot=[("Crate", -4, -5.5, 10), ("Pile", 9, 2.5, 0)], rooms=[(3, 4), (-5, 3)], rise=6.5, ceiling=(-12, 1)),
    # two floors, the stairs are blocked
    "HouseTall": Plan(18, 16, 10, [("F", 0, 4.5, 0, 7.5), ("B", -5, 4, 0, 7.5)],
        [("F", -6, 3, *WIN), ("F", 6, 3, *WIN), ("B", 4, 4, *WIN), ("L", 2, 4, *WIN), ("R", -2, 4, *WIN)],
        inner=[("x", -1, -8, 8, -5)], furniture=[("couch", 6.5, 3.5, 270), ("piano", -6, 5, 90), ("counter", 4, -6, 0)],
        loot=[("Crate", 6, -3, 15)], rooms=[(0, 3), (-4, -4)], upper=9, rise=6),
    # a cottage with a porch
    "HousePorch": Plan(20, 14, 9.5, [("F", 4, 4.5, 0, 7.5)],
        [("F", -5, 5, *WIN), ("B", -5, 4, *WIN), ("B", 5, 4, *WIN), ("L", 0, 4, *WIN), ("R", 0, 4, *WIN)],
        inner=[("z", -1, -6, 6, -1)], furniture=[("table", -6, 1, 0), ("cupboard", -6, -5, 0), ("bath", 7.5, -2.5, 0), ("bookcase", 2, -5, 0)],
        loot=[("Crate", -7.5, 4, 25)], rooms=[(4, 2), (-3.5, -1)], rise=5.5, porch=5),
    # narrow town houses, two floors, meant to stand side by side
    "RowHouse": Plan(14, 16, 10, [("F", -3, 4.5, 0, 7.5), ("B", 3, 4, 0, 7.5)],
        [("F", 3.5, 4, *WIN), ("B", -3, 4, *WIN)],
        inner=[("x", -1, -6, 6, 3)], furniture=[("couch", 4, 1.5, 0), ("counter", -2.5, -6, 0), ("tv", -5, 3.5, 90)],
        loot=[("Crate", -4.5, -3, 0)], rooms=[(-2.5, 4), (3, -4)], upper=9, rise=4.5),
    # the middle of the map; the boss waits on the car park in front
    "Supermarket": Plan(46, 30, 13, [("F", 0, 8, 0, 8), ("B", 16, 4, 0, 7.5), ("L", -6, 4, 0, 7.5)],
        [("F", -14, 12, 2, 9), ("F", 14, 12, 2, 9)],
        furniture=[("shelf", -15, -2, 0), ("shelf", -7, -2, 0), ("shelf", 1, -2, 0), ("shelf", 9, -2, 0), ("checkout", -12, 10.5, 0), ("checkout", -6, 10.5, 0),
                   ("checkout", 6.5, 10.5, 0), ("freezer", 4, -12.5, 0), ("pallet", 19, 2, 0)],
        loot=[("Crate", -11, 4, 10), ("Crate", -3, -8, 40), ("Crate", 5, 3, 0), ("Crate", 13, -5, 15), ("Crate", 18.5, 8, 30), ("Safe", -20, -12.5, 0), ("Safe", 20.5, -8, 270)],
        rooms=[(0, 9), (-19, -2), (13, 4), (13, -11), (-11, -12), (-3, 7)], rise=0),
    # behind the pumps
    "GasShop": Plan(20, 12, 9.5, [("F", 0, 5, 0, 7.5)], [("F", -6, 5, 2.5, 6.5), ("F", 6, 5, 2.5, 6.5), ("R", 0, 4, *WIN)],
        furniture=[("desk", -7, 0, 0), ("bookcase", 1, -4, 0), ("bookcase", 5.5, -4, 0)],
        loot=[("Crate", 7, 1.5, 0), ("Crate", -3, -3.5, 20)], rooms=[(0, 1)], rise=0),
}
