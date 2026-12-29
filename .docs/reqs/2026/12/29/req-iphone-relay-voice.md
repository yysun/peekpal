# Hear live headlines away from Wi-Fi

Accepted by the owner. The Settings location was superseded by the tap-to-show control in 7a475e6. The metadata rule was superseded by iphone-lock-headline. See the [delivery record](../../../../done/2026/12/29/iphone-relay-voice.md) for verification limits.

A paired iPhone can see the live story via Relay, but speech stops when the phone leaves the Mac network. Use the existing relay's Mac-generated speech for the same paired viewer, including automatic background playback.

- [x] Both authenticated Sites and self-hosted Node relay reads can request new Kokoro or Qwen lines when phone Voice is above zero, using the existing volume. Voice zero stops speech and requests. Preserve ordinary silent viewing, including older relays and unsupported voices.
- [x] Either source gets the same behavior. Only play current live audio once. Skip the initial line, duplicates, gaps, stale or malformed data. Cancel on replacement, clear, source loss, mute or direct Wi-Fi takeover. Never persist audio or expose private content on system controls.
- [ ] An active Relay viewer can continue automatically in the background with Music on, hear new relay speech under the same Now Playing controls, stop from iOS, and return to normal discovery on reopen. Stop on loss of access or a dead feed. No automatic connection handoff while locked.
- [x] Preserve existing credential scope and storage, HTTPS validation, no redirects, bounded reads and the direct path. No new server, publisher, model or account. No public deployment. Update the original PeekPal in place.

Changes docs/iphone.md, web/README.md and related live guides. Supersedes only the earlier direct-only voice and listening limits. Supersedes the one-shot user control in iphone-background-listening and iphone-now-playing. No relay flight effects.

## Updated decision

The user confirmed a working lock card and Pause in 1.0.2 and asked for automatic playback for everyone including upgrades. A paired listener switching apps should not need to find a button before every lock.

- [x] Background playback starts On with a new or old settings file. A visible On/Off switch in phone Settings works even offline or muted. Save immediately, restore across launches and preserve pairing and levels. Preserve an explicit opt-out independently of pairing.
- [ ] Only transfer an eligible connected session on pause with Music above zero. An opt-out, no link or zero Music means no playback. Reopen clears native controls and restores foreground mixing. A new exit may start a fresh session. Never restart while suspended. Explain private audio, data and other media interruption.
