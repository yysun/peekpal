# Inspect Codex activity before designing the monitor

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

Superseded for `npm run serve` by the [live project stories requirements](req-live-project-stories.md). The foreground server now publishes watcher-triggered stories over `/stories`.

Someone following several Codex chats needs to see which facts actually reach PeekPal and which go missing. The existing replay cannot answer that question. This first local experiment succeeds if a terminal viewer can inspect the current project's real stream and recognize a new result without touching Codex.

## Acceptance

- [x] From a project directory on this Mac, explicitly start one local Node server. Follow eligible recent top-level interactive Codex Desktop sessions in that exact project, including new arrivals. Exclude automated, spawned, archived, stale, unrelated and invalid histories. Recheck eligibility as work changes.
- [x] Show the latest turn's recorded activity, time, filtered assistant progress and final when available, observed command and edit outcomes and available cumulative token use. Keep turn completion distinct from success. Expose missing or withheld evidence, interruptions and uncertain status. Never infer an approval request from silence.
- [x] A terminal user can read the recent conversation in order, including user-authored prompts, progress, tool summaries and complete recorded answers with Markdown formatting preserved. A fresh connection gets recent history. Following the conversation prints new entries and corrections as recorded. The same poller serves the filtered activity view available through JSON and SSE.
- [x] Limit access to the local operator and project. The filtered activity feed omits raw prompts and retains its assistant excerpt filters. The conversation displays visible messages and tool summaries. Both views omit raw reasoning, internal instructions, tool payloads and unfiltered archive records. No saved transcripts, hooks, mutations of Codex data, outbound services or model calls. Stop exposing data if archive identity or access is lost.
- [x] Demonstrate the CLI receiving a real project snapshot and a subsequent observed change. Verify isolated edge cases and document commands, limits and recovery. Leave the HTML demo unchanged.

Scope is one foreground server, one project, one local user. Starting the server authorizes local reading for that run. Stopping it ends observation. The session format is version-specific. No project setup, AI stories, user-defined interests, browser work, publishing, cross-worktree inference or guaranteed cloud, historic or approval coverage. No blocking questions.

This adds a local evidence path to [README](../../../../../README.md). The [live project stories](req-live-project-stories.md) design remains a separate future outcome. No previous story or living doc is superseded.
