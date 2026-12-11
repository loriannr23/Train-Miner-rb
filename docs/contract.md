# TrainMiner client/server contract v1.6

The public instances are direct children of `ReplicatedStorage.TrainMiner`.
Clients should use `WaitForChild` for the folder and its remotes.

| Instance | Class | Direction | Signature |
| --- | --- | --- | --- |
| `Drive` | RemoteEvent | Client to server | `Drive:FireServer(holding: boolean)` |
| `BuyUpgrade` | RemoteFunction | Client to server | `BuyUpgrade:InvokeServer(kind: UpgradeKind) -> boolean` |
| `TileChanged` | RemoteEvent | Server to affected client | `TileChanged.OnClientEvent(x, y, hp, maxHp)` |
| `TrainState` | RemoteEvent | Server to owning client | `TrainState.OnClientEvent(distance, speed, serverTime)` |
| `TrackChanged` | RemoteEvent | Server to owning client | `TrackChanged.OnClientEvent(cells)` |

`Drive` reports input transitions. Send true when the player starts holding
the drive control and false when they release it or the input is cancelled.

`UpgradeKind` is one of `"AddWagon"`, `"Merge"`, `"Speed"` or `"Capacity"`.
The server returns true after applying a purchase, or false if it rejects it.
The client uses the replicated attributes to refresh the HUD, since replication
can arrive after the function returns. The server validates the request and owns
all authoritative state.

## Player attributes

Attributes below are set by the server on the player's `Player`
instance. Read the current values and subscribe with `GetAttributeChangedSignal`.
An unset attribute represents state that has not loaded yet. Attributes are numbers unless otherwise specified.

| Attribute | Meaning |
| --- | --- |
| `Coins` | Current balance |
| `CargoCount` | Current cargo count |
| `CargoMax` | Cargo capacity |
| `AddWagonLevel`, `AddWagonPrice` | Current add-wagon level and next price |
| `AddWagonProgress` | Buys within the current add-wagon level |
| `AddWagonStep` | Buys required at this level (32, or 33 at level 6) |
| `CanMerge` | Boolean. True when two adjacent saw wagons have the same level |
| `MergeLevel`, `MergePrice` | Current merge level and next price |
| `SpeedLevel`, `SpeedPrice` | Current speed level and next price |
| `CapacityLevel`, `CapacityPrice` | Current capacity level and next price |

## Tile updates

`x` and `y` are zero-based integer column and row indices, matching `levelLayout`.
`hp` is the remaining health after the update and `maxHp` is the tile's
full health. A tile at zero health is depleted. This event sends changes,
so clients start from the shared level data when building the board.

TM-1 creates the remote instances through Rojo. Gameplay handlers, attribute
initialization and event emission are implemented in a later ticket. Keep
purchase calls disabled until that server implementation is available.

The server also publishes the string attribute `WagonLevels` on the player.
It contains a JSON array of saw wagon levels in train order, for example
`[1,2,1]`. The locomotive and cargo wagon are implicit. Observe the
attribute with `GetAttributeChangedSignal("WagonLevels")`. An unset value
means the snapshot has not loaded. The initial snapshot is `[1]`.

## Track and train snapshots

`TrackChanged` publishes a dense Luau array of zero-based grid coordinates
`{x, y}` in driving order. The first array entry is track index zero.
Meadow starts at `(26, 27)` and drives toward `(27, 27)`. The server sends
the starting loop on join and republishes it when the loop changes in TM-7.
After connecting both handlers, clients call `TrackChanged:FireServer()`
once to request the initial snapshot. This request contains no track data.

`distance` is the locomotive distance in tiles from track index zero and
wraps at the number of cells. Each following vehicle is one tile farther
back. `speed` is tiles per second and `serverTime` is sampled with
`workspace:GetServerTimeNow()`. The server sends snapshots at about 10 Hz
while moving and sends a final snapshot with zero speed when it stops.

## Boosters (contract v1.5)

`ActivateBooster` is a RemoteFunction. Invoke it with `Damage`, `Money`,
`Capacity`, `ExtraWagons`, or `TNT`. It returns true when the action
succeeds. Boosters are free and the server owns all eligibility and timing.

