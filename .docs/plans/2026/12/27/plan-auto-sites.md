# Automatic Sites setup

Git base a750adc2df054de63d8067bd562e7ee97f83d563. Preserve overlapping prior phone, audio, docs and credential changes in this worktree. Stage only story changes. Use the existing scoped preference and Keychain entries. Active records stay unchanged. The owner selected durable Stop. A stopped preference adds a stopped suffix to the existing private revision, preserving the original Keychain account. Older viewers cannot match the suffixed account and fail closed. Start restores the active format. No migration.

## Phased Tasks

### 1. Verify and save without the Settings exchange
- [x] First, probe Godot 4.8 private piped stdin with a synthetic value and a timeout. Require exact delivery without echo. If unsupported, stop and revisit the transport.
- [x] Extend web/relay/provision-sites.gd with connect using private stdin, a prepared workspace writer, strict Sites origin and physical workspace checks. Reuse relay_approval.gd probes and Access persistence. Verify owner-only metadata via Codex's Sites connector before handing off. The local helper can verify the guard, not audience membership.
- [x] Protect different saved destinations, including during prepare, require explicit expected previous origin for replacement, reject conflicting temporary access and stale records. Reuse an unchanged verified entry. Test with isolated credentials and a loopback guarded Worker.

### 2. Adopt verified settings
- [x] Detect new workspace revisions in host.gd at a bounded interval without polling Keychain or starting another publisher process. Load only a valid Site, respect paused workspaces, cancel stale Settings state, retire the old publisher and preserve Stop and relaunch. Test with an already running headless desktop, without clicking Settings. Replay existing manual flows and both readers.
- [x] Implement the owner’s updated Stop behavior in relay_access.gd, sites.gd and Settings. Stop writes the stopped revision, withdraws the phone grant and requests a clear. Start validates the saved credential and explicitly resumes. Forget erases both credentials. Preserve stopped intent across refresh, restart and replacement. Temporary connections still end on Stop. Collapse URL controls and Forget under Advanced. Check UI, restart and removal on disposable data.
- [x] Update the installation runbook, prompt and named living docs. Verify links and commands. Run relay and affected desktop and viewer suites.

Keep the live owner-only deployment untouched. Biggest risks are handing a token to the wrong destination or overwriting another connection. Codex must verify owner, privacy and origin. The helper must check the revision around verification, avoid redirects and never send activity. Explicit replacement or Forget can remove previous access.

## Evidence

AR risk: non-low — persistent credentials, workspace selection and live publisher replacement.
AR review round: 1; reviewer: reused.
AR passed: no blocking architecture flaws

Owner clarification: show only private Sites in end-user setup. Move self-hosting references to technical notes. Preserve the existing behavior for explicitly configured custom URLs.

First probe: headless Godot 4.8 read the exact synthetic line from a pipe (STD_HANDLE_PIPE) without echo and exited successfully. Early tests passed the existing manual fallback. User then chose persistent Stop, Start and Advanced → Forget. This supersedes previous Stop-as-delete criteria.

AR risk: non-low — durable sharing controls and credential replacement.
AR review round: 2; reviewer: reused.
AR passed: no blocking architecture flaws

After Forget reveal the empty URL field for optional manual entry as requested, without making it a prerequisite for future automatic setup.

6840aa6 implemented the helper, pickup, Settings and tests after the guarded fixture and phone handoff passed. The isolated test uses independent databases for different Sites. A Settings variable shadowed the save warning during development and was renamed before the milestone.

CR risk: non-low — persistent sharing consent and concurrent credential updates.
CR review round: 1; reviewer: reused.
CR blocked: a credential refresh can override Stop before the viewer’s next poll.

0b190db rechecks the workspace's current saved revision before Stop or Forget. The regression holds the poll until refresh finishes. The isolated test passed both orders of Stop and setup.

CR risk: non-low — persistent sharing consent and concurrent credential changes.
CR review round: 2; reviewer: reused.
CR fixed: credential refresh no longer overrides Stop or Forget before polling; rerun result passed.

TT initial run passed 30 of 31. The voice fixture timed out freeing an HTTP child that is now created only when publishing. Removed that obsolete cleanup in the existing untracked audio test. The focused test passed, retaining all assertions. Guide verification checked 216 local links and anchors, both runbook shell blocks and the signed Godot runtime lookup.

ET initial replay passed the manual handoff. The refresh-before-Stop scenario exposed another ordering. Expected Stop to remain available while the helper saves new access. A rejected heartbeat had already cleared the in-memory token, changing the button to Start before the desktop poll. Derive the button from the saved Stop choice and exercise this response explicitly.

b47e447 ties Stop to the saved choice even after a rejected heartbeat. The test now triggers that response on purpose, then presses Stop and verifies the updated preference. The isolated test passed. The viewer suite and desktop rerun passed 21 of 21 with no skips.

CR risk: non-low — sharing consent after credential rejection.
CR review round: 3; reviewer: reused.
CR fixed: rejected credentials no longer hide Stop during refresh; rerun result passed.

TT final run on macOS with Godot 4.8 and Node 22.23.4 passed 31 of 31, no skips. Ran `node --test --test-concurrency=3 tests/{settings,pairing,phone-settings,projects}.test.mjs web/relay/tests/*.test.mjs web/viewer/tests/relay.test.mjs`. The working copy includes earlier phone and audio changes.

ET completed the four scenarios in .docs/tests/test-auto-sites.md. The final run included automatic helper and guarded Worker, a rejected heartbeat during refresh, explicit switch, persistent Stop and Start, Advanced → Forget with keyboard focus and replacement text, no credentials on relaunch, manual Sites handoff, owner approval, pairing, two reader fixtures, fallback and temporary cache removal. The automatic test also passed separately from an archive of b47e447. Keychain and Sites gateway simulated. No real iPhone or live deployment changes.
