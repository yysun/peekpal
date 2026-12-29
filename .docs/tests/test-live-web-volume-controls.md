# Live web volume checks

The off-channel preset rule is superseded by [live slider activation](test-live-slider-auto-on.md).

1. Open the live speaker panel on a local fixture in a fresh browser origin. Look for three labeled sliders at 100% with sound off. Change a level, reload and check the new value without enabling playback. Check the panel at desktop and phone widths, keyboard changes, Escape and outside dismissal.
2. With existing saved choices, enable channels through the playback controls. Confirm remembered gains through on/off, reload, blocked autoplay, pause and hidden tabs. Reject malformed levels and retain in-session control with storage blocked.
3. In the Web Audio harness, play music, spoken headlines and effects. Change one level while playing. Verify its gain changes alone, music does not restart, voice cursor advances and ducking and idle reduction multiply with the chosen level. Set Voice to zero and verify no speech request, no queued playback and normal ducking release. Raise it and check that only fresh lines play.
4. Build both pages and verify the live controls, unchanged demo controls, existing audio assets and single output for older iPhone browsers. Use isolated fixtures for browser and relay checks.
