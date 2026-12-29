# Resume PeekPal after a call

## Summary

Keep the native player paused during a system interruption. Resume only on a positive iOS recommendation, and discard the old feed before reconnecting for live speech. The worker also detects calls that begin and end between polls.

## Verification

VR risk: non-low — automatic resumption must respect Stop and avoid replaying private speech.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

1. The iOS 26.5 simulator confirmed repeated interruption recovery, preserved music position and volume, and cleared speech. Controlled time verified a fresh five-minute recovery window after a long call.
2. Direct and HTTPS Relay fixtures confirmed authenticated reconnection, fresh speech, mute and suppression of interrupted or missed audio.
3. Stop, output removal, foreground return, denied resumption and media loss prevented late restart.
4. All 45 selected tests and 21 packaged tracks passed. The signed update retained `com.yysun.peekpal.demo`, version `1.0.0`, build `1.0.3`. Published 5.3.0 remains unchanged.

All plan tasks are complete. The owner deferred the optional real-call trial. Actual iOS 27.2.1 call notifications and automatic resumption remain unverified.

## Notes

Implementation 571c14f. Installation used the same development team. The device executable includes the iOS 27 notification handlers. If iOS withholds resumption or terminates the app, reopen PeekPal to start listening again.
