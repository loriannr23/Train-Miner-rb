import bpy
from pathlib import Path
from mathutils import Matrix
import math

root = Path(__file__).resolve().parents[2]
assets = root / "Assets"
bpy.ops.wm.read_factory_settings(use_empty=True)
selected = []

def imported(filename):
    previous = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(assets / filename))
    return {obj.name: obj for obj in set(bpy.data.objects) - previous if obj.type == "MESH"}

def group(name, objects):
    parent = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(parent)
    for obj in objects:
        matrix = obj.matrix_world.copy()
        obj.animation_data_clear()
        obj.data = obj.data.copy()
        obj.data.transform(matrix.to_3x3().to_4x4())
        obj.parent = parent
        obj.matrix_world = Matrix.Translation(matrix.translation)
        selected.append(obj)
    parent.location.x = 25 * len(selected)
    selected.append(parent)
    return parent

def texture(obj, filename):
    material = bpy.data.materials.new("Palette")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(str(assets / filename), check_existing=True)
    material.node_tree.links.new(image.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    obj.data.materials.clear()
    obj.data.materials.append(material)

locomotive = imported("LocomotiveV4.fbx")
group("Locomotive", locomotive.values())
cargo = imported("WagonCargo.fbx")
group("CargoWagon", cargo.values())
saw_wagon = imported("WagonBaseV2.fbx")
saw_wagon["pila"].name = "Saw"
group("SawWagon", saw_wagon.values())

trees = imported("Tree_Default.fbx")
for offset, family in ((0, "Green"), (0.24, "Yellow"), (0.48, "Red")):
    for health in range(1, 7):
        original = trees[f"T{7-health}"]
        clone = original.copy()
        clone.data = original.data.copy()
        bpy.context.scene.collection.objects.link(clone)
        clone.matrix_world = original.matrix_world.copy()
        clone.name = f"{family}_{health}"
        for loop in clone.data.uv_layers.active.data:
            loop.uv.x += offset
        texture(clone, "tree-v10.jpg")
        group(f"Stage_{family}_{health}", [clone])

for filename, family, prefix in (
    ("StoneCracks.fbx", "Stone", "Stone"),
    ("Gold_Coins.fbx", "Gold", "Gold_"),
    ("Crystal_Default.fbx", "Crystal", "c1_crystal_"),
):
    meshes = imported(filename)
    for health in range(1, 7):
        obj = meshes[f"{prefix}{7-health}"]
        group(f"Stage_{family}_{health}", [obj])

bpy.ops.object.select_all(action="DESELECT")
for obj in selected:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(assets / "MeadowTrainTemplates.glb"), export_format="GLB", use_selection=True, export_animations=False)
