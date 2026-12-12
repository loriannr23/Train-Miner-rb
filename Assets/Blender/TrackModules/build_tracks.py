"""Build both Train Miner track samples. Run with Blender in background mode."""
from pathlib import Path
import json
import math

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent
RADIUS = 15
SEGMENTS = 8
STUD_METRES = 0.28
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"


def material(name, rgb, metallic=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Metallic"].default_value = metallic
    return mat


web = material("Deep blue steel", (.065, .15, .20), .55)
head = material("Polished crown", (.40, .56, .60), .65)
oak = material("Honey oak", (.44, .20, .075))
cedar = material("Toasted oak", (.34, .13, .042))
iron = material("Spike iron", (.12, .16, .17), .62)
modules = []
routes = {}
for curved, name in enumerate(("TrackStraight10", "TrackCurve45R")):
    length = RADIUS * math.pi / 4 if curved else 10
    intervals = SEGMENTS if curved else 1
    vertices, faces, slots = [], [], []

    def point(distance, lateral=0, height=0):
        angle = distance / RADIUS if curved else 0
        x = RADIUS * (1 - math.cos(angle)) if curved else 0
        y = RADIUS * math.sin(angle) if curved else distance
        return (x + lateral * math.cos(angle), y - lateral * math.sin(angle), height)

    def sweep(stations, profile, side_slots, cap_slot):
        base = len(vertices)
        width = len(profile)
        for s in stations:
            vertices.extend(point(s, x, z) for x, z in profile)
        # Counterclockwise in the X/Z plane faces toward the entrance.
        faces.append(tuple(range(base, base + width)))
        slots.append(cap_slot)
        for ring in range(len(stations) - 1):
            for i, slot in enumerate(side_slots):
                a = base + ring * width + i
                b = base + ring * width + (i + 1) % width
                faces.append((b, a, a + width, b + width))
                slots.append(slot)
        end = base + (len(stations) - 1) * width
        faces.append(tuple(reversed(range(end, end + width))))
        slots.append(cap_slot)

    stations = [length * i / intervals for i in range(intervals + 1)]
    section = [(-.19,-.04),(.19,-.04),(.19,.02),(.07,.055),(.07,.16),
               (.165,.18),(.165,.24),(.135,.27),(-.135,.27),(-.165,.24),
               (-.165,.18),(-.07,.16),(-.07,.055),(-.19,.02)]
    for center in (-2, 2):
        sweep(stations, [(center+x,z) for x,z in section],
              [1 if 6 <= i <= 9 else 0 for i in range(len(section))], 0)
    ties = round(length / 2.6)
    for i in range(ties):
        s = length * (i + .5) / ties
        wood = 2 + i % 2
        sweep([s-.45,s+.45], [(-2.7,-.31),(2.7,-.31),(2.7,-.09),
              (2.63,-.03),(-2.63,-.03),(-2.7,-.09)], [wood]*6, wood)
        for x in (-2.27,-1.73,1.73,2.27):
            sweep([s-.09,s+.09], [(x-.08,-.03),(x+.08,-.03),
                  (x+.065,.035),(x-.065,.035)], [4]*4, 4)

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x*STUD_METRES, y*STUD_METRES, (z-.23)*STUD_METRES) for x,y,z in vertices], [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    for mat in (web, head, oak, cedar, iron):
        mesh.materials.append(mat)
    for poly, slot in zip(mesh.polygons, slots):
        poly.material_index = slot
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=.015)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.export_scene.fbx(filepath=str(OUT / (name+".fbx")), use_selection=True,
                             axis_forward="-Z", axis_up="Y", bake_anim=False)
    modules.append(obj)
    samples = []
    for s in stations:
        x,y,_ = point(s)
        angle = s/RADIUS if curved else 0
        samples.append(dict(position=[x,0,-y], forward=[math.sin(angle),0,-math.cos(angle)]))
    routes[name] = dict(TrackIn=samples[0], TrackOut=samples[-1], centerline=samples)

modules[1].location.x = 3
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"TrackModules.blend"))
(OUT/"connections.json").write_text(json.dumps(routes, indent=2)+"\n")
for obj in modules:
    scene_name = obj.name
    obj.data.calc_loop_triangles()
    tris = len(obj.data.loop_triangles)
    assert tris < 1000
    size = obj.dimensions.copy()
    bpy.ops.import_scene.fbx(filepath=str(OUT/(scene_name+".fbx")))
    imported, = bpy.context.selected_objects
    imported.data.calc_loop_triangles()
    assert len(imported.data.loop_triangles) == tris
    assert imported.data.uv_layers and len(imported.data.materials) == 5
    assert (imported.dimensions-size).length < .0001
    assert imported.location.length < .0001
    print("ROUNDTRIP", scene_name, tris, tuple(size))
