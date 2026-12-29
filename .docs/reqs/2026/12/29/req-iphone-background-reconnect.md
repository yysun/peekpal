# Keep music playing through a network gap

The blanket end-on-interruption rule is superseded by iphone-call-resume. Stop and headphone removal still end the session.

A listener walking away from Wi-Fi loses the entire session on a single connection failure. Reopening the app is currently the only recovery. The owner wants the locked session to survive the gap without repeating private speech.

- [x] During eligible background playback, a transient direct or Relay outage keeps one uninterrupted local music player and replaces the headline with Reconnecting… while retrying. Five continuous minutes without recovery ends the session. No new preference.
- [x] Reauthenticate the paired Mac or fall back from unavailable Wi-Fi to the already authorized HTTPS Relay. Recover Relay after a temporary failure. Clear partial speech and stale metadata, resume current headlines and only new speech, respecting mute and both agent sources. No redirects, new grants, pairing or disk writes in the worker.
- [x] Stop, interruption, headphone loss, access denial and return to the app cancel recovery. Preserve foreground behavior, settings, pairing and the background opt-out. No automatic restart after Stop while locked.
- [x] Update the original signed iPhone app in place without changing its identifier or version. Include the change in the unpublished 5.3.0 candidate. Publication requires separate approval.

Supersedes the disconnect and locked route restrictions in iphone-background-listening and iphone-relay-voice, including their plans and test scenarios. Update docs/iphone.md, docs/guide.md, docs/remote.zh-CN.md, both READMEs, .docs/README.md and release notes. The reconnect feature requires no desktop protocol or storage changes. The owner separately included the Relay demand change in 5.3.0. Verify recovery against that change, including waking an idle publisher. No background relaunch or guarantee after iOS suspends or terminates the process. No open product questions.
