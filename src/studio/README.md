# Meadow in Studio

1. Build the local preview place with `rojo build src/studio/meadow.project.json -o Meadow.rbxlx` and open it in Roblox Studio.
2. Import `Assets/MeadowTemplates.glb` into Workspace with **Upload to Roblox** disabled. Keep the imported model named `Scene`.
3. Run the following in Studio's command bar.

```lua
local tools = game.ServerStorage.MeadowTools
local scene = workspace.Scene
local templates = require(tools.PrepareMeadowTemplates)(scene)
scene.Parent = game.ServerStorage
templates.Parent = game.ServerStorage
require(tools.BuildMeadow)(templates, workspace)
local target = Vector3.new(236, 0, 244)
workspace.CurrentCamera.FieldOfView = 34
workspace.CurrentCamera.CFrame = CFrame.lookAt(target + Vector3.new(52, 145, 55), target)
```

The GLB contains the meshes used in this preview, including the three tree palette variants. The source FBXs and palettes are in `Assets/`. The preview reads the canonical Meadow map via Rojo. Set a wider camera distance to see the whole board.
