# Windows pairing and saved computers

**Device verification pending.** Windows cannot build or sign the native iPhone app here.

## Summary

Windows shares the desktop feed through the same opt-in pairing as Mac. The updated phone keeps confirmed computers separately, tries the last connection first and lets the user pick a computer or return to Automatic. Local commits 9547552, 81d4cff, 1798dc5 and 04ea638.

## Verification

- AR risk: non-low — cross-platform trust, discovery and storage. AR review round: 2; reviewer: reused. AR fixed: replaced blocked native registration with scoped Node probe and responder; rerun result passed.
- CR risk: non-low — persistent trust and automatic host selection. CR review round: 3; reviewer: reused. CR fixed: legacy Mac priority and per-host retry isolation; rerun result passed.
- Windows Godot 4.8, Node 26.15.1. `npm test -- --since 107e3f5` ran 37 files. 118 passed and 31 skipped, including Apple-specific voice, CarPlay and relay integration. The only failure expected the old Mac-only home prompt. Updated the wording assertion and added portrait and landscape control bounds. `node --test tests/phone-settings.test.mjs` passed. `node --test tests/pairing.test.mjs` passed all three on final rerun.
- ET 1–2 passed using real TLS on loopback, temporary storage, injected service results and a simulated Keychain. Checked both agents, code rotation, stop and forget, second pairing, cancellation, saved preference, fallback, per-computer access and state cleanup. Separately observed Windows multicast answers and withdrawal, and Godot starting and stopping the Node helper. Verified process cleanup.

VR risk: non-low — cross-platform discovery and persistent trust.
VR review round: 1; reviewer: reused.

**VR incomplete: ET 3 requires a signed iPhone and Mac to verify native discovery, address changes, relaunch, and locked voice/relay isolation.**

Criteria 1, 2 and 5 have Windows loopback, saved-file and documentation evidence. Criteria 3 and 4 passed headless simulations, including fallback and per-host credentials. Keep them open for ET 3. The targeted reruns resolved the wording failure and passed all three pairing tests.

## Notes

Run scenario 3 in [.docs/tests/test-windows-iphone-hosts.md](../../../../tests/test-windows-iphone-hosts.md) with the updated signed build. Verify Bonjour permission, discovery on a real LAN and Keychain isolation before closing the remaining criteria, rerunning VR and finalizing delivery. Windows supports direct sharing only. No push or release.
