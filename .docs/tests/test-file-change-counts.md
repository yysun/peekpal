# File change counts through the CLI

1. With a disposable home, use serve and all watch modes. Include multi-file edits and a repeated item in the CLI fixture. Verify matching snapshot and update aggregates, no file data, and unchanged reconnect and removal behavior. Run `npm run test:e2e`.
2. From this project, run the real serve and watch --sse commands for at most two minutes. Compare edits and files in a nonzero live frame with an independent count of this turn's completed FileChange entries in the authorized project archive. Stop both processes. Emit only selected aggregates. Separately replay the prior implementation turn through History. Its 23 successes should report 14 additions, 16 updates and 15 distinct paths matching `git diff --name-only f2fff35 f636cfc`.
