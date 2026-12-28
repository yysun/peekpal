# One pairing, relay and headline source for the whole Mac

## Summary

The phone and browser dropped, and the Ollama setting looked lost, whenever the window followed a turn into another folder, because each was saved per folder. The owner chose one of each for the whole Mac, and later asked that no setting be saved per project.

- `app/common/saved_file.gd` picks the file saved last among the existing `iphone-`, `relay-`, `model-` and `view-` files. Nothing is migrated, and saved Keychain access keeps working.
- The phone and browser show whatever the window shows. The folder checks and `shared_folder.gd` are gone.
- Forget removes every folder's pairing, or every folder's relay and its keys.
- The padlock holds the Git repository instead of the folder it was clicked in. Before, it stuck on a worktree that was deleted.
- The saved story and the agent that worked last stay per project. They record work and are not settings.

## Verification

`npm test` 55 passed and 1 Windows test skipped. `web/viewer` 63, `web/relay` 8 and `npm run test:e2e` 4 passed. A live trial moved the window through two unrelated projects, once by Claude Code and once by Codex, while an authenticated reader stayed connected to a local relay.

## Notes

- Someone who paired for one project shares every project the window follows after updating. The owner accepted this. The changelog and the pairing dialog say so.
- A phone that watches through a Node relay needs one Wi-Fi connection to the Mac to get its new read key.
- Not looked into: a phone that returns from the background can wait for its old connection to end, for up to 8 seconds.
- The leftover wording that the final result calls optional was corrected afterwards.

## Final VR result

VR risk: non-low — privacy across projects, saved credentials and revocation.
VR review round: 3; reviewer: reused.

The wording found in rounds 1 and 2 is corrected. Since round 1 only three guides changed, no code or tests. Logs: t1 55 pass, 1 skipped (Windows); t2 63, t3 8, t4 4, all pass. All finished after the last source edit.

1. **Any project, both viewers: complete.** `relay.test.mjs` moves to an unrelated project and back with no empty feed. t5 stayed HTTP 200 through unrelated Claude and Codex turns. `projects_test.gd` `same()` keeps the pairing and relay, but with both switched off. A live iPhone connection across a project change is covered only by reading, plus the loopback reconnect in `pairing_test.gd`. t5's "browser" was a cookie-authenticated fetch, before the review fixes.
2. **Carry over: complete.** `projects_test.gd` loads 5.0.0-named pairing and stopped-relay files and checks newest-wins. `auto-sites.test.mjs` restores keys and Stop, using a fake Keychain.
3. **Stop, Start, Forget: complete.** `auto-sites.test.mjs` finds every relay record blank and no key left, including an older folder's. `saved_files()` finds no pairing left. The branch for an older relay that cannot be cleared is untested.
4. **Lock: complete.** `projects_test.gd` locks in a worktree, follows main and a later worktree, survives deletion and rejects a clone. The same-subfolder rule and the lock's effect on viewers are covered only by reading.
5. **Headline source: complete.** `choice.test.mjs` covers a model and Agent messages in another project, and excludes remote models. `projects_test.gd` covers `--ollama` followed by another pick. Separate stories: by reading.
6. **No per-project setting: complete.** `choice.test.mjs` covers the last view and a named view. Only `agent-` and story files stay per project.
7. **Two windows: complete.** `pairing_test.gd` shows the message, then listens once the port frees. `relay_phone.gd:57` shows the relay message. `relay.test.mjs` takes over once the closed publisher expires. Two real desktop windows were not run together.
8. **Settings, dialog and guides: complete, by reading.** `settings_screen.gd:159`, `button.gd:92`, `docs/guide.md:13`, `docs/iphone.md:7`, `web/README.md:64-74`, `web/relay/README.md:50`, `web/relay/SITES.md:3` and both Chinese guides say that sharing follows the window and the padlock limits it. A last search found no wording that says the chosen folder limits sharing.
9. **File formats: complete, by reading.** Names, JSON and Keychain accounts match 5.0.0, which was not run against these files.

Not tried: a real iPhone, private Site or macOS Keychain, or Windows, where the shared headline source and view also apply.

Optional: `web/README.md:127` still says "In that project", which now refers to nothing.

VR passed: all acceptance criteria complete
