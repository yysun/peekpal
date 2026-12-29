# Live web volume controls

The off-channel preset rule is superseded by [live slider activation](plan-live-slider-auto-on.md).

Base 0c72d943ed77be4d0eb8d2674805d9c09ba150b7. Non-low risk because live Voice selection controls private data requests and shares browser audio recovery with two other channels. Keep the existing button choices and output route. Apply independent gain before the shared destination, downstream of fades and ducking. Use additive scoped browser level keys. Old builds ignore these preferences. No migrations, one-way changes, protocol or service dependencies. Reverting the viewer restores prior behavior. Existing gain and range APIs need no feasibility probe.

## Phased Tasks

### 1. Local levels and live playback

- [x] Extend the live speaker panel and keyboard handling. Keep toggles, volume and visible values distinct. Preserve access to the resume prompt and public demo.
- [x] Integrate per-channel gains and local persistence with playback. Silence zero channels, stop zero-volume speech and resume fresh when selected. Respect existing recovery and media output.
- [x] Test independent levels, saved preferences, blocked storage, voice, ducking, fades, autoplay and pause in viewer fixtures.

### 2. Ship and verify the live page

- [x] Update help, English and Chinese guidance and Unreleased notes. Rebuild the live viewer and verify unchanged assets.
- [x] Run npm test and execute .docs/tests/test-live-web-volume-controls.md including in-app browser checks with disposable local data.

## Evidence

AR risk: non-low — Voice controls private speech requests, and all three channels share audio recovery.
AR review round: 1; reviewer: reused
AR passed: no blocking architecture flaws

Exercise saved Voice at 0% during autoplay recovery, and zero during an in-flight read before resuming fresh.

SS milestone 4158652. Both pages built. The live page has three labeled ranges. The demo retains its two buttons. All 21 relay recordings are unchanged. The audio, playback and demo suites passed 29/29 after the rebuild.

In-app browser on an isolated loopback origin with synthetic activity. The live speaker opened at desktop and narrow widths. The three switches started off at 100%. Set Effects to 30%, Music to 45% then 46% with the keyboard, and Voice to 85%. After Escape, focus returned to the speaker. Reload preserved 30/46/85 with all switches off. Turning on Voice left the other two off. Captured the panel at 524×791, verified the three rows at 320×520 and dismissed it by tapping outside. Closed the test tab and stopped the fixture. Audio routing uses Web Audio test doubles. No device listening test or production deployment.

CR risk: non-low — Voice controls private speech requests and shares browser audio recovery with Music and Effects.
CR review round: 1; reviewer: reused
CR passed: no major findings

TT. npm test selected 19 viewer and relay files. All 103 tests passed with no skips.

ET. All four scenarios in .docs/tests/test-live-web-volume-controls.md passed. Browser observations above cover layout and saved preferences. The generated page and playback tests cover live-only ranges, working switches with invalid or blocked storage, saved zero through blocked autoplay and pause, and one older WebKit media sink. In the audio harness, 5% idle gain and speech ducking remained separate from the user levels. Moving positive sliders preserved the playing sources and voice cursor. At Voice 0%, the pending request was aborted, polling continued without a voice header, scheduled speech stopped and both other channels recovered. Raising Voice skipped the current line and played the next. The built page matched the unchanged recordings.
