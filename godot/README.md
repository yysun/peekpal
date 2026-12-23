# PeekPal Living Type

A Godot 4.8 viewer for `peekpal serve`. The writing is the whole picture. When a story changes, the old sentence breaks into light and lands as the new one. Unchanged passages stay still.

It reads the same `/stories` stream and temporary key as `peekpal watch`, and never starts narration itself.

## Sample stories, no model calls

```sh
PEEKPAL_PORT=24411 node godot/demo.mjs
```

Add `--write-movie /tmp/peekpal.avi --fixed-fps 30 --quit-after 930` to record it.

## Your real project

Run `npm run serve` in the project you want to watch. It writes stories with Ollama on your Mac, as described in the main README. Then, from the same directory:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path /absolute/path/to/peekpal/godot -- --project="$(pwd -P)"
```

Add `--port=N` if you set `PEEKPAL_PORT`.

## Check

`node godot/e2e.mjs` runs the real server on disposable chats with a stand-in for Ollama, then stops and restarts it. Look for `CONNECTED`, `STORY`, `DISCONNECTED`, `CONNECTED`.
