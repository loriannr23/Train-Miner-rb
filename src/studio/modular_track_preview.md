# Modular track preview

Use a separate copy of Train-Miner.rbxl. Synchronize this PR with Rojo so TrainLoop can load TrackRoute.

1. Import TrackStraight10.fbx and TrackCurve45R.fbx from PR #4 into Workspace. Preserve the source names. Check that the straight spans 10 studs along its centerline, the rail centers are 4 studs apart and forward is local -Z. Correct import scale or pivot on the source model if required.
2. In edit mode, run preview_modular_track.luau in the Studio command bar. It uses the sample data from PR #4 and places 12 track modules. Originals move to ServerStorage. The legacy rail meshes are hidden in this copy.
3. Check the first straight directly in front of the depot. Examine a straight-to-curve seam and a curve-to-curve seam. Check that TrackIn and TrackOut line up and that there are seven interior attachments per curve.
4. In Play, watch both wagons through a complete turn. Note if their wheels drift from the rails or their buffers separate visibly. Confirm that Harvest and Sale still work with the new route. A valid route should not emit a starter-route fallback warning.

The builder-generated saw animation is optional for this preview. The new locomotive rig in PR #6 needs a separate Studio import and animation pass.
