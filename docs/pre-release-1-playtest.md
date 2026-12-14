# Pre-release 1 playtest

Baseline: `0812a2e` on `codex/release/pre-release-1`.

## HUD and avatar at join

- Reproduced in Studio Play using Train Miner place `112370910007236`. The default avatar appeared and the HUD was absent. Output reported `EditableImage is not accessible`, then an error loading `HudIconAtlas` from `TrainHud`.
- The HUD now treats the atlas as optional, keeps Map and Settings labelled without it, and the gameplay server disables avatar spawning.
- Retested in the same Studio place with the patched scripts and `RichMeadow`. The HUD appeared, the camera was Scriptable, and no player character spawned. Clicked ADD twice, MERGE once, SPEED once and CAPACITY once. All purchases applied and coins went from 10,000,000 to 9,998,680.
- Both Rojo projects build. Roblox still logs the EditableImage access warning in this configuration. The HUD module no longer fails. The retest was a Studio session.

## Train presentation

- The wheels appear misaligned with the track. Verify wheel contact on straight track and through curves.
- The vehicles appear too far apart. Compare the gap on straight track and check clearance in turns.
- The camera feels floaty and jerky in the reported playtest. Check frame-to-frame movement and confirm the exact scenario against Lorian's demonstration when available.

### Train and camera retest

- The renderer now seats each chassis at the measured Meadow rail-head height and uses 7.7-stud vehicle lengths with 8-stud centre spacing. The nominal gap between bounding boxes on a straight is 0.3 studs. The server keeps its existing wagon-cell spacing.
- Vehicle poses follow a rounded path through corner tiles. Small corrections from movement snapshots decay over time so the train and follow camera do not jump when they arrive. Track changes and large corrections still resync immediately.
- Both Rojo builds passed. Studio measured all three model lengths at 7.7 studs and chassis bottoms at 1.09 studs above the board. A Meadow drive with Space covered straights and corners, collected 42 cargo and reached 600 coins. A scripted snapshot check confirmed position continuity across the end of the track loop. Studio logged its existing EditableImage and plugin warnings.
- The rail height and straight gap are verified numerically. Visual wheel contact in tight turns and the exact camera behaviour from Lorian's report still need review. The HUD fallback preserves controls, but Map and Settings text looked heavy in Studio.
