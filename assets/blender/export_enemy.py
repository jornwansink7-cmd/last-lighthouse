# Exports an enemy .blend to an FBX for Roblox, without changing the .blend.
#   blender -b --factory-startup --python assets/blender/export_enemy.py -- Verdronkene [file.blend]
# Reads assets/blender/<name>.blend (or the given file) and assets/models/enemies/<name>_palette.png,
# writes assets/models/enemies/<name>.fbx with the palette enlarged and embedded: Roblox smooths and
# compresses textures, which would mix the colours of a 16x16 palette.
import os
import sys

import bpy

CELL = 16  # each palette pixel becomes a CELL x CELL block (16x16 -> 256x256)

args = sys.argv[sys.argv.index("--") + 1:]
name = args[0]
HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(os.path.dirname(HERE), "models", "enemies")
blend = args[1] if len(args) > 1 else os.path.join(HERE, name + ".blend")

bpy.ops.wm.open_mainfile(filepath=blend)

small = bpy.data.images.load(os.path.join(MODELS, name + "_palette.png"))
w, h = small.size
src = list(small.pixels)
pixels = []
for y in range(h * CELL):
    for x in range(w * CELL):
        i = ((y // CELL) * w + x // CELL) * 4
        pixels += src[i:i + 4]
big = bpy.data.images.new(name + "_texture", w * CELL, h * CELL, alpha=False)
big.pixels = pixels
big.filepath_raw = os.path.join(MODELS, name + "_texture.png")
big.file_format = "PNG"
big.save()

for mat in bpy.data.materials:
    if mat.node_tree:
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE":
                node.image = big

for ob in bpy.context.scene.objects:
    ob.select_set(ob.type == "MESH")
bpy.ops.export_scene.fbx(
    filepath=os.path.join(MODELS, name + ".fbx"),
    use_selection=True,
    object_types={"MESH"},
    path_mode="COPY",
    embed_textures=True,
    mesh_smooth_type="FACE",
    bake_anim=False,
)
print("# exported", name)
