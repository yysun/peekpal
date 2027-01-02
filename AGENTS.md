# PeekPal development

Treat Codex and Claude Code as equal sources of workspace activity. Translate differences in their log formats at the reader boundary. After translation, use one path for display, message settings, privacy, pairing and streaming. Preserve the reader’s existing workspace and account checks. Test the same user-visible behavior with fixtures from both sources.

## Desktop platform parity

- Give macOS and Windows users the same features, defaults, settings, privacy protections and behavior. Share the implementation and keep native integration at the platform boundary.
- Check both platforms when changing desktop behavior, setup, skills or documentation. Prefer capability checks. When hardware or OS limits require a difference, document the reason and the available fallback.
- Run the same user scenarios on both platforms in CI. Keep platform-specific assertions separate so one native detail cannot skip an entire scenario. Explain any skips and report what remains unverified.

## Reviewing the desktop experience

PeekPal is primarily a personal companion. Start with someone glancing back at the window after working elsewhere. Can they tell which project and chat they’re watching, what changed, whether anything needs an answer and what finished?

Check an ordinary turn, overlapping chats, a question while another chat keeps working, and a return after idle or an automatic project switch. Judge readability at the size people actually use. For visual claims, inspect the running viewer with sample activity.

Rank findings by how often they interrupt everyday use and what the viewer could miss or misunderstand. Give occasional screen-sharing and multi-window edge cases less weight unless the task involves them or there’s evidence of serious exposure. Preserve existing privacy controls and workspace and account boundaries.

## Writing the READMEs

Keep `README.md` and `README.zh-CN.md` aligned. Before adding anything, ask whether leaving it out would make PeekPal harder to understand, start or use. If the answer is no, leave it out.

- Write for PeekPal users. Lead with the benefit, then show what to do.
- Keep the common path self-contained. Readers should be able to get started without opening a guide.
- Link only when the reader needs the destination for the next step. If one sentence explains it, write the sentence. Avoid linking to the same destination twice.
- Put advanced configuration, troubleshooting and implementation details in the guides. Keep release history in `CHANGELOG.md`.
- When a feature changes, update the existing explanation before adding a section.

## Debugging, previews and test cleanup

Start debugging and previews with the least state needed to demonstrate the behavior. Prefer in-memory fixtures or temporary data. Use persistent state only when required and keep test data separate from user data.

After debugging, remove temporary data you created and stop dev servers you started. If the user still needs a preview, keep only the servers and data it requires. Clean them up when the preview ends.

Run Godot headless when the check does not need a visible window. Track the processes each test starts and close its temporary windows on success, failure, timeout or cancellation. Verify cleanup before reporting completion. Leave the user's live viewer and unrelated development sessions running. Never quit every Godot process by name.

## Which tests to run

Run `npm test` after a change. It looks at the changed files and runs only the tests they need. Docs and design files need none. On a branch it covers the branch's commits and uncommitted work. On `main` it covers uncommitted work, or the last commit when there is none. Use `npm test -- --list` to see the choice and `npm test -- --since <ref>` for a longer range. Don't run the full suite for an ordinary change. It is for releases.

The table in `tests/run.mjs` maps each kind of change to its tests. When a test breaks that the table did not pick, add it to that row. A file that matches no row runs every app test, so give a new area its own row.

## Screenshots

PeekPal uses Godot HDR 2D. For viewport screenshots, wait for `RenderingServer.frame_post_draw`. Convert linear HDR pixels to sRGB with `Color.linear_to_srgb()` before writing 8-bit PNG or JPEG files. Skipping this step makes screenshots too dark. Apply the conversion only once and skip it for captures already in sRGB. Check the exported image against the viewer, especially the sky, settings panels and text.

## Branch lifecycle

- Use one branch per active task. Name it `feature/*`, `fix/*` or `experiment/*`.
- After merging into `main` and passing CI, remove the task’s temporary worktree and delete the branch. Preserve uncommitted work and active sessions.
- Within 14 days, adopt or reject each experiment, or extend it with a reason and a new review date. Record the conclusion and evidence before discarding useful findings.
- Use `backup/*` for temporary recovery. Retire the backup when the replacement is verified or after 7 days, whichever comes first.
- If Git reports a branch as unmerged after a squash or rebase, verify its changes against `main` before deleting it. Never force-delete unique work without user approval, even after expiry.
- Reserve version tags for releases. Avoid permanent `archive/*` branches.
- Review stale branches and worktrees during release preparation.

## Release 

A version tag immediately updates `npx "github:yysun/peekpal#semver:*"`. Untagged `npx github:yysun/peekpal` still follows `main`. Push only when asked. Approval to push alone does not authorize a release.

1. **Prepare.** On clean `main` containing `origin/main`, read `git log <last tag>..HEAD`. Confirm the version with the user (major for breaking changes, minor for features, patch for fixes). Update Unreleased in `CHANGELOG.md`, both READMEs, linked guides and the current rows and older paths in `.docs/README.md` as needed. Leave dated records alone.
2. **Freeze.** Set `package.json`, the pinned example in `docs/guide.md` and the heading `## X.Y.Z - YYYY-MM-DD`. Run `npm test`. Commit as `chore: release X.Y.Z`. Show the version, changelog and local results. Keep new features for the next release.
3. **Verify and publish.** With approval for both the push and release, run `git push origin main`, then `npm run release -- X.Y.Z` once Release checks appears. The command waits for the full macOS and Windows suites on that commit, checks that main has not moved, pushes the annotated tag, creates the GitHub release from the changelog and verifies the public npx install and Latest version. Report skipped tests and devices not tried.

Ordinary pushes test their changes. Release commits and manual checks run every suite, including end-to-end and web tests. Use `npm run test:all` locally for diagnosis. Stop on failed, skipped or missing checks or a moved main. After fixes, prepare a fresh release commit to trigger both full checks.

Never move or reuse a pushed tag. If publishing fails after the tag push, inspect the tag and GitHub release before completing any missing steps. Fix shipped code in a new patch. No npm publication, native app downloads or iPhone release.
