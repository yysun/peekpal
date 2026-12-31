# iPhone computer controls

## Summary

Automatic prefers nearby saved computers before Relay. A confirmed loss of Wi-Fi skips local retries and the initial Relay wait for the selected computer. Pairing now offers a nearby picker. Users can pause discovery, name saved computers and return to the last successful computer after forgetting an offline selection.

## Verification

- AR risk: non-low — live network transitions, locked worker and native iOS framework.
- AR review round: 2; reviewer: reused.
- AR passed: no blocking architecture flaws.
- CR risk: non-low — stored pairings, automatic handoff and locked playback.
- CR review round: 2; reviewer: reused.
- CR fixed: isolated the native Wi-Fi callback from the Mac fixture’s Boolean and exercised locked retry and rename layout; rerun result passed.

TT and ET used the [headless scenarios](../../../../tests/test-iphone-computer-controls.md). The final Windows `npm test` run selected seven files. Encrypted loopback pairing exercised both Codex and Claude Code. Tests injected discovery and Wi-Fi status and simulated locked transport endpoints. Godot parsed `tests/relay_phone.gd` separately with `--check-only`. The test processes exited and the live viewer’s last-agent file remained absent.

VR risk: non-low — connection priority, credential isolation and locked listening.
VR review round: 1; reviewer: reused.
VR passed: all acceptance criteria complete.

The planned headless scenarios covered local priority over Relay, immediate same-host Relay on injected Wi-Fi loss, retry backoff, last-success selection after Forget, explicit nearby selection, search pause and persistent nicknames. Windows passed 42 checks with seven platform skips. The Mac Relay fixture passed a separate parse check.

Device follow-up remains unverified. Windows could not compile the Apple Network framework integration or demonstrate real Wi-Fi transitions, keyboard behavior, scrolling and locked playback on a signed iPhone.

## Notes

Build and sign the updated iPhone app in Xcode to try these controls. Relay requires existing permission for the selected Mac and may use mobile data. A Windows pairing waits for Wi-Fi. The seven skipped checks cover voice, background playback and desktop or Relay integrations. No desktop release or push.
