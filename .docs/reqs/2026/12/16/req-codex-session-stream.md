# Inspect Codex activity before designing the monitor

Someone following several Codex chats needs to see which facts actually reach PeekPal and which go missing. The existing replay cannot answer that question. This first local experiment succeeds if a terminal viewer can inspect the current project's real stream and recognize a new result without touching Codex.

## Acceptance

- [ ] From a project directory on this Mac, explicitly start one local Node server. Follow eligible recent top-level interactive Codex Desktop sessions in that exact project, including new arrivals. Exclude automated, spawned, archived, stale, unrelated and invalid histories. Recheck eligibility as work changes.
- [ ] Show the latest turn's recorded activity, time, filtered assistant progress and final when available, observed command and edit outcomes and available cumulative token use. Keep turn completion distinct from success. Expose missing or withheld evidence, interruptions and uncertain status. Never infer an approval request from silence.
- [ ] A terminal user can read the live view or inspect the actual SSE frames. Multiple clients share one poller. A fresh connection gets a current snapshot. Publish changes, including corrections and removals, without duplicates on unchanged polls or partial writes.
- [ ] Limit access to the local operator and project. No raw prompts, reasoning, command text, tool output, paths, account identifiers or unfiltered archive records in the feed. No saved transcripts, hooks, mutations of Codex data, outbound services or model calls. Stop exposing data if archive identity or access is lost.
- [ ] Demonstrate the CLI receiving a real project snapshot and a subsequent observed change. Verify isolated edge cases and document commands, limits and recovery. Leave the HTML demo unchanged.

Scope is one foreground server, one project, one local user. Starting the server authorizes local reading for that run. Stopping it ends observation. The session format is version-specific. No project setup, AI stories, user-defined interests, browser work, publishing, cross-worktree inference or guaranteed cloud, historic or approval coverage. No blocking questions.

This adds a local evidence path to [README](../../../../../README.md). The [live project stories](req-live-project-stories.md) design remains a separate future outcome. No previous story or living doc is superseded.
