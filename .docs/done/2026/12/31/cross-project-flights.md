# Cross-project flights

## Summary
Unlocked windows keep active chats from other projects in view. Planes show repository names between events when the names differ. Gold identifies the displayed headline’s repository. The padlock restricts the window to the selected project and linked worktrees. Remote activity, messages and stored stories keep their selected-project scope.

## Verification
AR risk: non-low — concurrent scanning and project privacy.
AR review round: 7; reviewer: reused.
AR passed: no blocking architecture flaws.

CR risk: non-low — workspace checks, sharing and display lifecycle.
CR review round: 5; reviewer: reused.
CR fixed: corrected copied Claude logs, mixed-account handling, loading, approval copy and headline transitions; rerun result passed.

VR risk: non-low — desktop scope and sharing.
VR review round: 1; reviewer: reused.
VR passed: all acceptance criteria complete.

- Both source fixtures passed on Windows. Rendered checks covered repository labels, headline colors, event priority and questions.
- Lock, unlock, completion and automatic switching passed with linked worktrees.
- Account and workspace checks held. Relay snapshots included only selected sessions.

Both aggregate runs had failures. All three affected tests passed on focused retries. The runs skipped 29 and 8 tests respectively. Native macOS and physical iPhone remain unverified.

## Notes
The [plan](../../../../plans/2026/12/31/plan-cross-project-flights.md) records commits, run counts and the failed checks. Matching names suppress redundant labels only. A clone with the same name does not gain access to a locked project.
