# Optional local headlines for PeekPal

A developer watching long progress messages wants concise headlines without adding the PeekPal server. An explicit Ollama selection turns recent project conversation into an outcome-focused story. Direct commentary remains the default and immediate fallback.

- [x] Two transparent dropdowns share the bottom row. The model dropdown switches between No Ollama and installed local chat models in place. Exclude embedding-only and cloud models. Switching off cancels pending work and restores the original immediately.
- [x] Request Ollama through the packaged skill with or without a named view. Default launch makes no inference calls. Clearly identify an existing window's mode.
- [x] With Ollama selected, use the server’s exact system prompt, chat digest, project name and initial README excerpt, current headline and workstreams, structured response schema and generation settings. Use the skill’s eligible Codex Desktop and Claude Code sessions. (Revised 24 December 2026 at the user’s request. The first version read Codex only.) No Node.js, PeekPal server or additional daemon. No raw tools, private reasoning or account identifiers in the request. Explain the broader input before use.
- [x] Keep up to four stable project workstreams across turns, with changed and still-open details in Living Type, and short topic labels in the other views. Ignore routine updates. Keep original commentary for replay and direct mode. Retain the aligned bottom row and standalone window size.
- [x] Coalesce updates, skip tool-only changes and bound asynchronous work. Clear private state on model changes, withdrawal or account conflicts. On malformed answers or failure retain the previous story or original progress. No prompt storage. Persist only the latest accepted story per project and account.
- [x] Compare synthetic model inputs and story updates with server expectations. Verify local inference and regressions in the packaged skill.

No automatic pulls, background daemon management, stored preferences, new providers or CLI server changes. This supersedes the agent-skill exclusion of generated commentary only for explicit Ollama launches or picker selections. Update the skill instructions, viewer guide, setup guides and reference. No open questions.

## Read-only starting story

- [x] On explicit local model selection, restore the private JSON story for the exact workspace and verified account/user first. Fall back to the latest saved PeekPal SQLite story for this physical project only if JSON is unavailable or unusable. Restore the headline, context and up to four workstreams for display. Like the server, supply the headline and workstreams as previous state. Existing context suppresses the first README request. The user accepts that saved history is keyed by project only and may include other agents or accounts. Read once per selection. Never require or contact the PeekPal server, poll the store, or write SQLite history.
- [x] No Ollama skips restoration. Pause on conflicting owners and clear on withdrawal. Missing, unsafe, malformed or locked stores leave fresh local storytelling available.

## GitHub-ready folder

- [x] Provide a self-contained skills/peekpal directory and a build script that copies the four views into one project and verifies them with Godot. No skill ZIP. Preserve .agents/skills/peekpal as the development entry. No publication, new remote or change to the user's global link.

- [x] Show live Plane balloons for new commits in any linked worktree of the same repository. Keep session selection and narration scoped to the current physical workspace. No old commits at startup, duplicates, unrelated repositories or fabricated commits from tool activity. Preserve the stable camera and keep Git data out of narration.
