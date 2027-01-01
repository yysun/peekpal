# Headline delivery across readers

Base eb01cebf3a75b2c14d9ca31f75b2f8f4228f1b8f. No local changes. Isolate from the development watcher. No one-way changes. The latest main Claude Code log had a complete origin at 391411 bytes, beyond the 256 KiB project lookup. Model request counts alone cannot detect that loss.

## Phased Tasks

### 1. Recognize a project without guessing
- [x] Reproduce with a synthetic opening image and a new turn in another folder. In app/common/project_turns.gd read bounded chunks until the first main cwd, using the existing reader limit. Keep incomplete appends retryable, reject ambiguous origins and preserve slug, lock, owner and worktree checks. Check mismatch, split writes and over-limit input. Allow a full 4 MiB opening row plus newline after up to 256 KiB of preamble. Keep a bounded tail for both agents with room for an image row and adjacent turn records (two row budgets), still rejecting individual rows over 4 MiB.

### 2. Align public updates
- [x] In app/common/claude_log.gd preserve independent public text blocks in the existing shared message and progress paths. Keep stable identity per block in both paths and ignore blanks without erasing siblings. Treat a blank final prelude like a thinking-only prelude so it cannot close the turn before the actual answer. Verify the same story and direct updates for both readers, with private blocks excluded.
- [x] Add paired tests to the selected suite, using isolated homes and a headless viewer. Use synthetic prompts only. Record the behavior in docs/guide.md and CHANGELOG.md.

### 3. Verify delivery
- [x] Run npm test and the scenarios in .docs/tests/test-headline-parity.md. Check cleanup and the original viewer. No push or release.

## Evidence

- 7f4f75b fixed discovery and block identity. First npm test passed 67/68. The blank prelude rule missed a non-string final content fixture after compaction. The correction passed the focused test before commit.
- ede98bc rejected a malformed origin before a later working directory. Final npm test passed 68/68 in 11 selected files. The paired playback runs and real log probes are recorded in the [test record](../../../../tests/test-headline-parity.md).
- Temporary test viewers and homes were gone, the original development viewer was still running and the same Ollama model was resident.
