# PeekPal project skill

[Requirements](../../../../reqs/2026/12/24/req-agent-skill.md) · [Plan](../../../../plans/2026/12/24/plan-agent-skill.md) · [Checks](../../../../tests/test-agent-skill.md) · [Viewer guide](../../../../../godot-views/README.md)

## Summary

The macOS skill follows eligible Codex Desktop sessions in one workspace. Plane, Voyage, Kart and Living Type share the same reader, progress headlines, usage meter and replay timeline. The bottom-right picker changes views in the same window.

## Verification

- Passed 58 unit tests, 6 terminal E2E cases and 3 packaged skill tests. The four existing viewer E2Es and the direct Plane viewer check passed.
- Verified the standalone archive and skill metadata. With Node absent from PATH, the extracted skill followed ten eligible sessions in one Godot process across all four views. Socket checks found no IP connections or listeners in that process.
- Verified live token and cost updates. Fixtures checked repeated token reports, concurrent session labels, workspace isolation, account changes and switching during paused replay.

### Final verification review

VR risk: non-low — installation and view switching.
VR review round: 2; reviewer: reused
VR incomplete: concurrent-session switching, paused replay and original viewer E2Es passed. Clean-Mac first launch and failure/retry in a second real thread remain unverified.

## Notes

Field verification remains open. See the unchecked [acceptance scenarios](../../../../reqs/2026/12/24/req-agent-skill.md#acceptance) for additional setup and narration cases. The dollar amount is an API price estimate. The viewer reads the rate table locally. Initial setup may download Godot. Build a portable copy with `godot-views/package.sh /path/to/new/peekpal`.
