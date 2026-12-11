# Desktop HUD textures

Import TM_Default.png and TM_Panel.png as Roblox images. Pass their asset IDs to DesktopHud.create as the Action and Panel entries, using the rbxassetid:// prefix.

The module uses ScaleType.Slice and SliceCenter = Rect.new(20, 20, 76, 76) for these transparent 96 × 96 PNGs. Import at the original dimensions. Text and icons are separate UI layers.

The other PNGs are available for button states. The HUD currently uses a built-in gradient when an image ID is absent.
