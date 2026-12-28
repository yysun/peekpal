# Autopilot on the iPhone

## Problem

Tapping **Fly home** on the iPhone could do nothing visible: a lean of about 3° counted as steering and ended the trip on the next frame. Commit 6be54a7 fixed that. Two things remain. After 30 quiet seconds the camera leaves for the whole Earth, which takes the plane away from someone holding the phone. And nothing says who is flying: the user or the phone.

The user set the model on 28 December 2026: tilt is manual flight, Fly home is automatic. "30 seconds go home, 30 seconds go free, plus autopilot on/off", and no globe view on the phone.

## Outcome

Left alone, the phone alternates between free flight and a visit home, always with the camera at the planes. Steering takes over at once, and a switch turns the visits off.

## Acceptance criteria

- [x] After 30 quiet seconds in free flight, the planes fly home by themselves, online or offline, when the phone knows a home city.
- [x] 30 seconds after they arrive, they fly on freely. This holds for automatic trips and for trips started with the house. While the phone stays quiet, the cycle repeats.
- [x] An automatic trip starts without the flourish and the Victory Roll, and arrives without fireworks and chime. A tapped trip keeps all of them.
- [x] During an automatic trip, tilt, a drag, the plane button or new agent work ends it. During a tapped trip, tilt does nothing and only the button or a sideways drag ends it.
- [x] Tapped stunts and the airshow play during both kinds of trip without ending them.
- [x] **Autopilot** in the phone's settings turns automatic trips on and off. It starts on, is remembered after a restart, and **Forget Mac** turns it on again. Off also ends an automatic trip. The house works either way.
- [x] No automatic trip starts while the settings or a pairing code are open, during an airshow, or without a home city.
- [x] The phone never pulls back to the whole Earth by itself. Pinching out still shows it.
- [x] A quiet phone still drops to 30 FPS, also during an automatic trip.
- [x] The Mac is unchanged: globe after 30 quiet seconds, one lap after **H**.

## Constraints

The same behavior for Codex and Claude Code. Nothing new is sent between Mac and phone. The switch is stored with the phone's sound levels, and older versions ignore it.

## Non-goals

Setting the 30 seconds. Autopilot on the Mac or web. Changing how far a lean counts as steering: a phone held at more than about 3° from neutral counts as steered, so it does not go home by itself.

## Documents

Changes [the iPhone guide](../../../../../docs/iphone.md), [the guide](../../../../../docs/guide.md) (Idle flight) and `.docs/README.md`. Changes the one-lap rule for the phone in [flight modes](../25/req-flight-modes.md), and "steering cancels Fly home" in [phone-drag](../26/req-phone-drag.md) for tilt.

Unproven: whether the repeated visits are pleasant on a desk, and how often a handheld phone is quiet enough to start one.
