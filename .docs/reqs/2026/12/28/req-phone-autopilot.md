# Fly home and free flight on iPhone and Mac

## Problem

Tapping **Fly home** on the iPhone could do nothing visible: a lean of about 3° counted as steering and ended the trip on the next frame. After 30 quiet seconds the camera also left for the whole Earth, which takes the plane away from someone holding the phone. Offline, the footer did not say why the house was faint, and a relay error hid the flight home.

On the Mac the same 30 quiet seconds pulled the camera back and moved the planes over the home city, where they circled until something happened.

The user set the model on 28 December 2026: tilt is manual flight, and Fly home is automatic flight that the user turns on and off. Later that day the user extended "no globe, no going home after 30 seconds" to the desktop.

## Outcome

Plane has two states on both devices. Free flight lasts until the user asks for home, with the house on the phone or **H** on the Mac. Fly home steers by itself and returns to free flight, after 30 seconds on the phone and one lap on the Mac. The camera stays with the planes in both.

## Acceptance criteria

- [x] Only the house starts Fly home, online or offline. Left alone, the phone stays in free flight, also with a home city.
- [x] Tilt does nothing during Fly home. The plane button or a sideways drag ends it. Dragging up or down does not.
- [x] When Fly home ends, the angle the phone is held at is neutral, so the plane does not swerve.
- [x] 30 seconds after they arrive, the planes fly on freely.
- [x] Tapped stunts and the airshow play on the way home without ending the trip.
- [x] The phone never pulls back to the whole Earth by itself. Pinching out still shows it. A quiet phone still drops to 30 FPS.
- [x] Offline, the footer shows the flight home also while the relay is unreachable, and says to pick a home city when there is none.
- [x] On the Mac, a quiet Plane also stays in free flight behind the plane, with or without a home city. Zooming out still shows the whole Earth, and **R**, new work or Fly home brings the camera back.
- [x] **H** on the Mac works as before: Victory Roll, one lap, then free flight.

## Constraints

The same behavior for Codex and Claude Code. No new setting, nothing new stored, and nothing new sent between Mac and phone.

## Non-goals

Flying home without a tap. A version that did so after 30 quiet seconds, with an **Autopilot** switch, was built, installed and removed the same day at the user's request. Also excluded: the browser viewer, which has no idle globe, the lap after **H**, changing the 30 seconds, and how far a lean counts as steering.

## Documents

Changes [the iPhone guide](../../../../../docs/iphone.md), [the guide](../../../../../docs/guide.md) (Idle flight) and `.docs/README.md`. Replaces "rest looks like rest" in [the Plane requirements](../24/req-plane.md). Changes the one-lap rule for the phone in [flight modes](../25/req-flight-modes.md), and "steering cancels Fly home" in [phone-drag](../26/req-phone-drag.md) for tilt.
