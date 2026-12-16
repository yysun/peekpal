# Codex session stream

[Requirements](../../../../reqs/2026/12/16/req-codex-session-stream.md) · [Terminal checks](../../../../tests/test-codex-session-stream.md)

Git base `f2fff35532dae750145a568ec0b693821f86a96a`. Clean entry. No CLI, runtime or test harness yet. Use installed Node 22.23.4 on macOS with built-in SQLite, HTTP and node:test. No runtime dependencies. Private local experiment only. No migrations, published contracts, breaking removals or one-way changes.

## Decisions

Port the relevant rules from the sibling peeky-pal Archive.swift, History.swift and Monitor.swift. Recent means both index recency and recognized activity within 24 hours. Require one recorded desktop creator pair, a consistent archive and the canonical full project directory. Check ownership, real paths, file identity and matching session header. Exclude automated runs and child threads. Query the SQLite index read-only, including a second membership check before publishing. Keep incremental byte cursors and current-turn facts in memory. Bound reads and record sizes, retry partial writes and invalidate truncated or replaced files. Recompute unknown after 30 seconds without activity in an open turn. Keep filtered assistant excerpts separate from operation counts. Fail closed on an unreadable or changed index.

One foreground server on 127.0.0.1:4321, one serial polling cycle about every two seconds, no per-client scans. Require a random per-run bearer credential shared with the CLI via a private temporary file scoped to this user and project. No token in URLs, arguments, logs or repo. Remove the file on normal shutdown and replace a stale one safely after exclusive bind. Reject foreign hosts and browser origins. CLI reads the same SSE endpoint in all modes. A reconnect starts from the current snapshot. Keep stdout pipeable and signal failures on stderr. Avoid buffering unbounded slow viewers. No replay log.

## Phased Tasks

### 1. Validate the local reader boundary
- [x] In the first two minutes of implementation, verify Node can query this project's index read-only and validate a matching JSONL header with no output beyond aggregate metadata. If unavailable, revisit the plan before building on it.

Node 22.23.4 found one matching thread. Its header matched the thread, origin and project. No session contents were emitted.

### 2. Observe real activity locally
- [x] Implement the bounded reader, projection and synthetic archive tests under src and test. Cover matching and exclusion, stale and missing evidence, split and repeated records, corrections, failure evidence, identity and file changes.
- [x] Implement the HTTP stream and terminal client in the private npm package. Provide serve, watch, wire SSE and JSON inspection. Exercise auth, fanout, changes, cleanup and failure behavior.
- [x] Update README with the runnable commands, scope, data handling, limitations and recovery. Keep the CLI and current HTML replay independent.
- [ ] Run the full unit and integration suite via npm test.
- [ ] Run the terminal scenarios including a bounded live check against this project's Codex session. Use only safe selected evidence in reporting. Keep no capture.

## Milestones

- `81c5e38` reader and synthetic fixtures. Focused reader checks passed 7/7. Full verification pending.
- `6e236a7` foreground stream and CLI. Loopback integration passed with two clients and a reconnect. Full CLI scenarios pending.
