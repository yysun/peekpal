Superseded by [phone-drag](req-phone-drag.md).

# Steer by touch
Speed buttons require aiming and the flight has no steering. Let a phone user change course and speed while watching the plane.

- [x] Swipe up/down one existing speed step per gesture offline and live. Keep ± and the rate display until device testing.
- [x] Swipe left/right to bank smoothly and add 20° of heading in that direction relative to automatic flight. Repeat to turn farther. Steering cancels Fly home. Speed leaves home engaged.
- [x] Two fingers drag to orbit or pinch to zoom without issuing a flight command. A gesture crossing a button or ending with a second finger lifted must not cause a second action. Ignore tiny, ambiguous, canceled and control gestures. Keep tap stunts, balloon taps, sky double-tap reset and Git, and Photo framing. Preserve desktop controls.

Changes docs/iphone.md. No prior story wholly superseded. No persistence, protocol changes, deployment or removal of buttons. Device tuning deferred until the phone is available. No blocking questions.
