"""Export the three tree palette variants from the supplied FBX with Blender."""
import sys
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
VARIANTS = {"TreeGreen": 0.0, "TreeYellow": 0.24, "TreeRed": 0.48}


def export_trees(output):
    output.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(ROOT / "Assets" / "Tree_Default.fbx"))

    # Use the full-health mesh, leaving all six source stages intact for TM-5.
    tree = bpy.data.objects["T1"]
    bpy.ops.object.select_all(action="DESELECT")
    tree.select_set(True)
    bpy.context.view_layer.objects.active = tree
    original_uvs = [loop.uv.copy() for loop in tree.data.uv_layers.active.data]

    material = bpy.data.materials.new("Meadow Tree Palette")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    palette = nodes.new("ShaderNodeTexImage")
    palette.image = bpy.data.images.load(str(ROOT / "Assets" / "tree-v10.jpg"))
    material.node_tree.links.new(palette.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    tree.data.materials.clear()
    tree.data.materials.append(material)

    for name, offset in VARIANTS.items():
        tree.name = name
        for loop, uv in zip(tree.data.uv_layers.active.data, original_uvs):
            loop.uv = (uv.x + offset, uv.y)
        bpy.ops.export_scene.fbx(
            filepath=str(output / f"{name}.fbx"),
            use_selection=True,
            object_types={"MESH"},
            path_mode="COPY",
            embed_textures=True,
        )


if __name__ == "__main__":
    export_trees(Path(sys.argv[sys.argv.index("--") + 1]).resolve())
