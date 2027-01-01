# Fewer commit reminders

A listener can hear the same uncommitted file count twice in one scan. Keep the first useful alert and give each worktree 15 minutes of quiet. The user revised the proposed 30 minutes to 15.

- [x] Check each successful live turn once. The first dirty result can appear and speak as usual. Suppress repeat notices across chats and agent types in that worktree, even if the count changes. Keep linked worktrees independent.
- [x] After a reminder, the next dirty completion at or beyond 15 minutes can remind again. Quiet turns do not extend the interval. Idle time alone produces no notices.
- [x] Reset for that worktree on a clean turn-end check or a change of Git tip, including a partial commit. A clean result cancels a pending stale notice. A failed check cannot count as clean.
- [x] Keep one pending notice per worktree. Only a delivered reminder starts the cooldown. Preserve mute, privacy, account withdrawal, replay, photo mode and manual Git behavior. Carry cooldowns across automatic project switches in the same window, forget them on exit.

No new setting, stored data, background polling, Git writes or protocol changes. Update both READMEs, the desktop guide and Unreleased. Supersedes only the repeat notice policy of the 2026-12-30 worktree-reminder requirement, plan and test.
