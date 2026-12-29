# iPhone idle music

## Summary

Music recedes automatically when the last live task ends. One fade follows the listener between the foreground and the locked phone. Direct reconnects wait for the current turn list before deciding the Mac is idle.

## Verification

VR risk: non-low — playback handoffs and reconnects must preserve fade timing and independent audio levels.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

1. At Music 40%, exported playback reached 0.20 after 125 seconds and 0.02 after 305 seconds. New work restored 0.40 over five seconds, including mid-fade reversals.
2. Direct and Relay fixtures covered both agents, overlapping work, stale snapshots, pending questions and live-turn expiry.
3. Foreground return preserved the original five-second rise. Reconnect, Stop and interruption checks passed. Voice and effects retained their own levels.
4. Slider, mute, saved preferences and pairing checks passed. Idle state remains in memory and resets on intentional disconnect, forgetting the Mac or relaunch.
5. All 45 selected tests and 21 exported tracks passed. The signed in-place update retained `com.yysun.peekpal.demo`, version `1.0.0`, build `1.0.3`.

All plan tasks are complete. Subjective locked-phone loudness and a real incoming call remain unverified.

## Notes

After installation, the owner [confirmed both fades on the iPhone](../../../../tests/test-iphone-idle-music.md#device-confirmation) as the Mac went idle and work resumed.

The lowest idle gain is 5% of the selected Music setting. With Music at 1% it reaches 0.05% of full gain. Background playback still requires a nonzero Music setting.
