# Watch alerts

Base b26630bc84f56b93ca3488475311cbdd2cab0f65 plus existing uncommitted CarPlay/audio changes (preserve separately). A saved Watch opt-out uses the optional watch key in the existing phone sound preferences. Older files default to On. No migration. Main risk is mistaking restored questions for new ones.

## Phased Tasks
### 1. Establish build feasibility
- [x] In an isolated temp copy, spend up to 10 minutes checking Godot iOS project export and Ruby xcodeproj access to its host target. Proceed if editable and Swift ActivityKit available, otherwise revisit integration.
### 2. Publish a listening session
- [x] Place Watch alerts and background playback in Settings with saved opt-outs and automatic activation, shared event state across foreground and listening worker, direct mirror replay boundary and validated Relay recent events (flight.cursor + recent already carry outcomes), baselining restored or truncated history, processing each unseen row in order against prior questions before roster reconciliation. Use aggregate counts for priority and suppress uncertain completions when the capped baseline hides a question. Clear content on route changes, expire stale displays. Use the existing native callable boundary, serialize updates and end through Swift, start only in foreground. Use the filtered media line for new headline notifications and generic text for questions and completions, independent of Live Activity permission.
- [x] Embed a WidgetKit extension with shared attributes, Lock Screen, Dynamic Island and Watch small view in build.sh. Preserve older host deployment and signing path. Update iPhone guide and both READMEs.
### 3. Check the trial
- [x] Run npm test including isolated event fixtures for both sources, malformed inputs, overlap and recovery. Build unsigned for generic iOS and inspect bundle, run available simulator checks.
- [ ] Run .docs/tests/test-watch-alerts.md. Physical routing requires paired hardware. Record missing evidence.

## Evidence
- 00e6190 added the trial. 6aa35a5 fixed lost alerts before the next heartbeat after a project change. Concurrent a4bcdb3 and unstaged audio edits are separate.
- Isolated checkout of 00e6190 plus 6aa35a5 changes. npm test -- --since a4bcdb3 passed 46 tests, zero skipped. Unsigned Xcode 27.3 generic iOS build includes the activity extension. Disposable iOS 26.5 host exercised the publisher and Notification Center with provisional permission. Signed phone and paired Watch unavailable.
