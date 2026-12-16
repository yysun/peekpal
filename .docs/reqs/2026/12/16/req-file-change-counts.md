# Show recorded Codex file changes

The first live monitor showed zero edits during a turn that produced 23 completed FileChange items across 15 files. The operator needs to distinguish successful operations, repeated changes and unique files without exposing code.

- [ ] Count completed and failed FileChange items for the current turn once per operation. Retain support for paired patches. Duplicates, other turns, in-progress, declined and unknown statuses cannot inflate counts.
- [ ] Show per-turn added, updated, deleted and distinct recorded paths as aggregate numbers in SSE, JSON and readable watch. One successful operation may change several files. Only recognized entries of successful FileChange items contribute. Reset on the next turn.
- [ ] Preserve the existing session scope, command results and privacy boundary. No paths, file contents, diffs or tool output from the change records in the feed. Use the existing poller without hooks or new persistence.
- [ ] Verify real wire output against this project's Codex records and cross-check the prior implementation turn against Git. Document what the counters miss.

Extends [session monitoring](req-codex-session-stream.md) and updates [README](../../../../../README.md). No superseded documents, changes to project discovery, filesystem watcher, layout work or blocking questions.
