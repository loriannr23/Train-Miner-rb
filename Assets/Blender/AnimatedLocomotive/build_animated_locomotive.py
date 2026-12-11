"""Build an original Train Miner locomotive with separately animatable parts.

Run from the repository root:
  blender --background --python Assets/Blender/AnimatedLocomotive/build_animated_locomotive.py
"""
from pathlib import Path
import json
import math

import bpy

ROOT = Path(__file__).resolve().parent
EXPORTS = ROOT / "fbx"
EXPORTS.mkdir(exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, metallic=0.0):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1.0)
    result.use_nodes = True
    shader = result.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = 0.38 if metallic else 0.7
    return result


TEAL = material("Paint railway teal", (0.02, 0.54, 0.61), 0.08)
CORAL = material("Paint candy coral", (0.95, 0.20, 0.16), 0.0)
PURPLE = material("Paint berry violet", (0.42, 0.18, 0.66), 0.0)
GOLD = material("Polished brass", (1.0, 0.61, 0.10), 0.62)
IRON = material("Blue iron", (0.17, 0.23, 0.31), 0.62)
RUBBER = material("Wheel charcoal", (0.07, 0.09, 0.12), 0.0)
GLASS = material("Sky glass", (0.19, 0.77, 0.96), 0.05)
CREAM = material("Headlamp cream", (1.0, 0.86, 0.56), 0.0)

COLLECTIONS = {}


def collection(name):
    result = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(result)
    COLLECTIONS[name] = result
    return result


def move_to(obj, target):
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    target.objects.link(obj)
    return obj


def cube(target, name, location, dimensions, mat, bevel=0.12):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    modifier = obj.modifiers.new("Soft toy edges", "BEVEL")
    modifier.width = min(bevel, min(dimensions) * 0.22)
    modifier.segments = 2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    return move_to(obj, target)


