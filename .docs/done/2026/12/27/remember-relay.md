# Remember remote viewing

> The browser handoff for paired iPhones was superseded by [automatic private Sites fallback](relay-and-html-viewer.md).

## Summary

The Mac remembers a workspace relay in Keychain. Connect an updated iPhone over Wi-Fi once after setup or a change of address. Away from Wi-Fi the phone opens a private Site in the system browser or reads a self-hosted relay directly. The public viewer remembers just the address.

## Verification

VR risk: non-low — persistent credentials, remote phone authorization and continuity.
VR review round: 1; reviewer: reused.

1. **Complete.** Mac Settings validates origins and scopes Keychain credentials to the workspace and destination. Separate-process tests verified restoration, isolation and removal. Temporary authorization remains available.
2. **Complete.** The authenticated phone connection delivers a Sites origin or a separate Node read grant. Pairing storage remains compatible. Forget and legacy phone tests passed.
3. **Complete.** Godot fixtures verified both agents and headlines, sustained activity beyond 900 seconds, pause, resume, direct reconnection and Sites handoff. Node tests verified revocation and denied publishing.
4. **Complete.** Browser and artifact checks verified explicit navigation, saved addresses, replacement, forgetting, blocked storage and public demo isolation.
5. **Complete.** The existing owner-private Site restored without the temporary cache. After an initial timeout, a fresh subscription showed both readers, an advancing heartbeat and matching HTTP state.

All AP tasks are complete. AR passed and CR round 2 resolved both findings. Receipts show 55 desktop, 38 viewer, 3 relay and 4 end-to-end tests passed, plus the standalone archive test. The unsigned iOS build succeeded. Physical iPhone, reboot and Windows behavior remain untested.

VR passed: all acceptance criteria complete

## Notes

The development Mac now publishes to the existing owner-only PeekPal Relay. Reopen the workspace after login. No login item was installed. Service revocation still requires fresh authorization. Private Sites sign-in stays in the browser. The iPhone trial requires a signed install.
