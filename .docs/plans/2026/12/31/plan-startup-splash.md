# Startup splash

Base c3448a33c3898fcdce286bbde3758046f919e247. Non-low risk across launch, native UI and rendering. No migration or breaking contract. Roll back by reverting the story and dependency pin.

## Phased Tasks

### 1. Native feedback
- [x] First probe AppKit via system JXA in an isolated window within 30 seconds. Require a rendered label and clean exit before integration.
- [x] Pin published GodotPal 1.0.3 with optional progress events. Add a separate AppKit or Windows PowerShell WinForms process with animation independent of synchronous setup. Use per-launch private fixed labels, owner lifetime and best-effort cleanup. No policy changes.
### 2. Launch and handoff
- [x] Start before prepare in live and before resolution in dev including restarts. Feed actual phases. Follow live log and dev child output for allowlisted host signals. Bound waits and clean up on errors, exits and restarts. Keep confirmation independent of splash availability.
- [x] Signal ongoing work from host and hand off after first drawn interactive frame or explicit minimized ready signal when rendering is suspended. Show pending work without intercepting input, clear each on completion, failure or deselection even with a late response. Preserve asynchronous model paths.
### 3. Verify and document
- [x] Add regression cases and test selection. Run selected npm test since base, native Mac and isolated launch checks per test spec. Windows PC verification deferred by request.
- [x] Update terminal guide, setup skill, docs index and changelog. Review and record evidence.

7dddf52 passed the bounded AppKit probe and both native handoff checks on Mac. Use the Godot log for dev child output too, since a Windows GUI executable may have no console. Keep explicit dev log paths intact.

3a3612f passed the launch and model fixtures, Mac native window test and minimized restore. Isolated live cold and warm runs opened new viewers. A second focus request reused the same PID without a helper. Saving a source copy started a fresh dev viewer and splash.

c733cce addresses review findings. The host logs graphics immediately before view construction. The Windows helper allows concurrent writes and deletion while reading. Review passed by inspection. A forced owner exit stopped the Mac helper. Failed imports returned the original failure and missing helper files allowed continued startup.

An instrumented temporary Mac copy confirmed saved minimized state on live, dev and save restart. macOS can finish minimizing after the first draw. Require handoff before the zero-draw check and require real drawing after restore. With both startup jobs held pending in a temporary dev copy and the first frame delayed, the native status and viewer footer both reported Starting Ollama and Qwen. Model servers were simulated.

The first npm test -- --since c3448a3 selected 29 files. Concurrent imports caused timeouts while unrelated headline work was also changing in the checkout. Replayed the same 29 files from an isolated copy of c733cce with concurrency three. Readback's delayed-response assertion and the 40-second Qwen test failed under load. Both passed on a serial rerun (39.5 s and 6.2 s). The Windows patch excludes other work and passed git apply --check against c3448a3.
The isolated run passed 110 tests with seven Windows-only skips. The two failures passed separately as recorded above. The final Mac minimize test passed, including phase order, handoff before restore, suspended rendering and usable restored views.
