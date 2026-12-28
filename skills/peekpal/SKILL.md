---
name: peekpal
description: Set up, launch or troubleshoot the PeekPal desktop viewer for a project, including Ollama summaries, Qwen TTS, iPhone pairing and private ChatGPT Sites viewing. Use for requests to run or configure PeekPal, not to develop its source code.
---

# PeekPal

Follow this file directly from GitHub or an installed copy. No skill installation is required. For a specific feature or problem, go straight to the relevant step and reuse the running viewer. For “run”, launch only. For “set up”, launch, then ask about Ollama and Qwen one at a time.

Work on the user's desktop in the exact folder of their agent session. Read linked files from GitHub in `yysun/peekpal`, even when the current project has files with the same names. Keep PeekPal out of the project's dependencies and working tree. Use the user's language.

## Get the viewer running first

1. Check the physical folder, OS, Node.js (18+), npx and Git. Support macOS and [native Windows x64 preview](https://github.com/yysun/peekpal/blob/main/docs/guide.md#windows-x64). A remote shell without access to the user's desktop can't open the viewer there. If prerequisites are missing, offer to install just those with the user's usual package manager. Respect system permission prompts.
2. Before running anything, check for Godot 4.8 and tell the user what will be installed and where. On a Mac look for `Godot.app` in `/Applications`, `~/Applications` and `~/Library/Caches/PeekPal/4.8-*`.
   - **PeekPal** runs through npx. It is not a global npm install and adds no `peekpal` command. npm keeps a copy in its own cache, usually `~/.npm` on a Mac.
   - **Godot 4.8**, the free engine that draws the window, is needed. If a signed copy is found, say it will be reused. Otherwise say the launcher will download the official build, about 70 MB, or about 130 MB unpacked on a Mac. It stays in `~/Library/Caches/PeekPal`, or `%LOCALAPPDATA%\PeekPal` on Windows, not in Applications. The launcher verifies it before use.
   - PeekPal also prepares its graphics in that same cache folder and saves settings in `~/.peekpal`.

   The launcher prints no download progress, so say the first run can take several minutes and allow 10 minutes before treating the command as stuck. The window can show their messages and agent replies and follows new tasks across projects. Existing preferences, including sharing, can resume. To stay on this repository, click the padlock. Linked worktrees still count.
3. From the watched folder run the [latest release](https://github.com/yysun/peekpal/blob/main/docs/guide.md#from-a-terminal).

   ```sh
   npx --yes "github:yysun/peekpal#semver:*"
   ```

4. Check the launcher's `PeekPal watching` line against the requested folder. Report the view, eligible session count and any pause warning. PeekPal shows Claude Code chats and Codex Desktop sessions, not Codex CLI sessions. If the user works in Codex CLI, tell them to open this project in Codex Desktop, since a new CLI turn will not appear. Otherwise, with zero sessions, verify the folder and try a new turn there before claiming live activity. If no agent data is found, check CODEX_HOME and CLAUDE_CONFIG_DIR or ask the user to start a local desktop session. For a startup timeout, inspect only launcher diagnostics and retry after fixing the cause. Never bypass account checks or print chat logs.

## Ask about Ollama, then Qwen

For setup, once the viewer is running, ask these two questions in order. Ask one, wait for the answer, finish or skip that step, then ask the next. Skip a question the user has already answered. Keep existing settings if the user declines.

**Never download silently.** Check what is installed first, using read-only commands. Before each Ollama, model, Qwen or Python download, name what will be installed, its size and where it goes, then wait for a clear yes. A request to set up PeekPal covers only PeekPal and Godot, and a yes to one download does not cover another. Say when a download starts and report progress and the result.

Use Settings directly when UI control is available. Otherwise give only the exact remaining click. Don't edit private settings files.

### 1. Ollama for shorter updates

Check whether Ollama is installed and running, and use `ollama list` against the local service only. Explain that [local summaries](https://github.com/yysun/peekpal/blob/main/docs/guide.md#local-headlines) send recent chat excerpts to a model on this computer and save the resulting story locally. Ask the question that fits.

- **A chat model is installed.** “Want shorter updates, written by your local model `<name>`? Nothing to download.” Embedding models don't count.
- **Ollama is installed but stopped.** Ask to start it, then check its models.
- **Ollama or a chat model is missing.** “Want shorter updates? This needs `<Ollama and/or model>`, a `<size>` download.” Look up the current size first. If you can't, say so.

On yes, install only what was approved, choose the model under **Settings → Headlines → Headline source** and verify a new update. On no, keep **Agent messages** and go on. The `--ollama` flag requests `gemma4:e4b` on fresh launch only.

### 2. Qwen for spoken updates

Ask this only after the Ollama step is finished or declined. Qwen needs Apple silicon. Look for `venv` and `model` in `~/.local/share/peekpal/qwen`. Warn that others nearby may hear replies.

- **Qwen is installed.** “Want PeekPal to read updates aloud with Qwen? It's already installed.”
- **Qwen is missing.** “Want PeekPal to read updates aloud with Qwen? The model is about 2 GB, plus its Python packages, and uses about 2.5 GB of memory while reading. The built-in system voice needs no download.” Include Python 3.12 in the question if it is missing too.
- **No Apple silicon.** Offer only the [system voice](https://github.com/yysun/peekpal/blob/main/docs/guide.md#spoken-headlines).

On yes, follow the exact pinned [Qwen TTS](https://github.com/yysun/peekpal/blob/main/docs/guide.md#qwen-tts) instructions, or reuse the working installation. After a new installation, restart only the affected viewer when convenient. Turn on **Settings → Voice → Play on this Mac**, set **Engine** to **Qwen** and test a sample. If the user prefers the system voice, set **Engine** to **System**. On no, leave voice settings unchanged.

## Other viewing options

After both questions, mention iPhone and private remote viewing in one sentence. Set them up only if the user asks. Never infer permission to publish activity from a launch request.

- **iPhone on Wi-Fi.** Follow [developer setup](https://github.com/yysun/peekpal/blob/main/docs/iphone.md#developer-setup) on the Mac. Leave signing decisions and confirmation of matching pairing codes to the user. Verify a live update on the phone. No relay is needed.
- **Private remote access.** Explain that visible activity, potentially including private replies and requested voice audio, leaves the Mac. Ask explicitly before deploying or connecting this workspace to an owner-only ChatGPT Site or creating a service token. Use [the relay procedure](https://github.com/yysun/peekpal/blob/main/web/relay/SITES.md) with Codex and the owner's connected Sites account. If unavailable, give the user the Codex request from that guide. Never substitute a public endpoint or paste secrets in chat. Verify **Sites live** and a fresh update in the signed-in viewer. **Settings → Relay → Stop** pauses sharing.

Finish with what works, what remains unverified and any action only the user can take. Leave the requested viewer running. Closing its window stops it.
