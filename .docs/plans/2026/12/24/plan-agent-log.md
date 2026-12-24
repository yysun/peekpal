# Plan: one log layer per agent

[Requirement](../../../../reqs/2026/12/24/req-agent-log.md). Git base: `538e6ee` on branch `plane`.

## Shape

```mermaid
flowchart LR
  C[Codex log] --> CL[codex_log.gd]
  K[Claude Code log] --> KL[claude_log.gd]
  CL --> A[agent_log.gd<br/>common facts]
  KL --> A
  A --> E[events] --> V[views, replay]
  A --> M[story_chat.gd<br/>messages, counts] --> O[ollama.gd]
```

- `agent_log.gd` replaces `thread_log.gd` as the base. It reads chunks, keeps time, turns, quiet chats, replay history and the text filter, and offers the facts: a turn began or ended, someone said something, a tool began or ended, a reply used tokens. Each fact updates the events and the story messages together.
- `codex_log.gd` and `claude_log.gd` only translate rows into those facts.
- `story_chat.gd` keeps messages and counts, and picks what a story gets. It no longer opens files. "New since the last story" becomes a mark on the messages instead of a byte position.
- `session.gd` asks a reader's chat for its digest. Which chats get a story, and when, stays as it is.

Rules the merge must keep (from the plan review):

- **A story turn is not a live turn.** It outlives the live end, so an answer that follows a thinking row still counts. Claude waking up without a new message starts a live turn but goes on with the same story: turn, state and counts stay. "Stopped" and "unknown" are no story states.
- **Codex `response_item` messages reach stories only.** They cause no event, wake no quiet chat and do not move its last activity.
- **Retention is by time, not by turn.** Every scan drops messages older than a day from every chat, and reading an old log never stores them.
- **What leaves the scan thread is a copy**, counts included.
- **The mark.** "Never marked" differs from "nothing new". It is set before new rows are read when a model is chosen, after each story offer, and for chats that were skipped or only used tools. It is not set for chats that did not fit the budget. A revised message counts as new.
- Unreadable rows and unknown phases make a Codex history partial, not a Claude one. Stories get unfiltered text, redacted in the digest.

### Text on screen

- Progress and typed messages share one check, `held()` in `agent_log.gd`: a credential pattern or an account id, on the full text before it is cut. The other rules for typed messages (first line only, no short lines, none that start with `<` or `#`) stay theirs.
- Tool outputs, tool inputs and prompts are remembered as hashes for the turn, at any length and without a limit on their number, so a long turn is never silenced and a long output is never shown as progress.
- `session.gd` keeps the strict pattern for text Ollama writes.
- `host.gd` shows what agents say as the headline and passes Ollama's topics with it. Changed after the code review: comparing times left old progress on screen under Ollama's name, and the user asked for one headline.
- A message sent while Claude works shows from its `queue-operation` row, which is an event only. Its attachment row always reaches the story. Messages shown early are remembered as hashes, 100 at most.

## Risks

- **A secret in progress text without a telltale word shows on screen.** The strict filter did not catch that either. Paths and commands now show, which matters when the screen is shared. `docs/skill.md` says so.

- **A silent change in events or messages.** Most likely in rare rows. Early signal: the comparison on real logs. It runs old and new code on the same files and prints only counts.
- **Memory.** Bounded per chat at 500 messages and 4 MiB as today, for one day.
- **Rollback:** revert the commit. No stored format changes, so there is no one-way step.

## Phased Tasks

### 1. One translator per agent

- [x] Add `agent_log.gd` and `codex_log.gd`, rewrite `claude_log.gd`, reduce `story_chat.gd`, and delete `thread_log.gd`, `story_codex_chat.gd` and `story_claude_chat.gd`.
- [x] Use the readers' chats in `session.gd`.
- [x] Apply the shared text rule to progress in `agent_log.gd`, and give the headline one source in `host.gd`. Test both, for both agents.
- [x] Add tests to `claude-story.test.mjs`: an answer after a thinking row, in one scan and in two, a wake-up without a message, and a model chosen in the middle of a turn. `reader.test.mjs` already covers a quiet chat that resumes.

### 2. Proof that nothing else moved

- [x] Compare events and story digests of the old and new code on real local logs of both agents, in one read and in steps with a story after each. The script is a throwaway outside the repository.
- [x] Update the privacy text, headline rule, resource table and "add an agent" in `docs/skill.md`, and `CHANGELOG.md`.

No separate E2E spec: this is internal, and the skill tests already drive the real viewer from log rows to events and Ollama requests.
