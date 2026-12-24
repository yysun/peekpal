# Live activity checks

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

1. **Claude turn.** Start `serve` in a disposable Git project with `watch --sse` and `watch --stories` attached. Write a prompt and a running tool to a synthetic Claude chat. Expect `turn.started`, `model.replied` and `tool.started` before the tool result exists. Connect a second viewer and expect the turn in its snapshot. Change a file, then write the result and a final reply. Expect `tool.finished`, `turn.finished` with matching totals, then one `git.changed`. The story viewer shows only the snapshot and the story.
2. **Codex turn.** Append a finished command, a token count and a completion to a synthetic Codex chat. Expect one `tool.finished`, `model.replied` with the hand-worked cost, and `turn.finished`.
3. **Quiet and private.** Activity in another project, a subagent row and an old chat copied into place produce no events. No event contains the prompt, reply, command, file name or folder used by the test.
4. **Real chats.** Run the server in a project with a chat in progress. Expect activity within a few seconds of the work, and turn token totals equal to an independent count of the same file. Report numbers and kinds only.
