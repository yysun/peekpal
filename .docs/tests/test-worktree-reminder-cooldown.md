# Worktree reminder cooldown

Use the installed headless viewer with local speech capture, a controlled monotonic clock and temporary Git worktrees.

1. Finish live Codex and Claude turns in two linked dirty checkouts with equal counts. Both reminders play. Repeat in one checkout with two completions in the same scan and a changed count. Count two checks and no new notices. A second reader in the same checkout shares the cooldown.
2. At 14:59.999 finish another dirty turn. Expect silence. Advance to 15:00 and scan idle. Expect no check. Finish twice at the boundary and expect one current reminder. A newer pending count replaces the old one. Clean before playback and expect no stale alert.
3. Commit only staged changes while other edits remain. Finish again within the interval and expect a notice for the remaining changes. Keep the other checkout quiet. A failed status leaves the cooldown intact. Observe clean, then dirty without a commit and expect a fresh notice.
4. Suppress an arrival in photo or replay, then return live and allow a first notice. Check muted arrivals, withdrawn readers, privacy and ordinary headline restoration. Switch projects and return in the same window within the interval. The previous worktree stays quiet.
5. Hold the first dirty notice behind speech for 30 seconds before presenting it. Measure step 2 from presentation, checking both the headline and speech. An early repeat measured from arrival fails.
6. After a reminder, observe a clean completion while in photo mode. Return live with edits at the same Git tip. The next completion must remind immediately.
