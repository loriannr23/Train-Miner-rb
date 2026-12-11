# Track module samples

Exported FBX meshes use 0.28 metres per stud. Check the straight at 10 studs long and 5.4 studs wide in Studio. Both meshes use the same scale. The Blender scene displays them side by side. Each FBX is exported separately with its object origin at TrackIn.

Use connections.json in Roblox coordinates (studs, +Y up, initial forward −Z). For either connector construct CFrame.lookAt(position, position + forward). Place the next module by aligning its TrackIn frame to the previous TrackOut. If Studio recenters the mesh during import, restore the authored pivot before applying these frames.

Place TrackIn at Y = 1.05 for the starter plot (0.59 studs above the Y = 0.46 reference). Rail tops sit 0.04 studs above the pivot. Rail centres are 4 studs apart. The right-hand curve turns 45 degrees around a 15-stud centreline radius. Its nine path samples include both endpoints and analytic tangents.

TrackModules.blend contains both editable meshes. To regenerate the Blender scene, FBX files and connections, run Blender in background mode with --python build_tracks.py. The script reimports each FBX and checks bounds, origin, triangle count, UVs and material slots.
