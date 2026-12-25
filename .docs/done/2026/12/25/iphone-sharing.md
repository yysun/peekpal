# iPhone workspace sharing

## Summary

Pair one phone from the Mac viewer. Reopen the workspace shortcut to resume. Either device can force a fresh connection without changing trust. The Mac presents the live headline, topic names and selected messages for both sources. The phone renders Plane locally.

## Verification

VR passed: all acceptance criteria complete at `d2fed05`. The user confirmed both manual reconnects returned to Live. Physical draw acknowledgements were 66–100 ms after reconnect and 65 ms after shortcut restart. The iPhone sustained 30 FPS over 60 seconds. TT passed 37 with one Windows skip, ET passed 4/4, and the strict recovery trial passed on rerun after one 1,027 ms concurrent-launch outlier.

## Notes

One development run lost the phone record for an unknown reason. The Mac record was backed up and both devices confirmed a fresh pair. The next signed update retained it. Missing records still require pairing. The isolated trial covers loss on either side. The physical test restarted apps and locked the phone without rebooting the Mac. See the [guide](../../../../../docs/iphone.md).
