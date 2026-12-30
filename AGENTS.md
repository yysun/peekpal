# PeekPal development

Treat Codex and Claude Code as equal sources of workspace activity. Translate differences in their log formats at the reader boundary. After translation, use one path for display, message settings, privacy, pairing and streaming. Preserve the reader’s existing workspace and account checks. Test the same user-visible behavior with fixtures from both sources.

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

## Release

A version tag is a release. `npx "github:yysun/peekpal#semver:*"`, the command in the docs, runs the newest `X.Y.Z` tag. `main` holds development, and pushing it does not release anything to people who use that command. The older `npx github:yysun/peekpal`, without a tag, still runs `main`, so keep `main` working and its tests passing. Push `main` or a tag only when the user asks. Asking to push is not asking for a release.

1. Start on a clean `main` that contains `origin/main`. Read `git log <last tag>..HEAD` and make sure "Unreleased" in `CHANGELOG.md` covers every change users will notice.
2. Choose the version: major when something users rely on is removed or breaks, minor for new features, patch for fixes only. Confirm it with the user.
3. Bring the docs in line with those changes:
   - `README.md` and `README.zh-CN.md`: features, controls, requirements and privacy. Both say the same thing.
   - `docs/`: the guides the READMEs link to.
   - `.docs/README.md`: an accurate row, status and link for each area, and removed paths under "Older paths". Leave the dated records as they are.
4. Run `npm run test:all` and `npm run test:e2e`. Stop if either fails. Report skipped tests and anything not tried on a real device, such as Windows or an iPhone.
5. Set the version in `package.json` and the pinned example in `docs/guide.md`. Rename "Unreleased" to `## X.Y.Z - YYYY-MM-DD`.
6. Commit as `chore: release X.Y.Z`. Show the user the version, changelog and local test results. Get approval to push main and release the tag after both GitHub checks pass.
7. Push `git push origin main` first. Wait for `npm test (macOS)` and `npm test (Windows)` in Release checks to succeed on that exact commit. They cover changes since the previous version tag. Stop if either check fails, is missing or was skipped, or if main has moved. Then run `git tag -a X.Y.Z -m "PeekPal X.Y.Z"` and `git push origin refs/tags/X.Y.Z`. Tags have no `v`.
8. Create the GitHub release from that changelog section with `gh release create X.Y.Z --verify-tag --title "PeekPal X.Y.Z" --notes-file <file>`.
9. From a folder outside this repo, run `npx --yes "github:yysun/peekpal#semver:*" nonsense`, and check with `npm view "github:yysun/peekpal#semver:*" version` that it is X.Y.Z. It should install, print "Choose plane, voyage, kart or live-type" and exit with code 2, without opening a window. Check that `gh release list` marks the new version as Latest.

Never move or reuse a pushed tag. Fix a bad release with a new patch version. PeekPal is not published on npm, and the iPhone app is not part of a release.
