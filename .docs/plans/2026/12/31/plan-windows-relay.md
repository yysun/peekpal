# Windows Relay
Base f0c3ce51f2da148bc69719c634caf0ba576c422f. No Mac data migration or protocol change. Windows adds user-protected credentials beside the existing private preference. Older Windows clients ignore this opt-in feature. No one-way change.
## Phased Tasks
### 1. Protect credentials
- [x] Probe the existing inventory helper and Windows Godot setup stdin. Godot 4.8 read a dummy token from a pipe. Windows refused to start the modified inventory executable, both directly and from Godot. Leave inventory.cs and Windows protections unchanged.
- [x] Probe the stock Windows PowerShell executable with a fixed noninteractive command and current-user DPAPI on a dummy value via Godot pipes. A 2048-character Windows Godot pipe round trip passed. Wrong scope and malformed input were rejected.
- [x] Use system Windows PowerShell with no profiles, no dynamic script input and relay_access.gd for bounded current-user DPAPI via pipes and existing private atomic file storage. Bind each encrypted value to the preference path and entry. Test no plaintext, tampering or substitution, deletion and account checks. Keep Keychain and Mac Git cache unchanged.
### 2. Enable publishing
- [ ] Reuse live eligibility in host.gd and settings_screen.gd. Share the existing Sites and Node flows. Update errors and phone status. Fail closed when Windows cannot recover a protected Site writer.
- [ ] Adapt provision-sites.gd for Windows with the existing runtime helper, verified physical workspace and private profile, and document an executable setup route. Use the shared writer checks. Support Advanced via a one-use Windows protected handoff scoped to request and workspace, limited by the open viewer and deadline. Clean it on cancel or consumption. Preserve Mac paths.
### 3. Prove parity
- [ ] Run Windows cases in web/relay/tests/auto-sites.test.mjs and phone.test.mjs with the real helper and temporary paths. Exercise .docs/tests/test-windows-relay.md and run npm test. Retain platform checks and both agents. Clean up test resources.
- [ ] Update the living docs named in REQ. Explain one publisher per relay, mobile data and reconnection. No deployment or push.
