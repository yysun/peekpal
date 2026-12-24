# Living Type

> **Reconstructed on 23 December 2026, after the work was done**, from the chats, commits and code. Results from earlier runs are marked as reported then.

[Viewer](../../../../../clients/living-type/README.md) · [Requirements](../../../../reqs/2026/12/23/req-living-type.md)

## Summary

Living Type shows PeekPal's stories and live activity as animated text. This note covers the whole viewer. Two parts have their own records: [live activity](living-type-activity.md) and [replay](usage-history.md).

| Commit | Change |
|---|---|
| `3667fcb` | First version, with [local stories](local-stories.md) |
| `d3a1c91`, `c39ae6c`, `0dcbe33` | Live activity, abandoned turns and long commands |
| `36b4f81`, `ee9146f`, `9bd6504`, `b16dd79` | Replay, its controls, saved stories, restart on save |
| `1237777`, `2144eab`, `2172f6e` | Clearer title light, tighter headline, centered controls |
| `a69ba6b`, `30c81f3` | Project description on the top line, no flicker |
| `d12db1b` | 30 FPS cap |
| `ce8788a`, `7b58d66` | One shared viewer check and demo |

## Verification

- **Run for this note, at `aa71fd5`:** `node godot/e2e.mjs` ended with `viewer check passed`. It covers a missed-work replay, live work and a new story during that replay, going back an hour, a server restart, and a run without saved stories.
- **Read in the code for this note:** the text, title light, top line and frame cap rules in the requirements.
- **Reported then:** layouts, replay controls and the title light were checked in rendered pictures. The viewer held 30 FPS after the cap, apart from startup and one brief dip to 27.

The viewer check has no window, so it does not prove how anything looks. Nothing was rendered for this note.

No formal CR or VR covered the viewer as a whole. The activity and replay parts were reviewed in their own stories. The requirement boxes were ticked from the evidence above.

## Notes

- Nobody recorded a trial of reading it at a distance on a second monitor.
- A saved change under `godot/` restarts a viewer started with `npm run dev:godot`.
