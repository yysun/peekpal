# Phase 4 · iPhone audio

> The rules on the voice and on one mute for both devices are superseded by [req-phone-voice.md](req-phone-voice.md).
> “No phone settings screen” is superseded by [req-phone-settings.md](../26/req-phone-settings.md).

A paired phone shows the right headline but stays on its own audio defaults and cannot read it. Use the Mac as the only place to choose audio.

- [x] On connection, settings change and reconnect, follow the Mac's main, music, effects and mute controls. Keep Mac narration independent. No phone settings screen or changes to system volume.
- [x] Hold voice streaming until the user finishes their headline voice server. No phone voice when Mac narration is enabled. Keep music and effects local.
- [x] Keep pairing, headlines, four topics and manual retries working. Only updated paired clients receive the mix. No speech data on the wire or saved to disk.
- [x] Verify both devices using the signed iPhone, including audible background music and engine, live updates, settings changes, reconnect and foreground performance at the existing 29.4 FPS target. Explain the result in docs/iphone.md and docs/skill.md.

Supersedes the Phase 3 audio exclusion in docs/iphone.md. No microphone, screen capture, new model service, song transfer, sample-accurate synchronization or edits to the other checkout. No open decisions.

The user deferred audible narration testing after the iPhone stayed silent with Mac sound working. Leave Read headlines off. The subsequent server decision supersedes the original voice streaming goal. Fix local game audio first. Test exported tracks and actual iPhone output with Mac mute off.

- [x] User chose iOS Playback mode for PeekPal after both players registered signal but the phone was silent. Use Playback with mixing, preserve media volume and routing, and verify real output. Document Silent Mode behavior.
