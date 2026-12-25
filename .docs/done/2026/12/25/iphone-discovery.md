# Discover and resume a live flight
## Summary
One Mac advertises Plane through Bonjour. The installed iPhone pairs with a code in the Mac terminal and a matching-value confirmation on the phone. Locking the phone suspends the connection. Reopening resumes the current 30-minute flight.

## Verification
AR risk: non-low — temporary credential storage and trust confirmation.
AR review round: 2; reviewer: reused.
AR passed: no blocking architecture flaws.

CR risk: non-low — pairing and temporary iOS credentials
CR review round: 3; reviewer: reused
CR passed: no major findings

VR risk: non-low — Wi-Fi discovery, trust and physical-device recovery
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

- Verified wrong-code, unconfirmed-host, competing-viewer and changed-certificate rejection. Cache expiry and Forget Mac passed.
- Confirmed a 15-second physical lock, authenticated resume without another code, fresh activity and disconnected state after host shutdown.
- All 40 real event acknowledgements arrived within 196 ms. The phone averaged 29.61 FPS over 60.011 seconds at N = 82.
- Desktop tests passed 36 with one Windows-only skip. All four E2E views passed. The pre-existing 18-instance exit warning remains.

## Notes
On iPhone 13 Pro Max with Godot 4.8, the first build lost the pairing after lock. The revised viewer recovered from both process replacement and physical lock. The phone keeps temporary credentials in its private tmp folder and requires a new pairing for a new Mac process. Timing includes the return acknowledgement after drawing and excludes log polling. See the [trial guide](../../../../iphone-live-plane.md).
