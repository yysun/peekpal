# PeekPal documentation

Run `npx "github:yysun/peekpal#semver:*"` in the exact workspace you want to watch. You can ask Codex Desktop or Claude Code to run the same command. It fetches the newest release tag. To try local changes, run `npm run dev:godot` from the checkout.

All paths below start at the repository root. [tests/](../tests/) contains the executable tests. The records in `.docs/reqs/`, `.docs/plans/`, `.docs/done/` and `.docs/tests/` describe earlier decisions. Check current behavior against the code and guides below.

## Desktop

| Area | Covers | Guide | Status |
|---|---|---|---|
| Quick start | Requirements, latest release and development commands, Plane controls and sharing across worktrees | [Terminal guide](../docs/guide.md#from-a-terminal), [English](../README.md), [简体中文](../README.zh-CN.md), [远程观看指南](../docs/remote.zh-CN.md) | current |
| Setup skill | An agent reads it from GitHub to check requirements, launch PeekPal and offer Ollama, Qwen and remote viewing · `skills/peekpal/SKILL.md` | [Skill](../skills/peekpal/SKILL.md), [quick start](../README.md#quick-start) | current |
| Launch shortcuts | Automatic macOS Applications and Windows Start menu shortcuts, plus optional shortcuts for the project’s Codex toolbar, the personal Claude Code `/peekpal` skill and the desktop · `app/scripts/shortcuts.mjs`, `app/scripts/desktop.mjs` | [Launch shortcuts](../docs/guide.md#launch-shortcuts) | current |
| Launch and packaging | [package.json](../package.json) exposes [app/scripts/live.mjs](../app/scripts/live.mjs). The launcher reports Godot setup in the terminal, starts a cached copy without importing assets or focuses the existing workspace window. | [Run with npx](../docs/guide.md#from-a-terminal), [launcher reference](../docs/reference.md#desktop-launcher) | current |
| Windows x64 | Native paths, Godot verification and file access · `app/scripts/runtime.mjs`, `app/inventory.cs`, `app/common/windows.gd` | [Windows requirements](../docs/reference.md#windows-x64), [Windows review](tests/test-windows-support.md) | Windows 11 supported, Windows 10 preview |
| Session readers | Workspace and account checks, Codex Desktop, interactive Codex CLI and Claude Code log translation, progress and final answers as headlines, when a turn is over and what it waits for, shared privacy rules · `app/common/session.gd`, `app/common/codex_log.gd`, `app/common/claude_log.gd`, `app/common/agent_log.gd` | [Eligible chats](../docs/guide.md#what-you-see), [message visibility](../docs/guide.md#your-messages-on-screen) | current |
| Project switching | Unlocked desktop shows active chats across projects. New turns select the project for messages, replay and sharing. The padlock holds one window on a project. A second authorized window can take over Relay after 15 seconds of silence · `app/common/checkouts.gd`, `app/common/project_turns.gd`, `app/common/project_lock.gd` | [Follow projects](../docs/guide.md#follow-projects) | current |
| Live views and replay | View switching, live status bar, uncommitted file and unmerged branch reminders, Git effects, usage and replay · `app/common/host.gd`, `app/common/status.gd`, `app/common/commit_watch.gd`, `app/common/usage.gd`, `app/common/replay.gd` | [Views](../docs/guide.md#switch-views), [replay](../docs/guide.md#replay) | current |
| Status and questions in Plane | What the wing trails, tool labels and event moves mean, and how forms and user messages control the **?** on each plane · `app/common/agent_log.gd`, `app/plane/plane.gd`, `app/plane/stunts.gd` | [Trails and labels](../docs/guide.md#what-you-see), [question marks](../docs/guide.md#questions-in-plane), [Plane tests](../tests/plane_questions_test.gd) | current |
| Plane camera and clicks | Chained stunts, photo mode, commit and Git changes balloons, handing the lead to the next agent · `app/plane/main.gd`, `app/plane/plane.gd`, `app/plane/pops.gd`, `app/plane/view.gd` | [Plane controls](../docs/guide.md#switch-views), [plane colors](../docs/guide.md#settings) | current |
| Flight instruments | Press **I** on desktop to show or hide speed, altitude, heading, pitch, roll and coordinates on the globe. HDR brightness on supported macOS and Windows displays. · `app/plane/instruments.gd`, `app/plane/hdr.gd` | [Plane controls](../docs/guide.md#switch-views) | current |
| Flight and sound | Independent cloud passes, moving mist, sunlight on exit and screen-edge streaks on fast dives on desktop and iPhone. Stunts, airshow, engine, wind and event sounds · `app/plane/clouds.gd`, `app/plane/cloud.gdshader`, `app/plane/mist.gdshader`, `app/plane/speed_lines.gd`, `app/plane/airflow.gd`, `app/plane/stunts.gd`, `app/plane/modes.gd`, `app/plane/engine.gd`, `app/plane/cues.gd` | [Plane controls and sound](../docs/guide.md#switch-views) | current |
| Soundtrack | Active turns select Idle, Working or Airshow across seven rotating sets. Idle music fades to 50% after two minutes and 5% after five. A manual show holds the Airshow track at normal volume. Click the live track on desktop or tap it on iPhone to skip genres. · `app/plane/music.gd`, `app/plane/music_fade.gd` | [Music controls](../docs/guide.md#switch-views), [Orchestral](../docs/orchestral.md), [Jazz Funk](../docs/jazz-funk.md), [Retro Synth](../docs/retro-synth.md), [Ambient](../docs/ambient.md), [Bossa Nova](../docs/bossa-nova.md), [Impressionist](../docs/impressionist-piano.md), [Lo-Fi Hip-Hop](../docs/lo-fi-hip-hop.md) | current |
| Composing a new set | Write three related tracks and check all six live transitions. Includes examples for nine genres. | [Composition brief](../docs/composition-brief.md) | current |
| Cities and countries | Atlas labels, the country under the lead plane, free flight at idle, home selection and time-zone defaults · `app/plane/city_marks.gd`, `app/plane/countries.gd`, `app/plane/city.gd`, `app/plane/main.gd` | [Fly home](../docs/guide.md#fly-home), [idle flight](../docs/guide.md#idle-flight) | current |
| Settings | Controls, volumes, message visibility and saved preferences · `app/common/settings.gd`, `app/common/settings_screen.gd`, `app/common/choice.gd` | [Settings](../docs/guide.md#settings) | current |
| Local headlines | Latest agent updates, local OpenAI-compatible servers, topic matching, privacy and saved stories by project and account · `app/common/story_server.gd`, `app/common/story*.gd` | [Local headlines](../docs/guide.md#local-headlines), [Tuning the headline model](../docs/llm-tuning.md), [Agent procedure](../docs/agent-tuning.md) | current |
| Spoken headlines | One local queue per window across active projects, repository lock, System voices, Kokoro, CosyVoice Wu and Qwen, including opt-in faster Qwen playback on Windows and Mac · `app/common/served_voice.gd`, `app/scripts/qwen_windows.py`, `app/common/speech.gd`, `app/common/voices.gd`, `app/scripts/voice_server.py` | [Voice setup and privacy](../docs/guide.md#spoken-headlines), [Tuning speech](../docs/tts-tuning.md) | current |

## Browser

The HTML viewer and private relay share a flight format. The public demo uses sample data.

| Area | Covers | Guide | Status |
|---|---|---|---|
| Plane in the browser | Three.js and WebGL 2, installable demo and live viewer, atlas labels, lighting, frame rate, wing trails, headlines and stunts. The private live viewer saves Music, Voice and Effects levels and fades idle music · `web/viewer/`, `web/relay/public/` | [Install Plane](../web/README.md#install-plane), [Viewer builds](../web/README.md#development), [audio](../web/README.md#audio) | current |
| Public demo | Installable sample flight with failed commands and questions, offline fallback, stable release updates and **Watch live** · `web/viewer/src/sw.js`, `web/viewer/src/pages.js`, `.github/workflows/pages.yml` | [Static hosting](../web/README.md#public-pages-demo) | sample data, deploys on stable release |
| Windows and Mac publishing | One window sends filtered changes from both readers even without viewers. Speech requires a listener. Automatic Sites setup, persistent Stop, Start and Advanced → Forget · `app/common/relay_approval.gd`, `app/common/relay_access.gd`, `app/common/relay_windows.gd`, `app/common/sites.gd`, `app/common/sites_voice.gd` | [Upgrading Relay](../web/README.md#upgrading-relay), [Connection setup](../web/README.md#live-preview-on-a-phone), [Desktop controls](../web/README.md#approve-the-computer-once), [privacy](../web/README.md#privacy-and-authorization) | current |
| Self-hosted relay (technical notes) | Node.js, SQLite, browser pairing, phone grants and WebSocket delivery of activity and binary speech · `web/relay/server.mjs`, `web/relay/src/http.mjs` | [Self-hosting](../web/relay/README.md), [cloud setup](../web/relay/README.md#cloud-hosting), [browser pairing](../web/relay/README.md#pair-a-browser), [access and expiry](../web/relay/README.md#data-and-lifecycle) | current |
| Private Sites relay | Owner-only Worker, D1, ChatGPT sign-in, separate Mac and Windows feeds, both on an updated iPhone or one in the browser · `web/relay/src/worker.mjs`, `web/relay/provision-sites.gd` | [Codex setup and rotation](../web/relay/SITES.md) | deployed privately |

## Development and release

| Area | Covers | Guide | Status |
|---|---|---|---|
| Local development | Edit [app/](../app/) directly. Run the demo, restart on save or record Plane stunts. | [Development](../docs/guide.md#development), [stunt recording](../docs/reference.md#record-the-plane-stunts) | current |
| Verification | `npm test` runs the tests that the [changed files need](../tests/run.mjs). `npm run test:all` runs all app, web, relay and end-to-end tests, including the [packaged npx command](../tests/package.test.mjs) and [reader fixtures](../tests/reader.test.mjs). `npm run test:e2e` checks [all four views](../tests/e2e.mjs). `npm run test:web` covers the [browser viewer and both relays](../web/README.md#development). | [Test instructions](../docs/guide.md#development) | current |
| Release | Ordinary pushes test changed files. The [release command](../tools/release.mjs) waits for both full platform checks before tagging, publishing and verifying the npx install. | [Release process](../AGENTS.md#release), [changelog](../CHANGELOG.md) | current |

## iPhone

| Area | Covers | Guide | Status |
|---|---|---|---|
| Desktop pairing | Windows and macOS direct pairing, iPhone saved computers, automatic and manual selection · `experiments/iphone/phone.gd`, `experiments/iphone/relay_keychain.m`. Sharing and reconnect logic live in [app/common/iphone/](../app/common/iphone/). One pairing, relay and headline source cover every project · `app/common/saved_file.gd` | [First flight](../docs/iphone.md#first-flight), [pairing storage](../docs/iphone.md#what-the-code-protects), [automatic reconnect](../docs/iphone.md#reopening-locking-and-stopping) | Windows loopback tested, Windows 11 iPhone pairing confirmed by user, reconnect trial pending |
| Remote viewing | Two computers on direct Wi-Fi or a shared Site, per-computer Relay only, automatic Sites fallback, iOS Keychain, live Relay speech, voice-only mixing, continuous native music, idle fades, locked reconnection and Wi-Fi fallback, call recovery, Lock Screen headlines and track controls · `app/common/iphone/remote.gd`, `app/common/iphone/relay_listener.gd`, `app/common/iphone/idle_music.gd`, `app/common/iphone/phone_music.gd`, `app/common/iphone/listening.gd`, `experiments/iphone/listening.h`, `experiments/iphone/relay_keychain.m`, `experiments/iphone/phone.gd` | [Remote viewing and revocation](../docs/iphone.md#watch-away-from-wi-fi), [background audio](../docs/iphone.md#listen-with-the-screen-locked-device-trial), [connection messages](../docs/iphone.md#if-the-phone-does-not-connect) | signed device trial |
| Apple Watch alerts | Automatic Live Activity and mirrored headline, question and completion notifications during background listening · `app/common/iphone/watch.gd`, `experiments/iphone/watch/` | [Watch setup and privacy](../docs/iphone.md#apple-watch-alerts-and-live-activities-device-trial) | iPhone headlines and Watch question taps confirmed, other wrist alerts pending |
| iPhone companion | Build and sign the native app from [experiments/iphone/](../experiments/iphone/). It runs Plane locally and shows the current project’s name and live activity over Wi-Fi or Relay. Stunts, balloons, Fly home and its own sound settings work by touch. | [Phone settings](../docs/iphone.md#phone-settings), [developer setup](../docs/iphone.md#developer-setup), [stunts](../docs/iphone.md#tap-a-plane-for-a-stunt), [Fly home](../docs/iphone.md#fly-home), [audio](../docs/iphone.md#listen-on-the-phone) | trial, separate from desktop releases |
| iPhone flight controls | Tilt or drag to steer in portrait or either landscape orientation, online or offline. Wings are amber while tilt finds its neutral angle and mint when it is set or steering. The phone vibrates for headlines, questions and turn endings, and in flight for a set neutral angle, the ceiling and cloud entry of the followed aircraft. Dives carry speed into climbs, fast turns widen and the nose stays up in a held climb. Swipe left or right to roll, up or down to loop. Keep steering through one move per touch. Fly home ignores tilt and stays 30 seconds. The button or a sideways drag ends it. Steering recenters after rotation or pickup from a flat surface. Tapping the sky recenters tilt and toggles the buttons for instruments, Airshow, Fly home and settings. Photo mode is desktop only. · `app/plane/phone_controls.gd`, `app/plane/clouds.gd`, `app/plane/airflow.gd`, `experiments/iphone/phone.gd` | [Fly offline](../docs/iphone.md#fly-offline), [Airshow](../docs/iphone.md#start-an-airshow) | trial, separate from desktop releases |

## Older paths

Dated records keep their original paths. [PeekPal 4.0.0](../CHANGELOG.md#400---2026-12-26) moved the app out of the skill. Since 5.1.0, `skills/peekpal/` holds only setup instructions. Existing settings, stories and pairing files still use `~/.peekpal/skills/` for the current OS user.

Tag `1.0.0` contains the retired desktop server, CLI and four viewers. The current optional [web relay](../web/relay/README.md) serves Plane for remote viewing.

| In the records | Now |
|---|---|
| `app/scripts/desktop.cs` | [Desktop shortcuts](../docs/guide.md#launch-shortcuts) run `npx` through [desktop.mjs](../app/scripts/desktop.mjs) |
| `PEEKPAL_HOME` | Removed in 7.0.0. [Storage](../docs/guide.md#storage) |
| `app/common/ollama.gd` | [story_server.gd](../app/common/story_server.gd) |
| `$peekpal`, `.agents/skills/peekpal` | [Run the npx command](../README.md#quick-start) in the project folder |
| `skills/peekpal/` | [app/](../app/) for the viewer. [SKILL.md](../skills/peekpal/SKILL.md) is now a setup guide for agents. |
| `.docs/iphone-live-plane.md` | [iPhone guide](../docs/iphone.md) |
| `experiments/plane-web/` | Removed. The [browser viewer and relay](../web/README.md) now live under `web/`. |
| `web/PeekPal.html`, `web/dist/offline/PeekPal.html` | Standalone demo and `npm --prefix web/viewer run build` retired. Use `npm run build:pages` for hosted files. The [Pages demo](../web/README.md#public-pages-demo) can reopen a cached flight offline. |
| `web/relay/plane.html` | [Live viewer build](../web/README.md#development) writes `web/relay/public/plane.html` |
| `app/plane/phone_wind.gd` | [Airflow](../app/plane/airflow.gd) and [screen-edge streaks](../app/plane/speed_lines.gd) on desktop and iPhone |
| `experiments/iphone/splash.png` | Desktop and iPhone share [app/splash.png](../app/splash.png). See [developer setup](../docs/iphone.md#developer-setup) |
| `experiments/iphone/finder.sh`, `host.sh`, `pair.sh` | Start the Mac viewer with `npx "github:yysun/peekpal#semver:*"` and [reuse a trial pairing](../docs/iphone.md#what-the-code-protects) if needed |
| `skill-tests/`, `docs/skill.md` | `tests/`, [Guide](../docs/guide.md) |
| `skills/peekpal/location/` | macOS and Windows location helpers removed in 3.2.0. See [Home settings](../docs/guide.md#settings) |
| `skills/peekpal/plane/` tracks `WindowSeat.ogg`, `GreenLights.ogg`, `JazzAirshow.ogg` | retired in 3.2.0. See the [current soundtrack](../docs/guide.md#switch-views) |
| `server/`, or before 1.0.0 `bin/`, `src/`, `prompts/`, `test/`, `e2e/`, `fixtures/` | removed |
| `clients/`, or before 1.0.0 `godot/`, `godot-space/`, `godot-kart/`, `godot-plane/` | removed. The same views are in `app/` |
| `serve`, `watch`, `export`, `report`, `/stories`, `/history`, `usage.sqlite` | removed |
| `docs/terminal.md` | [From a terminal](../docs/guide.md#from-a-terminal) |
| `npm run test:skill` | `npm run test:all` |
| `npm run show:godot`, `skill-tests/show.mjs` | `npm run demo`, and `npm run test:e2e` for all four views |
| `godot-views/`, `godot-common/`, `scripts/build-skill.sh` | `app/`, edited directly |

## Historical context

- **ChatGPT-hosted chats:** why the integration was removed, and what to prove before trying again. See the [trial record](done/2026/12/23/chatgpt-trial.md).
- **Product principles:** the original one-project display (now only when locked), all workstreams visible, settled text stays still. See the [live project stories requirements](reqs/2026/12/16/req-live-project-stories.md), partly superseded.
- **Visual design:** why the viewers look as they do, and which looks were tried and dropped. See the reconstructed requirements for [Living Type](reqs/2026/12/23/req-living-type.md) and [Voyage](reqs/2026/12/23/req-voyage.md), and the [design folder](../design/).
