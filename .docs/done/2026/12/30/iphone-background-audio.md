# iPhone background audio

**Installed for device testing.** Audible continuity and speech after long quiet intervals with Apple Music, YouTube and Spotify remain unverified.

## Summary

The same native player follows a track through lock and unlock. Godot controls activity, shuffle order and fades. Previous and Next move through the same activity’s genres without restarting speech. The selected genre carries back to the foreground.

With Music at zero and Voice on, PeekPal mixes spoken updates with other audio and leaves media controls to the other app. Music stays silent when that app stops. Muting both levels or disabling background playback prevents a new listening session. The Mac already controls voice independently, including when minimized.

## Verification

- Installed the signed development build on the paired iPhone 13 Pro Max and confirmed the bundle with devicectl.
- The iOS simulator kept the same player advancing across ten round trips, including a remote skip. Voice-only playback handled two clips five seconds apart without a media card. Call recovery, headphone removal, Stop and late callbacks passed.
- Of 139 checks selected by `npm test`, 138 passed on the first run. The desktop speech check passed when rerun alone. Coverage includes direct Wi-Fi, Relay and muted music with speech enabled in all four Mac views.

## Notes

For each media app, set Music to zero and Voice above zero. Lock the phone, wait several minutes, then trigger a headline. Check that the app keeps playing and retains its controls. Pause it and trigger another headline. PeekPal should still speak without starting music. If speech stalls, reopen PeekPal to reconnect and record the idle duration and connection type.

Raise Music, lock and unlock during a steady passage, then repeat after a skip. Listen for a gap or repeated notes. The simulator measured playback progress, not physical audio output.
