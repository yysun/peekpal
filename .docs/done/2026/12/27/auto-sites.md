# Automatic private Sites setup

## Summary

Codex can connect the selected Mac workspace without a manual Settings exchange. The Relay tab shows status and one sharing control. Stop persists until Start. Advanced → Forget clears saved access and opens the address field for an optional replacement.

## Verification

VR risk: non-low — automatic credential adoption, persistent sharing consent and workspace isolation.
VR review round: 1; reviewer: reused.

1. **Complete.** The helper accepted private stdin, verified the separate writer guard and kept secrets out of preferences and output. The runbook assigns owner and audience verification to Codex.
2. **Complete.** A running viewer adopted verified access with Settings closed and restored it on relaunch. Both readers and phone fallback passed.
3. **Complete.** Stop cleared the feed and persisted through restart, credential refresh and rejection. Only Start resumed sharing. Advanced → Forget removed saved credentials and exposed a focused blank field accepting optional replacement text.
4. **Complete.** Invalid credentials, redirects, stale requests and implicit replacement were rejected. Explicit replacement and repeated setup passed.
5. **Complete.** Manual Sites setup, Node approval, browser pairing and temporary-session cleanup passed. User guides prioritize Sites and keep self-hosting in technical notes. All 216 local links and runbook syntax were checked.

All AP tasks and four E2E scenarios are complete. CR round 3 resolved the remaining timing issue. Final tests passed 31/31 with no skips, plus the archived automatic setup test. Keychain and the Sites gateway were simulated. No live deployment or physical iPhone trial occurred.

VR passed: all acceptance criteria complete

## Live check after verification

Automatic setup reused the existing owner-only Site and saved workspace connection. The Mac verified its publishing key, the same Godot process kept publishing, and the relay sequence advanced. The signed-in Chrome viewer showed **LIVE**. This check covered reuse. First-time setup used the isolated fixture above.

## Notes

The [Codex setup guide](../../../../../web/relay/SITES.md) distinguishes saved access from live sharing. Reusing a forgotten Site requires a new publishing key and explicit writer replacement. Existing phone tokens remain valid until rotated. This work is local and unreleased.
