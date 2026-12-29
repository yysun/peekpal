# Live slider activation

## Summary

Moving any live viewer slider to a positive level turns on that channel. The icon still mutes without losing the chosen volume. The browser keeps a saved mute on reload.

## Verification

VR risk: non-low — private speech opt-in and saved playback preferences
VR review round: 1; reviewer: reused

1. **Slider activation complete.** Fresh-browser keyboard and pointer checks enabled Voice at 99% and Music and Effects separately at 3%. Audio tests confirmed active adjustments preserve playback.
2. **Mute and recovery complete.** New viewers started silent. Voice remained muted at 99% after reload. Zero preserved the switch and canceled speech requests. Raising the level restored fresh listening. Blocked storage, autoplay and pause tests passed.
3. **Deployment complete.** Owner-private Site 31 served the matching viewer, updated help, manifest and icons. Only the viewer bundle changed. The refreshed tab showed LIVE with all switches off. Native playback and the public demo were unchanged.

All plan tasks and CR complete. Selected tests passed 104/104 and focused tests 21/21, with no skips. Private speech was not used for browser verification.

VR passed: all acceptance criteria complete

## Notes

Implementation 5b0f0b8. The focused tests are included in the selected run. The local fixture carried no workspace data. The production check preserved the owner's choices.
