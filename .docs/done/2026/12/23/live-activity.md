# Live activity in the stream

[Requirements](../../../../reqs/2026/12/23/req-live-activity.md) · [Plan and evidence](../../../../plans/2026/12/23/plan-live-activity.md) · [Event reference](../../../../../README.md#live-activity)

## Summary

`/stories` now also reports turns, tools, token use, thinking tokens, elapsed time, estimated API cost, and Git totals after a turn. It reads new chat rows directly, without a model. Story behaviour is unchanged, and `watch` still prints stories only.

## Verification

- Four real Codex chats, replayed from the start, matched Codex's own cumulative input, output and thinking totals exactly.
- On a real Claude chat in progress, tokens, 26 finished tools and cost matched a separate count exactly.
- A running tool appeared before it finished. The first read of a 117.8 MB chat took 103 ms.

AR passed: no blocking architecture flaws (round 2, after adding slash-command turns and correcting the Git rule)

CR passed: no major findings (round 2, after fixing Git reports lost with thousands of untracked files)

### Final verification review

VR risk: non-low — new public event types and private chat records.
VR review round: 1; reviewer: reused

- **Turns:** a CLI run showed Claude start, wake-up, completion, interruption and `unknown`. Codex start and finish are covered by unit and E2E tests.
- **Tools:** the real server on a chat in progress sent 7 `tool.started` and 5 `tool.finished` in 75 s. Tests cover duplicates, failures, durations and Codex having no start.
- **Tokens and cost:** the running turn total matched an independent count exactly. Four real Codex chats matched Codex's own totals. Prices were checked against both vendors' pages. Unpriced models give null.
- **Git:** runs covered commits, edits, many untracked files, a branch switch and a merge. Git reports run only at startup and after a scan that saw a turn finish.
- **Joining late:** a late viewer got the active turn on synthetic and real chats. Tests cover old history and turns that began before the 64 MiB window.
- **Privacy:** only fixed words, model names, numbers and timestamps leave `src/activity.js`. Tests search the output for private text. Ownership and mixed-account checks remain.
- **Existing behaviour:** story code changes are limited to exports. `watch` and `--stories` show no activity.

VR passed: all acceptance criteria complete

## Notes

- Cost is a comparison at public API prices checked on 23 December 2026, not a bill. It leaves out subagents, web search fees and Codex fast mode.
- Codex saves a tool only when it finishes, so it never shows as running.
- `git.changed` has not been seen from a real chat finishing. E2E and direct runs cover it.
