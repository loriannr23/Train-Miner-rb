"""Build a compatible chassis and two swappable payloads for Train Miner."""
from pathlib import Path
import json
import math
import bpy

output = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene


def material(name, color):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    return result


iron = material("Blue iron", (.10, .16, .23))
rubber = material("Wheel charcoal", (.065, .075, .09))
brass = material("Honey brass", (1, .57, .12))
teal = material("Cargo teal", (.04, .57, .60))
wood = material("Amber slats", (.58, .27, .08))
coral = material("Cutter coral", (.89, .17, .105))
steel = material("Cutter steel", (.57, .73, .80))
payload_height = 1.75
# The low side-mounted blade passes below the underframe between the axles.
rotor_mount = (3.8, 0, -.92)
harvest_point = (4.99, 0, -payload_height)


def finish(name, mat, bevel):
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    if bevel:
        modifier = obj.modifiers.new("Rounded toy edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    module.objects.link(obj)
    return obj


def block(name, pos, dimensions, mat, bevel=.07):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    bpy.context.object.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(name, mat, bevel)


def disk(name, pos, radius, depth, mat, orientation):
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=radius, depth=depth,
                                       location=pos, rotation=orientation)
    finish(name, mat, .035)


def collection(name):
    result = bpy.data.collections.new(name)
    scene.collection.children.link(result)
    return result


module = chassis = collection("WagonChassis")
block("Iron underframe", (0,0,1.34), (4.5,7.55,.48), iron)
block("Brass deck", (0,0,1.64), (4.7,7.65,.22), brass)
for end in (-1,1):
    block(f"Buffer {end:+}", (0,end*3.75,1.04), (4.55,.26,.43), iron)
    block(f"Coupler {end:+}", (0,end*4.08,1.02), (.68,.47,.43), coral)
    for side in (-1,1):
        tag = f"{end:+} {side:+}"
        position = (side*2, end*2.8,.94)
        disk("Wheel "+tag, position, .91,.32,rubber,(0,math.pi/2,0))
        disk("Hub "+tag, (side*2.20,end*2.8,.94), .33,.12,brass,(0,math.pi/2,0))

module = cargo = collection("CargoPod")
block("Cargo floor", (0,0,.15), (4.24,6.58,.24), teal)
for side in (-1,1):
    block(f"Cargo side {side:+}", (side*2.04,0,.69), (.20,6.58,.86), wood)
    block(f"Side cap {side:+}", (side*2.04,0,1.17), (.30,6.58,.16), teal)
    block(f"Cargo end {side:+}", (0,side*3.19,.69), (4.20,.20,.86), wood)
    block(f"End cap {side:+}", (0,side*3.19,1.17), (4.28,.30,.16), teal)
    for y in (-2.5,0,2.5):
        block(f"Cargo brace {side:+} {y:+}", (side*2.17,y,.66), (.13,.24,1.05), teal)

module = saddle = collection("SawWagonMount")
block("Cutter cradle", (0,0,.25),(4.22,5.6,.49),coral)
block("Motor casing", (-.67,.72,.73),(2.45,2.43,1.20),coral,.22)
block("Cutter outrigger", (2.55,0,.28),(2.82,.56,.40),iron,.10)
block("Cutter drive cover", (3.8,0,.34),(.85,.85,.42),coral,.12)
disk("Vertical drive shaft", (3.8,0,-.39),.21,.94,iron,(0,0,0))
for x in (-1.67,-1.20,-.73):
    block(f"Cooling fin {x:+.2f}",(x,.80,1.38),(.16,1.28,.14),brass)

module = rotor = collection("SawWagonRotor")
disk("CutterDisc", (0,0,0),1.42,.16,steel,(0,0,0))
disk("CutterHub", (0,0,.12),.41,.25,brass,(0,0,0))
for i in range(12):
    a=math.tau*i/12
    tooth=block(f"Tooth {i+1:02}",(math.cos(a)*1.44,math.sin(a)*1.44,0),(.35,.26,.20),steel,.028)
    tooth.rotation_euler.z=a


def export(group):
    bpy.ops.object.select_all(action="DESELECT")
    for item in group.objects:
        item.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(output/(group.name+".fbx")),use_selection=True,
                             axis_forward="-Z",axis_up="Y",bake_anim=False)


groups=(chassis,cargo,saddle,rotor)
for group in groups:
    export(group)

def empty(name, location, target):
    obj=bpy.data.objects.new(name,None)
    obj.empty_display_size=.28
    obj.location=location
    target.objects.link(obj)


empty("CouplerIn",(0,-4.3,1.02),chassis)
empty("CouplerOut",(0,4.3,1.02),chassis)
empty("PayloadMount",(0,0,payload_height),chassis)
empty("RotorMount",rotor_mount,saddle)
empty("HarvestPoint",harvest_point,saddle)

# Show the cargo and cutter assemblies together in the editable source.
preview = collection("Assembled cargo preview")
for part in chassis.objects:
    copy=part.copy()
    preview.objects.link(copy)
    copy.location.x-=7
for part in cargo.objects:
    part.location.x-=7
    part.location.z+=payload_height
for part in saddle.objects:
    part.location.z+=payload_height
for part in rotor.objects:
    part.location.x+=rotor_mount[0]
    part.location.y+=rotor_mount[1]
    part.location.z+=payload_height+rotor_mount[2]
bpy.ops.wm.save_as_mainfile(filepath=str(output/"ModularWagons.blend"))

meta = {
    "space": "Roblox design studs; +Y up, forward -Z",
    "chassis": {
        "CouplerIn": [0,1.02,-4.3], "CouplerOut": [0,1.02,4.3],
        "forward": [0,0,-1], "PayloadMount": [0,payload_height,0],
        "halfWheelbase": 2.8,
    },
    "payloads": {
        "CargoPod": {"mount": "PayloadMount"},
        "SawWagonMount": {
            "mount": "PayloadMount",
            "RotorMount": [rotor_mount[0],rotor_mount[2],rotor_mount[1]],
            "HarvestPoint": [harvest_point[0],harvest_point[2],harvest_point[1]],
        },
        "SawWagonRotor": {"mount": "RotorMount", "rotationAxis": [0,1,0]},
    },
}
(output/"mounts.json").write_text(json.dumps(meta,indent=2)+"\n",encoding="utf-8")
for group in groups:
    name=group.name
    bpy.ops.import_scene.fbx(filepath=str(output/(name+".fbx")))
    imported=[o for o in bpy.context.selected_objects if o.type=="MESH"]
    assert imported and all(o.data.materials for o in imported), name
    count=0
    for o in imported:
        o.data.calc_loop_triangles()
        count+=len(o.data.loop_triangles)
    print(f"ROUNDTRIP {name}: {len(imported)} meshes / {count} triangles")
