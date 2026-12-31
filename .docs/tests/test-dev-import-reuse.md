# Dev import reuse

Use disposable project, homes and app copies with the same Godot and Node. Launch tests/dev.mjs --headless with GODOT set and stop each watcher via SIGINT. Time from spawning Node to the first watching count. Compare three original runs, a cold run and three independent warm runs. Confirm no import on warm runs, no script or asset errors and no generated checkout files.

With a running watcher, edit a script to print a marker. Check restart shows that marker without importing. Change a texture and verify import runs again and the viewer starts. Clear the cache and confirm cold recovery. Check isolated concurrent copies through automated tests.
