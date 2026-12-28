Superseded by [Fly offline](../../../../../docs/iphone.md#fly-offline): vertical drag now climbs and dives, and with them changes the speed. A speed lever was tried and removed the same day, as the user did not like it.

> "Steering cancels Fly home" is superseded for tilt by [phone autopilot](../28/req-phone-autopilot.md).

# Hold a turn
After trying swipes on the iPhone, the user wants to control the end of a turn directly. A single drag should give continuous control without aiming at a joystick.

- [x] Hold left/right to bank and turn continuously, up/down to vary speed gradually, diagonally to do both. Greater displacement increases each response. Small drift does nothing.
- [x] Center, release or cancel stops manual input immediately. Keep the speed and new course, let the wings settle and resume normal route following. No queued swipe action.
- [x] Keep ±, readable speed, 0.5×–2× range, taps, camera, Photo, live and offline operation. Steering cancels Fly home, vertical speed alone preserves it.
- [x] Install the signed update on the same iPhone without clearing pairing and confirm installation.

Supersedes phone-gestures REQ, plan and test. Updates docs/iphone.md. No desktop, network, persistence or audio changes. User judges physical feel. No blocking questions.
