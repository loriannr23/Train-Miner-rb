# Animated locomotive

`AnimatedLocomotive.blend` contains an original miniature locomotive using the same teal, coral, purple, brass and dark-iron language as the project’s existing locomotive.

The `fbx` directory contains four importable assets.

- `LocomotiveBody.fbx` is the static chassis, boiler, cab and lamp.
- `WheelAxleLeft.fbx` and `WheelAxleRight.fbx` are the wheel meshes. Each individual mesh origin is at its own axle.
- `SawBlade.fbx` is the front-mounted disc, hub and teeth.

`pivots.json` documents anchor positions and axes in Blender coordinates (X, Y, Z). Convert vectors to Roblox as (X, Z, Y), then apply the same scale to every position. Local forward is `-Z` in Roblox after standard FBX import. Use the body as the train root, connect wheel meshes to the chassis and spin them around their local X axis. Spin the saw around its local Z axis in Roblox after mounting it at the documented blade centre.

Run `build_animated_locomotive.py` with Blender to recreate the editable scene, exports and metadata. The script reimports each FBX and checks mesh count, face count and material slots.
