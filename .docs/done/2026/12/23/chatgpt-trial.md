# ChatGPT monitoring trial · removed 23 December 2026

PeekPal follows local Codex Desktop and Claude Code sessions. ChatGPT Chat and Work use separate history. The desktop catalog let us match a folder to a ChatGPT project ID and detect title and timestamp changes. It supplied no message text.

One scheduled Codex run used `list_threads` and `read_thread` to read 13 turns across three chats. We verified the summaries in Living Type. A five-minute schedule would start 288 runs a day, even when idle. We never verified that `codex queue --resume` retains desktop history access.

We removed the integration. Revisit if missed ChatGPT decisions repeatedly leave the project story incomplete. First prove that one changed chat triggers one summary and idle time triggers no Codex runs.
