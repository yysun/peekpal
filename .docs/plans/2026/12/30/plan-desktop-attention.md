# Desktop attention
Base 5bd142fa759d499173a514d8d569e286464263f4. Existing unrelated workspace edits excluded. Reversible display logic only. No format or dependency change.

## Phased Tasks
### 1. Show outstanding questions and recent stops
- [x] Use the shared live Activity and host. Derive questions from existing turn keys. Prefer a working turn over a blocked turn even when the latter was newest or held. Avoid stale waiting text through the activity hold. Keep only the latest exceptional result with its remaining time across view switches. Clear on invalidation. No changes to ordinary result transfer.
- [x] Put compact notices ahead of the existing second-line detail, avoiding duplicate waiting and stop descriptions. Keep within the available width alongside usage. Restrict to desktop live.
- [x] Extend tests/status_test.gd with both sources and the scenario checks. Update docs/guide.md and CHANGELOG.md.

### 2. Verify the glance back
- [x] Run npm test on the story diff and execute .docs/tests/test-desktop-attention.md. Check screenshots at 960 × 600 with isolated events. Watch for crowding and stale information.

## Implementation
Milestone `6b492fc` passed focused headless checks and the four rendered views. The project-selected tests run separately on the same patch, excluding concurrent workspace changes.
