# Current headline on Now Playing

Base 434f18d on codex/iphone-background-listening. User requested the Lock Screen change explicitly. The existing same-session metadata can also appear on Control Center and connected media displays. No data migration or credentials change. Reinstall the previous code with the same version to roll back.

## Phased Tasks

### 1. Carry just the visible headline
- [x] In experiments/iphone/phone.gd seed from the current displayed headline before clearing the view. In app/common/iphone/listening.gd accept only progress.text while watching and clear it on reset, waiting, mixed or unavailable. In relay_listener.gd accept only current-run newer snapshots, independently of voice requests. Share a single bounded, single-line normalizer. Ignore repeats and use a neutral fallback on empty, invalid or missing text.
- [x] In experiments/iphone/listening.h set initial text before playback and update only metadata on changes. Reuse the existing synchronized session. Do not re-register handlers or let late updates recreate an ended card. Keep the same artwork and title. Document exposure and opt-out. No version file edits.

### 2. Verify both transports and replace in place
- [x] Extend tests/phone_voice_test.gd, tests/relay_phone.gd and experiments/iphone/test_now_playing.m with seeded headlines, changes, clearing, muted speech, unrelated events, Unicode, metadata and teardown. Run npm test, the native simulator test, signing and device checks in .docs/tests/test-iphone-lock-headline.md. Verify matching identifiers and both version numbers before and after install.

## Evidence

AR risk: non-low — private headlines on system media displays and same-build replacement.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

Before the update devicectl identified one com.yysun.peekpal.demo, version 1.0.0, build 1.0.3.

Milestone 062f8a8. Reused the existing media session and projected headline. The native simulator verified cold start, live Unicode updates, fallback, artwork, repeated sessions, interruption, Stop, mixing restoration and rejection of late updates. No new calls to the relay, persistent settings or public protocol changes.

CR risk: non-low — private headlines on iOS media displays.
CR review round: 1; reviewer: reused
CR passed: no major findings

The signed package passed strict codesign validation and matched the installed application identifier, team, audio mode and version. The staged phone controller and direct and Relay workers matched the sources. Xcode installed the update and reported a single PeekPal, com.yysun.peekpal.demo, version 1.0.0, build 1.0.3. No uninstall. No user data or Lock Screen text was collected.

npm test selected 15 files. 58 tests passed and two failed while importing Godot fixtures. Rerunning the unchanged web/relay/tests/auto-sites.test.mjs and web/relay/tests/phone.test.mjs sequentially passed both. No skips. Direct Wi-Fi and simulated Node and Sites verified initial and replacement lines, including both agent sources. Muted updates and clearing worked over both transports. Duplicate and unrelated direct events did not appear in the captured subtitles. Physical Lock Screen rendering was checked separately below.

VR risk: non-low — private headlines on system displays and same-build replacement.
VR review round: 1; reviewer: reused
VR incomplete: criterion 1 awaits physical confirmation that the headline appears, refreshes or clears, and Stop removes the card.

On the original iPhone the owner answered “Yes, the headline, updates and Stop work” to the check for the current headline replacing Open Sky, refresh on the next line and card removal on Stop. No headline contents were collected.

VR risk: non-low — private headlines on system displays and same-build replacement.
VR review round: 2; reviewer: reused

The owner confirmed headline replacement, live updates and card removal with Stop on the original iPhone. Direct and simulated relay tests covered both agents, muted updates and privacy filtering. Native checks verified fallback and teardown. Both failed fixture imports passed unchanged on retry. The signed in-place update retained version 1.0.0 and build 1.0.3.

VR passed: all acceptance criteria complete
