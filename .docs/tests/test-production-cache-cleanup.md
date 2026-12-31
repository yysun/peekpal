# Production retention and safety

With disposable cache roots and controlled dates, test current, previous, recent, expired, unmarked and unrelated entries. Exercise two pending viewers on an old build, live and dead PID combinations, a stalled claim followed by a new launch, a second cleanup and resumption of the first cleaner without disrupting the new launch, malformed records, links and deletion failure. Verify no partial copy launches and retries remain safe.

Run real production on Mac with temporary sessions. Keep an old viewer open and age its cache while launching other builds from other workspaces. Verify another eligible build disappears, switch the protected window to another view and check its PID and log. Close it, relaunch and observe reclamation. Delay PID reporting through the launcher fixture and check retention during that gap. Simulate a retry in the same workspace. A late first viewer must only claim its own token, even when its PID appears in the shared log. Check the Windows launcher records its actual viewer in the native Windows test. Close all test viewers and remove fixtures.

## Observed on macOS

The delayed Mac fixture held a viewer before PID publication while a second reservation for the same workspace was pending. After cleanup the first viewer claimed only its own token. The retry remained protected. Shared tests covered concurrent launchers, a stalled claim and resumption, exited and live PIDs, unrecognized records, age limits, links, unmarked copies, a matching but unowned quarantine name, and partial deletion followed by retry.

Ran the production scenario twice in separate disposable homes with Godot 4.8. For each trial, launched four distinct builds from three workspaces. A 12-day-old running Plane window retained its files and loaded Kart under the original PID. A closed 10-day-old build disappeared. The previous build aged eight days survived. After closing the first viewer, reopening the newest build in Voyage removed the original build and left exactly two copies. No viewer errors. Verified all trial PIDs exited.
