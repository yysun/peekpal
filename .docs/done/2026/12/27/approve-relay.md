# Approve the Mac once

## Summary

Mac Settings now takes only the trusted HTTPS origin. The relay generates a short-lived request code. Operators approve it on the host or, for first setup, in the cloud dashboard. Private Sites use a scoped handoff from Codex. The Mac stores access in Keychain and keeps the current connection during setup.

## Verification

VR risk: non-low — publisher authorization, workspace isolation and credential persistence.
VR review round: 1; reviewer: reused.

1. **Complete.** Godot Settings accepted an HTTPS origin without a key. The CLI test confirmed publishing was denied before approval and saved after the Mac claimed it.
2. **Complete.** Actual Node restarts with `.env` and injected settings verified first approval, expiry, reuse rejection and protection of existing publishers and pending grants.
3. **Complete.** An isolated guarded Worker verified the private Sites handoff and separate publishing key. The existing owner-only Site continued streaming both readers without redeployment.
4. **Complete.** Cancellation, invalid input, expiry and workspace or destination mismatch preserved saved access. Replacement required `--replace` and cleared the prior WebSocket snapshot before acknowledgment.
5. **Complete.** Fixtures verified restore, Stop, browser pairing, both readers, phone fallback and Wi-Fi recovery. Updated guides cover expiry, rotation and recovery.

All AP tasks are complete. AR passed and CR round 2 resolved the cache finding. Receipts show 28 targeted tests, 4 end-to-end scenarios and 3 archive tests passed with no skips. Settings tests used a mock Keychain. No physical phone, Docker build or live cloud deployment was tested.

VR passed: all acceptance criteria complete

## Notes

The [server guide](../../../../../web/relay/README.md#cloud-hosting) covers persistent disk setup and recovery. Browser pairing and intentional replacement still need host command access. The local cloud source archive includes the working tree viewer. No release or push.
