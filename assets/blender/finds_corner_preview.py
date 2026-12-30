# Pictures of the finds corner as it looks in the game: the finds in their compartments, the islands on
# the chart, and all finds and islands in a row. No Studio needed.
#   blender -b --factory-startup --python assets/blender/finds_corner_preview.py -- <folder> [corner] [old] [finds] [isles]
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import voxel_kit as kit

kit.use_story_palette("IslandL")
import island_shapes_l as corner
import island_shapes_l_finds as finds
import island_shapes_l_isles as isles

folder, wanted = sys.argv[sys.argv.index("--") + 1], sys.argv[sys.argv.index("--") + 2:] or ["corner", "old", "finds", "isles"]
SHAPES = {name: (n, make, voxel) for n, (name, make, voxel) in enumerate(corner.ROLES + finds.ROLES + isles.ROLES)}
STEPS = 15  # stages done in the picture of the corner

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)


def material(name, glow):
    img = kit.save_palette(os.path.join(folder, "palette.png"), name="palette")
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    tex = nodes.new("ShaderNodeTexImage")
    tex.image, tex.interpolation = img, "Closest"
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .8
    if glow:
        mat.node_tree.links.new(tex.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 1
    return mat


PLAIN = material("Plain", False)
scene = bpy.context.scene


def put(name, at, scale=1.0, coll=None):
    n, make, voxel = SHAPES[name]
    kit.reseed(20 + n)
    for part, (vox, joint) in make().items():
        kit.make_object(f"{name}_{part}", vox, joint, voxel * scale, at, PLAIN, coll or scene.collection)


def shoot(name, target, frm, width, size=(1400, 900)):
    aim = bpy.data.objects.new("Aim", None)
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    for ob in (aim, cam):
        scene.collection.objects.link(ob)
    aim.location, cam.location = target, frm
    cam.data.type, cam.data.ortho_scale = "ORTHO", width
    track = cam.constraints.new("TRACK_TO")
    track.target, track.track_axis, track.up_axis = aim, "TRACK_NEGATIVE_Z", "UP_Y"
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = os.path.join(folder, name + ".png")
    bpy.ops.render.render(write_still=True)


world = bpy.data.worlds.new("Preview")
scene.world = world
world.use_nodes = True
next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.16, .2, .3, 1)
for rot, energy, color in (((52, 0, -30), 3.0, (1, .96, .9)), ((65, 0, 140), 1.0, (.5, .7, 1))):
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.data.color, sun.rotation_euler = energy, color, [math.radians(a) for a in rot]
    scene.collection.objects.link(sun)
scene.view_settings.view_transform = "Standard"


def compartment(n):  # find n (1-15): the middle of its floor, in studs
    column, row = (n - 1) % 5, (n - 1) // 5
    return ((-27 + 6 * column + .5) * .2, 5.2 * .2, (23 - 7 * row) * .2)


def place(n):  # place n on the chart (0 = your island): a route that winds up from the bottom left
    row = n // 4
    column = n % 4 if row % 2 == 0 else 3 - n % 4
    return ((6.7 + column * 5.8) * .2, 6.6 * .2, (10.3 + row * 4.4) * .2)


if "corner" in wanted:
    put("FindsCorner", (0, 0, 0))
    for n in range(1, 16):
        put(f"Find{n}", compartment(n), .48)
        if n <= STEPS:
            put(f"Isle{n}", place(n), .72)
            x, y, z = place(n)
            put("IsleFlag" + ("Normal", "Hard", "Nightmare")[n % 3], (x + .36, y - .15, z + .1), .7)
    put("IsleHome", place(0), .72)
    shoot("corner", (0, 0, 4.4), (-6, -40, 13), 17)
    shoot("cabinet", (-3, 1, 4), (-3, -40, 6), 7.4)
    shoot("chart", (3.1, 1, 3.8), (3.1, -40, 6), 7)
if "old" in wanted:
    put("FindsCornerOld", (100, 0, 0))
    shoot("corner_old", (100, 0, 4.4), (94, -40, 13), 17)
if "finds" in wanted:
    for n in range(1, 16):
        put(f"Find{n}", (200 + (n - 1) % 5 * 3, 0, 20 - (n - 1) // 5 * 3))
    shoot("finds", (206, 0, 18), (196, -40, 28), 15.6, (1500, 960))
if "isles" in wanted:
    names = [r[0] for r in isles.ROLES]
    for n, name in enumerate(names):
        put(name, (300 + n % 5 * 1.6, 0, 20 - n // 5 * 1.5))
    shoot("isles", (303.2, 0, 18.4), (299, -40, 24), 8.4, (1500, 1100))
