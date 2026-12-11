# Modular wagons

The editable Blender file shows two assemblies side by side. The teal cargo pod and the coral saw mount fit the same wagon chassis. The saw disc, teeth and hub form a separate rotor.

| Export | Mount |
| --- | --- |
| WagonChassis.fbx | Route sample at the wagon pivot |
| CargoPod.fbx | Wagon PayloadMount |
| SawWagonMount.fbx | Wagon PayloadMount |
| SawWagonRotor.fbx | Saw RotorMount, spinning flat around local Y |

The front and rear couplers are 8.6 studs apart. Both connector frames face local -Z. Match the front coupler to the preceding vehicle's rear coupler on a straight. For curves, sample each wagon on the route using its 2.8-stud half-wheelbase and check the coupler gap visually. The authored coordinate values are in mounts.json. Restore the original pivots and check scale in Studio before creating Roblox Attachments.

The proposed consist is locomotive, saw wagon and cargo wagons. The blade runs low on the right, between the axles, with the exposed teeth facing the trees. Use the saw mount's HarvestPoint beside those teeth to evaluate resource proximity at rail height. Keep sale detection on the locomotive so switching payloads does not change the depot trigger. Additional payloads can use the same deck mount.

Run build_modular_wagons.py with Blender in background mode to regenerate the source and exports. All four FBX files are reimported for geometry and material checks.
