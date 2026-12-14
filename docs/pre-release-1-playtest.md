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
