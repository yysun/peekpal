# Show what each tool does, and the plan

The views say only "running a command". The user wants the short line that Claude's own app shows for each step, such as "Fix the leftover name and rerun the comparison", under the plane, and the plan with its status beside the "Claude is thinking" line. Both should come from the shared log layer, for Codex too, so that any view can use them.

## What the logs hold (24 December 2026)

- Claude: of 8,463 tool calls in the latest 60 chats, 4,071 have a description, 1,411 a file name and 63 a search. The rest, 34%, have only a tool name.
- Codex: commands and changed files, no descriptions. Commands appear once they finish, not while they run.
- Plans: Claude logs its step list and each step's status (about 1,840 calls to `update_plan` in 150 chats, and a few `TaskCreate` and `TaskUpdate`). The 60 latest Codex chats hold none.

## Acceptance

- [x] **Labels are a common fact.** A tool event may carry a short label. Each translator fills it from what its log has: a description, else the file's name, else a search. Without one, views keep today's words.
- [x] **Codex labels** name the changed file, or the start of the command.
- [x] **The plan is a common fact:** the steps in order, each waiting, current or done. It ends with its turn. An agent without one reports nothing.
- [x] **Plane shows the label under the plane** that does the work, long enough to read, without covering another plane.
- [x] **Voyage and Living Type show the tool label**, under the ship and below the headline, with Plane's timing. (Asked for the same day. Kart does not show it.)
- [x] **Only the tool label is under the plane**, not the agent's message. Each new message sends light across the headline instead. Ollama only writes the headline and its topics. (The user's choice the same day, after seeing the message there.)
- [x] **Connector tools have no label.** Their inputs can hold somebody's mail.
- [x] **Every view shows where the plan stands** on a line of its own under the activity line: the number and the text of the current step. (Revised the same day: beside the activity line the text was cut too much. The full list would cover the headline.)
- [x] **The text rule holds.** Labels and steps pass the same check as progress text. Held back means today's words.
- [x] Replay shows labels and plans as they were.

## Non-goals

No change to the server and its viewers. No full commands, tool outputs or subagent tools. No setting to turn it off until someone needs one. `TaskCreate` and `TaskUpdate` plans are left out: 24 in 150 chats.
