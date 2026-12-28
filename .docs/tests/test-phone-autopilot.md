# Autopilot on the iPhone

Run `node --test tests/phone-settings.test.mjs` with the isolated Godot phone.

1. **Cycle.** Paired with a home city, leave the phone alone. Expect a calm flight home after 30 seconds, free flight 30 seconds after arrival, then another trip. No roll, flourish, fireworks, chime or globe. 30 FPS throughout.
2. **Take over.** Tilt, drag or start agent work during an automatic trip. Expect free flight at once.
3. **Tapped trip.** Tap the house while leaning. Expect the roll, no effect from tilt, and free flight 30 seconds after arrival. A stunt and the airshow play on the way.
4. **Switch.** Turn **Autopilot** off during an automatic trip. It ends and none starts again, also after a restart. The house still works. **Forget Mac** turns it on.
5. **Not now.** With the settings open, an airshow running or no home city, no trip starts.
6. **Mac.** `home_test.gd` and `city_test.gd` still pass: one lap after **H**, globe after 30 quiet seconds.
