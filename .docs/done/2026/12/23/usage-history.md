# Usage history and replay

[Usage history](../../../../../README.md#usage-history) · [Living Type](../../../../../clients/living-type/README.md) · [Requirements](../../../../reqs/2026/12/23/req-usage-history.md) · [Plan](../../../../plans/2026/12/23/plan-usage-history.md)

## Summary

- `npm run export` saves usage from every available Claude Code and Codex chat in a private SQLite file. It reads only new or changed chats, and keeps what it saved after a chat is archived or deleted. `npm run report` shows turns, time, tools, tokens and estimated cost by project.
- `serve` returns a project's saved activity from a start time, and saves each story it writes. After a restart it continues from the last one.
- Living Type replays what happened since the last visit, story included. Controls go back an hour, a day or a week, pause, move and return to live.
- A light crosses the title while someone is working. Text no longer overlaps when the number of columns changes.
- `npm run dev` restarts the server on a source change, and `npm run dev:godot` restarts the viewer.

## Verification

- 57 of 57 unit tests, 6 of 6 terminal cases, the replay check with and without saved stories, and the live viewer check passed at `b16dd79`. After that, only the look of the title light changed (`1237777`), checked in pictures.
- A first export of real chats read 960 chats and saved 343,648 events in 38 s. A repeat with nothing new took 0.26 s.
- Layout, controls, replayed stories and the title light were checked in rendered pictures. The controls were clicked with real mouse events on real history.

CR passed: no major findings (round 4). The final review, verbatim:

> **VR**
> - **Export:** complete. A real export read 960 chats, including compressed and archived ones.
> - **Incremental:** complete. Repeat, growth, cut-off file and simultaneous-export checks pass.
> - **No double counting:** complete. Copy, move, compression, deletion and fork tests pass.
> - **Report:** complete. Hand-worked totals pass, and unpriced models are marked.
> - **History by start time:** complete. Key, time, project, deleted-chat and mid-turn tests pass.
> - **Replay in Living Type:** complete. The headless replay check covers missed work, a turn running throughout, going back and returning to live; seeking and skipping were checked separately. Mouse use and appearance rest on the implementer's recorded checks.
> - **Faithful:** complete. The rebuilt sequence equals the live one in tests, and all 7,921 real turns were rebuilt.
> - **Stories:** complete. Saving, failed saves, upgrade and seeking were verified; restart rests on the implementer's terminal E2E.
> - **Live title:** complete. Code limits the light to live work with a live story; its appearance rests on the implementer's pictures.
> - **Privacy:** complete. Owner-only mode and text-search tests pass; the only text kept is PeekPal's own stories.
> - **Visible gaps:** complete. Unreadable rows, damaged chats and 760 refused chats are reported, and turns without token data are counted.
> - **Existing behaviour:** complete. 57 of 57 unit tests pass, export runs in a child process, and a failed store left stories working. The 6 of 6 terminal E2E result is the implementer's.
>
> All plan tasks are checked. The REQ checkboxes still need ticking.
>
> VR passed: all acceptance criteria complete
> VR risk: non-low-risk — same reasons.
> VR review round: 4; reviewer: reused

The risk reasons given were: persisted schema upgrade, private data, authenticated endpoint. The REQ checkboxes were ticked after this review.

## Notes

- 760 Codex chats that do not record who created them are skipped and counted.
- Stories exist only from when `serve` began saving them. Replays of earlier times say so.
- Saved stories are a model's summaries of chats. They are kept until the file is deleted.
- PeekPal code from before stories were saved refuses the upgraded store. No release has that code.
- Costs are estimates at public list prices, not a bill.
