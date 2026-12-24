# PeekPal Living Type

A Godot 4.8 viewer for `peekpal serve`. The writing is the whole picture. When a story changes, the old sentence breaks into light and lands as the new one. Unchanged passages stay still.

The top line shows what Claude or Codex is doing now, with tokens, thinking and an estimated API cost. With each new headline, what the project is about takes that line for 8 seconds, once nothing is running. Finished tools drift along the bottom into the past: red for a failure, violet for thinking, green for Git changes. The dust brightens while work is under way. While someone is working, a warm light also crosses the title. These are the [live activity events](../../docs/reference.md#live-activity), so they need no model and arrive before any story.

It reads the same `/stories` stream and temporary key as `peekpal watch`, and never starts narration itself.

## Replay

Open Living Type after some time away and it first replays what this project's chats did since live activity was last on screen, up to a week back. Then it goes live. The time being replayed leads the top line. A replay takes at most about 90 seconds, so quiet gaps shrink. Above 900 events it shows finished turns and stories only. The story on screen is the one from that time. Stories are saved from 23 December 2026 on. Before that, the screen says so. Git changes are not replayed.

The controls at the bottom center go back an hour, a day or a week. During a replay they pause it, move through it and skip to live. The keys are **1**, **2** and **3** to go back, **Space** to pause or play, and **Escape** for live.

The [server](../../docs/reference.md#usage-history) only supplies saved activity from a start time. The last visit is kept in Godot's user folder, per project.

## Restart on save

From the PeekPal repo root, run `npm run dev` in one terminal and `node clients/dev.mjs --path clients/living-type` in another. The `npm run dev:godot` commands open [the skill’s views](../../docs/skill.md#development) instead. If the server is already running, just start the viewer.

The watcher groups quick saves under `clients/living-type/` into one restart. It skips the `.godot/` cache and generated import files. Each restart resets the animation and reconnects to the existing server. Closing the window leaves the watcher waiting for the next save. Press Ctrl+C in the viewer terminal to stop both the watcher and its window.

Set `PEEKPAL_PORT` in both terminals if you use a custom port. Set `GODOT` to override the executable. To watch another project served from its root, run `node /absolute/path/to/peekpal/clients/dev.mjs --path /absolute/path/to/peekpal/clients/living-type` from that directory.

## Sample stories, no model calls

```sh
npm run show:godot
```

Two stories explain PeekPal, with a few seconds of sample work between them. This is the check below with a window, at a speed you can follow. It uses the real server, so the replay buttons work too. `npm run show:godot-space` shows the same in [Voyage](../voyage/README.md), `npm run show:godot-kart` in [Kart](../kart/README.md) and `npm run show:godot-plane` in [Plane](../plane/README.md). Close the window to stop.

## Your real project

Run `npm run serve` in the project you want to watch. It writes stories with Ollama on your Mac, as described in the main README. Then, from the same directory:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path /absolute/path/to/peekpal/clients/living-type -- --project="$(pwd -P)"
```

Add `--port=N` if you set `PEEKPAL_PORT`.

## Check

`node clients/e2e.mjs` runs the real server and the viewer on disposable chats, with a stand-in for Ollama and no window. It takes about 25 seconds and ends with `viewer check passed`. It covers the replay on a second visit, live work and a new story arriving during that replay, going back an hour, and a server restart. It runs once with saved stories and once without any, as after an upgrade. Add `--path clients/voyage` to check Voyage, `--path clients/kart` to check Kart, or `--path clients/plane` to check Plane. It draws nothing, so use `npm run show:godot` to judge the picture.
