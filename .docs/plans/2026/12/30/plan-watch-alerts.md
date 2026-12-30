# Watch alerts

Base b26630bc84f56b93ca3488475311cbdd2cab0f65 plus existing uncommitted CarPlay/audio changes (preserve separately). Reversible source and generated project changes only. No migration. Main risk is mistaking restored questions for new ones.

## Phased Tasks
### 1. Establish build feasibility
- [x] In an isolated temp copy, spend up to 10 minutes checking Godot iOS project export and Ruby xcodeproj access to its host target. Proceed if editable and Swift ActivityKit available, otherwise revisit integration.
### 2. Publish a listening session
- [x] Add a session toggle to phone settings, shared event state across foreground and listening worker, direct mirror replay boundary and validated Relay recent events (flight.cursor + recent already carry outcomes), baselining restored or truncated history, processing each unseen row in order against prior questions before roster reconciliation. Use aggregate counts for priority and suppress uncertain completions when the capped baseline hides a question. Clear content on route changes, expire stale displays. Use the existing native callable boundary, serialize updates and end through Swift, start only in foreground. Generic local notifications independent of Activity permission.
- [x] Embed a WidgetKit extension with shared attributes, Lock Screen, Dynamic Island and Watch small view in build.sh. Preserve older host deployment and signing path. Update iPhone guide and both READMEs.
### 3. Check the trial
- [ ] Run npm test including isolated event fixtures for both sources, malformed inputs, overlap and recovery. Build unsigned for generic iOS and inspect bundle, run available simulator checks.
- [ ] Run .docs/tests/test-watch-alerts.md. Physical routing requires paired hardware. Record missing evidence.
