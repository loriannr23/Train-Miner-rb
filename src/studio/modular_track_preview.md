# Modular track preview

Use a separate copy of Train-Miner.rbxl. Synchronize this PR with Rojo so TrainLoop can load TrackRoute.

1. Import TrackStraight10.fbx and TrackCurve45R.fbx from PR #4 into Workspace. Preserve the source names. Check that the straight spans 10 studs along its centerline, the rail centers are 4 studs apart and forward is local -Z. Correct import scale or pivot on the source model if required.
2. In edit mode, run preview_modular_track.luau in the Studio command bar. It uses the sample data from PR #4 and places 12 track modules. Originals move to ServerStorage. The legacy rail meshes are hidden in this copy.
3. Check the first straight directly in front of the depot. Examine a straight-to-curve seam and a curve-to-curve seam. Check that TrackIn and TrackOut line up and that there are seven interior attachments per curve.
4. In Play, watch both wagons through a complete turn. Each flatbed spans two positions sampled along the route at its axle spacing. Check wheel alignment at curve entries and note any visible buffer gaps. Confirm that Harvest and Sale still work with the new route. A valid route should not emit a starter-route fallback warning.

## Optional animated locomotive

Import the four FBX files from PR #6 into Workspace with the original names and separate meshes. Verify local forward is -Z, all imports use the same scale, the body pivot is at its model origin, and wheel 1 to wheel 3 spans 4.95 studs. Then run `preview_animated_locomotive.luau` in edit mode. It pairs each wheel and hub around its axle, mounts the cutter, and hides the old locomotive and saw in the preview copy. This can be done before or after building the modular track, before pressing Play.

In Play, check that all six wheel/hub pairs turn together without wobble, turn faster as the train speeds up, and that the complete cutter spins about its own centre. Check model height and wheel contact through a curve. The import and playtest are pending. Equip a different saw tier and confirm that the disc changes colour and the cutter changes size around its own axle. The hub and teeth keep their original colours. Older preview copies without the named `CutterDisc` still scale and spin. Recreate the preview from a fresh copy to check the tier colours.
