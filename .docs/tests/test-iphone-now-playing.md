# Identify and stop PeekPal

The one-session selector was superseded by iphone-relay-voice and the fixed subtitle by iphone-lock-headline. See the [current phone guide](../../docs/iphone.md#listen-with-the-screen-locked-device-trial).

1. Start with the existing paired iPhone on build 1.0.1. Install the update over it and check the app list for one PeekPal at build 1.0.2. Open it and verify Wi-Fi reconnects without pairing again and the saved sound levels remain.
2. Set Music above zero with direct Wi-Fi connected. Enable Listen in background once, cancel, then leave. Expect no PeekPal card. Return, enable it, then lock the phone. Check audible music and the PeekPal name, artwork and Open Sky in Now Playing. Open Control Center too. Expect no workspace text in either place. iOS chooses the exact layout.
3. Press Pause without opening the app. Music and any voice must stop, and the active PeekPal controls must disappear. Reopen and start another session. Expect fresh controls and no stale audio. Return to PeekPal. Expect foreground audio and no active PeekPal card. Check that ordinary foreground playback mixes again. Verify link loss and interruption cleanup in the native checks.
