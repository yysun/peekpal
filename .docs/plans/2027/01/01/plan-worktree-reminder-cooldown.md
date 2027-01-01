# Worktree reminder cooldown

Base 394e46c701983ffc89b7411bbbf508314f3c469e. One reversible change. No migration or external format changes. A clean interval between checks is invisible unless the tip changes. Local checkout numbers restart with a project, so they cannot identify a worktree across automatic switches.

## Phased Tasks

### 1. Limit repeat notices without losing the first one

- [x] Read the tip, branch and files from one Git status in commit_watch.gd. Distinguish clean and failed checks. Keep paths and Git details private using opaque keys.
- [x] Gate the shared queue in host.gd with a monotonic interval measured from delivery. Keep only the latest pending result per worktree, drop obsolete notices on clean checks and carry only cooldowns to the next project scene.
- [x] Extend installed viewer fixtures with controlled time and disposable worktrees per the [scenarios](../../../../tests/test-worktree-reminder-cooldown.md). Keep the existing speech, privacy and linked checkout checks.
- [x] Align README.md, README.zh-CN.md, docs/guide.md and CHANGELOG.md.
- [x] Run npm test against the story base and verify the installed scenarios using those results.

The installed test delays playback to separate arrival from presentation and checks clean observations during photo mode. Apply resets even when presentation is disabled.

## Implementation

6b00727 passed the focused installed viewer test on macOS with Godot 4.8. The first run stopped at assertion 39 because the test counted the other agent’s spoken answer as a reminder. The corrected assertion counts reminder lines separately and checks the queue and display as well.
