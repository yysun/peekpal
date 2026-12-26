---
name: peekpal
description: Open or focus PeekPal for this project on macOS or Windows x64, or switch its live visualization between Plane, Voyage, Kart and Living Type. Use when the user requests PeekPal, watching project activity or changing a PeekPal view. Reads local Claude Code and Codex Desktop chats.
metadata:
  version: "3.2.0"
---

# Watch a project with PeekPal

Launch only on request. Mention that progress from eligible sessions, with any file names and commands in it, may appear on screen. Plane, Voyage and Living Type also show the start of the user’s own messages. The user can change that, tool labels and event messages under **Messages** in settings (**Escape** or the gear). To hide their words from the start, close the window and launch with `PEEKPAL_SHOW_MESSAGES=0` set. Set it to `1` only on request to show their messages and tool labels in all views except Kart. Run in the exact selected workspace. Ask which one only if the target is ambiguous. Never substitute the checkout root, a sibling worktree or the skill folder.

The launcher is `scripts/live.mjs`, relative to this SKILL.md. It watches the folder it is run from, so stay in the selected workspace and give the launcher's full path. Never change into the skill folder to run it. Use normal desktop permissions:

```sh
node "<skill directory>/scripts/live.mjs" [view]
```

It needs Node 18 or later. If `node` is missing or older, say so and point to https://nodejs.org. Do not install it unasked. First use may download and verify Godot 4.8. On Windows x64 use native Windows, not WSL, and open the project at its physical local path. If policy blocks Godot or the local helper, report it without changing policy.

| Requested view | Argument |
| --- | --- |
| Plane or plan | `plane` |
| Voyage | `voyage` |
| Kart | `kart` |
| Living Type or live-type | `live-type` |

When launching or switching to live Plane, mention that after 90 seconds of inactivity the camera zooms out to show Earth and PeekPal may ask for location permission. With permission and an approximate location, the plane appears over **Your city** and circles it. If permission is denied or no location is available, it circles the main city of the system’s time zone instead, or keeps its usual route if the zone has no city. Pressing **H** flies there at any time, with the same permission and the same fallback. The planes fly on after one lap. Press **H** again to leave earlier. In settings (**Escape** or the gear), the user can pick a city or use only the time zone, which requests no location. PeekPal never saves the device’s location, only a city the user picked. The camera zooms back in when activity resumes unless the user has adjusted it manually.

Append `--ollama` only on explicit request for local headlines and supporting points. A fresh launch selects local `gemma4:e4b`. With a model selected, startup restores the saved story without contacting Ollama. Plane shows the saved headline and topics until a new update arrives. Only new agent progress or final answers trigger automatic model checks and generation. User messages supply context. Opening the model menu explicitly requests discovery. Before enabling it, explain that the selected local model receives recent user requests, progress, final answers, activity counts, previous story and an initial README excerpt from this workspace. Stories read this workspace’s Codex and Claude Code chats. When enabled, the skill saves the latest story for this project, and Codex account if there is one, in a private JSON file under `~/.peekpal/skills/`. Mention this storage before enabling Ollama. A custom `PEEKPAL_HOME` replaces `~/.peekpal`. The dropdown beside the view picker switches between installed local chat models and **No Ollama**. Reopening keeps the existing mode. The last pick in that dropdown is remembered for this workspace, so a new window can start with a model on its own. Report the launcher’s actual mode and point to the dropdown if a change is needed. Never install or pull a model automatically.

Without a view, focus the existing window, or open the view last picked in its menu for this workspace (Plane at first). Use the same launcher to switch an open window. The picker also switches views in place. Wait for confirmation and report the workspace, view and eligible session count. Zero means waiting. Relay a note that Codex is paused. Relay permission, runtime or account errors without inspecting chat text or bypassing safeguards.

The viewer follows new sessions automatically. Resume the user's work without extra agent turns, polling or forced commentary. Closing the window stops observation.

## iPhone

The macOS viewer offers **Pair iPhone** for one native companion on trusted Wi-Fi. The Mac shows a code, and the user confirms it once on the phone. The phone receives live Codex and Claude Code progress, story headlines and up to four topics, activity, estimated costs, Git counts and the selected home city or the main city of the Mac’s time zone. Settings → Messages controls previews, tool labels and event words. Visible text can expose private details. Reopening the workspace resumes enabled sharing. Use the same button to stop or forget. Never confirm a code for the user.
