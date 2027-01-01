# Looks for things that stand wrong on the Story, Defense and expedition maps: floating above the ground, stuck in rock, or in
# each other. Reads the generated maps and the sizes of the voxel models.
# Run: python tools/check_maps.py [Stage6 MoonBase Factory ...]     (after the map generators)
# It is a rough check with boxes; assets/blender/check_map_voxels.py does the same with the real voxels.
import json, math, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Pieces that are laid against or into each other on purpose, or hang on something.
SKIP = {"PierPiles", "PierDeck", "WalkPiles", "WalkPlain", "WalkDeck", "RopePost", "RopeSag", "RopeSpan", "MineTrack", "CeilingLamp",
        "HangPlank", "HangBridge", "LiftCage", "CallPost", "LeverStand", "Campfire", "StreetWeeds", "Puddle"}
SINK = 1.0      # studs a thing may stand in the ground or above it
KINDS = {"StoryMaps": "StoryMeshParts", "DefenseMaps": "DefenseMeshParts", "ExpeditionMaps": "ExpeditionMeshParts"}
SIZES = {}


def sizes(kind):
    found = {}
    for role, body in re.findall(r"\n\t(\w+) = \{\n(.*?)\n\t\},", open(os.path.join(ROOT, "src/shared/Config", KINDS[kind] + ".luau"), encoding="utf8").read(), re.S):
        lo, hi = [9e9] * 3, [-9e9] * 3
        for s, c in re.findall(r"size = Vector3.new\(([^)]*)\), center = Vector3.new\(([^)]*)\)", body):
            for a, (sv, cv) in enumerate(zip(map(float, s.split(",")), map(float, c.split(",")))):
                lo[a], hi[a] = min(lo[a], cv - sv / 2), max(hi[a], cv + sv / 2)
        found[role] = (lo, hi)
    return found


def kind_of(name):
    return next(k for k in KINDS if os.path.exists(os.path.join(ROOT, "src/world", k, name + ".model.json")))


def defense_models(name):
    """Which model a tower, bell, bridge and lantern of this map has (Config/DefenseMapModels)."""
    text = open(os.path.join(ROOT, "src/shared/Config/DefenseMapModels.luau"), encoding="utf8").read()
    own = re.search(r"\n\t\t" + name + r" = \{(.*?)\n\t\t\}", text, re.S) or re.search(r"\n\t\t" + name + r" = \{(.*)", text)
    got = dict(re.findall(r'(lighthouse|bell|bridge) = "(\w+)"', own.group(1))) if own else {}
    lamp = re.search(r"lanterns = \{.*?" + name + r' = "(\w+)"', text, re.S)
    return dict(got, lantern=lamp and lamp.group(1))


def frame(value):
    c = value["CFrame"]
    return c["position"], c["orientation"]


