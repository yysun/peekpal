# Windows pairing and saved computers
Base 107e3f5cc63eeddef7fed98164ee524da8a6ef33. Exclude concurrent Echo/cache work.
9547552 — Windows Node multicast loopback received and socket closed. Both pairing tests passed, including encrypted reconnect. LAN/device pending.
81d4cff — iPhone selection, per-computer storage, scoped credentials and platform guards. Windows headless settings and encrypted two-host flow passed. Native iOS build and device trial outstanding.
1798dc5 — Scoped retries by pin and address and prioritized the last Mac including the legacy service. All three pairing tests and the settings test passed on targeted Windows reruns. 04ea638 — Guide and changelog hunks isolated from concurrent edits.
## Phased Tasks
### 1. Discoverable desktop
Windows blocked execution of the disposable native DNS-SD probe. Abandon DnsServiceRegister, keep OS protections and avoid adding packages (offline npx contract). The native callback remains unverified and is no longer a dependency.
- [x] Probe Node dgram reuse on 5353 with multicast loopback only. Require receipt of a loopback datagram and socket cleanup. Test DNS-SD responses separately.
- [x] Enable eligible Windows viewers in host.gd. Use inventory.cs to select gateway-backed Wi-Fi/Ethernet (prefer Wi-Fi, private IPv4 only). Launch a small Node dgram responder via the launcher runtime path, terminated with viewer pipe. Advertise only public PTR/SRV/TXT/A records on selected interface, answer bounded questions with throttling. Retain Mac dns-sd and legacy alias. Identify updated services by platform and public cert digest. Reuse the two ports, code and saved-file checks.
### 2. One active computer
- [x] Browse _peekpal._tcp via iOS Foundation in the existing native extension and declare it in build.sh. Treat service addresses and labels only as hints. Keep legacy Mac lookup. Allow retry past failed or stale candidates. Never automatically pair unknowns with saved hosts. 
- [x] Add phone host storage and Settings picker. Retain the original v1 file and sidecars, additional independent v1 files by cert digest, separate preference, sound shared. No one-way migration. Use per-account Keychain lookups/deletes including old scope. Clear prior connection, activity and audio on change. Stay with selected computer for relay/background. Automatic prefers a reachable saved local host before falling back to the last host's relay. Avoid flapping.
- [x] Update guides, READMEs, index and changelog.
### 3. Verification
- [x] Extend headless pairing fixtures and selection, run npm test for affected files. Verify Windows loopback code, reconnect, save, cancel, revocation and both agent sources. Exercise discovery decisions using injected service results, persistence, manual and automatic selection, isolation and forget.
- [x] Execute scenarios 1–2 in .docs/tests/test-windows-iphone-hosts.md using Windows Godot 4.8 and injected Bonjour results.
- [ ] Execute scenario 3 on trusted Wi-Fi with a signed iPhone, Mac and Windows. No Apple toolchain in Windows workspace.
