# Continuous flight control
Base 801843a2988ef481dc79e36f16f0b79be0c174e9. Preserve previous local gesture records and comment.

## Phased Tasks
### 1. Flight follows the finger
- [x] Replace release commands in phone_controls.gd with per-frame input from displacement, independent dead zones, bounded rates, existing route pivot and bank. Stop on multi-touch and cancellation.
- [x] Use one speed multiplier in phone.gd, show the current rate during a hold and step ± to the next preset. Update docs/iphone.md and native touch tests.
### 2. Verify and install
- [x] Run npm test, targeted phone cases and npm run test:e2e. Check continuous response, neutral release, retained controls and live taps.
- [x] Stage isolated tested sources and install with existing signing identity and bundle ID on the previously identified iPhone. Verify installed app and packaged audio.

No irreversible format changes. Reinstall the previous signed version for rollback. Guard against stuck turns, UI capture, speed jumps and camera gestures steering the plane. Device preference remains a user trial.

Milestone bfedc7e. Both headless phone cases passed.

Full retry passed 50 with Windows skipped. Four desktop cases passed. Signed bundle com.yysun.peekpal.demo installed over the previous app and listed by Xcode. All nine packaged tracks passed.
