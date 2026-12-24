# Watch the current Codex project with PeekPal

> The restriction on generated headlines is superseded by [optional local headlines](req-skill-ollama.md) when a user explicitly enables Ollama.
24 December 2026 · Story `agent-skill` · Implemented, field verification pending

A developer wants to see what Codex is doing and why, without leaving the task to set up a server and a second model. Codex already writes progress messages alongside tool activity in its local session logs.

**Ask Codex to “Start PeekPal for this project.” The skill opens Plane for every eligible Codex session in the current workspace, including sessions created after launch. Godot reads Codex session logs directly and displays Codex’s own progress messages as live narration.** The skill’s job ends once the viewer is ready. Closing Plane stops observation.

## Acceptance

### Launch once and keep watching

- [ ] On a Mac with Codex but no PeekPal checkout, Node.js, npm, Godot or Ollama installed, install the skill through Codex from its documented repository location. Launch Plane without terminal commands, manual editor setup, port configuration, changes to the watched repository or bypassing macOS security checks.
- [x] Inspect the installed package, processes and network traffic. The skill and viewer neither bundle nor invoke Node.js, npm or Ollama. They start no server, open no listening port and use no local or remote feed. After setup, observation works offline with zero model requests or additional agent turns initiated by PeekPal.
- [ ] Invoke `$peekpal plane` and verify the viewer is watching the intended folder before reporting success. An idle workspace waits for activity. Distinguish unreadable logs from an idle workspace and explain how to retry.
- [ ] End the launching turn. In a new Codex session for the same workspace, run a failing command and a successful retry. Show each result once without reinvoking the skill. Repeating the launch brings the existing window forward. Closing it stops its observation and leaves independently launched viewers and servers alone.
- [ ] Interrupt setup or supply a corrupt runtime. Preserve any working installation, refuse to execute unverified code and allow retry without manual cleanup. Reopen the installed version offline without downloading anything.

### Read activity and narration directly in Godot

- [x] Read local Codex JSONL sessions under `$CODEX_HOME/sessions`, defaulting to `~/.codex/sessions`. Verify both locations with isolated fixtures. Discover new sessions and appended records while Plane is open. No database, log relay or Codex push integration is required.
- [ ] During an active turn, append two completed assistant `AgentMessage` items with phase `commentary`. Show each update as it arrives, before the turn finishes. The latest eligible message replaces the previous one for that turn. Preserve the wording and keep simultaneous turns distinct.
- [ ] Record the same message as both an `item_completed` event and a `response_item`. Show it once. A revision to the same item updates it in place. Split a JSON line across writes and verify it appears once, only when complete. A malformed line must not prevent later valid updates.
- [x] Run a turn without commentary. Keep tool activity visible and clear stale narration from the prior turn. Never substitute a user prompt, tool payload, reasoning, final answer or generated summary. Do not ask Codex to write extra progress messages. (Revised 24 December 2026: this is about headlines. Plane’s start cue shows the first line of a user message, at the user’s request.)

### Keep the workspace and its messages private

- [x] Launch only on request. If the target is ambiguous, ask which workspace to watch. In two worktrees named `web` and a nested project, interleave distinct progress messages and tool results. Show only the exact selected workspace, resolving aliases to the same folder.
- [x] Apply the existing Codex Desktop eligibility rules to activity and narration alike. Exclude subagents, hosted chats and sessions missing creator identity. Withhold both activity and narration of Codex when two creator identities were active in the workspace within a day. Leave out chats of an identity used earlier. (Revised 24 December 2026. The first version paused for any identity ever recorded.)
- [x] Explain that Codex progress text can appear on screen. Preserve existing excerpt safeguards, including withholding direct echoes of prompts and command output. Keep message text and credentials out of launch output and diagnostic logs. Verify no transcript copies, saved narration, cross-project history imports or external uploads.

## Scope and evidence

Start with macOS, Codex and Plane. Distribute a complete, versioned skill with a verified Godot runtime or a verified way to acquire it. Include redistribution notices and test the installed copy outside the checkout, including Plane’s shared files.

The main uncertainty is whether Codex writes commentary soon enough to narrate live work. Spend at most one hour on an isolated trial. Launch from Codex, finish the launching turn and watch a later real turn that includes progress and tool activity. Compare the visible update with the local record and the end of the turn. Use synthetic sessions to test duplication and isolation. Pass only if progress appears once before completion, the other workspace contributes nothing and PeekPal makes zero model calls. If commentary arrives only after completion, record the limitation and revisit live narration before expanding scope. The single-thread trial confirmed live commentary. Verify multiple matching sessions in the installed skill.

- [x] While watching two sessions, replay the last hour, day or week from eligible local logs. Pause, seek and return to current live activity without restarting or exposing another project. Keep replay data in memory only.

No npm publication, generated summaries, usage reports, automatic startup or changes to stored history formats. Preserve the existing CLI and demo.

## Relationship to existing work

This replaces the earlier Node.js prerequisite and exclusion of narration in this story. No other story, plan or living document is superseded. The proposed [desktop app](req-desktop-projects.md) remains independent. Its Ollama narration requirement does not apply to the skill. A skill launch targets the requested workspace without changing saved desktop windows.

When shipped, update the [English](../../../../../README.md) and [Chinese](../../../../../README.zh-CN.md) setup and privacy guidance, the [command reference](../../../../../docs/reference.md) for prerequisites, invocation, log eligibility and recovery, and the [Plane guide](../../../../../docs/skill.md) for live progress and behavior when commentary is absent.

**Blocking questions** — None for the first trial.

## Shared viewer code

- [x] Keep the session reader, replay, controls and shared presentation code in a common folder. Package Plane with real files so installing it requires no symlinks or checkout.

## Project-level skill and view selection

This supersedes the Plane-only scope above. When following two sessions in a workspace the user can switch visualizations without losing the current project or starting another watcher.

- [x] The project owns one skill at `.agents/skills/peekpal`. Its user-level link and standalone archive use the same launcher.
- [x] Select Plane (default), Voyage, Kart or Living Type from the window or skill request. Recognize plan and live-type as aliases. Switching keeps the exact project, live activity and replay position. Reopening without a view focuses the current window.
- [x] Run the existing viewers independently with their original stream behavior. Keep the skill serverless, preserve account isolation across changes and keep the installed package independent of the checkout.

## Claude Code chats

Added on 24 December 2026. This supersedes the Codex-only scope above.

- [x] Show Claude Code chats started in the exact workspace beside Codex, live and in replay, with the CLI's turn, tool, token and cost rules. Never show tool payloads, thinking, final answers or subagents. Of prompts, show only the start, in Plane’s cue, unless `PEEKPAL_PROMPT_CUE=0` is set. (Revised 24 December 2026 at the user’s request. The first version never showed prompts.) A Codex account conflict does not stop them.

## Usage and layout

- [x] Show the displayed turn’s token count and estimated API-equivalent cost in live and replay. Use the CLI rate table locally and distinguish unavailable prices from zero.
- [x] Keep the picker at the bottom right beside the replay controls.
