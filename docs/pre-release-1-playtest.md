# Pre-release 1 playtest

Baseline: `0812a2e` on `codex/release/pre-release-1`.

## HUD and avatar at join

- Reproduced in Studio Play using Train Miner place `112370910007236`. The default avatar appeared and the HUD was absent. Output reported `EditableImage is not accessible`, then an error loading `HudIconAtlas` from `TrainHud`.
- The HUD now treats the atlas as optional, keeps Map and Settings labelled without it, and the gameplay server disables avatar spawning.
- Retested in the same Studio place with the patched scripts and `RichMeadow`. The HUD appeared, the camera was Scriptable, and no player character spawned. Clicked ADD twice, MERGE once, SPEED once and CAPACITY once. All purchases applied and coins went from 10,000,000 to 9,998,680.
- Both Rojo projects build. Roblox still logs the EditableImage access warning in this configuration. The HUD module no longer fails. The retest was a Studio session.
- A local Roblox Player log for place `112370910007236` also contains the EditableImage denial and the TrainHud stack frame. This confirms the original failure in the distributed client. A patched Player test still needs a private test place with the candidate build.
- The Map and Settings buttons apply their outline to the button border so the fallback text stays readable.
- A clean Rojo-built preview reproduced a second startup failure. TrainHud and TrainRenderer started before sibling modules arrived in PlayerScripts. Client modules now wait for their dependencies.
- Clean build retest in Studio: HUD appeared, no avatar spawned, camera was Scriptable, and ADD ×2, MERGE, SPEED and CAPACITY applied through HUD clicks. Coins ended at 9,998,680. Studio Output was empty.
- Separate Studio run with an injected EditableImage failure: the text-labelled Settings and Map buttons worked, and ADD purchased a wagon for 40 coins. Studio Output was empty. Both builds passed. The patched Roblox Player still needs testing in a private place.

## Train presentation

- The wheels appear misaligned with the track. Verify wheel contact on straight track and through curves.
- The vehicles appear too far apart. Compare the gap on straight track and check clearance in turns.
- The camera feels floaty and jerky in the reported playtest. Check frame-to-frame movement and confirm the exact scenario against Lorian's demonstration when available.

### Train and camera retest

- The renderer now seats each chassis at the measured Meadow rail-head height and uses 7.7-stud vehicle lengths with 8-stud centre spacing. The nominal gap between bounding boxes on a straight is 0.3 studs. The server keeps its existing wagon-cell spacing.
- Vehicle poses follow a rounded path through corner tiles. Small corrections from movement snapshots decay over time so the train and follow camera do not jump when they arrive. Track changes and large corrections still resync immediately.
- Both Rojo builds passed. Studio measured all three model lengths at 7.7 studs and chassis bottoms at 1.09 studs above the board. A Meadow drive with Space covered straights and corners, collected 42 cargo and reached 600 coins. A scripted snapshot check confirmed position continuity across the end of the track loop. Studio logged its existing EditableImage and plugin warnings.
- The rail height and straight gap are verified numerically. Visual wheel contact in tight turns and the exact camera behaviour from Lorian's report still need review. The HUD fallback preserves controls, but Map and Settings text looked heavy in Studio.

### Independent wheel and spacing review

- Mesh vertices show the straight rail's inner top edges at roughly ±1.99 studs. At the current rendered scale, the locomotive's lowest tread reaches only ±1.42 and the cargo/saw treads reach ±1.94. Height alignment alone therefore leaves the treads inside the rail heads.
- The nominal straight gap is 0.30 studs. At one phase of a 90° turn, pivot distance drops to 5.66 studs and the projected chassis bounding boxes overlap by about 2.38 studs on the minimum separating axis. This flags a clipping risk. The projected boxes do not establish mesh clipping.
- Keep the straight spacing and adjust wheel gauge independently of length. Check low-angle contact for all vehicle types and overhead clearance with several wagons in both turn directions before accepting the geometry.
