# One log layer per agent in the skill

[Requirements](../../../../reqs/2026/12/24/req-agent-log.md) · [Plan](../../../../plans/2026/12/24/plan-agent-log.md) · [Guide](../../../../../docs/skill.md#development)

## Summary

`agent_log.gd` reads a chat and turns facts into events for the views and messages for stories. `codex_log.gd` and `claude_log.gd` only translate their log's rows into those facts. Three scripts that parsed the logs a second time are gone. The reader and chat scripts went from 753 to 671 lines.

At the user's request the layer also holds one rule for text on screen, for every agent: progress shows as soon as it is logged, unless it looks like a credential or repeats a prompt or tool output. The headline has one source: Ollama while a model is on, else what agents say.

## Verification

- All skill suites, 60 server unit tests and one story with the real `gemma4:e4b` pass on the final version. The server's terminal E2E was not run, as no server code changed.
- Old and new code read the same 254 Codex and 190 Claude logs. All events other than progress are identical and in the same order. Progress messages shown rose from 3,850 to 5,842.
- An independent reviewer passed the plan in round 3 and the code in round 3. It found the stale headline under Ollama's name, which the one-source rule removed.

VR passed: all acceptance criteria complete

| Criterion | Evidence |
| --- | --- |
| One translator per agent | `codex_log.gd`, `claude_log.gd`; one decode in `agent_log.gd` |
| Nothing above knows a format | No row, item or event names in the shared scripts |
| Live activity unchanged | 444 real logs, full and partial reads |
| Every progress message shows | `reader.test.mjs`, both agents |
| One headline source | `ollama_test.gd`, exits 32 to 40 |
| Stories say the same | `story.test.mjs`, `claude-story.test.mjs`, real logs in one read and in six steps |
| Answer after a thinking row | `claude-story.test.mjs`, in one scan and in two |
| Privacy holds | Copies leave the scan thread, one-day limit tested in `ollama_test.gd` |
| Less code | 753 to 671 lines |
| The guide | "To add an agent" in `docs/skill.md` |

## Notes

- Several progress messages read in the same second show only the last one as the headline.
- When a chat over 8 MiB is read, stories now see its whole last day. Six of 2,478 story steps differed for a moment, each cut in the middle of a reply or a row.
- Not watched for a full day in the user's own window. A headline of 300 letters beside topics in Living Type was not checked by eye.
