# Relay voice on a paired iPhone

[Background reconnect](test-iphone-background-reconnect.md) supersedes the disconnect and locked route expectations below.

The Settings location was superseded by the tap-to-show control in 7a475e6. The metadata rule was superseded by iphone-lock-headline. See the [current phone guide](../../docs/iphone.md#listen-with-the-screen-locked-device-trial).

1. With fixture Node and Sites relays, pair on direct Wi-Fi. Remove direct reachability and wait for Relay. Start a new line for each agent. Check exact PCM once in the phone player, no old line on connect, mute and unmute, new run and direct takeover. Confirm no redirect, no line for an invalid grant, no stored speech and safe fallback when voice is absent.
2. While Relay is active with Music and Voice above zero, leave the default on. Simulate pause, send a fresh line, check exact PCM in the native sink and end listening. Verify polling stops and the normal viewer can reconnect. Reject a failed or expired feed.
3. On the existing phone, confirm one updated app and preserved pairing. With a voice-enabled Mac publishing to an already configured compatible relay, switch off direct Wi-Fi and observe Relay. Hear a fresh spoken line, then lock. Hear another new line and use Lock Screen Stop or Pause. Verify silence and return to Wi-Fi. Never share screen contents or credentials as test data.
4. Upgrade from 1.0.2. Check saved levels, pairing and Background playback On. Leave without arming. Check PeekPal controls, Stop or Pause, then reopen and leave again. On returning to the app verify card cleanup and mixing. Turn Off, relaunch, lock and verify silence. Restore On. Check muted Music and disconnected exits on fixtures.
