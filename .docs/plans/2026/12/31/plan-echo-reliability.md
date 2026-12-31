# Echo reliability

Base 35d15247410dbe7a73519e3e1ea062dbe5b7f98f including the in-progress shared Windows server, startup wait, Chinese filter and associated tests/docs in the working tree. One integrated milestone. No public migrations or one-way changes. Versioned local endpoints separate server builds. Revert as a unit.

## Phased Tasks

First SS probe before implementation: launch an isolated Windows process with an independent watchdog and a native call holding the GIL. Require bounded termination and a fresh process reacquiring the same private pipe. Preserve Mac SIGALRM. On Windows pass a handle to the model process to its own watchdog, never kill by name. Use the same deadline calls from the common model loop.

### 1. Model readiness and safe acknowledgments
- [ ] Validate the current local listing and completion capability on both restore and selection. Cover missing, non-chat and remote aliases plus a selection change mid-validation.
- [ ] Use story_server.gd and host.gd to validate and coalesce native Ollama empty generate requests, including a readiness check before Echo after idle. Only start the generation budget after readiness. Bound loading and preserve job identity through cancellation. Check native fixtures and unchanged compatible endpoints.
- [ ] Parse the greeting before checking attributed Chinese clauses. Exercise both readers, punctuation, promises, and unchanged privacy checks.

### 2. Shared speech lifecycle
- [ ] Extend the existing Python Hub and Godot served voice with per-line queue and synthesis notifications for opted-in clients, bounded waiting and normal playback handling. Leave legacy clients unchanged. Use the shared scheduler for cancellation and disconnect.
- [ ] Bound model load and generation stalls independently of the synthesis thread on both platforms. Keep Mac alarms for native hangs and ensure Windows recovery. Test in disposable processes with fake models and short deadlines.

### 3. Verification and docs
- [ ] Update docs/guide.md and CHANGELOG.md. Run npm test and the story scenarios. Use headless tests and isolated data. Preserve the user's viewer. Report platform skips and limitations.
