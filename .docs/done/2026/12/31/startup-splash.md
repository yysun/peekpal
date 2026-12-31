# Startup splash

## Summary

New PeekPal desktop launches start a native helper before Godot setup. A first frame or minimized host hands progress to the viewer. Optional local models can finish in the background. Focus requests reuse the existing window.

## Verification

VR passed: all acceptance criteria complete for the agreed scope. The Mac run passed 110 tests, and both failures passed on serial rerun. Minimized handoff and restore passed. Model startup used fixtures. Seven Windows-only tests were skipped, with PC verification deferred to the user as agreed.

- AR passed: no blocking architecture flaws. SA passed: no blocking scenario gaps. The checks include a minimized launch and deselection during warmup.
- CR fixed: the assertion now requires handoff before the zero-draw marker. Rerun result passed by inspection.
- The final Mac window test recorded zero draws on minimized reopen and 109 after restoring. The isolated launcher trials covered cold and warm import, focus, save restart, owner interruption, import failure and unavailable helper. Temporary viewers closed.
- GodotPal 1.0.3 passed all four tests including a clean runtime download and a warm cache hit. PeekPal verification covers 7dddf52, 3a3612f and c733cce plus the final minimized assertion. See the [plan](../../../../plans/2026/12/31/plan-startup-splash.md) for test contention and reruns.

## Notes

Windows native behavior remains unverified. Use the [PC checks](../../../../tests/test-startup-splash.md) on a Windows x64 desktop. No Windows CI or PeekPal push. Restart an existing dev watcher once to load the updated Node launcher.
