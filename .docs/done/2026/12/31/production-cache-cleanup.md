# Automatic production cache cleanup

## Summary

After confirming a new window, PeekPal keeps its build, the last other build launched, and all builds used in the past seven days. Each viewer owns a reservation before it starts and records its PID directly. Only an empty reservation directory can be claimed for cleanup.

## Verification

[Production trials and scenarios](../../../tests/test-production-cache-cleanup.md) cover the delayed handoff, competing launches, preservation during a view switch, post-exit reclamation and partial deletion. Both real Mac trials finished with the two expected builds. Test windows exited and temporary homes were removed.

AR risk: non-low — automatic deletion across independent workspaces.
AR review round: 3; reviewer: reused

AR fixed: viewer-owned PID receipts prevent shared log collisions. Only the claimant can retire a path. Rerun result passed.

SA risk: non-low — a suspended cleaner can resume after a new launch.
SA review round: 2; reviewer: reused

SA passed: no blocking scenario gaps

CR risk: non-low — recursive deletion must be limited to retired production data.
CR review round: 2; reviewer: reused

CR fixed: cleanup verifies ownership before deleting retired copies and cancels only known pre-launch failures. Rerun result passed.

npm test with installed Godot 4.8 passed 121 tests with seven Windows skips. The affected rerun passed 24 with two Windows skips.

VR risk: non-low — shared desktop logic, native Windows run pending CI.
VR review round: 1; reviewer: reused

VR passed: all acceptance criteria complete

## Notes

No native Windows execution on this Mac. Untracked builds, uncertain handoffs, and interruptions before retirement is marked can leave files behind. The guide describes manual removal after closing all windows. No background task or changes to development caches, user data, GodotPal or GitPal.
