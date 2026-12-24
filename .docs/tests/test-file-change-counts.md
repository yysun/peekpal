# File change counts through the CLI

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

Use the same alternate `PEEKPAL_PORT` for the server and clients when 4321 is busy. Check that the original listener and its credential remain intact and that an invalid port fails closed.

1. With a disposable home, use serve and all watch modes. Include multi-file edits and a repeated item in the CLI fixture. Verify matching snapshot and update aggregates, no file data, and unchanged reconnect and removal behavior. Run `npm run test:server`, called `test:e2e` until 24 December 2026.
2. From this project, run the real serve and watch --sse commands for at most two minutes. Compare edits and files in a nonzero live frame with an independent count of this turn's completed FileChange entries in the authorized project archive. Stop both processes. Emit only selected aggregates. Separately replay the prior implementation turn through History. Its 23 successes should report 14 additions, 16 updates and 15 distinct paths matching `git diff --name-only f2fff35 f636cfc`.