Each kind publishes `<Kind>State` (`LOCKED`, `OFFER`, `ACTIVE`, or
`COOLDOWN`), `<Kind>OfferUntil` for `OFFER`, `<Kind>ActiveUntil` for `ACTIVE`, and
`<Kind>ReadyAt` for `COOLDOWN`. Each timestamp is zero outside its state.
Nonzero timestamps use `workspace:GetServerTimeNow()`. An offer lasts 120
seconds, or 180 seconds for TNT. Timed effects and cooldowns last 120
seconds. ExtraWagons grants permanent rewarded wagons and enters cooldown
immediately.

Eligible boosters start in a 120-second cooldown. An ineligible booster
stays locked until it qualifies and then starts its first cooldown.

## Track-relative buildings

The server publishes `StationX`, `StationY`, `TNTBuildingX`, and
`TNTBuildingY` on the player at join and after each accepted track update.
The coordinates are in grid units and may be fractional. The initial
Meadow positions are `(30, 28.5)` for the station and `(27.5, 30)` for the
TNT building. Show the TNT building while its state is `OFFER`.

Selling and TNT collection use a square area: the cargo wagon's cell for
selling and the stopped locomotive's cell for TNT must be within 3.5 tiles
of the building on both axes. Stopping in range during the TNT offer grants
two charges. Read `TNTCount` and invoke `ActivateBooster("TNT")` to spend a
charge. Tile removals use `TileChanged`.

## Meadow saves

The server loads Meadow progress before publishing the player attributes.
Connect `TileChanged` along with `TrackChanged` and `TrainState` before
requesting the initial snapshot. The snapshot replays damaged and depleted
resource cells. Clients that rebuild can request it again, at most once per
second. Boosters start with fresh timers.

## Level progression (contract v1.5)

The server publishes `LevelId`, `CurrentLevel` (same ID), `NextLevelId`,
`LevelComplete`, and `CompletedLevelCount`. `LevelOrder` is a JSON array
of IDs and `LevelStates` is a JSON object mapping IDs to `locked`,
`unlocked` or `completed`. The initial order is
`Meadow`, `Desert`, `North_Land`, `Beach`, `Magic_Forest`,
`Bamboo_Forest`, and `Volcanic_Plateau`. Each has a matching shared module.
`AddWagonTier` is the level of the next saw wagon purchased via ADD.

When all resources have been cleared, show the finish screen. Continue invokes `AdvanceLevel:InvokeServer(LevelId)`
and gets a boolean result. The server validates completion and saves the next
level before publishing the new `LevelId`. Coins, cargo, wagons, upgrades,
TNT, field piles, and booster timers reset. Prior level completions carry
over within the current circuit. After its last level, the server moves the
first ID to the end of the saved order and starts that moved level at the
last index. The moved level is marked unlocked when Continue is available. TNT is locked on the first level of a new save
and stays enabled after the player reaches any later level.

When `LevelId` changes, build that level from its shared module, connect or
retain the snapshot handlers, and request `TrackChanged:FireServer(LevelId)`.
The server waits for the matching request before accepting motion on the new
board. `TrackChanged.OnClientEvent(cells, levelId)` labels the matching track.
Meadow clients may continue sending a request without an argument.

## Field piles and cargo (contract v1.6)

A destroyed or damaged resource drops cubes onto the rail cell of the saw
wagon that hit it. `PileChanged.OnClientEvent(x, y, batches)` describes the
whole pile on that cell. `batches` is an ordered list of `{tile, count}`,
where `tile` is the resource's `levelLayout` id and selects its colour. An
empty list means the pile is gone. The server sends it when cubes drop,
when the cargo wagon picks a pile up, and when track growth moves piles off
removed rail cells onto the closest remaining one (an empty list for the old
cell, then the merged pile for the new one). The snapshot requested with
`TrackChanged:FireServer` replays every pile after the tiles.

`CargoTypes` is a JSON array of `{tile, count}` in pickup order, so the
cargo stack can colour each cube. Its counts add up to `CargoCount`. It
empties when the cargo is sold. A `tile` may be missing for cargo restored
from a save made before v1.6; draw those cubes in a neutral colour.
