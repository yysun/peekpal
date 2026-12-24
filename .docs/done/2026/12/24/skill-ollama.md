# Local stories and live Git activity

[Requirements](../../../../reqs/2026/12/24/req-skill-ollama.md) · [Plan](../../../../plans/2026/12/24/plan-skill-ollama.md) · [Checks](../../../../tests/test-skill-ollama.md) · [Viewer guide](../../../../../godot-views/README.md)

## Summary

PeekPal shows local progress by default. Selecting a local Ollama model enables short headlines and up to four workstreams using the shared prompt and eligible project conversation. The skill saves the latest accepted story per workspace and Codex account across restarts. The portable folder includes all four views. New project commits trigger live Plane balloons, Kart cups or Voyage planets through a shared Git observer.

## Verification

- Passed 58 unit tests, six terminal cases, five packaged cases and direct Plane E2E. The extended Plane test verified the actual balloons in a temporary Git project including a commit during replay and a sibling-only amend.
- Confirmed story inputs against server fixtures, local Gemma generation and read-only history restoration. Live Plane restored four topics and retained four on the next update.
- Built and checked skills/peekpal with isolated Godot 4.8 imports and launches for every view. A stale copy failed verification. The portable launcher worked without Node on PATH.

## Notes

The skill never initializes SQLite. The latest meaningful story persists as private JSON per project and account. On model selection, missing or invalid JSON falls back to one read of the project-wide SQLite story, which can include other agents or accounts. Replay uses original eligible Codex events from local logs. Git effects are live only. No server, schema change, publication or global link change. The build ships a source directory without an archive or runtime.

## Final verification review

VR passed: all acceptance criteria complete. Five packaged tests passed, including restart, project and account isolation, JSON precedence, and malformed JSON fallback without SQLite changes. Live Plane saved four topics in a private `0600` file.

## Rebase onto the Claude Code reader

Rebased onto 8b0a35d. Stories stay Codex-only while Claude Code activity shows beside them. Two Codex accounts pause stories but not Claude Code. Every system program now starts through `godot-common/shell.gd`, because the commit watcher and README lookup could run a command hidden in a folder name. The viewer and the server apply the same nested worktree rule.
