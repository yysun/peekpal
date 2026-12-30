# CarPlay headlines

**CarPlay displayed live headlines.** VR incomplete: the lock state during the successful refresh and exact Lock Screen comparison remain unverified.

## Summary

The Standard CarPlay simulator displayed PeekPal artwork and the same Chinese headline in Dashboard and Now Playing. The headline changed in place. No product changes.

## Verification

On the retry with the phone media card visible, the 800 × 480 dashboard at 13:28:35 and Now Playing at 13:28:42 showed “我将检查苹果媒体卡和车机”. At 13:28:54 the same Now Playing screen showed “捕获了车机上的 PeekPal” with LIVE still visible. The direct connection was established. Device checks reported passcodeRequired false during this interval, so the earlier locked observation cannot establish lock state for these captures. Other chat headlines can also appear. Simulator only.

On retry the user confirmed LIVE before locking, and Xcode confirmed the lock. At 13:24 the 800 × 480 dashboard still showed “Not Playing”. Opening the media panel led to Ximalaya. Saved Music was 86% and background playback was enabled. The mixer report only describes foreground audio. The phone’s active Lock Screen media card remains unconfirmed. No screenshots were added to the repository because the dashboard shows a location.

On the wired retry Device Hub enabled CarPlay Simulator and the Standard dashboard opened on iOS 27.2.1. With the phone locked the media panel read “Not Playing”. The Mac viewer had restarted and was listening without an established direct phone connection. Relay status was unknown. Confirm LIVE and active background playback before checking headlines. This observation cannot establish whether CarPlay displays an active PeekPal headline.

On the physical iPhone 13 Pro Max running iOS 27.2.1, PeekPal build 1.0.3 was running and Developer Mode was enabled. Xcode saw a local network connection only. macOS did not detect an iPhone over USB. Both Device Hub menus disabled CarPlay Simulator. The existing viewer was left running. Switching to USB enabled CarPlay Simulator.

The workspace-selected `npm test` run passed all 47 tests with zero skips. The new test verifies the Mac snapshots, leaving the external display untested.

A temporary iOS 26.5 app using the workspace PPListening class and silent audio read back “PeekPal” with “Sample project - Working” and “Sample project - Tests passed” alternating twice while playing stayed true. This isolated check excludes Godot, pairing and delivery. The test device and app were removed.

Xcode 27.3 Device Hub disabled CarPlay Simulator for the simulated phone. Powering its virtual display produced black frames. The physical iPhone was unavailable. Neither observation demonstrates a rendering failure.

## Notes

Follow [the device test](../../../../tests/test-carplay-headlines.md) after connecting the development iPhone. A reconnect can suppress an update after receipt, so verify both artist values during uninterrupted playback before attributing missing text to CarPlay.

AR risk: low — isolated test fixture only, no integration changes.
AR review round: 4; reviewer: not applicable
AR passed: no blocking architecture flaws

SA risk: non-low — interruptions can invalidate the external display comparison.
SA review round: 4; reviewer: reused
SA passed: no blocking scenario gaps

The Mac fixture in `a4bcdb3` produced Working then Passed through the normal session reader. The interactive prompts ran in a terminal with a headless Godot wrapper. Closing normally and interrupting a running viewer both removed the temporary home and stopped the viewer. Automated pseudo-terminal attempts timed out, including after the final prompt. The cause remains unresolved. The manual terminal run exited successfully. No physical pairing or connected playback was attempted in this phase.

CR risk: low — test-only changes use temporary paths and the existing reader.
CR review round: 1; reviewer: not applicable
CR passed: no major findings

VR risk: low — only the isolated Mac trial is implemented.
VR review round: 1; reviewer: not applicable
VR incomplete: the lock state during the successful refresh and exact Lock Screen comparison remain unverified.
