# Plane launch

From a clean packaged app, enter Plane. Check its actual land mesh, material and layers against the generator. Ensure missing or stale output is detected. Regenerate twice using the same engine and compare results.

On Mac, alternate original and updated live.mjs launches for at least three pairs with the same installed engine and empty session fixtures. Start from empty import caches, then reopen each closed window on its warm cache. Compare median times to startup ready and watching. Record the graphics-to-view phase separately to distinguish mesh cost from import and OS variance. Reject broken starts and report timing noise. Clean up test homes and processes.

## Mac results in milliseconds

Apple M5, macOS 27.3, Godot 4.8 stable, Node 22.23.4. Compare f99a3da and de83daf. Alternated order between pairs, original first on odd pairs. Each entry starts Node on app/scripts/live.mjs plane in a disposable project with empty session folders. Cold means no imported app. Warm means reopening the closed viewer with imports present. Godot was already installed. No npm or engine download. Observed logs about every 4 ms.

| Pair | Cold watching, original → baked | Warm watching, original → baked |
|---|---:|---:|
| 1 | 7669 → 7146 | 2600 → 1877 |
| 2 | 6683 → 6579 | 2182 → 2086 |
| 3 | 6924 → 7610 | 2770 → 2325 |
| 4 | 6255 → 5523 | 1833 → 1609 |
| 5 | 6176 → 5293 | 1809 → 1535 |

| Median | Cold, original → baked | Warm, original → baked |
|---|---:|---:|
| startup graphics to view plane | 536 → 182 | 481 → 190 |
| Spawn to startup ready | 6642 → 6532 | 2162 → 1862 |
| Spawn to watching 0 | 6683 → 6579 | 2182 → 1877 |

All 20 viewers reported the Plane view, first frame and zero eligible sessions without errors. The graphics phase improved every time. In cold pair 3 the updated viewer reached host initialization 1058 ms later, outweighing a 414 ms graphics saving. Cold totals are sensitive to import and OS time.
