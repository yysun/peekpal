# Changelog

## Unreleased

### Added

- In live Plane, press **H** to fly home to your city and circle it. Press **H** again to move on.
- Without a location, **H** and idle flight use the main city of your time zone.
- **A settings screen.** Press **Escape** or click the gear. Pick your home, set Main, Music and Sound effects volumes, and see the keys that work in each view. Settings last across windows and projects.
- **Choose which messages show**, under Messages in settings: your messages (On, Cue or Off), tool labels, and event messages such as "edit" or "command failed". Changes apply at once.

### Changed

- Music follows agent activity across all four live views. Switching views keeps the soundtrack playing. **M**, **−** and **+** work in every view.

- The iPhone pairing window no longer blocks the viewer. It opens at the bottom right, and settings, views and keys keep working beside it.
- Pairing an iPhone takes one confirmation, on the phone. The Mac shows the code as soon as you click **Pair iPhone**.
- The iPhone’s camera returns behind the plane when it reconnects.
- The iPhone hides **Reconnect** while live. Tap the screen to show it.
- Starting the voice no longer freezes a window on its old headline, without replay controls or iPhone sharing.
- Voyage shows the start of your messages by default, as Plane does. Choose **Cue** for only "go!".

## 2.1.0 - 2026-12-24

### Changed

- All four views show live headlines in order, including repeats. Each view keeps its own animation. Switching views keeps your place, and live updates wait during replay.
- Ollama generates a headline for each agent progress message and final answer. Your messages provide context and guide the language. Only meaningful changes update the four topics.
- PeekPal restores the last saved story before contacting Ollama, even when the model is offline.
- Plane shows up to two lines of your message by default and keeps the current headline visible until the next update. The four topic dots now line up vertically with left-aligned labels.
- When location is available, the idle plane flies over your city.
- `npm run dev:godot` accepts `--project` and defaults to the caller’s directory.

## 2.0.0 - 2026-12-24

PeekPal is now one app. Open it from a terminal with `npx`, or from your agent with the skill. The separate server is gone.

### Added

- **Open PeekPal from a terminal** with `npx github:yysun/peekpal` in your project folder. Add a view name or `--ollama`. It needs Git and Node.js 18 or later, and opens the same window as the skill.
- **In Living Type each message you send is the headline**, in gold, until the next one. A long one is cut to two lines. Voyage shows "go!", as Plane and Kart do. Both also react to messages sent while Claude Code works. Launch with `PEEKPAL_SHOW_MESSAGES=0` to hide them.
- Launch with `PEEKPAL_SHOW_MESSAGES=1` to show your messages in Plane and Voyage as well, and what each tool does, such as "Fix the leftover name", with file names, searches and the start of Codex commands. Plane and Voyage have them above and below the plane or ship, in solid letters that bank with the wings, and turn and scale as you look around. Living Type has the tool below its headline. Kart has neither.
- Living Type animates what is new from top to bottom. The topics stay while your message shows.
- In Plane, light crosses the headline each time an agent sends a message.
- Every view shows the current step of Claude's plan under the activity line. The sentence above the plan shows as a headline, and Ollama reads it as a message.
- The window opens taller, at 1920 × 1200.
- PeekPal remembers the view last picked in the menu for each project.
- PeekPal remembers the last Ollama model picked for each project, or **No Ollama**, and starts new windows with it.

### Changed

- **The skill now needs [Node.js](https://nodejs.org/) 18 or later.** One launcher, `scripts/live.mjs`, starts PeekPal on macOS and on the untested Windows x64 preview.
- **Ollama stories now read Claude Code chats too.** If a model is selected, your messages to Claude and its replies go to that local model.
- **Every progress message now shows, as soon as it is logged.** Quotes, file names, paths and commands in it appear on screen. Only text that looks like a credential, or repeats a prompt or tool output word for word, is held back.
- When an agent's answer ends with a question to you, an Ollama headline now is that question, word for word.
- The headline has one source: Ollama while a model is on, else what your agents say. They no longer take turns.
- `npm run dev:godot` opens the skill and needs no server. It replaces `dev:godot-space`, `dev:godot-kart` and `dev:godot-plane`, as the menu switches views.
- `npm run show:godot -- <view>` shows the skill with sample activity and needs no server. It replaces `show:godot-space`, `show:godot-kart` and `show:godot-plane`. Plane is the default.
- `npm test` now runs the skill's checks.

### Removed

- **The server, its command line and its four viewers.** `serve`, `watch`, `export` and `report` are gone, with replay of deleted chats, automatic replay since your last visit and usage reports across projects. The `peekpal` command now opens the viewer. Tag `1.0.0` keeps the old code.
- The skill no longer starts from a story the server saved. Without a saved story of its own, it starts fresh. PeekPal leaves `~/.peekpal/usage.sqlite` in place and no longer reads it. It can hold usage of chats you have since deleted.

## 1.0.0 - 2026-12-24

First public release of the PeekPal skill for Codex Desktop and Claude Code on macOS.

### Added

- Install from one prompt that points at `skills/peekpal`. The folder is the complete skill, with no build step.
- A quick start in the English and Chinese READMEs, and a separate [terminal guide](https://github.com/yysun/peekpal/blob/1.0.0/docs/terminal.md) for the server and its demo.
- MIT license for the project and the skill.

### Changed

- The skill and the server are now separate products that share no files.
- The server and CLI moved to `server/`. The `npm run` commands keep their names.
- The server's viewers moved to `clients/`. Commands that name a viewer folder need the new path:

  | Before | Now |
  | --- | --- |
  | `godot` | `clients/living-type` |
  | `godot-space` | `clients/voyage` |
  | `godot-kart` | `clients/kart` |
  | `godot-plane` | `clients/plane` |

- The skill's version is now 1.0.0, matching the project. Earlier unpublished builds were numbered up to 1.3.0.

### Removed

- The skill's packaging script and release ZIP.

## 0.1.0 - 2026-12-24

First tagged version.

### Skill

- Four views of the current project's Codex Desktop and Claude Code chats: Plane, Voyage, Kart and Living Type. Switch between them in the same window.
- Live progress, tools, failed commands, token use and estimated API cost.
- Effects for Git commits across all worktrees of the repository.
- Replay of the last hour, day or week.
- Optional headlines and topics from a local Ollama model, for Codex chats only. The latest story is saved per project and account.

### Server and CLI

- `serve` and `watch` stream project stories and live activity from both agents.
- Stories written by a local Ollama model.
- Usage history with `export` and `report`.
- Godot viewers with automatic replay since the last visit.
