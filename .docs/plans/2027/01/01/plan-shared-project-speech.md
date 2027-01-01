# Shared project speech

Base 67ccc8836c947894a2fde8e4557a9087765608ec. Reuse ProjectTurns' verified worker inventory, AgentLog translations and the host's ordered delivery queue. No extra scanner or store. No one-way changes. Revert the story to restore selected-only audio.

## Phased Tasks

### 1. Prove the loss and keep delivery continuous

- [x] Reproduce a missing background line with two isolated on-disk chats and a bounded headless Godot playback probe. Expect selected audio only on the base. Investigate a different result before edits.
- [x] In checkouts.gd reject a clone replacing the opening linked tree on membership refresh, without dropping a missing tree's existing chats. Check both readers.
- [x] In project_turns.gd and session.gd preserve live byte boundaries as files change roles. Capture filtered progress before dropping completed flights. When free, hand the incoming turn to the selected reader. During a wait, enqueue its updates locally as observed and advance the handoff boundary so later replies cannot overtake or repeat them. Keep stale scans, snapshots and unverified files out.
- [x] In host.gd and speech.gd serialize local-only lines alongside existing deliveries. Use window-stable chat identity and rotations. No background display or streaming signals. Reuse StoryServer's isolated headline-only generation and safety checks with single-chat evidence for other projects. Cancel local jobs on lock/withdrawal. Discard invalidated local lines and stop them on lock or mute. Stop starting further jobs and lines at the automatic deadline, allowing the switch to exceed 30 seconds to finish the current line and in-flight generation, then carry unsaid agent lines and queued generation locally. Update the immediate cutoff assertion in spoken-delivery to prove this timing. Preserve eligible local items across unrelated selected withdrawals and mixed accounts. Preserve ordinary switch, user, notice and remote behavior.
- [x] Update English and Chinese READMEs, guide and Unreleased with the local voice scope and switch behavior.

### 2. Verify delivery

- [x] Run npm test -- --since 67ccc88 for project-selected checks and exercise .docs/tests/test-shared-project-speech.md. Use temporary homes, synthetic inputs and headless playback. Verify cleanup and the existing watcher’s staged sources, new process and successful startup.

Milestones 6550ba2 and aef9538. The baseline probe reached playback for Codex only. The second commit addressed ordering, handoff boundaries, model scheduling and voice continuity on a linked worktree copy. Earlier model and story checks caught a lost await and changed selected chat numbering. Restoring the await and reserving selected IDs first preserved the existing tests.

Verification on macOS with Godot 4.8 covered 31 selected files. 155 tests passed, 8 Windows-only tests skipped. Both direct and generated scenarios passed. See the matching test record for playback, lock, live watcher and cleanup evidence.
