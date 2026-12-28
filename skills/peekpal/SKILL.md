---
name: peekpal
description: Set up, launch or troubleshoot the PeekPal desktop viewer for a project, including Ollama summaries, Qwen TTS, iPhone pairing and private ChatGPT Sites viewing. Use for requests to run or configure PeekPal, not to develop its source code.
---

# PeekPal

Follow this file directly from GitHub or an installed copy. No skill installation is required. For a specific feature or problem, go straight to the relevant step and reuse the running viewer. For “run”, launch only. For “set up”, launch and offer options once.

Work on the user's desktop in the exact folder of their agent session. Read linked files from GitHub in `yysun/peekpal`, even when the current project has files with the same names. Keep PeekPal out of the project's dependencies and working tree. Use the user's language.

## Get the viewer running first

1. Check the physical folder, OS, Node.js (18+), npx and Git. Support macOS and [native Windows x64 preview](https://github.com/yysun/peekpal/blob/main/docs/guide.md#windows-x64). A remote shell without access to the user's desktop can't open the viewer there. If prerequisites are missing, offer to install just those with the user's usual package manager. Respect system permission prompts.
2. Tell the user the first run can download PeekPal and Godot. The window can show their messages and agent replies and follows new tasks across projects. Existing preferences, including sharing, can resume. To stay on this repository, click the padlock. Linked worktrees still count.
3. From the watched folder run the [latest release](https://github.com/yysun/peekpal/blob/main/docs/guide.md#from-a-terminal).

   ```sh
   npx --yes "github:yysun/peekpal#semver:*"
   ```

4. Check the launcher's `PeekPal watching` line against the requested folder. Report the view, eligible session count and any pause warning. With zero sessions, verify the folder and try a new turn there before claiming live activity. If no agent data is found, check CODEX_HOME and CLAUDE_CONFIG_DIR or ask the user to start a local desktop session. For a startup timeout, inspect only launcher diagnostics and retry after fixing the cause. Never bypass account checks or print chat logs.

## Offer one choice, then follow the user's lead

For setup, check for installed Ollama models, available voices and supported viewing options. Honor options already requested. Ask one short question using only relevant choices, for example

> PeekPal is watching this project. I found a local Ollama model. Want shorter updates, spoken updates, iPhone viewing, private remote access, or just the viewer?

Keep existing settings if the user declines. Never infer permission to install models or publish activity from a launch request. Use Settings directly when UI control is available. Otherwise give only the exact remaining click or device action. Don't edit private settings files.

- **Shorter updates.** Use `ollama list` against the local service only. Distinguish a stopped server from a missing installation. Explain that [local summaries](https://github.com/yysun/peekpal/blob/main/docs/guide.md#local-headlines) send recent chat excerpts to a local model and save the resulting story locally. Offer an installed local chat model by name. If none is available, get approval for the proposed installation and download size first. Choose **Settings → Headlines → Headline source** and verify a new update. The `--ollama` flag requests one specific model on fresh launch only.
- **Spoken updates.** Offer the [system voice](https://github.com/yysun/peekpal/blob/main/docs/guide.md#spoken-headlines) with no model download. On Apple silicon, offer [Qwen TTS](https://github.com/yysun/peekpal/blob/main/docs/guide.md#qwen-tts) if the user wants a different voice. Disclose the roughly 2 GB download and 2.5 GB runtime memory. Reuse a working installation. With approval follow the exact pinned instructions, restart only the affected viewer when convenient, select Qwen and test a sample. Warn that others nearby may hear replies.
- **iPhone on Wi-Fi.** Follow [developer setup](https://github.com/yysun/peekpal/blob/main/docs/iphone.md#developer-setup) on the Mac. Leave signing decisions and confirmation of matching pairing codes to the user. Verify a live update on the phone. No relay is needed.
- **Private remote access.** Explain that visible activity, potentially including private replies and requested voice audio, leaves the Mac. Ask explicitly before deploying or connecting this workspace to an owner-only ChatGPT Site or creating a service token. Use [the relay procedure](https://github.com/yysun/peekpal/blob/main/web/relay/SITES.md) with Codex and the owner's connected Sites account. If unavailable, give the user the Codex request from that guide. Never substitute a public endpoint or paste secrets in chat. Verify **Sites live** and a fresh update in the signed-in viewer. **Settings → Relay → Stop** pauses sharing.

Finish with what works, what remains unverified and any action only the user can take. Leave the requested viewer running. Closing its window stops it.
