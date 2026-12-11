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

## Test the train and resource stages

After building the board in Edit mode, import `Assets/MeadowTrainTemplates.glb` with **Upload to Roblox** disabled. Keep the imported model named `Scene` and run:

```lua
local scene = workspace.Scene
local templates = require(game.ServerStorage.MeadowTools.PrepareTrainTemplates)(scene)
templates.Parent = game.ReplicatedStorage
scene.Parent = game.ServerStorage
```

Start Play and hold Space or the mouse on the board. The server's snapshots drive the train, and resource updates swap or clear the affected meshes. The map button still opens the fixed overview.

If the FBXs change, regenerate the local train bundle with Blender in background mode using `--python src/studio/export_meadow_train.py`.

## Studio fixtures

Set a string attribute `TrainMinerStudioFixture` on `ServerStorage` before pressing Play to start from a prepared state. Fixtures only apply in Studio and never touch a published game's saves.

- `NearCompleteMeadow` leaves only the three weakest resources beside the track, so the level completes within seconds of driving.
- `RichMeadow` starts with 10,000,000 coins, for buying upgrades and wagons.

Remove the attribute to play a normal run.
