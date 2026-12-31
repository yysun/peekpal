# Idle Relay balloon

## Summary

A viewer can ask an idle desktop for current Git changes without reviving activity. On iPhone the same double-tap silently restores a missing summary from the current project and connection. Project changes invalidate old taps without revoking a paired listener.

## Verification

VR passed: all acceptance criteria complete

All reviews covered non-low risk changes to authorization, privacy and continuity.

- AR fixed: scoped viewer retries to the project, rerun result passed (round 2, reused reviewer).
- SA passed: no blocking scenario gaps (round 1, independent new reviewer).
- CR fixed: preserved paired listening, tested pending takeover and corrected legacy negotiation, rerun result passed (round 3, reused reviewer).
- VR round 1, reused reviewer. See [scenarios and evidence](../../../tests/test-idle-relay-balloon.md) and [plan](../../../plans/2026/12/31/plan-idle-relay-balloon.md).

On macOS, 140 passed together and the one Sites setup connection failure passed unchanged in isolation. Its cause remains unconfirmed. Two Windows-only checks skipped. No physical iPhone or rendered browser gesture test. The 30-minute hosted test covered the isolated transport. Integrated tests used local fixtures.

## Notes

Update Relay before desktop and viewers. While sharing, budget roughly one extra indexed lookup per second per desktop. No migration, release or deployment. Local implementation commits b365d18, ec3b6bf and 099a2d6.
