# One log layer per agent in the skill

The skill parses each chat log twice: `thread_log.gd` and `claude_log.gd` for live activity, and `story_codex_chat.gd` and `story_claude_chat.gd` for Ollama stories. The two passes have their own rules for turns, messages and tools. They already disagree: a Claude answer that follows a thinking row never triggers a story. The user will add more agents that also need stories, and asked for one layer between the raw logs and the messages PeekPal needs.

**Outcome:** each agent has one translator from its log format to common facts. The views, replay and Ollama use only those facts.

## Acceptance

- [x] **One translator per agent.** One script knows the Codex format and one the Claude Code format. Each row is decoded and translated once.
- [x] **Nothing above it knows an agent's format.** The shared log, story, Ollama and view scripts contain no row, item or event names of an agent.
- [x] **Live activity is unchanged** apart from the progress text below. On real local logs, the same rows give the same events in the same order as before, for both agents.
- [x] **Every progress message shows when it is logged.** One rule in the shared layer, for every agent: only text that looks like a credential, holds an account id, or repeats a prompt or tool output word for word is held back. Quotes, code formatting, file names, paths and commands show. Long text is cut, not dropped.
- [x] **One headline source.** What agents say is the headline. Ollama adds topics beside it, and has the headline only when a story is written while no agent message is up, as in a turn without commentary. It never takes over from an agent's words. A new prompt clears old words.
- [x] **Stories say the same.** The existing comparisons with the server's request pass for both agents. On real logs the chosen messages match the old reader's, apart from the intended changes below.
- [x] **A Claude answer after a thinking row triggers a story**, with a regression test.
- [x] **Privacy holds.** Only filtered facts reach events, replay, the log file and the cache. Message text for stories stays in memory, for the last day only and within the existing size limit.
- [x] **Less code.** The scripts that read logs and chats are shorter in total than before.
- [x] **The guide** says how to add an agent.

## Intended changes

- Progress text shows with quotes, paths and commands. The user asked for all messages, in time, on 24 December 2026, by a rule in this layer. The old filter held back 1,602 of 4,553 progress messages in the latest 150 Claude chats. The new rule holds back 36. This replaces the earlier choice to keep the filter. Final answers stay out, as before.
- One headline, not two in turn: the user asked for this on 24 December 2026. It replaces "newest wins" and the two-minute rule.
- A story sees everything the live reader has read, not only the last 8 MiB, so a long turn keeps its opening message.
- A story counts a tool exactly when the views show it. Before, it left out a declined command or edit.
- Stories no longer read `exec_command_*`, `patch_apply_*` and `web_search_end` rows. None occurred in 363 Codex chats of the last 14 days, and a story reads one day.
- A reply that ends right after a thinking row counts as ended a moment before its answer is read.
- Message text of the last day is held in memory also while no model is selected. Before, it was read when a model needed it. It is never written or sent without a model.

## Constraints and non-goals

No change to the server and its viewers, the story cache format, the prompt, the views or the launcher. Text that Ollama writes keeps the strict filter. Finding an agent's files, Codex account rules, plane colors and prices stay where they are: those differ per agent, and two agents are too few to generalize from. No third agent now.

Changes the living doc [Skill](../../../../../docs/skill.md#development). Supersedes nothing.
