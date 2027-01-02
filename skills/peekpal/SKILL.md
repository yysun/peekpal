---
name: peekpal
description: Set up, launch or troubleshoot the PeekPal desktop viewer for a project, including launch shortcuts, Ollama summaries, Qwen TTS, iPhone pairing and private ChatGPT Sites viewing. Use for requests to run or configure PeekPal, not to develop its source code.
---

# PeekPal

Follow this file directly from GitHub or an installed copy. No skill installation is required. For a specific feature or problem, go straight to the relevant step and reuse the running viewer. For “run”, launch only. For “set up”, launch, then offer one launch shortcut, Ollama and Qwen one at a time. For a shortcut alone, go straight to the shortcut section without launching the viewer.

Work on the user's desktop in the exact folder of their agent session. Read linked PeekPal guides from GitHub in `yysun/peekpal`, even when the current project has files with the same names. Keep PeekPal out of the project's dependencies and working tree except for an explicitly requested toolbar action. Use the user's language.

## Get the viewer running first

1. Check the physical folder, OS, Node.js (22+), npx and Git. Support macOS and [native Windows 11 x64](https://github.com/yysun/peekpal/blob/main/docs/guide.md#windows-x64). Windows 10 x64 remains in preview. A remote shell without access to the user's desktop can't open the viewer there. If prerequisites are missing, offer to install just those with the user's usual package manager. Respect system permission prompts.

   On Windows, also run this read-only PowerShell check, since the launcher doesn't check the Windows version. Continue only if the version starts with `10.0` (Windows 10 and 11 both do), Node reports `x64` and all three files are `True`. Otherwise tell the user what is missing and don't launch.

   ```powershell
   [Environment]::OSVersion.Version.ToString()
   node -p process.arch
   "System32\curl.exe", "System32\tar.exe", "Microsoft.NET\Framework64\v4.0.30319\csc.exe" | ForEach-Object { "$_ $(Test-Path (Join-Path $env:SystemRoot $_))" }
   ```

2. Before running anything, check for Godot 4.8 and tell the user what will be installed and where. Then continue without waiting for a yes, since they asked for PeekPal. On a Mac, check the shared runtime and the legacy PeekPal cache. GodotPal leaves the user's editor alone.

   ```sh
   arch=$(node -p process.arch)
   cpu=$arch
   if [ "$arch" = x64 ]; then cpu=x86_64; fi
   shared="$HOME/Library/Caches/Pal/runtimes/godot/4.8-stable/macos-$arch/Godot.app"
   for app in "$shared" "$HOME/Library/Caches/PeekPal/4.8-$cpu/Godot.app"; do
     [ -d "$app" ] || continue
     [ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null)" = 4.8 ] &&
       codesign --verify --deep --strict '-R=anchor apple generic and identifier "org.godotengine.godot" and certificate leaf[subject.OU] = "6K46PWY5DM"' "$app" 2>/dev/null &&
       spctl --assess --type execute "$app" 2>/dev/null &&
       /usr/bin/lipo "$app/Contents/MacOS/Godot" -verify_arch "$cpu" && { echo "$app"; break; }
     if [ "$app" = "$shared" ]; then echo "Invalid shared runtime: $app"; break; fi
   done
   ```

   - **PeekPal** runs through npx. It is not a global npm install and adds no `peekpal` command. npm keeps a copy in its own cache, usually `~/.npm` on a Mac.
   - **Godot 4.8**, the free engine that draws the window, is needed. If the shared runtime fails verification, report the error and stop. If a verified cached copy is found, say it will be reused. Otherwise say the launcher will download the official build, about 70 MB, or about 130 MB unpacked on a Mac. It stays in `~/Library/Caches/Pal/runtimes/godot`, or `%LOCALAPPDATA%\Pal\runtimes\godot` on Windows, not in Applications. The launcher verifies it before use.
   - Builds after 7.0.0 automatically add a per-user shortcut in `~/Applications` on macOS or the Windows Start menu. A shortcut warning does not mean the viewer failed. Report it separately.
   - PeekPal keeps a copy of each desktop build under PeekPal/apps in the local cache and saves settings in `~/.peekpal`.

   The terminal shows the current setup step. Say the first run can take several minutes and allow 10 minutes before treating the command as stuck. The window can show their messages and agent replies and follows new tasks across projects. Existing sharing can resume at launch. With Relay on, filtered updates can leave the computer even without viewers. By default this includes the start of user requests. A paired iPhone or relay can show every project the window follows. The padlock covers one window and all linked worktrees. Another authorized window can take over the relay after 15 seconds without an upload. Tell the user how to pause sharing with **Settings → Relay → Stop** before opening sensitive projects.
3. From the watched folder run the [latest release](https://github.com/yysun/peekpal/blob/main/docs/guide.md#from-a-terminal).

   ```sh
   npx --yes "github:yysun/peekpal#semver:*"
   ```

4. The command exits after printing `PeekPal watching`, and the window stays open. Check that line against the requested folder. Report the view, eligible session count and any pause warning. PeekPal shows Claude Code and Codex Desktop chats. Builds after 7.0.0 also follow interactive Codex CLI sessions with both account and user IDs. Sessions started by `codex exec` are excluded. For CLI users on 7.0.0 or earlier, explain that they need Codex Desktop for that release. With zero sessions, verify the folder and try a new turn there before claiming live activity. If no agent data is found, check CODEX_HOME and CLAUDE_CONFIG_DIR or ask the user to start a supported local session. For a startup timeout, inspect only launcher diagnostics and retry after fixing the cause. Never bypass account checks or print chat logs.

## Offer one launch shortcut

Honor an explicit destination. Otherwise choose by the client the user works in. For multiple clients or interactive Codex CLI, point out the automatic shortcut in Spotlight or Start when available. Offer a separate Desktop shortcut only if the automatic one is unavailable or the user requests it. If the client is unclear, ask where they want to launch PeekPal.

| Client | Offer | Command |
| --- | --- | --- |
| Codex Desktop | **Run → PeekPal** in this project’s toolbar. This changes a Git-shareable file under `.codex/environments/` at the worktree root. | `npx --yes "github:yysun/peekpal#semver:*" --add-to-codex` |
| Claude Code | A personal **/peekpal** command that opens the viewer in the current chat’s folder. | `npx --yes "github:yysun/peekpal#semver:*" --add-to-claude` |
| Interactive Codex CLI or multiple clients | **PeekPal.app** on the Mac desktop or **PeekPal.lnk** on Windows. It follows new tasks across projects. | `npx --yes "github:yysun/peekpal#semver:*" --add-to-desktop` |

Shortcuts launch the latest tagged release. Before recommending one for Codex CLI, check that the release supports interactive CLI sessions. If it is 7.0.0 or earlier, explain the limitation and skip the CLI offer. For mixed use, explain which clients the shortcut can follow.

Explain what the shortcut adds and wait for a yes. A direct request counts as approval. If it is already installed, point it out and skip the offer. Run only the chosen command from the watched folder. Report the returned path and how to launch it. Leave project changes uncommitted.

If the Codex command reports multiple environments, identify the active TOML file with the user if needed. Append only the following action to that regular, unlinked file after checking for duplicates or conflicts. Preserve setup scripts and platform overrides, validate the TOML and confirm the action appears once.

```toml
[[actions]]
name = "PeekPal"
icon = "run"
command = 'npx --yes "github:yysun/peekpal#semver:*"'
```

For other errors, report the conflict or failure. Never overwrite an existing shortcut or bypass a rejected path.

## Ask about Ollama, then Qwen

For setup, once the viewer is running, ask these two questions in order. Ask one, wait for the answer, finish or skip that step, then ask the next. Skip a question the user has already answered. Keep existing settings if the user declines.

**Never download silently.** Check what is installed first, using read-only commands. Before each Ollama, model, Qwen or Python download, name what will be installed, its size and where it goes, then wait for a clear yes. A request to set up PeekPal covers only PeekPal and Godot, and a yes to Ollama does not cover Qwen. Ask once per feature. One yes covers the items listed in that question and nothing else. Say when a download starts and report progress and the result.

Use Settings directly when UI control is available. Otherwise give only the exact remaining click. Don't edit private settings files.

### 1. Ollama for shorter updates

Check whether Ollama is installed, then whether its service answers at `http://127.0.0.1:11434/api/version`. Run `ollama list` only if it does, against that local service. Explain that [local summaries](https://github.com/yysun/peekpal/blob/main/docs/guide.md#local-headlines) send recent chat excerpts to a model on this computer and save the resulting story locally. Ask the question that fits.

- **A chat model is installed.** “Want shorter updates, written by your local model `<name>`? Nothing to download.” Embedding models don't count.
- **Ollama is installed but stopped.** Ask to start it, then check its models.
- **Ollama or a chat model is missing.** “Want shorter updates? This needs `<Ollama and/or model>`, a `<size>` download.” Suggest `gemma4:e4b`, a 6.6 to 9.5 GB download depending on the build Ollama picks. Offer `gemma4:e2b`, 4.6 to 7.5 GB, as the smaller choice, especially with 16 GB of memory or less, and say its summaries may be less accurate. Give the full range unless you can confirm the build for this computer. Look up the size of the Ollama app, about 240 MB on a Mac. After installing Ollama, check for existing models before downloading one.

On yes, install only what was approved, choose the model under **Settings → Headlines → Headline source** and verify a new update. On no, keep **Agent messages** and go on. The `--ollama` flag requests `gemma4:e4b` on fresh launch only.

### 2. Qwen for spoken updates

Ask only after the Ollama step is finished or declined. Warn that others nearby may hear replies. Offer the built-in [system voice](https://github.com/yysun/peekpal/blob/main/docs/guide.md#spoken-headlines) without a download on either platform. Check `~/.local/share/peekpal/qwen` first and offer to reuse a working installation.

- **Apple silicon.** Look for `venv/bin/python` and `model`. For a new installation, explain the 2 GB model download, roughly 170 MB of Python packages and about 2.5 GB of memory during playback. Include Python 3.12 if missing (about 32 MB with Homebrew). Follow [Qwen TTS](https://github.com/yysun/peekpal/blob/main/docs/guide.md#qwen-tts). On Intel Macs offer only the system voice.
- **Windows x64.** Explain that [Windows Qwen](https://github.com/yysun/peekpal/blob/main/docs/guide.md#windows-qwen) is in preview. Look for `venv/Scripts/python.exe` and either `model-1.7b` or `model`. For a new installation, include Python 3.12 if missing and allow several GB for PyTorch and dependencies. Offer 1.7B (about 4.5 GB) on NVIDIA GPUs with BF16 support, a CUDA 12.8 compatible driver and about 5 GB of free GPU memory plus headroom. For CPU playback use the guide’s CPU packages and 0.6B download (about 2.5 GB).

Ask which voice, if any, the user wants before downloading anything. Install only approved components using the linked pinned instructions. After an installation, restart only the affected viewer when convenient. In **Settings → Voice**, turn on **Play on this Mac** or **Play on this PC**, set **Engine** to the chosen voice and test a sample. If declined, leave voice settings unchanged.

## Other viewing options

After both questions, mention iPhone and private remote viewing in one sentence. Set them up only if the user asks. Never infer permission to publish activity from a launch request.

- **iPhone on Wi-Fi.** Follow [developer setup](https://github.com/yysun/peekpal/blob/main/docs/iphone.md#developer-setup) on the Mac. Leave signing decisions and confirmation of matching pairing codes to the user. Verify a live update on the phone. No relay is needed.
- **Private remote access.** Explain that filtered activity, including visible replies, leaves the computer even without viewers. Speech goes to the relay only on request. For an existing relay, check [upgrade requirements](https://github.com/yysun/peekpal/blob/main/web/README.md#upgrading-relay) before connecting updated viewers. Ask explicitly before deploying or connecting this computer, with every project the window follows, to an owner-only ChatGPT Site or creating a service token. Use [the relay procedure](https://github.com/yysun/peekpal/blob/main/web/relay/SITES.md) with Codex and the owner's connected Sites account. If unavailable, give the user the Codex request from that guide. Never substitute a public endpoint or paste secrets in chat. Verify **Sites live** and a fresh update in the signed-in viewer. **Settings → Relay → Stop** pauses sharing.

Finish with what works, what remains unverified and any action only the user can take. Leave the requested viewer running. Closing its window stops it.
