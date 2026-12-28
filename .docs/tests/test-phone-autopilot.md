# Fly home and free flight on iPhone and Mac

Run `node --test tests/phone-settings.test.mjs` with the isolated Godot phone, and `tests/package.test.mjs` for the Mac.

1. **Left alone.** Paired with a home city, leave the phone for 70 seconds. Expect free flight behind the plane, no trip, no globe, 30 FPS.
2. **Fly home while leaning.** Offline, lean the phone and tap the house. Expect the Victory Roll and the trip, with no effect from tilt.
3. **Stunts.** Tap a plane and start the airshow on the way. Both play and the trip goes on.
4. **Stay.** Expect free flight 30 seconds after arrival.
5. **Off.** Tap the plane button while leaning. Expect free flight without a swerve. In another trip, drag up (it goes on), then sideways (it ends).
6. **Footer.** Offline without a city, expect the hint to pick one. With a relay error, expect the flight home while it lasts.
7. **Pinch.** Pinch out. Expect the whole Earth.
8. **Mac.** `home_test.gd` and `city_test.gd` still pass: one lap after **H**. After 100 quiet seconds the camera is still behind the plane, with and without a home city. Zoom out to the whole Earth, then start a turn or fly home: the camera returns.
