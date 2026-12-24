# Usage history checks

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

1. **First export.** With disposable Claude and Codex chats in two projects, run `peekpal export`, then `peekpal report`. Expect both projects, the current week and each model with hand-worked totals and cost.
2. **Second export.** Run it again and expect no chat read and nothing added. Finish an open turn and expect only its new events.
3. **Private.** Search the store file for the prompt, reply and command used by the test. Expect none, and owner-only permissions.
4. **No store.** Run `peekpal report` first and expect a short instruction and exit code 1.
5. **History request.** Stop `serve`, finish a turn, start it again, wait for its first export, delete the chat file and request `/history` with an earlier time. Expect the turn with the live fields and totals. Expect nothing for a later time, 400 for an invalid time and 403 without the key.
6. **Living Type.** Open it, close it, add a turn, and open it again. Keep another turn running throughout. Expect the missed turn once, labelled as past, then live activity with one active turn. Go back an hour, pause, move backwards and forwards, and skip to live, using the mouse. Look at the picture.
7. **Stories.** Let `serve` publish a story, restart it and connect `watch`. Expect the same story at once, and the story in `/history`. In Living Type, go back to before it and expect the earlier story, or a note that none was saved.
8. **Real chats.** Export real history into a temporary `PEEKPAL_HOME`. Expect reply, token and turn counts equal to an independent count of the same files, and a quick second run. Report numbers only.
