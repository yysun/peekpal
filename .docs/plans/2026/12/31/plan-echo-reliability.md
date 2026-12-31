# Echo reliability

Base 35d15247410dbe7a73519e3e1ea062dbe5b7f98f including the in-progress shared Windows server, startup wait, Chinese filter and associated tests/docs in the working tree. One integrated milestone. No public migrations or one-way changes. Versioned local endpoints separate server builds. Revert as a unit.

## Phased Tasks

First SS probe before implementation: launch an isolated Windows process with an independent watchdog and a native call holding the GIL. Require bounded termination and a fresh process reacquiring the same private pipe. Preserve Mac SIGALRM. On Windows pass a handle to the model process to its own watchdog, never kill by name. Use the same deadline calls from the common model loop.

### 1. Model readiness and safe acknowledgments
- [x] Validate the current local listing and completion capability on both restore and selection. Cover missing, non-chat and remote aliases plus a selection change mid-validation.
- [x] Use story_server.gd and host.gd to validate and coalesce native Ollama empty generate requests, including a readiness check before Echo after idle. Only start the generation budget after readiness. Bound loading and preserve job identity through cancellation. Check native fixtures and unchanged compatible endpoints.
- [x] Parse the greeting before checking attributed Chinese clauses. Exercise both readers, punctuation, promises, and unchanged privacy checks.

### 2. Shared speech lifecycle
- [x] Extend the existing Python Hub and Godot served voice with per-line queue and synthesis notifications for opted-in clients, bounded waiting and normal playback handling. Leave legacy clients unchanged. Use the shared scheduler for cancellation and disconnect.
- [x] Bound model load and generation stalls independently of the synthesis thread on both platforms. Keep Mac alarms for native hangs and ensure Windows recovery. Test in disposable processes with fake models and short deadlines.

### 3. Verification and docs
- [x] Update docs/guide.md and CHANGELOG.md. Run npm test and the story scenarios. Use headless tests and isolated data. Preserve the user's viewer. Report platform skips and limitations.

## Implementation and review

- The Windows probe stopped a GIL-holding native call using a handle restricted to the test model process. A fresh listener reclaimed the pipe.
- 070b1a9 implemented the integrated change. Focused headless tests and the real Windows Qwen playback test passed. Review found model ordering, Chinese attribution and a pre-ready queue timeout to correct.
- 150683d addressed the review. A cold-load test now submits agent evidence before readiness and checks the request order. A fixture handshake ensures the Windows process enters its native stall after the test client connects. The account reset clears the whole live headline and cancels pending summaries before releasing Echo. The two reset failures were also reproduced at the base commit.
- Independent architecture and code reviews passed after corrections. An in-memory socket test exercised two clients before loading, ordered status and audio, and the shared alarm sequence on Windows. Native macOS playback remains untested.
- Final npm test -- --since 35d1524 selected 29 files. 108 tests passed, 30 skipped and none failed. The opt-in Windows playback test ran separately and passed with zero skips in each audio stream.

## 4. Fast bursts and verification follow-up

The user reported dropped speech during fast messages after the first verification run. Extend the existing queue in place. The first review of verification also requested a wider eligibility matrix and a cancelled-load case.

- [x] In session.gd collect all eligible requests in one unambiguous chat, preserving filtering and completion checks. Keep competing chats in one scan excluded. Explicit stop or withdrawal still cancels outstanding Echo work.
- [x] In host.gd reserve positions for both model updates and Echo at arrival. Resolve each slot separately. Serialize acknowledgments, remove failed slots, and discard pending private work on cancellation. Keep voice and display in lockstep through the last audio frame including repeated text. Preserve distinct model and raw-display rules.
- [x] Cover both sources in fast batches, consecutive scans, repeated text, concurrent generation, invalid entries and cancellation with fake speech. Test a model disappearing after discovery, non-chat and remote eligibility on restore and selection and a cancelled in-flight load. Update guide, changelog and run selected tests since the story base.

Preserve reader order inside a scan. Merge user items with summary requests by the chat's message index before reserving display slots. For both agents assert user A, agent A, user B appear in that order with Echo and On. Cover a repeated line and a rejected middle slot. Raw agent messages retain reader dispatch order.

- 107e3f5 added per-message reservations and paired Codex and Claude Code burst scenarios. Selected tests passed with 108 passes and 30 skips. Real Windows Qwen delivered six rapid English and Mandarin lines in sequence, including repeats. All six audio streams ended and the queue drained. Godot reported an ObjectDB warning on test shutdown.
- 7b73cf1 transfers model priority directly between consecutive Echo jobs. Independent code review passed after this correction.
- 84b3010 retains each cache until its background save finishes. A repeat run exposed a freed cache after successful delivery. A headless stress check verified 500 ordered writes after the fix. The remote restore fixture now lists the alias during startup. All three choice tests passed separately. The final selected run included concurrent phone changes and passed 110 tests with 30 skips and no failures.
