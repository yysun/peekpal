# Remember remote viewing

> Manual Mac credential entry superseded by [approve-relay](plan-approve-relay.md).

Base 23ad4a7702323ee7d1936367e1c16f36334404c9. Include the existing viewer/relay restructure and latest viewer fixes. Separate experimental voice changes and their docs stay outside the story. Existing security rules stay in place. New preferences and grants are opt-in and removable. Older clients ignore new capabilities. No database migration. Revert by disconnecting and reverting these changes.

## Phased Tasks

### 1. Establish durable Mac access
- [x] Probe the installed macOS Keychain helper with an isolated random credential. Require exact scoped retrieval and removal, no secret in argv or logs. If it fails, stop persistence work and revisit design. Confirm prior web build and test results.
- [x] Add Settings → Relay, private workspace preference and Keychain support. Bind saved key to workspace and exact origin, support changing only with fresh credentials and stop/forget. Keep the short-lived CLI option. Do not silently convert other workspaces. Enable the current private Site for this workspace after verification.

### 2. Reach the same relay from each viewer
- [x] Add optional capability to the pinned phone protocol. For Sites hand off just the HTTPS origin. For Node derive an origin and pairing scoped read key via HMAC on the Mac. Send its digest only with authenticated Mac updates. The Node process accepts the corresponding phone credential only for current flight reads, never for writes. Scope it to the current accepted run. No persistent relay table changes.
- [x] Save the phone setting separately under the confirmed pairing. While direct reconnect continues offer Open relay for Sites or poll authenticated Node snapshots with redirects off, bounded size, expiry and validated activity. Clear on loss, disconnect, suspend or Wi-Fi return. Clear saved grants on unpair. Protect against old asynchronous responses and do not let a relay redirect a phone to another host.
- [x] Remember only the URL in the Pages dialog after validation, with explicit open, change and forget. Update the living guides and build outputs.

### 3. Verify and switch
- [x] Run npm test, npm run test:web and the matched end-to-end scenarios including npm run test:e2e. Check packaged server and retain real sharing through the existing watcher. Record iPhone hardware, reboot and browser limits.

## Verification record

AR risk: non-low — persistent credentials, phone authorization and remote activity access.
AR review round: 1; reviewer: reused.
AR passed: no blocking architecture flaws

The macOS helper stored, returned and removed a random credential. A different account could not retrieve it. Local commit a2d7ab6 preserves the restructured viewer and relay with all 39 existing web and relay tests passing. Development and tests use a disposable source copy so the owner's watcher can restart once after validation.

CR risk: non-low — persistent credentials, remote phone authorization and continuity.
CR review round: 1; reviewer: reused.
CR blocked: sustained Node viewing loses active agents and local retries hide remote status.

CR risk: non-low — remote activity and connection continuity.
CR review round: 2; reviewer: reused.
CR fixed: sustained Node activity and LIVE status preserved; rerun result passed.

Milestone 4f2afa4 passed with 55 desktop tests and one Windows skip, 38 web viewer tests, 3 relay tests and 4 end-to-end scenarios. The extracted archive passed its server test. The isolated Keychain probe passed across processes. After the new code joined the working tree, the phone and Pages scenarios passed again alongside concurrent audio work.

The owner-only Site was active. Saved its current workspace authorization, terminated the dedicated temporary cache and checked a fresh process retrieved the Keychain credential with zero local expiry. The development watcher restarted Godot. The initial stream check timed out during the switch. A fresh subscription received a ready snapshot for both readers, a subsequent heartbeat and matching HTTP state. No change to audience or login items. iOS export and unsigned Release build succeeded. No physical phone, system reboot or Windows test.

VR risk: non-low — persistent credentials, remote phone authorization and continuity.
VR review round: 1; reviewer: reused.
VR passed: all acceptance criteria complete