def check(name):
    kind = kind_of(name)
    data = json.load(open(os.path.join(ROOT, "src/world", kind, name + ".model.json"), encoding="utf8"))
    SIZES.clear()
    SIZES.update(sizes(kind))
    own = defense_models(name) if kind == "DefenseMaps" else {}
    blocks, things = [], []

    def thing(role, value, scale, path):
        (px, py, pz), r = frame(value)
        lo, hi = SIZES[role]
        lo, hi = [v * s for v, s in zip(lo, scale)], [v * s for v, s in zip(hi, scale)]
        cx, cz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2
        things.append({"pos": (px, py, pz), "r": r, "scale": scale, "role": role, "path": path, "x": px + r[0][0] * cx + r[0][2] * cz, "z": pz + r[2][0] * cx + r[2][2] * cz, "y0": py + lo[1], "y1": py + hi[1],
                       "ux": (r[0][0], r[2][0]), "uz": (r[0][2], r[2][2]), "hx": (hi[0] - lo[0]) / 2, "hz": (hi[2] - lo[2]) / 2})

    def below(p, down):     # the frame at the foot of a part
        (x, y, z), q = frame(p["CFrame"])
        return {"CFrame": {"position": [x - q[0][1] * down, y - q[1][1] * down, z - q[2][1] * down], "orientation": q}}

    def special(item, path):
        """A block that gets a model in another way than a marker with its name: (model, frame, scale)."""
        p, kids = item["Properties"], {k["Name"]: k.get("Properties", {}).get("Value") for k in item.get("Children", [])}
        if kids.get("Model") in SIZES:
            bridge = "Bridges" in path
            fit = kids.get("Fit")
            scale = [a / b for a, b in zip(p["Size"], fit)] if fit else (1, 1, 1)
            return kids["Model"], below(p, 2 - p["Size"][1] / 2 if bridge else p["Size"][1] / 2 + (kids.get("Sink") or 0)), scale
        if own and "Bridges/Bridge" in path and own.get("bridge") in SIZES:
            return own["bridge"], below(p, 2 - p["Size"][1] / 2), (1, 1, 1)
        if own and item["Name"] == "Post":
            role = own.get("lantern") if path.startswith("Lanterns") else own.get("bell") if path.startswith("WaveBell") else None
            if role in SIZES:
                f = below(p, p["Size"][1] / 2)
                if role == own.get("lantern"):
                    f["CFrame"]["orientation"] = [[-q[0], q[1], -q[2]] for q in f["CFrame"]["orientation"]]
                return role, f, (1, 1, 1)
        if own and path == "Lighthouse/Tower" and own.get("lighthouse") in SIZES:
            x, y, z = p["CFrame"]["CFrame"]["position"]
            return own["lighthouse"], {"CFrame": {"position": [x, y - p["Size"][0] / 2, z], "orientation": [[1, 0, 0], [0, 1, 0], [0, 0, 1]]}}, (1, 1, 1)

    def walk(item, path, inside):
        kids = item.get("Children", [])
        mine = [k for k in kids if k["ClassName"] == "CFrameValue" and k["Name"] in SIZES]
        for k in mine:
            scale = next((q["Properties"]["Value"] for q in k.get("Children", []) if q["Name"] == "Scale"), (1, 1, 1))
            thing(k["Name"], k["Properties"]["Value"], scale, path)
        dressed = inside or bool(mine)
        if item["ClassName"] == "Part":
            p = item["Properties"]
            extra = None if kind == "StoryMaps" else special(item, path)
            if extra:
                thing(*extra, path)
                dressed = True
            elif item["Name"] in SIZES and p.get("Transparency") == 1:
                grown = next((q["Properties"]["Value"] for q in kids if q["Name"] == "Scale"), 1)
                thing(item["Name"], p["CFrame"], (grown,) * 3, path)
                dressed = True
            elif not dressed and p.get("CanCollide", True) and p.get("Transparency", 0) < 1:
                (x, y, z), r = frame(p["CFrame"])
                if abs(r[0][0]) > .999 and abs(r[1][1]) > .999:
                    w, h, d = p["Size"]
                    blocks.append((x - w / 2, x + w / 2, y - h / 2, y + h / 2, z - d / 2, z + d / 2))
        for k in kids:
            if k["ClassName"] != "CFrameValue":
                walk(k, path + "/" + k["Name"], dressed)
    for top in data["Children"]:
        if top["Name"] not in ("Walls", "Zones", "Nav"):
            walk(top, top["Name"], False)
    grid = {}
    for b in blocks:
        if (b[1] - b[0]) * (b[5] - b[4]) > 90000:
            continue  # the sea
        for gx in range(int(b[0] // 16), int(b[1] // 16) + 1):
            for gz in range(int(b[4] // 16), int(b[5] // 16) + 1):
                grid.setdefault((gx, gz), []).append(b)

    def at(x, z):
        return [b for b in grid.get((int(x // 16), int(z // 16)), []) if b[0] <= x <= b[1] and b[4] <= z <= b[5]]

    def spot(t, u, v):
        return t["x"] + t["ux"][0] * u * t["hx"] + t["uz"][0] * v * t["hz"], t["z"] + t["ux"][1] * u * t["hx"] + t["uz"][1] * v * t["hz"]
    count, pairs = 0, []
    things = [t for t in things if t["role"] not in SKIP]
    for t in things:
        where = f"{t['role']:<16} ({t['x']:.0f}, {t['y0']:.1f}, {t['z']:.0f}) {t['path']}"
        gaps, stuck, total = [], 0, 0
        for u in (-.8, 0, .8):
            for v in (-.8, 0, .8):
                x, z = spot(t, u, v)
                under = at(x, z)
                tops = [b[3] for b in under if b[3] <= t["y0"] + SINK]
                gaps.append(t["y0"] - max(tops) if tops else 99)
                for n in range(1, 6):
                    y = t["y0"] + SINK + (t["y1"] - t["y0"] - SINK) * (n - .5) / 5
                    total += 1
                    stuck += any(b[2] < y < b[3] for b in under)
        if min(gaps) > SINK or gaps[4] > SINK * 1.5 and t["role"] not in ("StoryBoat",):
            print(f"{name}: floats {gaps[4]:.1f}  {where}"); count += 1
        if stuck / total > .12:
            print(f"{name}: in rock {stuck / total:.0%}  {where}"); count += 1
    for n, a in enumerate(things):
        for b in things[n + 1:]:
            if math.hypot(a["x"] - b["x"], a["z"] - b["z"]) > 60 or a["y1"] < b["y0"] + .5 or b["y1"] < a["y0"] + .5:
                continue
            deep = 9e9
            for ax in (a["ux"], a["uz"], b["ux"], b["uz"]):
                reach = lambda q: q["hx"] * abs(ax[0] * q["ux"][0] + ax[1] * q["ux"][1]) + q["hz"] * abs(ax[0] * q["uz"][0] + ax[1] * q["uz"][1])
                deep = min(deep, reach(a) + reach(b) - abs((a["x"] - b["x"]) * ax[0] + (a["z"] - b["z"]) * ax[1]))
            if deep > .8:
                pairs.append((a, b))
                print(f"{name}: in each other {deep:.1f}  {a['role']} ({a['x']:.0f}, {a['y0']:.0f}, {a['z']:.0f}) - {b['role']} ({b['x']:.0f}, {b['y0']:.0f}, {b['z']:.0f})"); count += 1
    print(f"{name}: {len(things)} things, {count} to look at")
    return things, pairs, at


if __name__ == "__main__":
    for stage in sys.argv[1:] or [f[:-11] for k in KINDS for f in sorted(os.listdir(os.path.join(ROOT, "src/world", k)))]:
        check(stage)
