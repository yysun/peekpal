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
- [ ] Add regression cases and test selection. Run selected npm test since base, native Mac and isolated launch checks per test spec. Windows PC verification deferred by request.
- [ ] Update terminal guide, setup skill, docs index and changelog. Review and record evidence.

7dddf52 passed the bounded AppKit probe and both native handoff checks on Mac. Use the Godot log for dev child output too, since a Windows GUI executable may have no console. Keep explicit dev log paths intact.
