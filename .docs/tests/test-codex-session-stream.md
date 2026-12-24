# Codex session stream terminal checks

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

1. **Ordered conversation.** Launch `serve` and `watch` against a synthetic archive. Verify a prompt, commentary, command outcome, web search, and later commentary appear in recorded order. Append a split final answer containing Markdown and duplicate the completion event. Expect the full answer once after the complete record arrives, with its table and code intact. Start another turn, then reconnect to verify the earlier messages remain in order.
2. **Filtered activity and access.** Attach both wire viewers to the same server. Verify equivalent snapshots, updates, and removals. Verify that both endpoints reject unauthenticated reads and no view exposes tool payloads or another project's data. Check that prompts and the filtered answer appear only in the terminal view. Stop the server and verify cleanup.
3. **Real Codex session.** Run `serve` and `watch` from the PeekPal checkout on a separate local port. Verify the terminal shows user, progress, tool, and answer entries when the project archive has all four. Report the entry types without transcript text and stop the test processes.
