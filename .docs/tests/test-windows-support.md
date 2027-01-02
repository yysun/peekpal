# Windows support

## Preview review · 2027-01-02

Windows 11 x64 leaves preview based on user trials and automated checks. Windows 10 x64 remains in preview because the hands-on evidence covers Windows 11 only. The two Windows jobs below ran on Windows Server 2025. Both ran selected tests.

| Build | Passed | Failed | Skipped |
| --- | ---: | ---: | ---: |
| [7.0.0](https://github.com/yysun/peekpal/actions/runs/53218262366/job/164802603075) | 218 | 0 | 41 |
| [a510601](https://github.com/yysun/peekpal/actions/runs/53251207705/job/164908699891) | 203 | 0 | 38 |

The latest job verified console isolation, all four views in one process, shortcut installation, preference restoration, replay, CLI fixtures and mixed-account recovery. The deployment test seeded an existing Godot cache. The automatic project-switching and lock scenario skipped Windows. Neither job verified audible speech or a fresh user’s public install.

The user reported several days of Windows 11 use and confirmed the shortcut, LLM and TTS tuning, iPhone pairing and two-app Relay operation. The exact build and pairing transport were not recorded. Interactive Codex CLI was not tried on that PC. Its Windows coverage comes from fixtures for both observed CLI formats.

The following is a repeatable checklist, not a record of completed trials. A cold public install, terminal closure, project lock and audible System voice were not individually confirmed on Windows 11. Recheck these and a real CLI turn on the next desktop run.

### Windows 11 desktop trial

Use a disposable standard Windows profile and two unrelated local project folders. Use sample messages and leave Relay off. Record the OS build, Node, Git, client versions, PeekPal version and each outcome. Keep the released and development results separate.

1. In PowerShell in the first folder, run `npx "github:yysun/peekpal#semver:*"` without a cached runtime. Check the setup stages, folder, eligible count and visible viewer. Close the terminal and verify the viewer still receives a new Codex Desktop turn.
2. Choose a different view and a System voice under **Settings → Voice**. Enable **Play on this PC**. Confirm the sample and a new reply are audible. Install **Settings → Shortcuts → Desktop**, quit the viewer and launch the shortcut. Check the saved settings and start a task to confirm the viewer follows it.
3. Start a second project while the first stays active. Check both project labels and the selected project. Lock it, send another turn in the other project and verify its messages stay off screen and silent. Unlock and confirm the next new turn switches projects.
4. Close the released viewer. For CLI coverage use `npx "github:yysun/peekpal#a51060117b145c40fc1e0d5500468156f63bdc8f"` in the first project. Version 7.0.0 and its shortcuts lack CLI support. Start an interactive Codex CLI turn alongside Desktop under the same account. Confirm both starts, replies and completions. Verify the mixed-account pause and recovery with isolated fixtures below, without switching personal accounts.
5. Close the test viewer and remove only the temporary profile’s test artifacts. Record any launch failure, missed turn, wrong-project exposure or missing speech with the build that produced it.

## Regression scenarios

1. On Windows x64 with Node.js 22 or later, run `node --test tests/windows.test.mjs` from the checkout with dependencies installed. Start with isolated homes and a space-containing workspace. Expect a confirmed Plane waiting window. Add matching and unrelated logs, switch through all four views, check one PID and one eligible session, append activity and introduce a second account. Expect activity then a pause. Check a linked log stays excluded.
2. In a Windows window with recent activity press 1, Space, switch views, then Esc. Expect paused replay retained and live restored. Close and relaunch to verify stale process recovery.
3. On macOS run `npm run test:e2e` for all four views and existing replay checks in npm test. This cannot prove Windows launch or UI.
4. Add a matching Claude Code chat during a Codex conflict. Confirm mixed 1 and continued Claude activity, then remove the conflicting log. Test junctions, hard links and access failure. On a local Git repo commit after discovery and expect git.changed. Switch the view in the picker and reopen. Expect the saved choice.
5. With a disposable local Ollama fixture, select a model and verify README and eligible chat evidence, private story save and restore. Test an unsafe ACL is refused and an eligible read-only SQLite seed works when JSON is missing. Switch off and confirm direct progress.
