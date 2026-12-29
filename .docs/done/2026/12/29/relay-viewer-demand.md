# Relay viewer demand
## Summary
The Mac sends empty heartbeats until a remote viewer requests activity. Muting preserves the visual feed.
## Verification
CR risk: non-low — desktop and relay privacy and compatibility  
CR review round: 2; reviewer: reused  
CR passed: no major findings

VR risk: non-low — coordinated desktop and relay behavior  
VR review round: 1; reviewer: reused  
VR passed: all acceptance criteria complete

1. Desktop integration verified idle startup, muted socket wake, both readers and return to idle. Direct Wi-Fi does not create a relay read.
2. Worker tests verified muted demand, internal-read exclusion, expiry and clear. Phone tests covered direct Wi-Fi and both relay paths.
3. Voice opt-in, ordering, grants, legacy behavior and Stop remain covered. Both guides describe rollout and latency. All AP tasks are complete.

The initial run passed 42/44. The serial rerun passed 26/26 including both initial failures. Evidence covers local fixtures, not a deployed Site or physical iPhone.

## Notes
Update both ends. An older relay retains continuous publishing. Allow one heartbeat plus transport time for the first viewer.
