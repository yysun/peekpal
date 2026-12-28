# Fly home and free flight on the iPhone

## Problem

Tapping **Fly home** on the iPhone could do nothing visible: a lean of about 3° counted as steering and ended the trip on the next frame. After 30 quiet seconds the camera also left for the whole Earth, which takes the plane away from someone holding the phone. Offline, the footer did not say why the house was faint, and a relay error hid the flight home.

The user set the model on 28 December 2026: tilt is manual flight, and Fly home is automatic flight that the user turns on and off.

## Outcome

The phone has two states. In free flight the user steers, and it lasts until the user taps the house. Fly home steers by itself, stays for 30 seconds and returns to free flight. The camera stays with the planes in both.

## Acceptance criteria

- [ ] Only the house starts Fly home, online or offline. Left alone, the phone stays in free flight, also with a home city.
- [ ] Tilt does nothing during Fly home. The plane button or a sideways drag ends it. Dragging up or down does not.
- [ ] When Fly home ends, the angle the phone is held at is neutral, so the plane does not swerve.
- [ ] 30 seconds after they arrive, the planes fly on freely.
- [ ] Tapped stunts and the airshow play on the way home without ending the trip.
- [ ] The phone never pulls back to the whole Earth by itself. Pinching out still shows it. A quiet phone still drops to 30 FPS.
- [ ] Offline, the footer shows the flight home also while the relay is unreachable, and says to pick a home city when there is none.
- [ ] The Mac is unchanged: globe after 30 quiet seconds, one lap after **H**.

## Constraints

The same behavior for Codex and Claude Code. No new setting, nothing new stored, and nothing new sent between Mac and phone.

## Non-goals

Flying home without a tap. A version that did so after 30 quiet seconds, with an **Autopilot** switch, was built, installed and removed the same day at the user's request. Also excluded: changing the 30 seconds, and how far a lean counts as steering.

## Documents

Changes [the iPhone guide](../../../../../docs/iphone.md), [the guide](../../../../../docs/guide.md) (Idle flight) and `.docs/README.md`. Changes the one-lap rule for the phone in [flight modes](../25/req-flight-modes.md), and "steering cancels Fly home" in [phone-drag](../26/req-phone-drag.md) for tilt.
