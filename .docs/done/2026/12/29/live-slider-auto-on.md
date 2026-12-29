# Live slider activation

## Summary

The live web viewer now shows Off at 0% and On at positive levels. Turning a channel off hides its remembered level until the icon restores it. Existing muted choices stay silent.

## Verification

VR risk: non-low — saved Voice consent and playback recovery
VR review round: 2; reviewer: reused

1. **Controls complete.** Browser checks confirmed each slider enables only its channel. All three showed Off at 0% after pointer drags. Voice showed On at 100%. Active adjustments preserved playback.
2. **Preferences complete.** Legacy conflicting states restored silently. Icon mute survived reload and restored the remembered level. Tests covered accessible values, Voice cancellation, fresh speech, failed starts, blocked storage and autoplay.
3. **Local delivery complete.** Commit `197d5fd` includes the corrected viewer, rebuilt bundle, tests and guides. Native apps, relay protocol and public demo behavior remain unchanged. Site 31 still serves the previous display. Automatic approval review declined publication under the narrowed local-only instruction.

All plan tasks and CR complete. Selected tests passed 106/106 and focused tests 23/23, with no skips.

VR passed: all acceptance criteria complete

## Notes

Site 31 received the original change from 5b0f0b8. The owner then reported the switch discrepancy. The correction was verified with the local live viewer and isolated audio fixtures. No private speech was used. Publication of the correction requires explicit approval.
