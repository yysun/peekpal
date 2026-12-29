# iPhone background listening

The blanket end-on-interruption rule is superseded by iphone-call-resume. Stop and headphone removal still end the session.

[Background reconnect](test-iphone-background-reconnect.md) supersedes the disconnect and locked route expectations below.

The one-session default and direct-only scope were superseded by iphone-relay-voice. The card is covered by iphone-lock-headline. See the [current phone guide](../../docs/iphone.md#listen-with-the-screen-locked-device-trial).

Use a separately signed test install on an unlocked iPhone, paired with an isolated Mac fixture on Wi-Fi. Use headphones at an audible level, local voice enabled, recognizable fixture lines and nonzero phone levels. Keep real workspaces and credentials out of the test. Do not attach a debugger during the lock interval.

1. With defaults, switch apps and lock. Expect silence and disconnection. Return and confirm a fresh snapshot without old audio. Verify no arming while disconnected, on relay, with an older Mac or at Music zero. Arm and cancel, then lock. Expect silence.
2. Arm, switch apps, hear music, then lock for 15 minutes. Send a fresh Codex turn and line at minute one, a commit, then no events from minutes three through eight. Send a Claude Code turn and distinct line at minute nine, and another line near minute fifteen. Expect continuous music, both message cues, the commit and each line once. Check the Mac connection stays up and the phone frame count does not advance in background. Unlock and reopen during speech. Expect a single foreground mix, current activity, no replay and listening off.
3. Repeat a short lock with Voice zero, then with effects zero. Expect only the selected channel silent. While speaking, replace then cancel a line, reset and pause the source. Expect no stale speech. Disconnect the Mac, then separately interrupt playback and remove headphones. Expect playback to end without private speech switching to the speaker. Reopen, verify normal recovery and lock again without arming. Expect silence. Remove the test install and stop fixture processes.