def cylinder(target, name, location, radius, depth, mat, rotation=(0, 0, 0), vertices=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth,
                                       location=location, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    bevel = obj.modifiers.new("Rounded edges", "BEVEL")
    bevel.width = min(radius * 0.12, depth * 0.16)
    bevel.segments = 2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    return move_to(obj, target)


body = collection("LocomotiveBody")
wheel_left = collection("WheelAxleLeft")
wheel_right = collection("WheelAxleRight")
saw = collection("SawBlade")

# Local forward is -Y, matching the original locomotive asset.
cube(body, "Iron chassis", (0, 0, 1.35), (5.1, 10.8, 1.25), IRON, 0.32)
cube(body, "Coral footplate", (0, -0.45, 1.95), (5.65, 10.2, 0.55), CORAL, 0.22)
cylinder(body, "Round teal boiler", (0, -1.35, 3.8), 1.72, 6.1, TEAL,
         rotation=(math.pi / 2, 0, 0))
cylinder(body, "Brass boiler ring", (0, -4.45, 3.8), 1.78, 0.34, GOLD,
         rotation=(math.pi / 2, 0, 0))
cylinder(body, "Iron smokebox", (0, -4.66, 3.8), 1.5, 0.16, IRON,
         rotation=(math.pi / 2, 0, 0))
cylinder(body, "Coral front badge", (0, -4.79, 3.8), 0.75, 0.12, CORAL,
         rotation=(math.pi / 2, 0, 0))
cylinder(body, "Brass chimney collar", (0, -2.4, 5.25), 0.82, 0.38, GOLD)
cylinder(body, "Coral chimney", (0, -2.4, 6.15), 0.55, 1.55, CORAL)
cylinder(body, "Coral chimney cap", (0, -2.4, 6.98), 0.85, 0.32, CORAL)
cylinder(body, "Brass steam dome", (0, -0.45, 5.42), 0.76, 1.3, GOLD)
cube(body, "Coral cab", (0, 2.55, 3.3), (5.2, 4.2, 3.85), CORAL, 0.35)
cube(body, "Teal cab panel", (0, 2.3, 3.1), (5.32, 3.45, 2.55), TEAL, 0.22)
cube(body, "Purple cab roof", (0, 2.52, 5.55), (6.1, 4.8, 0.5), PURPLE, 0.23)
for x in (-1.45, 1.45):
    cube(body, "Sky cab window", (x, 0.30, 4.35), (1.6, 0.18, 1.55), GLASS, 0.12)
    cube(body, "Brass window sill", (x, 0.18, 3.55), (1.8, 0.3, 0.22), GOLD, 0.06)
cube(body, "Coral front buffer beam", (0, -5.38, 1.45), (5.2, 0.55, 0.55), CORAL, 0.18)
cylinder(body, "Brass headlamp", (0, -5.72, 2.62), 0.58, 0.35, GOLD,
         rotation=(math.pi / 2, 0, 0))
cylinder(body, "Cream headlamp glow", (0, -5.93, 2.62), 0.39, 0.12, CREAM,
         rotation=(math.pi / 2, 0, 0))

# Each wheel mesh has its origin at its axle centre. Roblox can spin each part on X.
for side, target in ((-1, wheel_left), (1, wheel_right)):
    for number, y in enumerate((-3.6, -1.35, 1.35)):
        axle_x = side * 2.05
        cylinder(target, f"Wheel {side:+d} {number + 1}", (axle_x, y, 0.92),
                         1.02, 0.42, RUBBER, rotation=(0, math.pi / 2, 0))
        cylinder(target, f"Brass wheel hub {side:+d} {number + 1}",
                 (side * 2.30, y, 0.92), 0.35, 0.12, GOLD,
                 rotation=(0, math.pi / 2, 0), vertices=12)

# The cutter faces forward and has its origin at its rotating axle.
cylinder(saw, "Saw steel disc", (0, -6.23, 2.82), 1.68, 0.20, IRON,
         rotation=(math.pi / 2, 0, 0), vertices=24)
cylinder(saw, "Saw brass hub", (0, -6.38, 2.82), 0.43, 0.14, GOLD,
         rotation=(math.pi / 2, 0, 0), vertices=16)
for tooth in range(12):
    angle = math.tau * tooth / 12
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.20, radius2=0.04, depth=0.38,
                                    location=(math.cos(angle) * 1.76, -6.39,
                                              2.82 + math.sin(angle) * 1.76),
                                    rotation=(0, math.pi / 2 - angle, 0))
    obj = bpy.context.object
    obj.name = f"Saw tooth {tooth + 1:02d}"
    obj.data.materials.append(CREAM)
    move_to(obj, saw)


def export_collection(name, target):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in target.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(target.objects))
    bpy.ops.export_scene.fbx(filepath=str(EXPORTS / f"{name}.fbx"), use_selection=True,
                             apply_unit_scale=True, bake_space_transform=True,
                             axis_forward="-Z", axis_up="Y", bake_anim=False,
                             add_leaf_bones=False, use_mesh_modifiers=True)


export_stats = {}
for name, target in COLLECTIONS.items():
    export_collection(name, target)
    export_stats[name] = sum(len(obj.data.polygons) for obj in target.objects if obj.type == "MESH")

metadata = {
    "LocomotiveBody": {"pivot": [0, 0, 0], "forward": [0, -1, 0], "up": [0, 0, 1]},
    "WheelAxleLeft": {"pivot": [-2.05, 0, 0.92], "rotationAxis": [1, 0, 0]},
    "WheelAxleRight": {"pivot": [2.05, 0, 0.92], "rotationAxis": [1, 0, 0]},
    "SawBlade": {"pivot": [0, -6.23, 2.82], "rotationAxis": [0, 1, 0]},
    "units": "Blender coordinates matching current Train Miner asset scale",
}
(ROOT / "pivots.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "AnimatedLocomotive.blend"))

# Reimport each FBX into a clean scene. These checks protect export names, geometry and materials.
for name, source_triangles in export_stats.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(EXPORTS / f"{name}.fbx"))
    imported = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
    triangles = sum(len(obj.data.polygons) for obj in imported)
    assert imported, f"{name} did not reimport"
    assert triangles == source_triangles, f"{name} changed during reimport"
    assert all(obj.data.materials for obj in imported), f"{name} lost material slots"
    print(f"ROUNDTRIP {name}: {len(imported)} meshes, {triangles} faces")
