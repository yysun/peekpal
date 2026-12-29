# Locked listener recovery

The blanket end-on-interruption rule is superseded by iphone-call-resume. Stop and headphone removal still end the session.

1. In tests/phone-voice.test.mjs use the paired Mac and phone with the background audio sink. Pause with Music up, drop the socket and restore the same paired host. Expect Reconnecting…, a single play call, fresh authenticated headlines and new speech. Check muted recovery, foreground return and Stop during a gap. Exercise the exact five-minute boundary with controlled time.
2. In web/relay/tests/phone.test.mjs use the authorized HTTPS fixture and a suspended phone. Start from direct Wi-Fi with the Mac socket unavailable and from Relay with a temporary 503. Restore connectivity. Observe continuous music, advancing live updates without old audio, new speech, then Stop or revocation. Denials must not keep retrying.
3. Stage and sign the original identifier and version. Install with devicectl, verify installed identifier and version. On-device listening check for owner feedback: with LIVE Wi-Fi, Relay configured and Music up, lock, turn off Wi-Fi while cellular stays enabled, check continued music and fresh headlines. Try Stop during an outage. Record any unobserved physical results separately.
