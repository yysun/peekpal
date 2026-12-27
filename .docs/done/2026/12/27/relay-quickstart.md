# Relay setup and browser pairing

## Summary

An approved Mac can invite a read-only browser in Settings. The operator keeps control of the first approval and publisher replacement. Deployment stays provider-neutral. Private Sites use the [Codex runbook](../../../../../web/relay/SITES.md) and ChatGPT sign-in.

## Verification

VR risk: non-low — publisher permissions, browser access and private Sites setup.
VR review round: 1; reviewer: reused.

1. **Complete.** The provider-neutral guide covers Node, HTTPS, persistent SQLite and owner approval. Local checks verified host rejection and persistence across three starts. No template was added.
2. **Complete.** Tests verified that only an approved publisher or operator can issue codes. Codes expire after five minutes, work once and grant read-only access. Rotation and revocation passed.
3. **Complete.** Godot Settings paired through the browser form. Tests covered stale replies, changed destinations, mismatched workspaces, malformed responses, expiry, older servers and Sites exclusion.
4. **Complete.** The Mac request references `web/relay/SITES.md` in `yysun/peekpal`. The guarded handoff, runbook links and local Worker build were verified.
5. **Complete.** All 32 targeted tests, 3 end-to-end scenarios, 4 archive tests and 6 isolated relay tests passed without skips.

All AP tasks are complete. CR round 2 resolved the coverage and documentation findings. No hosted deployment, push or release occurred. Public tag `4.2.0` lacks Relay, and both READMEs document the development launcher.

VR passed: all acceptance criteria complete

## Notes

The Mac and phone trials used headless Godot with an isolated credential store and a simulated Sites gateway. The local Node archive was refreshed. Browser pairing was exercised via HTTP. Existing viewer sessions stay valid after a publisher change unless revoked with the operator’s forget command.
