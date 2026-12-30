# Remember minimized windows

## Summary

PeekPal remembers whether each launcher window was minimized. A launch folder and its session homes identify the window, even when it follows another project. Restoring the window clears the minimized preference. A failed save gets another try on clean exit.

## Verification

- `npm run test:minimize` passed on macOS with Godot 4.8. The window reopened minimized with zero draw calls. A second session home opened normally. After a failed save on restore, quitting and restarting opened a visible window. Drawing resumed in all four views.
- `npm test` in an isolated checkout of the window changes passed 134 tests, skipped three Windows-only tests and failed one local headline test. That test passed on its own with `node --test tests/story-server.test.mjs`. Windows behavior remains unverified.

## Notes

The user accepted a brief flash or focus change on macOS while Godot starts. The native workaround was removed. Project locks still reset on launch.
