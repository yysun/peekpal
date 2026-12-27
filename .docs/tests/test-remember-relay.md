# Remember relay scenarios

1. On macOS save a scoped credential, start a fresh process without the in-memory credential, verify exact restoration, isolation and deletion. Exercise settings validation and stop. After the checks, enable persistence for the user's existing private Site and confirm actual WebSocket heartbeats after a viewer restart. Avoid a system reboot.
2. With a temporary authenticated Mac/phone pair check new and older peers, receive a Sites URL and confirm the action appears only when disconnected. Verify disconnect, foreground and forget paths. Exercise a temporary Node relay with separate phone read authorization. Simulate local loss, both agents and headline updates, return to direct mode and denial after revocation. Use isolated fixtures, never forward real activity to test endpoints.
3. Exercise Watch live with invalid, saved and changed destinations, Forget and unavailable browser storage. Only a confirmed HTTPS origin should navigate. Verify the public build has no live feed access.

## Results

1. Passed. The scoped Keychain test restored and forgot a disposable credential. A second account could not read it. The existing workspace session restored after its temporary cache exited. After the development viewer restarted, a fresh WebSocket subscription and HTTP check confirmed the same live feed with advancing sequence.
2. Passed in the Godot fixtures with the local Node process. The paired phone received both sources and a headline, kept existing turns live after a simulated 901 seconds, paused and resumed, and preferred Wi-Fi on recovery. Sites displayed Open relay. Legacy direct tests and grant withdrawal passed. The unsigned iOS build passed. Opening the browser from a physical iPhone remains untested.
3. Passed. In-app browser confirmed navigation to the private sign-in flow, saved destination on return and forget. Pages tests covered invalid origins, replacement, unavailable storage, and the standalone demo.
