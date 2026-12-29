# iPhone idle music verification

Use controlled elapsed time for the phone and worker tests. Use a disposable iPhone simulator for native playback.

1. With Music at 40%, follow a paired Mac. Keep a task open through quiet time, then finish the final task. Expect gain 0.40 until 120 seconds, 0.20 at 125 seconds and 0.02 at 305 seconds. Verify intermediate values. Resume work during a fade and after full attenuation. Expect no jump and full level five seconds later. Verify mute and saved levels.
2. Hand the phone off to background listening while quiet. Verify the starting gain and subsequent changes on the existing player, then return to foreground during a rise without extending it. Drop a new connection before the first mirror reply and verify the gap alone cannot start an idle countdown. Exercise overlapping direct sources, fresh and duplicate Relay snapshots, progress without work, and new work. Verify the same music policy across both sources and routes. Confirm voice gain and the independent reconnect window.
3. On the simulator, adjust music during native playback. Check the player stays active and other audio is unchanged. Interrupt and resume, then Stop. A gain change cannot restart playback. Retain the existing locked reconnect and speech checks.
4. Identify the original app, build and verify the exported music, signature and provisioning, update in place, then read back the identifier and unchanged build. Optional listening trial on the owner's locked phone after installation to judge perceived loudness.

## Device confirmation

**Passed on 2026-12-29 · iPhone build 1.0.3.** The owner heard the music fade down when the paired Mac went idle and rise again when work resumed. The owner did not report the screen state or measure the timing or volume.
