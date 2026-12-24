# Optional local headlines
Base 96dd32d. One reversible skill-only change. Close the window and relaunch normally to roll back. No migrations or breaking removals.

## Phased Tasks

### 1. Establish local feasibility
- [x] Within two minutes send one synthetic progress line to installed gemma4:e4b at 127.0.0.1:11434/api/chat using bounded nonstreaming JSON. Check local tags and show metadata for installed chat and embedding models. Require identifiable local chat models and a usable short response or revisit the plan.

### 2. Share one live narrator
- [x] User added a model picker. Place two transparent pickers on one bottom row, per the updated layout request. Discover local chat models via tags and show on explicit interaction or --ollama launch only. Exclude remote and embedding entries. Default to No Ollama, use gemma4:e4b for --ollama. On selection cancel stale work, restore direct text, and use active conversation context. No persisted choice.
- [x] Parse --ollama at launch. Keep one window per project and home. Report the actual mode and explain how to relaunch if needed. Wire a common Godot HTTPRequest to bounded project stories, fixed loopback only, no redirects. Bound time and response size. Coalesce changes and apply only eligible results. Preserve direct session labels and replay. Keep defaults untouched.
- [x] Add packaged tests and update English and Chinese setup, command reference, shared resource guide, viewer guide and skill. Validate a packaged launch with synthetic logs and real local inference. Run unit, packaged project and terminal tests plus direct Plane E2E.

Risks include stale model answers, extra resource use, and misleading summaries. Keep generated output labeled, optional and ephemeral. Only use synthetic data in inference checks.

AR passed on the expanded picker scope. Probe produced JSON with a short headline in under five seconds. Both installed chat models advertise completion. The embedding model does not.

Milestones 6dfe393 and 5164403 passed targeted checks. The latter moves the pickers to a transparent row and rechecks model locality before each chat. Passed 58 units, four packaged tests including live Ollama with synthetic commentary, six terminal E2Es and the direct Plane E2E. The packaged launch with --ollama recognized one isolated session and logged one local headline across Plane and Voyage in the same process. The 960 × 540 preview showed both selectors alongside expanded playback.

### 3. Server story parity correction

The user requested the same prompt and context. This supersedes commentary-only inference and per-turn generated points. Base remains 96dd32d. Start the correction at 3eddbbd including the working changes to four-view rendering, window size and footer alignment. No migration.

- [x] Probe the server schema on installed local Gemma with one synthetic conversation within two minutes. Require a parseable meaningful response with evidence and a workstream.
- [x] Stage prompts/local-update.md verbatim. Follow src/conversation.js, history.js, story-prompt.js, read-story-chats.js and ollama-story.js for eligible Codex chats. Use bounded tail reads in the existing scan worker after identity checks. Track append offsets, group current changes and prioritize new user and answer text. Limit to the last day, 8 MiB per log, 32 MiB total, 500 entries and 12 KiB selected excerpts. Use only a regular unlinked root README (1 KiB). Do not broaden session eligibility.
- [x] Match the server JSON, prior on-screen story, initial context request, meaningful gate, merge and 20-second start spacing with one running inference. On enabling, include the latest active turn. Recheck locality. Preserve live fallback and original replay. Cancel on scope loss, never print content, keep defaults model-free. Update skill, setup and reference docs.
- [x] Compare captured requests with server-built expectations and merged updates against server fixtures. Exercise the packaged Godot path with local Gemma and synthetic data, default and invalidation cases. Run unit, packaged tests, terminal and Plane E2Es. Verify the portable ZIP with Node off PATH.

Milestone e9a5a0a matched both server requests on synthetic input. The live Plane trial reproduced a two-topic skill story beside a four-topic server story. The four existing labels came from the latest saved project story. The user selected read-only restoration after reviewing the lack of account scoping on stored stories.

### 4. Restore the initial board

- [x] Probe macOS sqlite3 in read-only mode on an isolated private store within one minute. Require the newest non-future row for an exact project match and unchanged database bytes.
- [x] On model selection after ownership checks, try one read off-thread using the private store checks in src/usage-store.js, PEEKPAL_HOME or the default home. No writes, no startup dependency. Validate the saved Markdown. Publish it before fresh generation and include the same on-screen fields. Never reload automatically after withdrawal or account conflict.
- [x] Exercise exact workspace selection, read-only fallback, initial display, prompt, disabling and account invalidation. Update privacy guidance in the skill and living docs. Verify a fresh ZIP against synthetic data and the live project.

Milestone 88e3fe2 passed the SQLite, real inference and prompt parity checks. The live window restored four topics and displayed a four-topic follow-up. A standalone extracted skill reused its process on a view change without Node in PATH.

### 5. Build a portable GitHub folder

- [x] Use scripts/build-skill.sh and the existing packager to generate only skills/peekpal. Track the portable folder for path-based installs. Import a temporary copy in Godot 4.8 and launch all four views with empty sessions. This supersedes the ZIP output in f744100. Protect unrelated paths. Document the build and GitHub installation path.
- [x] Verify repeat builds and stale-output detection, skill metadata, and an isolated Godot import and launch using the generated folder. Do not publish.

Milestone a66cbf8 verified both build modes with all four views and detected stale output outside the checkout. No ZIP is produced.

### 6. Restore commit balloons

- [x] The standalone app publishes git.changed but the skill only consumed it. Sample the watched worktree in the shared scan worker and emit counts on a straight advance. Start from a baseline and forget it on loss of scope. Route commits during replay to live Plane. Keep camera and standalone code unchanged.
- [x] Within two minutes of isolated execution, verify actual balloons with a temporary Git repository. Rebuild the portable skill, run regressions and refresh the live skill.

Milestones cc44620 and 24ee4df passed the packaged scene test. The expanded 35-second run recorded three balloons across the first commit, another advance and a commit during replay. Amends including a sibling-only rewrite, another worktree, a branch switch and idle scans produced no extras. Build and check launched all four views. The live release opened Plane with ten eligible sessions.

### 7. Persist the latest skill story

- [x] Supersede the memory-only policy. Save accepted updates as private JSON per physical project and account/user. On model selection try JSON first, then read-only SQLite, then fresh context.
- [x] Relaunch isolated packaged viewers with different projects and owners. Verify that valid JSON wins and invalid JSON falls back without creating or changing SQLite.
