# E2E: how Plane flies in each mode

Story: [req-flight-modes](../reqs/2026/12/25/req-flight-modes.md). `package.test.mjs` runs scenarios 1 to 3 on a packaged copy through `home_test.gd`, `engine_test.gd` and `motion_test.gd`.

1. **Home without work.** Three turns run. Press **H**, let the planes reach the city, then finish the turns. The planes keep circling faster than idle, with engine and music of work, and lean less than 0.6 radians.
2. **On again.** After one lap the planes leave the circle by themselves, without a jump, and come to rest. **H** ends the flight earlier. The bottom line never says that no city was found.
3. **The show.** Press **Q**. The show score plays. Press **Q** again. The idle score returns.
4. **All modes in turn.** On a copy of the iPhone project, go through idle, work, show, home and idle, and read speed, engine, propeller and music. Home equals work, and the last idle equals the first.
5. **Smooth changes.** Read every frame while a show starts, is cancelled in the middle of a stunt, and gives way to a flight home, and while each of the 32 stunts starts and ends. Wings, speed, engine and propeller never jump.
