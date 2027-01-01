# PeekPal reference

[PeekPal](../README.md) · [Setup and controls](guide.md)

## Desktop launcher

Run `npx "github:yysun/peekpal#semver:*"` [in the target workspace](guide.md#from-a-terminal) or ask your agent to run it there. Add `plane`, `voyage`, `kart` or `live-type` to select a view or use the picker without leaving replay. The launcher opens or focuses one window per physical workspace, Codex home and `CLAUDE_CONFIG_DIR`. Each window [shows active chats across projects](guide.md#follow-projects) until you lock it with the bottom-left padlock. Close it to stop. First use may need network access for verified Godot 4.8 setup. Retry after a failed download or permission error. The viewer reads local session logs directly and keeps filtered progress and activity for manual replay in memory, with the last day’s messages for optional stories. The feed includes the corresponding folder in every linked Git worktree, even with the padlock closed. Activity from two Codex accounts within a day across those folders pauses Codex, live and in replay. Claude Code chats continue. Chats of an account used earlier stay out.

Use `--add-to-codex`, `--add-to-claude` or `--add-to-desktop` alone to [install a shortcut](guide.md#launch-shortcuts) without opening the viewer.

PeekPal defaults to direct progress. A fresh `npx "github:yysun/peekpal#semver:*" --ollama` launch requests local `gemma4:e4b`. The [model dropdown](guide.md#local-headlines) can change or stop local narration in the current window. Godot sends recent project requests, assistant progress and answers, session state, activity counts and the current story directly to local Ollama on port 11434. Stories read this workspace’s Codex and Claude Code chats. When enabled, PeekPal saves the latest story for this project and Codex account in a private JSON file under `~/.peekpal/skills/`. The command requires Node.js 22 or later and Git.

### Windows x64 preview

The Windows preview includes all four views, replay, commit effects, narration, iPhone pairing and Relay. Direct pairing has been tested on Windows over loopback. A physical iPhone on the same Wi-Fi network still needs verification.

- **Requirements:** 64-bit Windows 10 or 11 and [Node.js](https://nodejs.org/) 22 or later, with the project and agent folders on a local drive. Install [Git for Windows](https://git-scm.com/download/win). WSL and network drives are not supported.
- **Godot:** GodotPal reuses a verified engine or downloads about 70 MB. It stores the shared engine in `%LOCALAPPDATA%\Pal\runtimes\godot`, outside the project. All projects share it.
- **Security software** may block Godot or the small helper that PeekPal builds to read session files. Without the helper the window opens but cannot read sessions.

See also the [Windows setup](guide.md#windows-x64).

## Record the Plane stunts

From the repository root, run `npm run record:stunts` with Godot 4.8, FFmpeg and FFprobe installed. Leave the recording window open until the command finishes. The script renders a single plane performing every manual stunt in catalog order, with a floating name and an MP4 chapter for each move. It uses a temporary copy of the scene with simulated activity and never opens session logs.

The command replaces `recordings/peekpal-stunts.mp4` after verifying the new recording. The video includes the Airshow music, engine and wind in stereo at 1920 × 1080 and 30 fps.

## Early design prototype

Open [PeekPal Monitor](../design/PeekPal-Monitor.html) in a browser. Press **Space** to pause or resume and **F** for full screen where supported. The demo replays a scripted example offline. It reads no sessions and makes no model calls.

[Live project stories requirements](../.docs/reqs/2026/12/16/req-live-project-stories.md) cover the intended live behavior and acceptance scenarios.

## Design history

The [design folder](../design/) includes the standalone prototype, earlier mockups and their prompts. Explore [visual styles](../design/live-project-stories.html), [story angles](../design/peekpal-illustrated-stories.html) and [all streams together](../design/peekpal-all-streams.html).
