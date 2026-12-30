# Watch alerts

**Device verification is partial.** The iPhone displayed a filtered headline notification. The user confirmed two question alerts with wrist taps on the earlier build. Headline and completion taps still need confirmation on the updated build.

## Summary

Background playback and Watch alerts now default to On in Settings. PeekPal remembers each opt-out and starts alerts automatically when the connection and audio are eligible. The flight controls no longer contain either switch.

During background listening, Wi-Fi and Relay send new filtered headlines to Notification Center. Restored and unchanged headlines stay silent. Questions and successful turns get separate generic alerts. A turn with an open question cannot trigger a completion alert.

## Verification

- Installed the signed build on the paired iPhone 13 Pro Max and verified the embedded Live Activity extension signature. The Settings preview fit portrait and landscape.
- The user's Lock Screen screenshot shows the same headline in Now Playing, the Finished Live Activity for the peekpal project and the top notification in a group of three. It does not establish which alerts reached the Watch. Personal Focus was active.
- During the earlier completion test the phone acknowledged the finish event in 133 ms. The user saw only Now Playing and later reported a notification of unspecified type. The acknowledgement confirms receipt of the event, not delivery of an alert.
- The selected test run passed 46 of 47 tests. The reconnect test assumed the start command would be last. After correcting it to require exactly one start followed only by display updates, the test passed in isolation. The full selection was not rerun after that test change.

## Notes

VR has not run for the updated Settings and headline changes. The earlier review left criteria 1–3 open. Run the remaining [device scenarios](../../../../tests/test-watch-alerts.md) with the iPhone locked and Watch worn. Check Smart Stack readability, headline and completion taps, repeated locks, recovery and denied permissions.

The screenshot shows why the same headline can appear three times. Hiding iPhone Lock Screen notifications and disabling Live Activities while keeping Now Playing was discussed. Watch delivery with those settings remains unverified. The app does not enforce Watch-only routing.
