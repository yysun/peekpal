# Resume the live show after a call

An incoming call ended a locked listener's entire session. Reopening PeekPal is the only workaround. Recover automatically when iOS returns playback to the app.

- [x] Silence music, cues and speech during interruption. For an active background listener, resume the same music position and volume automatically when iOS recommends resumption. Handle short and long calls, including calls during network recovery. No call details or extra permission.
- [x] Rejoin the authorized direct or Relay feed. Resume fresh headlines and speech at existing levels without replaying interrupted or missed audio from either agent. Respect mute, opt-out, the existing five-minute network recovery window after the call and authentication limits.
- [x] Never restart after manual Stop or Pause, output removal, foreground handoff, denial of resumption or media service loss. A late notification cannot start a new session.
- [x] Sign, verify and install in place over com.yysun.peekpal.demo without changing version, stored pairing, settings or published 5.3.0.

Supersedes only the blanket end-on-interruption rule in iphone-background-listening and iphone-background-reconnect. Update the iPhone and remote guides, both READMEs, index and Unreleased notes. No relaunch after termination, no automatic playback without iOS permission, no server or foreground player changes. No blocking questions.
