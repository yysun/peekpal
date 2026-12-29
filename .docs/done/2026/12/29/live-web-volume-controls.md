# Live web volume controls

## Summary

Listeners can keep spoken updates clear over music and flight sounds. The speaker panel remembers three independent levels and switches for this site.

## Verification

VR risk: non-low — Voice controls private speech requests and shares audio recovery with Music and Effects.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

1. In-app browser checks confirmed three labeled sliders, keyboard adjustment, narrow and desktop layouts, Escape and outside dismissal.
2. New channels started off at 100%. Reload preserved independently selected levels without enabling playback. Toggle and restore tests retained saved choices.
3. Invalid and blocked storage checks passed. Voice at zero canceled pending speech, stopped queued audio and released ducking. Raising it resumed only fresh lines.
4. Positive changes preserved playing sources and speech position. Tests covered idle fades, ducking, manual shows, pause, hidden tabs, autoplay recovery and one older WebKit output.
5. Both pages rebuilt. The demo retained its original controls. All 21 recordings, server protocol and native playback remained unchanged.

All plan tasks are complete. All 103 selected tests passed without skips. Audio routing used Web Audio test doubles. No physical listening trial or production deployment was performed.

## Notes

Existing installations need the updated relay page. The switches keep their previous settings and 100% preserves the existing mix.
