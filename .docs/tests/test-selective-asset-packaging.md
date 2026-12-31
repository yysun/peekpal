# Production package checks

1. Pack the base and candidate via npm pack. Compare tarball and unpacked sizes, confirm both scenes and original sources ship without editor data. Compare Kart meshes, transforms, wheels and texture pixels and Voyage pixels with the imported originals. Open all four views without import.
2. Launch the unpacked candidate in Plane with isolated logs and session homes. Remove its npm app directory and request Voyage, Kart, Living Type and Plane in the same process using a second launcher copy. Get the running viewer’s actual --path and compare its voice scripts, pronunciations and Windows discovery script to the packed originals after removal. Load the discovery module offline. Require successful log transitions and no script or resource errors. Check a new version leaves the old copy intact. Use different workspaces to race publication. Cover concurrent publication and failed preparation with automated tests.
3. Alternate original and candidate Mac Plane launches for at least three pairs with empty session homes and the same installed verified Godot. Use empty application caches for cold runs and reopen closed windows for warm runs. Measure Node spawn to startup ready and watching. Inspect import absence, record variability, and remove test data and viewers.

## Package and cleanup evidence

Compared fcf2851 and 2a35807 via npm pack. Sizes are bytes for PeekPal alone, excluding the separate engine, dependencies and GitHub repository download.

| Package | Compressed | Unpacked |
|---|---:|---:|
| Original | 36,172,451 | 37,386,168 |
| Selective | 36,310,067 | 37,577,705 |

The tarball added 137,616 bytes (0.38%). It contains both scenes and both GLBs, with no editor cache or import sidecars. The asset test matched the original surfaces, transforms, four wheels per car, color map and decoded sky pixels.

On Mac the final packaged Plane viewer ran under PeekPal/apps. After deleting the unpacked installation, a second launcher switched that same PID through Voyage, Kart, Living Type and back to Plane without errors. All five helper files matched the second tarball extraction. The discovery module built a 286-byte announcement offline. Concurrent processes in separate workspaces shared one complete copy. A changed pronunciation file produced a second copy without affecting the first.

## Mac startup

Apple M5, macOS 27.3, Node 22.23.4, verified Godot 4.8 stable already installed. Real Plane windows from unpacked packages. Empty session fixtures, no model. Timed from Node spawn, polling logs about every 5 ms. Cold means a new home with no app copy or imports. Warm reopens after stopping that window, keeping its cache. Five pairs, original first on odd pairs. No time for network or npm installation. Some early runs overlapped local regression checks.

| Pair | Cold watching, original → packaged (ms) | Warm watching, original → packaged (ms) |
|---|---:|---:|
| 1 | 6173 → 2395 | 1582 → 1653 |
| 2 | 5005 → 2486 | 1387 → 1464 |
| 3 | 5327 → 2759 | 2763 → 3145 |
| 4 | 8005 → 2679 | 2047 → 2272 |
| 5 | 5475 → 2265 | 2277 → 1623 |

Median cold time to first frame fell from 5449 to 2466 ms and to watching from 5475 to 2486 ms. All five cold pairs improved. Median warm time to watching fell from 2047 to 1653 ms, yet four matched pairs were slower. To check the discrepancy, ran seven more warm pairs on the same caches with regression tests finished, continuing to alternate order.

| Additional warm pair | Original watching (ms) | Packaged watching (ms) |
|---|---:|---:|
| 6 | 1493 | 2528 |
| 7 | 1462 | 1723 |
| 8 | 1431 | 1392 |
| 9 | 2243 | 2207 |
| 10 | 1546 | 1491 |
| 11 | 1608 | 1529 |
| 12 | 1425 | 1433 |

Across all 12 warm pairs the median first frame moved from 1546 to 1616 ms and watching from 1564 to 1638 ms. Seven pairs were slower, five faster. The median paired change was +39.5 ms. The warm measurements vary too much to attribute the slowdown to one step. All final runs reached the first frame and watching without logged errors or warnings.
