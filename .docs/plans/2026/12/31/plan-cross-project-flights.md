# Cross-project flights
Base aca9250a60f1143472f5c557cd2d44f31180a683. Separate concurrent speech edits excluded. No one-way changes.
Keep automatic focus and existing selected reader. Use the scan worker's project inventory for additional current activity, projecting only app, local project name, anonymous identity, elapsed time and question state into shared live Activity. Keep that roster out of remote counts and events, narration, replay, commits and disk. Verify eligible workspace and owner across worktrees before inclusion. Pin one verified identity, fail closed on ambiguity. Use existing log translators and incremental offsets with bounded work, stale scan rejection and immediate roster removal on lock. Avoid expensive Git and history work on cold folders. Check Windows deferred write timestamps and path reuse. Review found copied Claude logs, interrupted background loading, stale account pinning and mixed-account Claude visibility require explicit checks. Verify label spacing for distant planes and clarify the sharing dialogs.
## Phased Tasks
### 1. Live scope and identification
- [x] Implement worker roster, lock lifecycle and live display with labels under planes between events only for two or more active projects (latest user clarification). Use the same repository name for detecting multiple projects and for display, including nested workspaces. Match names case-insensitively on Windows. Color the displayed headlineâ€™s repository labels gold while the selected project has a visible live headline. Keep physical checkout and ownership checks for locking and sharing.
- [x] Add paired fixture coverage and update user docs, index and changelog.
### 2. Verification
- [x] Run npm test for the story diff including Windows coverage.
- [x] Execute .docs/tests/test-cross-project-flights.md and verify cleanup.

## Local milestones
- a5d665d added the live roster, labels, scope tests and user guidance. The first Windows run exposed a type inference error.
- 0566d4e fixed that error and validated copied Claude logs using a linked worktree. The rendered Claude fixture passed.
- 2eae985 unified repository name detection and display and highlighted headline sources. The Windows three-plane rendering and color checks passed.
- 2da283e kept the gold labels during headline transitions. Verification is tracked below.

## Verification
Godot 4.8 on Windows x64. The 37-file selection from npm test -- --since f74d652 passed 125, failed 2 and skipped 29. The final transition change selected 10 files with npm test and passed 59, failed 1 and skipped 8. The readback import and intermediate worktree balloon count both passed in a serial retry. The private Site handoff passed in a focused phone test. No assertions were relaxed. The aggregate runs were not green.
Both source fixtures passed in headless tests and rendered Windows viewers at 960×600. The three-plane case showed two gold labels and one white while the selected headline was visible. Four planes remained distinct with a Claude question. The outgoing headline transition passed on the final fixture. Relay snapshots counted only selected sessions before and after switching. No temporary test processes remained and the empty leftover test home was removed.
