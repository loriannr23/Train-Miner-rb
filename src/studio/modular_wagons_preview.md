# Saw and cargo wagon preview

Use a separate Roblox Studio copy. Sync this branch with Rojo. Follow [the track preview guide](modular_track_preview.md) to install the modular track and optional animated locomotive. Then import the four FBX files in `Assets/Blender/ModularWagons`, with their original names, scale and origins. Run `install_modular_wagons.luau` in edit mode before pressing Play.

## Playtest checklist

- Check the order: locomotive → saw wagon → two open cargo wagons. Check coupling gaps on a straight and through a curve. The first spacing uses the older train's first wagon position because there is no locomotive coupler metadata.
- Check the horizontal blade on the right side. It rotates around local Y, scales with the equipped saw tier and carries a separate rail-height HarvestPoint. Confirm resources lose HP as the saw wagon passes, and their drops are collected on the next saw-wagon lap.
- Watch cargo crates appear in the two open pods. They represent the current player's inventory and are capped visually. Depot entry clears these crates by updating the player's cargo; the prototype does not impose a new capacity limit.
- Check that the locomotive entering the depot sells the current load once. The following wagons should not trigger a second sale. Continue for a second lap and confirm the station can sell again.
- Verify player-facing text in English across the HUD, saw inventory, resource notifications, sale results and town. The separate Figma HUD is tracked in PR #12 and its gameplay integration.
- Legacy places without the modular consist still use their original harvest position and visuals.

Studio import scale, coupling gaps and in-game behavior remain to be checked with the real FBX imports.
