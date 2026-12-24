# Live activity in the stream

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

23 December 2026 · Story `live-activity`

Superseded in part on 23 December 2026: the operator then asked for activity in Living Type, so it now shows these events. See its [README](../../../../../clients/living-type/README.md). [Usage history](req-usage-history.md) replaces the "no saved state" limit.

`/stories` is silent until a model has written a story. A viewer cannot tell whether Claude or Codex is working, thinking, running something or finished, or what the turn is using. The operator asked for live activity covering tool calls, Git changes when work is done, thinking tokens, token use, elapsed time and a cost estimate.

## Acceptance

- [x] **Turns.** A viewer learns when a turn in this project starts and how it ends, from both Claude Code and Codex Desktop. The end carries elapsed time, tool counts, token totals and estimated cost.
- [x] **Tools.** Each main-chat tool call is reported once when it finishes, with a general kind, whether it worked, and its duration where recorded. Claude tools are also reported when they start. Codex saves a tool only after it finishes, so it has no start.
- [x] **Tokens and cost.** Each model reply reports its model, its input, cached, cache-write, output and thinking tokens, and an estimated cost, together with the turn's running totals and elapsed time. Repeated rows for one reply count once. A model without a known price reports no cost, never zero or a guess.
- [x] **Git.** After a turn finishes, the stream reports the project's new commits and changed files and lines, only if they differ from the last report. Git runs only at startup and after a turn finishes, never per tool.
- [x] **Joining late.** A viewer that connects during a turn learns which turns are active, and their totals so far. History from before the server started is never replayed as live events.
- [x] **Privacy.** Activity carries no prompt, reply, reasoning, command, file name, path, branch, commit message, tool output, MCP server name or account. Tool kinds come from a fixed list. Only model names and numbers come from the chat, and a model name that does not look like one is dropped. Existing access checks stay.
- [x] **Existing behaviour.** Story content, timing and model calls do not change. `watch` and `watch --stories` show stories only. `--sse` and `--json` show everything. Living Type keeps working unchanged.

## Constraints

Local reading only: no hooks, network calls, new dependencies or saved state. Cost is the public API list price, for comparison. It is not a bill, and subscription plans charge differently.

## Non-goals

Animating activity in Living Type, daily or monthly totals, budgets, subagent activity, attributing Git changes to a chat, and fetching prices. No blocking questions.

Extends [local stories](../../../../done/2026/12/23/local-stories.md) and changes the stream rules in the [README](../../../../../README.md#story-stream). Nothing is superseded.
