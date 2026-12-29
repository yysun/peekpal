# Identify and stop PeekPal on a locked phone

Accepted by the owner. The one-session selector was superseded by [iphone-relay-voice](req-iphone-relay-voice.md). [iphone-lock-headline](req-iphone-lock-headline.md) supersedes the fixed subtitle and exclusion of headline text. See the [delivery record](../../../../done/2026/12/29/iphone-now-playing.md) for verification limits.

A listener who puts the iPhone away hears music and speech but cannot tell which app is responsible or silence it directly. Show the source and let the listener end the current session from iOS.

- [x] The signed update replaces the installed PeekPal (com.yysun.peekpal.demo) in place. Keep its pairing and local levels. No second app.
- [x] Only during active background listening, offer iOS Now Playing on the Lock Screen and in Control Center. Identify PeekPal with its icon, Open Sky and Live agent updates. Never send project, user, agent, topic or headline data to system media controls.
- [ ] Pause ends the one-shot session, including music, speech, cues and network listening. Clear the card and handlers on all exits, including interruption, link loss and foreground return. No remote restart of private speech. A later session gets fresh controls.
- [ ] Ordinary foreground use and cancellation keep mixing. During background listening the user approved exclusive playback, which can pause other apps. Restore mixing when listening ends. Preserve direct Wi-Fi, voice permissions, single-use selection, effective volumes and both agent sources.

Changes docs/iphone.md. Supersedes only the prior trial's separate install and exclusion of Lock Screen metadata. Earlier endurance and headphone checks remain open. No push, release, persistent settings, extra services or Mac protocol changes.
