# Desktop HUD textures

DesktopHudAssets.luau maps the Roblox images to the approved Figma exports in this directory. TM_Default.png and TM_Panel.png provide the primary skins. DesktopHud.create accepts optional Action and Panel image IDs for places that need their own uploaded copies.

The module uses ScaleType.Slice and SliceCenter = Rect.new(20, 20, 76, 76) for these transparent 96 × 96 PNGs. Import at the original dimensions. Text and icons are separate UI layers.

Icons/ contains the 64 × 64 transparent exports. The HUD uses the location, currency, cargo, building, hammer, camera and navigation icons. Map, lock, merge and plus exports are available for the gameplay and inventory layouts.

Verify that the target experience can load the image assets before publishing. The Roblox IDs were tested in a local Studio play session.
