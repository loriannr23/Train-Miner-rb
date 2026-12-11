# TrainMiner client/server contract v1.1

The public instances are direct children of `ReplicatedStorage.TrainMiner`.
Clients should use `WaitForChild` for the folder and its remotes.

| Instance | Class | Direction | Signature |
| --- | --- | --- | --- |
| `Drive` | RemoteEvent | Client to server | `Drive:FireServer(holding: boolean)` |
| `BuyUpgrade` | RemoteFunction | Client to server | `BuyUpgrade:InvokeServer(kind: UpgradeKind) -> boolean` |
| `TileChanged` | RemoteEvent | Server to affected client | `TileChanged.OnClientEvent(x, y, hp, maxHp)` |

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
