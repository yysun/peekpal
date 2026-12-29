# Current headline on Now Playing

Base 434f18d on codex/iphone-background-listening. User requested the Lock Screen change explicitly. The existing same-session metadata can also appear on Control Center and connected media displays. No data migration or credentials change. Reinstall the previous code with the same version to roll back.

## Phased Tasks

### 1. Carry just the visible headline
- [ ] In experiments/iphone/phone.gd seed from the current displayed headline before clearing the view. In app/common/iphone/listening.gd accept only progress.text while watching and clear it on reset, waiting, mixed or unavailable. In relay_listener.gd accept only current-run newer snapshots, independently of voice requests. Share a single bounded, single-line normalizer. Ignore repeats and use a neutral fallback on empty, invalid or missing text.
- [ ] In experiments/iphone/listening.h set initial text before playback and update only metadata on changes. Reuse the existing synchronized session. Do not re-register handlers or let late updates recreate an ended card. Keep the same artwork and title. Document exposure and opt-out. No version file edits.

### 2. Verify both transports and replace in place
- [ ] Extend tests/phone_voice_test.gd, tests/relay_phone.gd and experiments/iphone/test_now_playing.m with seeded headlines, changes, clearing, muted speech, unrelated events, Unicode, metadata and teardown. Run npm test, the native simulator test, signing and device checks in .docs/tests/test-iphone-lock-headline.md. Verify matching identifiers and both version numbers before and after install.

## Evidence

AR risk: non-low — private headlines on system media displays and same-build replacement.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

Before the update devicectl identified one com.yysun.peekpal.demo, version 1.0.0, build 1.0.3.
